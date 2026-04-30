class ApiConstants {
  ApiConstants._();

  /// Default API URL — update with your ngrok URL
  static const String defaultApiUrl =
      'https://lavern-shaglike-causally.ngrok-free.dev';

  // Endpoints
  static const String songs = '/songs';
  static const String process = '/process';
  static const String shift = '/shift';
  static const String export = '/export';
  static const String waveform = '/waveform';

  static String songById(String id) => '/songs/$id';

  /// Required header to bypass ngrok browser warning
  static const Map<String, String> ngrokHeaders = {
    'ngrok-skip-browser-warning': 'true',
  };
}
