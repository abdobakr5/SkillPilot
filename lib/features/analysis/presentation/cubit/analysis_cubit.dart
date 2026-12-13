import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/exceptions.dart';
import '../../data/datasources/analysis_remote_data_source.dart';
import '../../data/models/analysis_models.dart';
import 'analysis_state.dart';

class AnalysisCubit extends Cubit<AnalysisState> {
  final AnalysisRemoteDataSource remoteDataSource;

  AnalysisCubit({required this.remoteDataSource})
      : super(const AnalysisInitial());

  Future<void> fetchLatest() async {
    emit(const AnalysisLoading());
    try {
      final job = await remoteDataSource.getLatestAnalysis();
      emit(AnalysisLoaded(job: job));
    } on ServerException catch (e) {
      emit(AnalysisError(message: e.errorModel.errorMessage));
    } catch (e) {
      emit(AnalysisError(message: e.toString()));
    }
  }

  Future<void> refreshAnalysis() async {
    AnalysisJobStatusModel? previous;
    final current = state;
    if (current is AnalysisLoaded) {
      previous = current.job;
    }
    emit(AnalysisRefreshing(previousJob: previous));
    try {
      final job = await remoteDataSource.refreshAnalysis();
      emit(AnalysisLoaded(job: job));
    } on ServerException catch (e) {
      emit(AnalysisError(message: e.errorModel.errorMessage));
    } catch (e) {
      emit(AnalysisError(message: e.toString()));
    }
  }
}
