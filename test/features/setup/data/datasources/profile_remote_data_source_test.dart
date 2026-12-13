import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/network/api_consumer.dart';
import 'package:skillpilot/core/network/end_points.dart';
import 'package:skillpilot/features/setup/data/datasources/profile_remote_data_source.dart';
import 'package:skillpilot/features/setup/data/models/profile_models.dart';

class FakeApiConsumer extends Fake implements ApiConsumer {
  String? lastMethod;
  String? lastPath;
  Object? lastData;
  dynamic nextResponse;

  @override
  Future<dynamic> get(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    lastMethod = 'GET';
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
    lastMethod = 'POST';
    lastPath = path;
    lastData = data;
    return nextResponse;
  }

  @override
  Future<dynamic> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool isFormData = false,
  }) async {
    lastMethod = 'PUT';
    lastPath = path;
    lastData = data;
    return nextResponse;
  }
}

void main() {
  late ProfileRemoteDataSourceImpl dataSource;
  late FakeApiConsumer fakeApiConsumer;

  setUp(() {
    fakeApiConsumer = FakeApiConsumer();
    dataSource = ProfileRemoteDataSourceImpl(apiConsumer: fakeApiConsumer);
  });

  group('ProfileRemoteDataSourceImpl Tests', () {
    test('acceptTerms sends version and hasAgreed to onboardingTermsAccept',
        () async {
      await dataSource.acceptTerms(version: '2026-10-01');

      expect(fakeApiConsumer.lastMethod, 'POST');
      expect(fakeApiConsumer.lastPath, EndPoints.onboardingTermsAccept);
      expect(fakeApiConsumer.lastData, {
        ApiKeys.version: '2026-10-01',
        ApiKeys.hasAgreed: true,
      });
    });

    test('selectTrack posts track id to onboardingTracksSelect', () async {
      await dataSource.selectTrack(4);

      expect(fakeApiConsumer.lastMethod, 'POST');
      expect(fakeApiConsumer.lastPath, EndPoints.onboardingTracksSelect);
      expect(fakeApiConsumer.lastData, {ApiKeys.track: 4});
    });

    test('saveProfile puts serialized ProfileDataModel to onboardingProfile',
        () async {
      const profile = ProfileDataModel(
        basicInfo: ProfileBasicInfoModel(fullName: 'Sara Ali'),
      );

      await dataSource.saveProfile(profile);

      expect(fakeApiConsumer.lastMethod, 'PUT');
      expect(fakeApiConsumer.lastPath, EndPoints.onboardingProfile);
      expect(fakeApiConsumer.lastData, profile.toJson());
    });

    test('getProfile parses Map response into ProfileDataModel', () async {
      fakeApiConsumer.nextResponse = {
        'basicInfo': {'fullName': 'Omar Hassan'},
      };

      final result = await dataSource.getProfile();

      expect(fakeApiConsumer.lastPath, EndPoints.onboardingProfile);
      expect(result.basicInfo?.fullName, 'Omar Hassan');
    });

    test('getProfile throws Exception on invalid response structure', () async {
      fakeApiConsumer.nextResponse = 'unexpected string';

      expect(
        () => dataSource.getProfile(),
        throwsA(isA<Exception>()),
      );
    });

    test('getOnboardingStatus parses Map response into OnboardingStatusModel',
        () async {
      fakeApiConsumer.nextResponse = {
        'hasAcceptedTerms': true,
        'currentStep': 2,
        'isOnboardingCompleted': false,
      };

      final status = await dataSource.getOnboardingStatus();

      expect(fakeApiConsumer.lastPath, EndPoints.onboardingStatus);
      expect(status.hasAcceptedTerms, true);
      expect(status.currentStep, 2);
      expect(status.isOnboardingCompleted, false);
    });
  });
}
