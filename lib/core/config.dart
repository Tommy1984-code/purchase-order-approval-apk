/// Build-time configuration.
///
/// The API address is fixed at build time so a release APK cannot be pointed
/// at an arbitrary server. Change it with:
///
///   flutter build apk --dart-define=API_BASE_URL=http://10.0.0.5:8010
abstract final class AppConfig {
  static const String appName = 'ABIG Purchase Approval';

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    // defaultValue: 'http://127.0.0.1:8010',
    defaultValue: 'http://api.girum-hospital.com:8010',
  );

  static const String currency = String.fromEnvironment(
    'CURRENCY',
    defaultValue: 'ETB',
  );
}
