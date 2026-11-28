class AppConfig {
  static const String apiBaseUrl = 'http://10.0.2.2:5000/api/v1';
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
}
