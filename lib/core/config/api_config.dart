class ApiConfig {
  ApiConfig._();

  // Local Spring Boot backend running on your PC.
  static const String baseUrl = 'http://192.168.1.3:8080/api';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);
}
