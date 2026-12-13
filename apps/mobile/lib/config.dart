/// Where the backend and the identity server are. Supplied with `--dart-define` at build time;
/// there is no client secret. Only debug builds fall back to local addresses (with `adb reverse`
/// or a simulator), so a release build can never ship pointing at a developer machine.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.oidcIssuer,
    this.clientId = 'pandit-web',
    this.redirectUri = 'pandit-ji://auth/callback',
  });

  final String apiBaseUrl;
  final String oidcIssuer;
  final String clientId;
  final String redirectUri;

  bool get insecure => oidcIssuer.startsWith('http://');

  static AppConfig fromEnvironment({required bool debug}) => resolve(
    api: const String.fromEnvironment('API_BASE_URL'),
    issuer: const String.fromEnvironment('OIDC_ISSUER'),
    clientId: const String.fromEnvironment(
      'OIDC_CLIENT_ID',
      defaultValue: 'pandit-web',
    ),
    debug: debug,
  );

  static AppConfig resolve({
    required String api,
    required String issuer,
    String clientId = 'pandit-web',
    required bool debug,
  }) {
    if (!debug && [api, issuer].any((url) => !url.startsWith('https://'))) {
      throw StateError(
        'Release builds need https API_BASE_URL and OIDC_ISSUER.',
      );
    }
    return AppConfig(
      apiBaseUrl: api.isEmpty ? 'http://localhost:8000' : api,
      oidcIssuer: issuer.isEmpty
          ? 'http://localhost:8081/realms/pandit-ji'
          : issuer,
      clientId: clientId,
    );
  }
}
