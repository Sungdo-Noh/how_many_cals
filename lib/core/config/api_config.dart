// File description: Central API configuration for backend communication. It stores the base URL and shared
// networking settings used by service classes.

class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://howmanycals.online',
  );

  static const Duration requestTimeout = Duration(seconds: 10);

  const ApiConfig._();
}
