import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/features/auth/data/models/auth_response_model.dart';
import 'package:skillpilot/features/auth/domain/entities/auth_token_entity.dart';

void main() {
  group('AuthResponseModel Tests', () {
    final fullJson = {
      'accessToken': 'access-123',
      'accessTokenExpiresInMinutes': 60,
      'refreshToken': 'refresh-456',
      'refreshTokenExpiresOnUtc': '2026-12-31T23:59:59Z',
      'userName': 'dev_user',
      'email': 'dev@skillpilot.io',
      'gitHubUsername': 'devgh',
      'hasAcceptedTerms': true,
      'onboardingStep': 2,
      'isOnboardingCompleted': false,
    };

    test('fromJson parses complete response correctly', () {
      final model = AuthResponseModel.fromJson(fullJson);

      expect(model.accessToken, 'access-123');
      expect(model.expiresInMinutes, 60);
      expect(model.refreshToken, 'refresh-456');
      expect(model.refreshTokenExpiresOnUtc, '2026-12-31T23:59:59Z');
      expect(model.user.userName, 'dev_user');
      expect(model.user.email, 'dev@skillpilot.io');
      expect(model.user.gitHubUsername, 'devgh');
      expect(model.user.hasAcceptedTerms, true);
      expect(model.user.onboardingStep, 2);
      expect(model.user.isOnboardingCompleted, false);
    });

    test('fromJson handles missing or null optional fields gracefully', () {
      final model = AuthResponseModel.fromJson({});

      expect(model.accessToken, '');
      expect(model.expiresInMinutes, isNull);
      expect(model.refreshToken, isNull);
      expect(model.user.hasAcceptedTerms, false);
      expect(model.user.isOnboardingCompleted, false);
      expect(model.user.email, isNull);
    });

    test('toJson serializes back to expected map', () {
      const model = AuthResponseModel(
        accessToken: 'acc',
        expiresInMinutes: 30,
        refreshToken: 'ref',
        refreshTokenExpiresOnUtc: '2026-01-01T00:00:00Z',
        user: UserEntity(
          userName: 'ali',
          email: 'ali@test.com',
          gitHubUsername: 'aligh',
          hasAcceptedTerms: true,
          onboardingStep: 3,
          isOnboardingCompleted: true,
        ),
      );

      final json = model.toJson();

      expect(json['accessToken'], 'acc');
      expect(json['accessTokenExpiresInMinutes'], 30);
      expect(json['refreshToken'], 'ref');
      expect(json['userName'], 'ali');
      expect(json['email'], 'ali@test.com');
      expect(json['gitHubUsername'], 'aligh');
      expect(json['hasAcceptedTerms'], true);
      expect(json['onboardingStep'], 3);
      expect(json['isOnboardingCompleted'], true);
    });
  });
}
