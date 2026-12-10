import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_exceptions.dart';
import '../models/app_user.dart';
import '../models/club_member.dart';
import '../repositories/auth_repository.dart';
import '../repositories/club_repository.dart';

class AuthNotifier extends ChangeNotifier {
  static const String _tokenKey = 'bamboo_auth_token';
  static const String _userKey = 'bamboo_auth_user';

  late final AuthRepository _authRepository;
  late final ClubRepository _clubRepository;
  final SharedPreferences _prefs;

  String? _token;
  AppUser? _user;
  ClubMember? _clubProfile;
  bool _isLoading = false;
  String? _errorMessage;

  AuthNotifier({required this._prefs});

  void attachRepositories({
    required AuthRepository authRepository,
    required ClubRepository clubRepository,
  }) {
    _authRepository = authRepository;
    _clubRepository = clubRepository;
  }

  String? get token => _token;
  AppUser? get user => _user;
  ClubMember? get clubProfile => _clubProfile;
  bool get isAuthenticated =>
      _token != null && _token!.isNotEmpty && _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Восстановление сессии при запуске / обновлении страницы браузера (п. 15)
  Future<void> restoreSession() async {
    final savedToken = _prefs.getString(_tokenKey);
    final savedUserJson = _prefs.getString(_userKey);

    if (savedToken == null || savedToken.isEmpty || savedUserJson == null) {
      return;
    }

    try {
      final decoded = jsonDecode(savedUserJson) as Map<String, dynamic>;
      _token = savedToken;
      _user = AppUser.fromJson(decoded);
      notifyListeners();

      if (_user!.isClient) {
        await loadClientProfile();
      }
    } catch (_) {
      await logout();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _authRepository.login(
        email: email,
        password: password,
      );
      await _persistSession(session);

      if (session.user.isClient) {
        await loadClientProfile();
      } else {
        _clubProfile = null;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Не удалось выполнить вход: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final session = await _authRepository.registerClient(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );
      await _persistSession(session);
      await loadClientProfile();

      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Ошибка регистрации: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadClientProfile() async {
    final currentUser = _user;
    if (currentUser == null || !currentUser.isClient) return;

    try {
      _clubProfile = await _clubRepository.getOrCreateForUser(currentUser.id);
      notifyListeners();
    } catch (_) {
      // Игнорируем фоновую ошибку профиля, чтобы не блокировать вход
    }
  }

  Future<void> updateSavedAddress(String newAddress) async {
    final currentUser = _user;
    if (currentUser == null || !currentUser.isClient) return;

    _clubProfile = await _clubRepository.saveAddressForUser(
      userId: currentUser.id,
      address: newAddress,
    );
    notifyListeners();
  }

  Future<void> updateFavoriteRegion(String? regionId) async {
    final profile = _clubProfile;
    if (profile == null) return;

    _clubProfile = await _clubRepository.members.update(profile.id, {
      'favoriteRegion': regionId,
    });
    notifyListeners();
  }

  /// Callback для интерсептора Dio при получении 401
  Future<String?> tryRefreshToken() async {
    if (_token == null || _token!.isEmpty) return null;
    try {
      final refreshed = await _authRepository.refreshAuth();
      await _persistSession(refreshed);
      notifyListeners();
      return refreshed.token;
    } catch (_) {
      return null;
    }
  }

  Future<void> logout() async {
    _token = null;
    _user = null;
    _clubProfile = null;
    _errorMessage = null;
    await _prefs.remove(_tokenKey);
    await _prefs.remove(_userKey);
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> _persistSession(AuthSessionData session) async {
    _token = session.token;
    _user = session.user;
    await _prefs.setString(_tokenKey, session.token);
    await _prefs.setString(_userKey, jsonEncode(session.user.toJson()));
  }
}
