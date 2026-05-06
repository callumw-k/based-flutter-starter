sealed class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode, this.cause, this.stackTrace});

  final String message;
  final int? statusCode;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType($statusCode): $message';
}

final class NetworkException extends ApiException {
  const NetworkException({required super.message, super.cause, super.stackTrace});
}

final class AuthException extends ApiException {
  const AuthException({required super.message, required int super.statusCode, super.cause, super.stackTrace});
}

final class ValidationException extends ApiException {
  const ValidationException({
    required super.message,
    required int super.statusCode,
    this.fieldErrors,
    super.cause,
    super.stackTrace,
  });

  final Map<String, List<String>>? fieldErrors;
}

final class ServerException extends ApiException {
  const ServerException({required super.message, required int super.statusCode, super.cause, super.stackTrace});
}

final class UnknownException extends ApiException {
  const UnknownException({required super.message, super.statusCode, super.cause, super.stackTrace});
}
