import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/errors/error_model.dart';
import 'package:skillpilot/core/errors/exceptions.dart';
import 'package:skillpilot/features/analysis/data/datasources/analysis_remote_data_source.dart';
import 'package:skillpilot/features/analysis/data/models/analysis_models.dart';
import 'package:skillpilot/features/analysis/data/models/gap_analysis_models.dart';
import 'package:skillpilot/features/analysis/presentation/cubit/analysis_cubit.dart';
import 'package:skillpilot/features/analysis/presentation/cubit/analysis_state.dart';

class FakeAnalysisRemoteDataSource implements AnalysisRemoteDataSource {
  AnalysisJobStatusModel? latestResult;
  AnalysisJobStatusModel? refreshResult;
  GapAnalysisResponseModel? gapResult;
  Object? latestError;

  @override
  Future<AnalysisJobStatusModel> getLatestAnalysis() async {
    if (latestError != null) throw latestError!;
    return latestResult!;
  }

  @override
  Future<AnalysisJobStatusModel> refreshAnalysis() async {
    if (latestError != null) throw latestError!;
    return refreshResult!;
  }

  @override
  Future<GapAnalysisResponseModel> getGapAnalysis({
    String? priority,
    String? gapType,
  }) async {
    if (gapResult == null) throw Exception('No gaps');
    return gapResult!;
  }

  @override
  Future<AnalysisJobStatusModel> refreshGapAnalysis() async {
    if (latestError != null) throw latestError!;
    return refreshResult ?? latestResult!;
  }
}

void main() {
  late FakeAnalysisRemoteDataSource fakeDataSource;
  late AnalysisCubit cubit;

  const tJob = AnalysisJobStatusModel(
    jobId: 'job-10',
    status: 'Completed',
    isOutdated: false,
    attemptCount: 1,
    maxAttempts: 3,
  );

  const tQueuedJob = AnalysisJobStatusModel(
    jobId: 'job-11',
    status: 'Queued',
    isOutdated: false,
    attemptCount: 0,
    maxAttempts: 3,
  );

  setUp(() {
    fakeDataSource = FakeAnalysisRemoteDataSource();
    cubit = AnalysisCubit(remoteDataSource: fakeDataSource);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('AnalysisCubit Tests', () {
    test('initial state is AnalysisInitial', () {
      expect(cubit.state, const AnalysisInitial());
    });

    test('fetchLatest emits [AnalysisLoading, AnalysisLoaded] on success',
        () async {
      fakeDataSource.latestResult = tJob;

      final states = <AnalysisState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.fetchLatest();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AnalysisLoading(),
        const AnalysisLoaded(job: tJob),
      ]);
    });

    test('fetchLatest emits [AnalysisLoading, AnalysisError] on ServerException',
        () async {
      fakeDataSource.latestError = const ServerException(
        errorModel: ErrorModel(errorMessage: 'Failed to load analysis'),
      );

      final states = <AnalysisState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.fetchLatest();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AnalysisLoading(),
        const AnalysisError(message: 'Failed to load analysis'),
      ]);
    });

    test(
        'refreshAnalysis emits [AnalysisRefreshing, AnalysisLoaded] preserving previousJob',
        () async {
      fakeDataSource.latestResult = tJob;
      fakeDataSource.refreshResult = tQueuedJob;

      await cubit.fetchLatest();

      final states = <AnalysisState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.refreshAnalysis();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AnalysisRefreshing(previousJob: tJob),
        const AnalysisLoaded(job: tQueuedJob),
      ]);
    });
  });
}
