class ApiConstants {
  static const String baseUrl = 'http://10.0.2.2:3000';
  static const String register = '/register';
  static const String login = '/login';
  static const String refresh = '/refresh';
  static const String logout = '/logout';
  static const String user = '/user';
  static const String changePassword = '/user/change-password';

  static bool isAuthEndpoint(String path) {
    return path == register || path == login || path == refresh;
  }
}
