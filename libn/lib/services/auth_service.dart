import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class AuthService {
  static const String _userKey = 'current_user';
  static const String _tokenKey = 'auth_token';

  // Sauvegarder l'utilisateur lors de la connexion
  Future<void> saveUser(Map<String, dynamic> userData, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(userData));
    await prefs.setString(_tokenKey, token);
    print('✅ User saved: ${userData['id']}');
  }

  // Récupérer l'utilisateur connecté
  Future<Map<String, dynamic>?> getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userString = prefs.getString(_userKey);

      if (userString == null || userString.isEmpty) {
        print('⚠️ No user found in SharedPreferences');
        return null;
      }

      final userData = jsonDecode(userString) as Map<String, dynamic>;
      print('✅ User loaded: ${userData['id']}');
      return userData;
    } catch (e) {
      print('❌ Error getting current user: $e');
      return null;
    }
  }

  // Récupérer le token
  Future<String?> getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_tokenKey);
    } catch (e) {
      print('❌ Error getting token: $e');
      return null;
    }
  }

  // Vérifier si l'utilisateur est connecté
  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }

  // Déconnexion
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await prefs.remove(_tokenKey);
    print('✅ User logged out');
  }

  // Mettre à jour les données utilisateur
  Future<void> updateUser(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(userData));
    print('✅ User updated');
  }
}