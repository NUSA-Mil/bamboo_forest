import 'package:dio/dio.dart';
import 'api_exceptions.dart';

typedef TokenGetter = String? Function();
typedef TokenRefresher = Future<String?> Function();
typedef SessionExpiredCallback = Future<void> Function();

class ApiClient {
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _envLegacyApiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8090',
  );

  static String get defaultBaseUrl =>
      _envApiBaseUrl.isNotEmpty ? _envApiBaseUrl : _envLegacyApiUrl;

  late final Dio dio;
  final TokenGetter getToken;
  final TokenRefresher? refreshToken;
  final SessionExpiredCallback? onSessionExpired;

  bool _isRefreshing = false;

  ApiClient({
    String? baseUrl,
    required this.getToken,
    this.refreshToken,
    this.onSessionExpired,
    Dio? customDio,
  }) {
    dio =
        customDio ??
        Dio(
          BaseOptions(
            baseUrl: baseUrl ?? defaultBaseUrl,
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 12),
            sendTimeout: const Duration(seconds: 12),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
          ),
        );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = token;
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final path = error.requestOptions.path;
          final isAuthEndpoint =
              path.contains('/auth-refresh') ||
              path.contains('/auth-with-password');
          final alreadyRetried = error.requestOptions.extra['_retried'] == true;

          // Автоматическое обновление истёкшего токена при 401
          if (statusCode == 401 &&
              !isAuthEndpoint &&
              !alreadyRetried &&
              refreshToken != null &&
              !_isRefreshing) {
            _isRefreshing = true;
            try {
              final newToken = await refreshToken!();
              _isRefreshing = false;

              if (newToken != null && newToken.isNotEmpty) {
                final retryOptions = error.requestOptions;
                retryOptions.headers['Authorization'] = newToken;
                retryOptions.extra['_retried'] = true;

                final response = await dio.fetch<dynamic>(retryOptions);
                return handler.resolve(response);
              }
            } catch (_) {
              _isRefreshing = false;
            }

            if (onSessionExpired != null) {
              await onSessionExpired!();
            }
          }

          handler.reject(
            DioException(
              requestOptions: error.requestOptions,
              response: error.response,
              type: error.type,
              error: mapDioError(error),
            ),
          );
        },
      ),
    );
  }

  static ApiException mapDioError(DioException error) {
    if (error.error is ApiException) {
      return error.error! as ApiException;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const RequestTimeoutException();
      case DioExceptionType.connectionError:
        return const ServerUnavailableException();
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final data = error.response?.data;

        if (status == 401) {
          return const UnauthorizedException();
        }
        if (status == 403) {
          return const ForbiddenApiException();
        }
        if (status == 409) {
          return const ConflictException();
        }
        // PocketBase возвращает ошибки полей валидации со статусом 400 или 422
        if (status == 422 || status == 400) {
          final fieldErrors = _extractPocketBaseFieldErrors(data);
          final serverMsg = data is Map<String, dynamic>
              ? (data['message'] as String? ?? 'Ошибка валидации данных.')
              : 'Ошибка валидации данных.';

          // Если есть ошибка уникальности индекса, трактуем её как конфликт при отсутствии других полей
          final hasUniqueConflict = fieldErrors.values.any(
            (msg) =>
                msg.toLowerCase().contains('unique') ||
                msg.toLowerCase().contains('already exists') ||
                msg.toLowerCase().contains('уже существует'),
          );
          if (status == 409 || (hasUniqueConflict && fieldErrors.length == 1)) {
            return ConflictException(
              'Конфликт уникальности: ${fieldErrors.values.first}',
            );
          }

          return ValidationApiException(
            serverMsg,
            fieldErrors: fieldErrors,
            statusCode: status,
          );
        }
        return ApiException(
          'Ошибка сервера (${status ?? 'неизвестно'}).',
          statusCode: status,
        );
      case DioExceptionType.cancel:
        return const ApiException('Запрос отменён.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return const ServerUnavailableException();
    }
  }

  static Map<String, String> _extractPocketBaseFieldErrors(
    dynamic responseData,
  ) {
    final result = <String, String>{};
    if (responseData is! Map<String, dynamic>) return result;

    final rawData = responseData['data'];
    if (rawData is! Map<String, dynamic>) return result;

    for (final entry in rawData.entries) {
      final value = entry.value;
      if (value is Map<String, dynamic> && value['message'] is String) {
        result[entry.key] = value['message'] as String;
      } else if (value is String) {
        result[entry.key] = value;
      }
    }
    return result;
  }
}
