import '../../../../core/network/api_consumer.dart';
import '../../../../core/network/end_points.dart';
import '../models/analysis_models.dart';

abstract class AnalysisRemoteDataSource {
  Future<AnalysisJobStatusModel> getLatestAnalysis();
  Future<AnalysisJobStatusModel> refreshAnalysis();
}

class AnalysisRemoteDataSourceImpl implements AnalysisRemoteDataSource {
  final ApiConsumer apiConsumer;

  AnalysisRemoteDataSourceImpl({required this.apiConsumer});

  @override
  Future<AnalysisJobStatusModel> getLatestAnalysis() async {
    final response = await apiConsumer.get(EndPoints.analysisLatest);
    return _parseJob(response);
  }

  @override
  Future<AnalysisJobStatusModel> refreshAnalysis() async {
    final response = await apiConsumer.post(EndPoints.analysisRefresh);
    return _parseJob(response);
  }

  AnalysisJobStatusModel _parseJob(dynamic response) {
    if (response is Map<String, dynamic>) {
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return AnalysisJobStatusModel.fromJson(data);
      }
      return AnalysisJobStatusModel.fromJson(response);
    }
    return const AnalysisJobStatusModel(
      jobId: '',
      isOutdated: false,
      attemptCount: 0,
      maxAttempts: 0,
    );
  }
}
