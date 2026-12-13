import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/network/api_consumer.dart';
import 'package:skillpilot/core/network/end_points.dart';
import 'package:skillpilot/features/analysis/data/datasources/analysis_remote_data_source.dart';

class FakeApiConsumer extends Fake implements ApiConsumer {
  String? lastPath;
  dynamic nextResponse;

  @override
  Future<dynamic> get(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    lastPath = path;
    return nextResponse;
  }

  @override
  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool isFormData = false,
  }) async {
    lastPath = path;
    return nextResponse;
  }
}

void main() {
  late AnalysisRemoteDataSourceImpl dataSource;
  late FakeApiConsumer fakeApiConsumer;

  setUp(() {
    fakeApiConsumer = FakeApiConsumer();
    dataSource = AnalysisRemoteDataSourceImpl(apiConsumer: fakeApiConsumer);
  });

  group('AnalysisRemoteDataSourceImpl Tests', () {
    test('getLatestAnalysis unwraps data envelope and parses job', () async {
      fakeApiConsumer.nextResponse = {
        'data': {
          'jobId': 'job-1',
          'status': 'Completed',
          'isOutdated': false,
          'attemptCount': 1,
          'maxAttempts': 3,
        }
      };

      final job = await dataSource.getLatestAnalysis();

      expect(fakeApiConsumer.lastPath, EndPoints.analysisLatest);
      expect(job.jobId, 'job-1');
      expect(job.status, 'Completed');
    });

    test('refreshAnalysis posts to analysisRefresh and parses direct map',
        () async {
      fakeApiConsumer.nextResponse = {
        'jobId': 'job-2',
        'status': 'Queued',
        'isOutdated': false,
        'attemptCount': 0,
        'maxAttempts': 3,
      };

      final job = await dataSource.refreshAnalysis();

      expect(fakeApiConsumer.lastPath, EndPoints.analysisRefresh);
      expect(job.jobId, 'job-2');
      expect(job.isInProgress, true);
    });

    test('returns empty fallback job when response is not a Map', () async {
      fakeApiConsumer.nextResponse = null;

      final job = await dataSource.getLatestAnalysis();

      expect(job.jobId, '');
      expect(job.attemptCount, 0);
    });
  });
}
