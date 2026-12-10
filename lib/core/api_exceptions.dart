class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ServerUnavailableException extends ApiException {
  const ServerUnavailableException([
    super.message =
        'Сервер недоступен. Проверьте подключение или запуск PocketBase.',
  ]);
}

class RequestTimeoutException extends ApiException {
  const RequestTimeoutException([
    super.message = 'Превышено время ожидания ответа от сервера.',
  ]);
}

class ValidationApiException extends ApiException {
  final Map<String, String> fieldErrors;

  const ValidationApiException(
    super.message, {
    this.fieldErrors = const {},
    super.statusCode = 422,
  });
}

class ConflictException extends ApiException {
  const ConflictException([
    super.message =
        'Конфликт данных (409): запись уже существует или была изменена.',
  ]) : super(statusCode: 409);
}

class UnauthorizedException extends ApiException {
  const UnauthorizedException([
    super.message = 'Сессия истекла. Выполните вход повторно.',
  ]) : super(statusCode: 401);
}

class ForbiddenApiException extends ApiException {
  const ForbiddenApiException([
    super.message = 'Недостаточно прав для выполнения операции.',
  ]) : super(statusCode: 403);
}
