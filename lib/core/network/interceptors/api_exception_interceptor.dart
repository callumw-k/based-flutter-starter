import 'package:dio/dio.dart';
import 'package:flutter_reference/core/errors/api_exception.dart';

class ApiExceptionInterceptor extends Interceptor {
  const ApiExceptionInterceptor();

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final apiException = _map(err);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: apiException,
        stackTrace: err.stackTrace,
        message: apiException.message,
      ),
    );
  }

  ApiException _map(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkException(message: 'Request timed out', cause: err, stackTrace: err.stackTrace);
      case DioExceptionType.connectionError:
        return NetworkException(message: 'Could not reach server', cause: err, stackTrace: err.stackTrace);
      case DioExceptionType.badCertificate:
        return NetworkException(message: 'Bad certificate', cause: err, stackTrace: err.stackTrace);
      case DioExceptionType.cancel:
        return UnknownException(message: 'Request cancelled', cause: err, stackTrace: err.stackTrace);
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        final status = err.response?.statusCode;
        if (status == null) {
          return UnknownException(
            message: err.message ?? 'Unknown error',
            cause: err,
            stackTrace: err.stackTrace,
          );
        }
        if (status == 401 || status == 403) {
          return AuthException(message: 'Unauthorised', statusCode: status, cause: err, stackTrace: err.stackTrace);
        }
        if (status == 422) {
          return ValidationException(
            message: 'Validation failed',
            statusCode: status,
            fieldErrors: _extractFieldErrors(err.response?.data),
            cause: err,
            stackTrace: err.stackTrace,
          );
        }
        if (status >= 500) {
          return ServerException(
            message: 'Server error',
            statusCode: status,
            cause: err,
            stackTrace: err.stackTrace,
          );
        }
        return UnknownException(
          message: 'Unexpected response (status $status)',
          statusCode: status,
          cause: err,
          stackTrace: err.stackTrace,
        );
    }
  }

  Map<String, List<String>>? _extractFieldErrors(Object? data) {
    if (data is! Map<String, Object?>) return null;
    final errors = data['errors'];
    if (errors is! Map<String, Object?>) return null;
    return {
      for (final entry in errors.entries)
        entry.key: switch (entry.value) {
          final List<Object?> list => list.map((e) => e.toString()).toList(),
          final String s => [s],
          _ => [entry.value.toString()],
        },
    };
  }
}

extension DioExceptionToApi on DioException {
  ApiException toApiException() {
    final inner = error;
    if (inner is ApiException) return inner;
    return UnknownException(message: message ?? 'Unknown error', cause: this, stackTrace: stackTrace);
  }
}
