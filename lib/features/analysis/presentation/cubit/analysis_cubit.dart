import 'dart:async';
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/databases/cache_helper.dart';
import '../../../../core/errors/app_error_mapper.dart';
import '../../../../core/errors/exceptions.dart';
import '../../data/datasources/analysis_remote_data_source.dart';
import '../../data/models/analysis_models.dart';
import '../../data/models/gap_analysis_models.dart';
import 'analysis_state.dart';

class AnalysisCubit extends Cubit<AnalysisState> {
  static const String _cacheLatestKey = 'CACHE_ANALYSIS_LATEST';
  static const String _cacheGapsKey = 'CACHE_ANALYSIS_GAPS';
  static const Duration _pollInterval = Duration(seconds: 4);

  final AnalysisRemoteDataSource remoteDataSource;

  String? _priorityFilter;
  String? _gapTypeFilter;
  bool _isFetching = false;
  bool _isRefreshing = false;
  Timer? _pollingTimer;

  AnalysisCubit({required this.remoteDataSource})
      : super(const AnalysisInitial());

  /// Loads cached results immediately, syncs with backend in background,
  /// auto-triggers analysis if outdated, and polls while job is Pending/Running.
  Future<void> initAndSyncInBackground() async {
    _loadFromCache();
    await fetchLatest(silent: true, triggerIfOutdated: true);
  }

  void _loadFromCache() {
    if (state is AnalysisLoaded) return;
    try {
      final latestStr = CacheHelper.getString(key: _cacheLatestKey);
      if (latestStr == null || latestStr.isEmpty) return;

      final latestMap = jsonDecode(latestStr);
      if (latestMap is! Map<String, dynamic>) return;
      final job = AnalysisJobStatusModel.fromJson(latestMap);

      GapAnalysisResponseModel? gaps;
      final gapsStr = CacheHelper.getString(key: _cacheGapsKey);
      if (gapsStr != null && gapsStr.isNotEmpty) {
        final gapsMap = jsonDecode(gapsStr);
        if (gapsMap is Map<String, dynamic>) {
          gaps = GapAnalysisResponseModel.fromJson(gapsMap);
        }
      }

      emit(
        AnalysisLoaded(
          job: job,
          gapAnalysis: gaps,
          selectedPriority: _priorityFilter,
          selectedGapType: _gapTypeFilter,
        ),
      );
    } catch (_) {
      // Ignore corrupt cache
    }
  }

  Future<void> _saveToCache(
    AnalysisJobStatusModel job,
    GapAnalysisResponseModel? gaps,
  ) async {
    try {
      if (job.rawJson != null) {
        await CacheHelper.saveData(
          key: _cacheLatestKey,
          value: jsonEncode(job.rawJson),
        );
      }
      if (gaps?.rawJson != null) {
        await CacheHelper.saveData(
          key: _cacheGapsKey,
          value: jsonEncode(gaps!.rawJson),
        );
      }
    } catch (_) {
      // Ignore cache write errors in tests or restricted environments
    }
  }

  Future<void> fetchLatest({
    bool silent = false,
    bool triggerIfOutdated = false,
  }) async {
    if (_isFetching) return;
    _isFetching = true;

    if (!silent && state is! AnalysisLoaded) {
      emit(const AnalysisLoading());
    }

    try {
      final job = await remoteDataSource.getLatestAnalysis();
      GapAnalysisResponseModel? gaps;
      try {
        gaps = await remoteDataSource.getGapAnalysis();
      } catch (_) {
        // Gap analysis may not exist yet
      }

      await _saveToCache(job, gaps);

      emit(
        AnalysisLoaded(
          job: job,
          gapAnalysis: gaps,
          selectedPriority: _priorityFilter,
          selectedGapType: _gapTypeFilter,
        ),
      );

      if (job.isInProgress) {
        _startPolling();
      } else {
        _stopPolling();
        if (triggerIfOutdated && job.isOutdated) {
          _isFetching = false;
          await refreshAnalysis();
          return;
        }
      }
    } on ServerException catch (e) {
      if (!silent) {
        emit(
          AnalysisError(
            message: AppErrorMapper.map(
              errorCode: e.errorModel.errorCode,
              statusCode: e.errorModel.statusCode,
              rawMessage: e.errorModel.errorMessage,
            ),
          ),
        );
      }
    } catch (e) {
      if (!silent) {
        emit(AnalysisError(message: AppErrorMapper.fromException(e)));
      }
    } finally {
      _isFetching = false;
    }
  }

  /// Purely client-side filtering — zero extra API requests.
  void applyGapFilter({
    String? priority,
    String? gapType,
  }) {
    _priorityFilter = priority;
    _gapTypeFilter = gapType;

    final current = state;
    if (current is AnalysisLoaded) {
      emit(
        AnalysisLoaded(
          job: current.job,
          gapAnalysis: current.gapAnalysis,
          selectedPriority: _priorityFilter,
          selectedGapType: _gapTypeFilter,
        ),
      );
    } else if (current is AnalysisRefreshing && current.previousJob != null) {
      emit(
        AnalysisRefreshing(
          previousJob: current.previousJob,
          previousGaps: current.previousGaps,
          selectedPriority: _priorityFilter,
          selectedGapType: _gapTypeFilter,
        ),
      );
    }
  }

  Future<void> refreshAnalysis() async {
    final currentJob = _currentJob;
    // Prevent duplicate requests while a request is in-flight or job is Pending/Running
    if (_isRefreshing || (currentJob != null && currentJob.isInProgress)) {
      return;
    }
    _isRefreshing = true;

    final previousGaps = _currentGaps;
    emit(
      AnalysisRefreshing(
        previousJob: currentJob,
        previousGaps: previousGaps,
        selectedPriority: _priorityFilter,
        selectedGapType: _gapTypeFilter,
      ),
    );

    try {
      final job = await remoteDataSource.refreshAnalysis();
      GapAnalysisResponseModel? gaps = previousGaps;
      try {
        gaps = await remoteDataSource.getGapAnalysis();
      } catch (_) {}

      await _saveToCache(job, gaps);

      emit(
        AnalysisLoaded(
          job: job,
          gapAnalysis: gaps,
          selectedPriority: _priorityFilter,
          selectedGapType: _gapTypeFilter,
        ),
      );

      if (job.isInProgress) {
        _startPolling();
      } else {
        _stopPolling();
      }
    } on ServerException catch (e) {
      emit(
        AnalysisError(
          message: AppErrorMapper.map(
            errorCode: e.errorModel.errorCode,
            statusCode: e.errorModel.statusCode,
            rawMessage: e.errorModel.errorMessage,
          ),
        ),
      );
    } catch (e) {
      emit(AnalysisError(message: AppErrorMapper.fromException(e)));
    } finally {
      _isRefreshing = false;
    }
  }

  Future<void> refreshGaps() async {
    final currentJob = _currentJob;
    if (_isRefreshing || (currentJob != null && currentJob.isInProgress)) {
      return;
    }
    _isRefreshing = true;

    final previousGaps = _currentGaps;
    emit(
      AnalysisRefreshing(
        previousJob: currentJob,
        previousGaps: previousGaps,
        selectedPriority: _priorityFilter,
        selectedGapType: _gapTypeFilter,
      ),
    );

    try {
      final job = await remoteDataSource.refreshGapAnalysis();
      GapAnalysisResponseModel? gaps = previousGaps;
      try {
        gaps = await remoteDataSource.getGapAnalysis();
      } catch (_) {}

      await _saveToCache(job, gaps);

      emit(
        AnalysisLoaded(
          job: job,
          gapAnalysis: gaps,
          selectedPriority: _priorityFilter,
          selectedGapType: _gapTypeFilter,
        ),
      );

      if (job.isInProgress) {
        _startPolling();
      } else {
        _stopPolling();
      }
    } on ServerException catch (e) {
      emit(
        AnalysisError(
          message: AppErrorMapper.map(
            errorCode: e.errorModel.errorCode,
            statusCode: e.errorModel.statusCode,
            rawMessage: e.errorModel.errorMessage,
          ),
        ),
      );
    } catch (e) {
      emit(AnalysisError(message: AppErrorMapper.fromException(e)));
    } finally {
      _isRefreshing = false;
    }
  }

  void _startPolling() {
    if (_pollingTimer?.isActive == true) return;
    _pollingTimer = Timer.periodic(_pollInterval, (_) async {
      await fetchLatest(silent: true);
    });
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  AnalysisJobStatusModel? get _currentJob {
    final s = state;
    if (s is AnalysisLoaded) return s.job;
    if (s is AnalysisRefreshing) return s.previousJob;
    return null;
  }

  GapAnalysisResponseModel? get _currentGaps {
    final s = state;
    if (s is AnalysisLoaded) return s.gapAnalysis;
    if (s is AnalysisRefreshing) return s.previousGaps;
    return null;
  }

  Future<void> reset() async {
    _stopPolling();
    _isFetching = false;
    _isRefreshing = false;
    _priorityFilter = null;
    _gapTypeFilter = null;
    try {
      await CacheHelper.removeData(key: _cacheLatestKey);
      await CacheHelper.removeData(key: _cacheGapsKey);
    } catch (_) {}
    emit(const AnalysisInitial());
  }

  @override
  Future<void> close() {
    _stopPolling();
    return super.close();
  }
}
