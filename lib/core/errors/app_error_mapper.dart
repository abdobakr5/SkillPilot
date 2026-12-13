/// Centralizes all API, server, and network errors into calm, human-friendly
/// messages so users never see raw technical codes like `RuntimeError` or `DioException`.
class AppErrorMapper {
  AppErrorMapper._();

  static String map({
    String? errorCode,
    int? statusCode,
    String? rawMessage,
  }) {
    final code = (errorCode ?? '').trim().toLowerCase();
    final msg = (rawMessage ?? '').trim();
    final msgLower = msg.toLowerCase();

    // 1. Specific Backend Error Codes
    if (code == 'runtimeerror' ||
        code.contains('ai.') ||
        msgLower.contains('runtimeerror') ||
        msgLower.contains('rate limit') ||
        msgLower.contains('quota')) {
      return 'Our AI engine is taking a short break due to high demand. Please try again in a moment.';
    }

    if (code == 'analysis.profileanalysisnotready' ||
        msgLower.contains('complete profile analysis before')) {
      return 'We need to finish analyzing your profile first before checking skill gaps.';
    }

    if (code == 'user.invalidcredentials' ||
        msgLower.contains('invalid credentials') ||
        msgLower.contains('invalid email or password')) {
      return 'Incorrect email or password. Please double-check your details and try again.';
    }

    if (code == 'user.emailnotconfirmed' ||
        msgLower.contains('confirm your email') ||
        msgLower.contains('email not confirmed')) {
      return 'Please verify your email address first — check your inbox for the confirmation link.';
    }

    if (code == 'user.duplicateemail' ||
        code == 'user.duplicateusername' ||
        msgLower.contains('already exists') ||
        msgLower.contains('already registered') ||
        msgLower.contains('already taken')) {
      return 'An account with this email already exists. Try signing in instead.';
    }

    if (code == 'user.lockedout' || msgLower.contains('locked out')) {
      return 'Too many sign-in attempts. Please wait a few minutes before trying again.';
    }

    // 2. Network / Technical Message Cleanup
    if (msgLower.contains('socketexception') ||
        msgLower.contains('connection error') ||
        msgLower.contains('failed host lookup') ||
        msgLower.contains('network is unreachable')) {
      return 'Looks like you are offline. Check your internet connection and try again.';
    }

    if (msgLower.contains('timeout') || msgLower.contains('timed out')) {
      return 'The connection is taking longer than expected. Please try again.';
    }

    if (msgLower.contains('dioexception') ||
        msgLower.contains('formatexception') ||
        msgLower.contains('type \'') ||
        msgLower.startsWith('exception:')) {
      return 'Something went wrong on our end. Please try again in a moment.';
    }

    // 3. HTTP Status Code Fallbacks
    if (statusCode == 401) {
      return 'Your session has expired or your credentials are incorrect. Please sign in again.';
    }
    if (statusCode == 403) {
      return 'You do not have permission to perform this action.';
    }
    if (statusCode == 404) {
      return 'We could not find what you were looking for.';
    }
    if (statusCode == 429) {
      return 'Too many requests right now. Please wait a moment and try again.';
    }
    if (statusCode != null && statusCode >= 500) {
      return 'Something went wrong on our servers. Please try again shortly.';
    }

    // 4. Clean Backend Validation Message (if readable)
    if (msg.isNotEmpty &&
        !msgLower.contains('exception') &&
        !msgLower.contains('stack') &&
        !msgLower.contains('null check')) {
      return msg;
    }

    return 'Something went wrong. Please try again.';
  }

  static String fromException(Object error) {
    return map(rawMessage: error.toString());
  }
}
