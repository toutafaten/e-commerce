import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/push_service.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  bool _isLoading = false;
  String? _errorMessage;
  final AuthService _authService = AuthService();

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// ✅ LOGIN
  Future<bool> login(String phone, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      print('🔐 AuthProvider: Starting login...');

      final res = await ApiService.login(
        phone: phone,
        password: password,
      );

      print('📥 AuthProvider: Login response received');
      print('📥 Success: ${res['success']}');

      if (res['success'] == true && res['user'] != null && res['token'] != null) {
        _user = UserModel.fromJson(res['user']);

        // ✅ IMPORTANT: Sauvegarder le token et l'utilisateur
        await _authService.saveUser(res['user'], res['token']);
        PushService.registerToken(); // 🔔 enregistrer le téléphone pour les notifications

        _isLoading = false;
        _errorMessage = null;
        notifyListeners();

        print('✅ User logged in: ${_user?.fullName}');
        return true;
      }

      _errorMessage = res['message'] ?? 'بيانات الدخول غير صحيحة';
      print('❌ Login failed: $_errorMessage');

    } catch (e) {
      _errorMessage = 'خطأ في الاتصال بالخادم: $e';
      print('❌ Login exception: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// ✅ REGISTER
  Future<bool> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    required String wilaya,
    required String gender,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      print('📝 AuthProvider: Starting registration...');

      final res = await ApiService.register(
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        password: password,
        wilaya: wilaya,
        gender: gender,
      );

      print('📥 AuthProvider: Registration response received');
      print('📥 Success: ${res['success']}');

      if (res['success'] == true && res['user'] != null && res['token'] != null) {
        _user = UserModel.fromJson(res['user']);

        // ✅ IMPORTANT: Sauvegarder le token et l'utilisateur
        await _authService.saveUser(res['user'], res['token']);
        PushService.registerToken(); // 🔔 enregistrer le téléphone pour les notifications

        _isLoading = false;
        _errorMessage = null;
        notifyListeners();

        print('✅ User registered: ${_user?.fullName}');
        return true;
      }

      _errorMessage = res['message'] ?? 'حدث خطأ أثناء التسجيل';
      print('❌ Registration failed: $_errorMessage');

    } catch (e) {
      _errorMessage = 'خطأ في الاتصال بالخادم: $e';
      print('❌ Registration exception: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// ✅ LOAD USER PROFILE (CORRECTION MAJEURE)
  Future<bool> loadUserProfile() async {
    _isLoading = true;
    notifyListeners();

    try {
      print('👤 AuthProvider: Loading user profile...');

      // ✅ ÉTAPE 1: Vérifier si on a un token local
      final token = await _authService.getToken();

      if (token == null) {
        print('⚠️ No token found - user not logged in');
        _isLoading = false;
        _user = null;
        notifyListeners();
        return false;
      }

      print('✅ Token found: ${token.substring(0, 20)}...');

      // ✅ ÉTAPE 2: Synchroniser le token avec ApiService
      await ApiService.saveToken(token);
      await ApiService.initToken();
      PushService.registerToken(); // 🔔 enregistrer le téléphone pour les notifications

      // ✅ ÉTAPE 3: Charger le profil depuis l'API
      final userJson = await ApiService.getProfile();

      if (userJson != null) {
        print('📥 Profile data received: $userJson');

        _user = UserModel.fromJson(userJson);

        // ✅ Mettre à jour les données locales
        await _authService.updateUser(userJson);

        _isLoading = false;
        _errorMessage = null;
        notifyListeners();

        print('✅ Profile loaded: ${_user?.fullName}');
        return true;
      }

      // ✅ ÉTAPE 4: Si l'API échoue, essayer les données locales
      print('⚠️ API failed, trying local data...');
      final localUser = await _authService.getCurrentUser();

      if (localUser != null) {
        _user = UserModel.fromJson(localUser);
        _isLoading = false;
        _errorMessage = 'Données hors ligne';
        notifyListeners();

        print('✅ Profile loaded from local: ${_user?.fullName}');
        return true;
      }

      print('⚠️ No profile data available');

    } catch (e) {
      print('❌ Load profile exception: $e');
      _errorMessage = 'خطأ في تحميل الملف الشخصي: $e';
    }

    _isLoading = false;
    _user = null;
    notifyListeners();
    return false;
  }

  /// ✅ UPDATE PROFILE
  Future<bool> updateProfile({
    String? firstName,
    String? lastName,
    String? wilaya,
    String? gender,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      print('📝 AuthProvider: Updating profile...');

      final res = await ApiService.updateProfile(
        firstName: firstName,
        lastName: lastName,
        wilaya: wilaya,
        gender: gender,
      );

      if (res['success'] == true && res['data'] != null) {
        _user = UserModel.fromJson(res['data']);

        // ✅ Mettre à jour les données locales
        await _authService.updateUser(res['data']);

        _isLoading = false;
        _errorMessage = null;
        notifyListeners();

        print('✅ Profile updated: ${_user?.fullName}');
        return true;
      }

      _errorMessage = res['message'] ?? 'حدث خطأ أثناء التحديث';
      print('❌ Update failed: $_errorMessage');

    } catch (e) {
      _errorMessage = 'خطأ في الاتصال بالخادم: $e';
      print('❌ Update exception: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// ✅ LOGOUT
  Future<void> logout() async {
    try {
      print('🚪 AuthProvider: Logging out...');
      await PushService.unregisterToken(); // 🔔
      await ApiService.logout();
      await _authService.logout();
    } catch (e) {
      print('❌ Logout exception: $e');
    }

    _user = null;
    _errorMessage = null;
    notifyListeners();

    print('✅ User logged out');
  }

  /// ✅ CLEAR ERROR
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// ✅ FORCE REFRESH (pour le pull-to-refresh)
  Future<bool> refreshProfile() async {
    return await loadUserProfile();
  }
}