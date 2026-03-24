import 'dart:async';

import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../storage/secure_token_storage.dart';
import '../../features/auth/data/models/auth_tokens.dart';

class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.dio,
    required this.storage,
    required this.refreshTokens,
    required this.onSessionExpired,
  });

  final Dio dio;
  final SecureTokenStorage storage;
  final Future<AuthTokens> Function(String refreshToken) refreshTokens;
  final Future<void> Function() onSessionExpired;

  Completer<AuthTokens?>? _refreshCompleter;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!ApiConstants.isAuthEndpoint(options.path)) {
      final token = await storage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final requestOptions = err.requestOptions;

    if (statusCode != 401 || requestOptions.extra['retried'] == true) {
      handler.next(err);
      return;
    }

    if (ApiConstants.isAuthEndpoint(requestOptions.path)) {
      handler.next(err);
      return;
    }

    try {
      final tokens = await _queueRefresh();
      if (tokens == null) {
        await onSessionExpired();
        handler.next(err);
        return;
      }

      final clonedResponse = await dio.fetch<dynamic>(
        requestOptions.copyWith(
          headers: {
            ...requestOptions.headers,
            'Authorization': 'Bearer ${tokens.accessToken}',
          },
          extra: {
            ...requestOptions.extra,
            'retried': true,
          },
        ),
      );

      handler.resolve(clonedResponse);
    } catch (_) {
      await onSessionExpired();
      handler.next(err);
    }
  }

  Future<AuthTokens?> _queueRefresh() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<AuthTokens?>();

    try {
      final refreshToken = await storage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        _refreshCompleter!.complete(null);
        return _refreshCompleter!.future;
      }

      final tokens = await refreshTokens(refreshToken);
      await storage.saveTokens(tokens, rememberMe: await storage.readRememberMe());
      _refreshCompleter!.complete(tokens);
      return tokens;
    } catch (_) {
      _refreshCompleter!.complete(null);
      rethrow;
    } finally {
      _refreshCompleter = null;
    }
  }
}
