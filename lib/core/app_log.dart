import 'dart:developer' as developer;

/// Tiny internal logger for caught errors.
///
/// Writes to the Dart developer log (visible while debugging, harmless in
/// release). Never pass tokens, passwords, request bodies or other secrets
/// here — only short messages and the error/stack trace that was caught.
abstract final class AppLog {
  static const String _name = 'abg_purchase_approval';

  /// A recoverable problem (for example a failed refresh or a missing saved
  /// session). The app continues with a safe fallback.
  static void warn(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: _name,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// An unexpected failure that was turned into an error message for the user.
  static void error(String message, [Object? error, StackTrace? stackTrace]) {
    developer.log(
      message,
      name: _name,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
