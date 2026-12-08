class ApiConfig {
  // Emulador Android: http://10.0.2.2:8080
  // Flutter Web / iOS: http://localhost:8080
  // Celular físico: http://SEU_IP_LOCAL:8080
  static const String baseUrl = 'http://10.0.2.2:8080';

  static Map<String, String> get headers => {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      };
}
