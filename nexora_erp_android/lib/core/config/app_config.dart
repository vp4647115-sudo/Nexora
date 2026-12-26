class AppConfig {
  AppConfig._();

  /// Override at build time with:
  /// `--dart-define=NEXORA_API_URL=https://your-mobile-gateway.example.com`
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'NEXORA_API_URL',
    defaultValue: 'https://nexora-college-workspace.paperybun64.chatgpt.site',
  );

  static const int maxUploadBytes = 25 * 1024 * 1024; // 25 MB
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 25);
}
