import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/databases/secure_storage_helper.dart';
import 'package:skillpilot/core/errors/error_model.dart';
import 'package:skillpilot/core/errors/exceptions.dart';
import 'package:skillpilot/core/errors/failures.dart';
import 'package:skillpilot/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:skillpilot/features/auth/data/models/auth_response_model.dart';
import 'package:skillpilot/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:skillpilot/features/auth/domain/entities/auth_token_entity.dart';

class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  AuthResponseModel? loginResult;
  Object? loginError;
  bool validateTokenResult = true;

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    if (loginError != null) throw loginError!;
    return loginResult!;
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    String? userName,
  }) async {}

  @override
  Future<void> forgotPassword({required String email}) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {}

  @override
  Future<void> confirmEmail({
    required String userId,
    required String token,
  }) async {}

  @override
  Future<bool> validateResetToken({
    required String email,
    required String token,
  }) async =>
      validateTokenResult;

  @override
  Future<AuthResponseModel> loginWithGoogle({
    String? idToken,
    String? accessToken,
  }) async =>
      loginResult!;

  @override
  Future<AuthResponseModel> loginWithGitHub({required String code}) async =>
      loginResult!;
}

class FakeSecureStorageHelper extends Fake implements SecureStorageHelper {
  final Map<String, String> store = {};
  int saveTokensCalls = 0;

  @override
  Future<void> write({required String key, required String value}) async {
    store[key] = value;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    saveTokensCalls++;
    store[SecureStorageHelper.keyAccessToken] = accessToken;
    store[SecureStorageHelper.keyRefreshToken] = refreshToken;
  }

  @override
  Future<void> saveUserEmail(String email) async {
    store[SecureStorageHelper.keyUserEmail] = email;
  }

  @override
  Future<void> saveGitHubUsername(String username) async {
    store[SecureStorageHelper.keyGitHubUsername] = username;
  }
}

void main() {
  late AuthRepositoryImpl repository;
  late FakeAuthRemoteDataSource fakeRemoteDataSource;
  late FakeSecureStorageHelper fakeSecureStorage;

  const tAuthResponse = AuthResponseModel(
    accessToken: 'access-token',
    expiresInMinutes: 60,
    refreshToken: 'refresh-token',
    user: UserEntity(
      userName: 'tester',
      email: 'tester@example.com',
      gitHubUsername: 'testergh',
    ),
  );

  setUp(() {
    fakeRemoteDataSource = FakeAuthRemoteDataSource();
    fakeSecureStorage = FakeSecureStorageHelper();
    repository = AuthRepositoryImpl(
      remoteDataSource: fakeRemoteDataSource,
      secureStorageHelper: fakeSecureStorage,
    );
  });

  group('AuthRepositoryImpl - login', () {
    test('returns Right(AuthTokenEntity) and persists tokens when rememberMe is true',
        () async {
      fakeRemoteDataSource.loginResult = tAuthResponse;

      final result = await repository.login(
        email: 'tester@example.com',
        password: 'password123',
        rememberMe: true,
      );

      expect(result, const Right(tAuthResponse));
      expect(fakeSecureStorage.saveTokensCalls, 1);
      expect(
        fakeSecureStorage.store[SecureStorageHelper.keyAccessToken],
        'access-token',
      );
      expect(
        fakeSecureStorage.store[SecureStorageHelper.keyRefreshToken],
        'refresh-token',
      );
      expect(
        fakeSecureStorage.store[SecureStorageHelper.keyGitHubUsername],
        'testergh',
      );
      expect(
        fakeSecureStorage.store[SecureStorageHelper.keyUserEmail],
        'tester@example.com',
      );
    });

    test('saves only accessToken when rememberMe is false', () async {
      fakeRemoteDataSource.loginResult = tAuthResponse;

      final result = await repository.login(
        email: 'tester@example.com',
        password: 'password123',
        rememberMe: false,
      );

      expect(result, const Right(tAuthResponse));
      expect(fakeSecureStorage.saveTokensCalls, 0);
      expect(
        fakeSecureStorage.store[SecureStorageHelper.keyAccessToken],
        'access-token',
      );
      expect(
        fakeSecureStorage.store[SecureStorageHelper.keyRefreshToken],
        isNull,
      );
    });

    test('returns Left(UnauthorizedFailure) on UnauthorizedException', () async {
      fakeRemoteDataSource.loginError =
          const UnauthorizedException(message: 'Invalid login');

      final result = await repository.login(
        email: 'tester@example.com',
        password: 'wrong',
        rememberMe: true,
      );

      expect(result, const Left(UnauthorizedFailure('Invalid login')));
    });

    test('returns Left(ServerFailure) on ServerException', () async {
      fakeRemoteDataSource.loginError = const ServerException(
        errorModel: ErrorModel(statusCode: 500, errorMessage: 'Server down'),
      );

      final result = await repository.login(
        email: 'tester@example.com',
        password: 'password123',
        rememberMe: true,
      );

      expect(result, const Left(ServerFailure('Server down', 500)));
    });

    test('returns Left(NetworkFailure) on NetworkException', () async {
      fakeRemoteDataSource.loginError =
          const NetworkException(message: 'No internet');

      final result = await repository.login(
        email: 'tester@example.com',
        password: 'password123',
        rememberMe: true,
      );

      expect(result, const Left(NetworkFailure('No internet')));
    });
  });

  group('AuthRepositoryImpl - register & password reset', () {
    test('register returns Right(unit) on success', () async {
      final result = await repository.register(
        email: 'new@example.com',
        password: 'pass',
        userName: 'newuser',
      );
      expect(result, const Right(unit));
    });

    test('forgotPassword returns Right(unit) on success', () async {
      final result =
          await repository.forgotPassword(email: 'tester@example.com');
      expect(result, const Right(unit));
    });

    test('resetPassword returns Right(unit) on success', () async {
      final result = await repository.resetPassword(
        email: 'tester@example.com',
        token: 'tok',
        newPassword: 'new',
      );
      expect(result, const Right(unit));
    });

    test('validateResetToken returns Right(bool) on success', () async {
      fakeRemoteDataSource.validateTokenResult = true;
      final result = await repository.validateResetToken(
        email: 'tester@example.com',
        token: 'tok',
      );
      expect(result, const Right(true));
    });
  });

  group('AuthRepositoryImpl - social login', () {
    test('loginWithGoogle returns Right(AuthTokenEntity) and persists session',
        () async {
      fakeRemoteDataSource.loginResult = tAuthResponse;
      final result = await repository.loginWithGoogle(idToken: 'id-tok');

      expect(result, const Right(tAuthResponse));
      expect(fakeSecureStorage.saveTokensCalls, 1);
    });

    test('loginWithGitHub returns Right(AuthTokenEntity) and persists session',
        () async {
      fakeRemoteDataSource.loginResult = tAuthResponse;
      final result = await repository.loginWithGitHub(code: 'gh-code');

      expect(result, const Right(tAuthResponse));
      expect(fakeSecureStorage.saveTokensCalls, 1);
    });
  });
}
