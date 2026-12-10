import 'dart:math';
import 'package:dio/dio.dart';
import '../core/api_client.dart';
import '../models/app_user.dart';

class AuthSessionData {
  final String token;
  final AppUser user;

  const AuthSessionData({required this.token, required this.user});
}

class AuthRepository {
  final Dio dio;

  AuthRepository({required this.dio});

  Future<AuthSessionData> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await dio.post<dynamic>(
        '/api/collections/users/auth-with-password',
        data: {'identity': email.trim(), 'password': password},
      );
      final data = response.data as Map<String, dynamic>;
      final token = data['token'] as String? ?? '';
      final record = data['record'] as Map<String, dynamic>;
      return AuthSessionData(token: token, user: AppUser.fromJson(record));
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  /// Регистрация нового клиента + автоматический выпуск базовой карты лояльности (1:1)
  Future<AuthSessionData> registerClient({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      await dio.post<dynamic>(
        '/api/collections/users/records',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'emailVisibility': true,
          'phone': phone.trim(),
          'password': password,
          'passwordConfirm': password,
          'role': 'client',
        },
      );

      final session = await login(email: email, password: password);

      // Выпускаем базовую карту лояльности 1:1 для нового клиента
      final randomNum = 1000 + Random().nextInt(8999);
      final now = DateTime.now().toUtc();
      await dio.post<dynamic>(
        '/api/collections/club_members/records',
        data: {
          'user': session.user.id,
          'cardNumber': 'BF-$randomNum',
          'tier': 'bamboo',
          'issuedAt': now.toIso8601String(),
          'expiresAt': now.add(const Duration(days: 365)).toIso8601String(),
          'isBlocked': false,
          'savedAddress': '',
        },
        options: Options(headers: {'Authorization': session.token}),
      );

      return session;
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }

  /// Обновление истекающего JWT-токена
  Future<AuthSessionData> refreshAuth() async {
    try {
      final response = await dio.post<dynamic>(
        '/api/collections/users/auth-refresh',
      );
      final data = response.data as Map<String, dynamic>;
      final token = data['token'] as String? ?? '';
      final record = data['record'] as Map<String, dynamic>;
      return AuthSessionData(token: token, user: AppUser.fromJson(record));
    } on DioException catch (e) {
      throw ApiClient.mapDioError(e);
    }
  }
}
