import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/jwt_helper.dart';

class SecureStorageHelper {
  final FlutterSecureStorage _storage;

  SecureStorageHelper({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  static const String keyAccessToken = 'ACCESS_TOKEN';
  static const String keyRefreshToken = 'REFRESH_TOKEN';
  static const String keyUserId = 'USER_ID';
  static const String keyUserEmail = 'USER_EMAIL';
  static const String keyGitHubUsername = 'GITHUB_USERNAME';
  static const String keyUserName = 'USER_NAME';

  /// Write a key-value pair securely
  Future<void> write({required String key, required String value}) async {
    await _storage.write(key: key, value: value);
  }

  /// Read a secure key
  Future<String?> read({required String key}) async {
    return await _storage.read(key: key);
  }

  /// Delete a secure key
  Future<void> delete({required String key}) async {
    await _storage.delete(key: key);
  }

  /// Delete all stored credentials
  Future<void> deleteAll() async {
    await _storage.deleteAll();
  }

  /// Check if a secure key exists
  Future<bool> containsKey({required String key}) async {
    return await _storage.containsKey(key: key);
  }

  // Token management convenience helpers
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      write(key: keyAccessToken, value: accessToken),
      write(key: keyRefreshToken, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken() async {
    return await read(key: keyAccessToken);
  }

  Future<String?> getRefreshToken() async {
    return await read(key: keyRefreshToken);
  }

  Future<void> clearTokens() async {
    await Future.wait([
      delete(key: keyAccessToken),
      delete(key: keyRefreshToken),
    ]);
  }

  Future<void> saveUserEmail(String email) async {
    await write(key: keyUserEmail, value: email);
  }

  Future<String?> getUserEmail() async {
    final savedEmail = await read(key: keyUserEmail);
    if (savedEmail != null &&
        savedEmail.isNotEmpty &&
        savedEmail.contains('@')) {
      return savedEmail;
    }

    // Fallback: extract email claim from stored JWT access token
    final token = await getAccessToken();
    if (token != null && token.isNotEmpty) {
      final emailFromJwt = JwtHelper.extractEmail(token);
      if (emailFromJwt != null && emailFromJwt.isNotEmpty) {
        await saveUserEmail(emailFromJwt);
        return emailFromJwt;
      }
    }

    return null;
  }

  Future<void> saveGitHubUsername(String username) async {
    await write(key: keyGitHubUsername, value: username.trim());
  }

  Future<String?> getGitHubUsername() async {
    final savedUsername = await read(key: keyGitHubUsername);
    if (savedUsername != null && savedUsername.trim().isNotEmpty) {
      return savedUsername.trim();
    }

    // Fallback: extract from stored JWT access token
    final token = await getAccessToken();
    if (token != null && token.isNotEmpty) {
      final usernameFromJwt = JwtHelper.extractGitHubUsername(token);
      if (usernameFromJwt != null && usernameFromJwt.isNotEmpty) {
        await saveGitHubUsername(usernameFromJwt);
        return usernameFromJwt;
      }
    }

    return null;
  }

  Future<void> clearGitHubUsername() async {
    await delete(key: keyGitHubUsername);
  }
}
