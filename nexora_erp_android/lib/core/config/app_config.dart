class AppConfig {
  AppConfig._();

  /// Production API gateway URL (overridable via `--dart-define=NEXORA_API_URL=...`).
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'NEXORA_API_URL',
    defaultValue: 'https://Nexora.nextlook.site',
  );

  static const int maxUploadBytes = 25 * 1024 * 1024; // 25 MB
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 25);
}
