import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../storage/secure_token_storage.dart';
import '../../features/auth/data/models/auth_tokens.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import 'auth_interceptor.dart';

class DioClientFactory {
  static Dio create({
    required SecureTokenStorage storage,
    required Future<AuthTokens> Function(String refreshToken) refreshTokens,
    required Future<void> Function() onSessionExpired,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
      ),
    );

    dio.interceptors.add(
      AuthInterceptor(
        dio: dio,
        storage: storage,
        refreshTokens: refreshTokens,
        onSessionExpired: onSessionExpired,
      ),
    );

    return dio;
  }
}

class AppServices {
  AppServices._({
    required this.storage,
    required this.repository,
    required this.dio,
  });

  final SecureTokenStorage storage;
  final AuthRepository repository;
  final Dio dio;

  static AppServices create({
    required Future<void> Function() onSessionExpired,
  }) {
    final storage = SecureTokenStorage();
    late final AuthRepository repository;
    final dio = DioClientFactory.create(
      storage: storage,
      refreshTokens: (refreshToken) => repository.refreshToken(refreshToken),
      onSessionExpired: onSessionExpired,
    );
    repository = AuthRepository(dio);

    return AppServices._(
      storage: storage,
      repository: repository,
      dio: dio,
    );
  }
}
