import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/errors/failures.dart';
import 'package:skillpilot/core/utils/app_strings.dart';
import 'package:skillpilot/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:skillpilot/features/auth/domain/entities/auth_token_entity.dart';
import 'package:skillpilot/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:skillpilot/features/auth/presentation/cubit/auth_state.dart';

class FakeAuthRepository implements AuthRepository {
  Either<Failure, AuthTokenEntity>? loginResponse;
  Either<Failure, Unit> unitResponse = const Right(unit);
  Either<Failure, bool> validateTokenResponse = const Right(true);

  @override
  Future<Either<Failure, AuthTokenEntity>> login({
    required String email,
    required String password,
    required bool rememberMe,
  }) async =>
      loginResponse!;

  @override
  Future<Either<Failure, Unit>> register({
    required String email,
    required String password,
    String? userName,
  }) async =>
      unitResponse;

  @override
  Future<Either<Failure, Unit>> forgotPassword({required String email}) async =>
      unitResponse;

  @override
  Future<Either<Failure, Unit>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async =>
      unitResponse;

  @override
  Future<Either<Failure, bool>> validateResetToken({
    required String email,
    required String token,
  }) async =>
      validateTokenResponse;

  @override
  Future<Either<Failure, AuthTokenEntity>> loginWithGoogle({
    String? idToken,
    String? accessToken,
  }) async =>
      loginResponse!;

  @override
  Future<Either<Failure, AuthTokenEntity>> loginWithGitHub({
    required String code,
  }) async =>
      loginResponse!;
}

void main() {
  late FakeAuthRepository fakeAuthRepository;
  late AuthCubit cubit;

  const tAuthToken = AuthTokenEntity(
    accessToken: 'acc-123',
    user: UserEntity(email: 'user@test.com', userName: 'user'),
  );

  setUp(() {
    fakeAuthRepository = FakeAuthRepository();
    cubit = AuthCubit(authRepository: fakeAuthRepository);
  });

  tearDown(() async {
    await cubit.close();
  });

  group('AuthCubit Tests', () {
    test('initial state is AuthInitial', () {
      expect(cubit.state, const AuthInitial());
    });

    test('emits [AuthLoading, LoginSuccess] when login succeeds', () async {
      fakeAuthRepository.loginResponse = const Right(tAuthToken);

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.login(
        email: 'user@test.com',
        password: 'password',
        rememberMe: true,
      );
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const LoginSuccess(tAuthToken),
      ]);
    });

    test('emits [AuthLoading, AuthError] when login fails', () async {
      fakeAuthRepository.loginResponse =
          const Left(UnauthorizedFailure('Invalid credentials'));

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.login(
        email: 'user@test.com',
        password: 'wrong',
        rememberMe: false,
      );
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const AuthError('Invalid credentials'),
      ]);
    });

    test('emits [AuthLoading, RegisterSuccess] when register succeeds',
        () async {
      fakeAuthRepository.unitResponse = const Right(unit);

      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.register(
        email: 'new@test.com',
        password: 'password',
        userName: 'newuser',
      );
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const RegisterSuccess(AppStrings.msgRegistrationSuccess),
      ]);
    });

    test('emits [AuthLoading, ForgotPasswordSuccess] when forgotPassword succeeds',
        () async {
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.forgotPassword(email: 'user@test.com');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const ForgotPasswordSuccess(AppStrings.msgResetEmailSent),
      ]);
    });

    test('emits [AuthLoading, ResetPasswordSuccess] when resetPassword succeeds',
        () async {
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.resetPassword(
        email: 'user@test.com',
        token: 'tok',
        newPassword: 'new',
      );
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const ResetPasswordSuccess(AppStrings.msgPasswordResetSuccess),
      ]);
    });

    test('emits [AuthLoading, LoginSuccess] when loginWithGoogle succeeds',
        () async {
      fakeAuthRepository.loginResponse = const Right(tAuthToken);
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.loginWithGoogle(idToken: 'google-id');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const LoginSuccess(tAuthToken),
      ]);
    });

    test('emits [AuthLoading, LoginSuccess] when loginWithGitHub succeeds',
        () async {
      fakeAuthRepository.loginResponse = const Right(tAuthToken);
      final states = <AuthState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.loginWithGitHub(code: 'gh-code');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, [
        const AuthLoading(),
        const LoginSuccess(tAuthToken),
      ]);
    });

    test('validateResetToken returns bool and emits AuthError on failure',
        () async {
      fakeAuthRepository.validateTokenResponse = const Right(true);
      expect(
        await cubit.validateResetToken(email: 'user@test.com', token: 'valid'),
        true,
      );

      fakeAuthRepository.validateTokenResponse =
          const Left(ServerFailure('Expired token'));
      expect(
        await cubit.validateResetToken(email: 'user@test.com', token: 'bad'),
        false,
      );
      expect(cubit.state, const AuthError('Expired token'));
    });

    test('resetState emits AuthInitial', () {
      cubit.resetState();
      expect(cubit.state, const AuthInitial());
    });
  });
}
