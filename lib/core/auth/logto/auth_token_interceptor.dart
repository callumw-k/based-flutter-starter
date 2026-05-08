import 'package:dio/dio.dart';
import 'package:flutter_reference/core/auth/logto/auth_controller.dart';
import 'package:flutter_reference/core/auth/logto/auth_repository_provider.dart';
import 'package:flutter_reference/core/network/dio_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._ref);
  final Ref _ref;

  static const _retriedKey = 'auth_retry_attempted';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _ref.read(authRepositoryProvider).backendToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isAuthError = err.response?.statusCode == 401;
    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;

    if (!isAuthError || alreadyRetried) {
      handler.next(err);
      return;
    }

    String? freshToken;
    try {
      freshToken = await _ref.read(authRepositoryProvider).backendToken();
    } catch (_) {
      freshToken = null;
    }

    if (freshToken == null) {
      _ref.read(authControllerProvider.notifier).evict();
      handler.next(err);
      return;
    }

    try {
      final retryOptions = err.requestOptions.copyWith(
        headers: {
          ...err.requestOptions.headers,
          'Authorization': 'Bearer $freshToken',
        },
        extra: {...err.requestOptions.extra, _retriedKey: true},
      );
      final response = await _ref.read(dioProvider).fetch(retryOptions);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }
}
