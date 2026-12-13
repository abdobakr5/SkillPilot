import '../../../../core/network/api_consumer.dart';
import '../../../../core/network/end_points.dart';
import '../models/analysis_models.dart';
import '../models/gap_analysis_models.dart';

abstract class AnalysisRemoteDataSource {
  Future<AnalysisJobStatusModel> getLatestAnalysis();
  Future<AnalysisJobStatusModel> refreshAnalysis();
  Future<GapAnalysisResponseModel> getGapAnalysis({
    String? priority,
    String? gapType,
  });
  Future<AnalysisJobStatusModel> refreshGapAnalysis();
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

  @override
  Future<GapAnalysisResponseModel> getGapAnalysis({
    String? priority,
    String? gapType,
  }) async {
    final query = <String, dynamic>{};
    if (priority != null && priority.isNotEmpty) query['priority'] = priority;
    if (gapType != null && gapType.isNotEmpty) query['gapType'] = gapType;

    final response = await apiConsumer.get(
      EndPoints.analysisGaps,
      queryParameters: query.isEmpty ? null : query,
    );
    return _parseGaps(response);
  }

  @override
  Future<AnalysisJobStatusModel> refreshGapAnalysis() async {
    final response = await apiConsumer.post(EndPoints.analysisGapsRefresh);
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

  GapAnalysisResponseModel _parseGaps(dynamic response) {
    if (response is Map<String, dynamic>) {
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        return GapAnalysisResponseModel.fromJson(data);
      }
      return GapAnalysisResponseModel.fromJson(response);
    }
    return const GapAnalysisResponseModel(
      jobId: '',
      isOutdated: false,
      isReady: false,
    );
  }
}
