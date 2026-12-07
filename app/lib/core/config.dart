/// Where the app finds the Coinscope backend.
///
/// By default it uses the deployed backend, so the app works on any network.
/// To use a backend running on your own computer instead:
///   Android emulator: flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
///   Real phone:       flutter run --dart-define=API_BASE_URL=http://<your-pc-ip>:3000
class AppConfig {
  AppConfig._();

  /// The backend deployed on Render's free tier.
  static const String deployedBaseUrl = 'https://coinscope-api-l5g1.onrender.com';

  static const String _fromEnvironment = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl => _stripSlash(
    _fromEnvironment.isNotEmpty ? _fromEnvironment : deployedBaseUrl,
  );

  static String _stripSlash(String url) =>
      url.endsWith('/') ? url.substring(0, url.length - 1) : url;
}
