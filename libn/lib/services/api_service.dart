import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';

class ApiService {
  // ===========================================================================
  // ⚙️ CONFIGURATION SERVEUR
  // ===========================================================================

  // ⚙️ CHANGEZ HTTPS EN HTTP ICI ⬇️⬇️⬇️
  static const String clientBaseUrl = 'http://192.168.1.7/flutter_api';
  static const String adminBaseUrl = 'http://192.168.1.7/admin_api';

  static const String uploadUrl = '$adminBaseUrl/auth/upload_image.php';
  static const Duration timeoutDuration = Duration(seconds: 30);

  // Token storage
  static String? _token;

  // ===========================================================================
  // 🔐 TOKEN MANAGEMENT
  // ===========================================================================

  /// Initialiser le token depuis le stockage local
  static Future<void> initToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    if (kDebugMode) {
      print('🔑 Token initialized: ${_token != null ? "Found" : "Not found"}');
    }
  }

  /// Sauvegarder le token
  static Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    if (kDebugMode) {
      print('✅ Token saved: ${token.substring(0, 20)}...');
    }
  }

  /// Supprimer le token
  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    if (kDebugMode) {
      print('🗑️ Token cleared');
    }
  }

  /// Obtenir le token actuel
  static String? getToken() {
    return _token;
  }

  // ===========================================================================
  // 📡 HEADERS
  // ===========================================================================

  /// Headers pour requêtes CLIENT (avec auth)
  static Map<String, String> _getClientHeaders({bool includeAuth = true}) {
    final headers = {
      'Content-Type': 'application/json; charset=UTF-8',
    };

    if (includeAuth && _token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
      if (kDebugMode) print('🔐 Authorization header added');
    }

    return headers;
  }

  /// Headers pour requêtes ADMIN
  static Map<String, String> _getAdminHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  // ===========================================================================
  // 🔐 AUTHENTIFICATION (CLIENT API)
  // ===========================================================================

  /// INSCRIPTION
  static Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    String? wilaya,
    String? gender,
  }) async {
    try {
      if (kDebugMode) print('📤 Registration request...');

      final response = await http.post(
        Uri.parse('$clientBaseUrl/auth.php?action=register'),
        headers: _getClientHeaders(includeAuth: false),
        body: json.encode({
          'first_name': firstName,
          'last_name': lastName,
          'phone': phone,
          'password': password,
          'wilaya': wilaya ?? '',
          'gender': gender ?? 'other',
        }),
      ).timeout(timeoutDuration);

      if (kDebugMode) {
        print('📥 Registration response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      final data = json.decode(utf8.decode(response.bodyBytes));

      if (data['success'] == true && data['data'] != null) {
        final token = data['data']['token'];
        if (token != null) {
          await saveToken(token);
        }

        return {
          'success': true,
          'message': data['message'],
          'user': data['data']['user'],
          'token': token,
        };
      }

      return data;
    } catch (e) {
      if (kDebugMode) print('❌ Registration error: $e');
      return {
        'success': false,
        'message': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// CONNEXION
  static Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    try {
      if (kDebugMode) print('📤 Login request for phone: $phone');

      final response = await http.post(
        Uri.parse('$clientBaseUrl/auth.php?action=login'),
        headers: _getClientHeaders(includeAuth: false),
        body: json.encode({
          'phone': phone,
          'password': password,
        }),
      ).timeout(timeoutDuration);

      if (kDebugMode) {
        print('📥 Login response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      final data = json.decode(utf8.decode(response.bodyBytes));

      if (data['success'] == true && data['data'] != null) {
        final token = data['data']['token'];
        if (token != null) {
          await saveToken(token);
        }

        return {
          'success': true,
          'message': data['message'],
          'user': data['data']['user'],
          'token': token,
        };
      }

      return data;
    } catch (e) {
      if (kDebugMode) print('❌ Login error: $e');
      return {
        'success': false,
        'message': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// DÉCONNEXION
  static Future<Map<String, dynamic>> logout() async {
    try {
      if (kDebugMode) print('📤 Logout request...');

      final response = await http.post(
        Uri.parse('$clientBaseUrl/auth.php?action=logout'),
        headers: _getClientHeaders(),
      ).timeout(timeoutDuration);

      if (kDebugMode) print('📥 Logout response: ${response.statusCode}');

      final data = json.decode(utf8.decode(response.bodyBytes));
      await clearToken();

      return data;
    } catch (e) {
      if (kDebugMode) print('❌ Logout error: $e');
      await clearToken();
      return {
        'success': false,
        'message': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ===========================================================================
  // 👤 USER PROFILE (CLIENT API)
  // ===========================================================================

  /// RÉCUPÉRER LE PROFIL
  static Future<Map<String, dynamic>?> getProfile() async {
    try {
      // S'assurer que le token est chargé
      if (_token == null) {
        await initToken();
      }

      if (_token == null) {
        if (kDebugMode) print('⚠️ No token available for getProfile');
        return null;
      }

      if (kDebugMode) print('📤 Getting profile with token...');

      final response = await http.get(
        Uri.parse('$clientBaseUrl/user.php?action=get_profile'),
        headers: _getClientHeaders(includeAuth: true),
      ).timeout(timeoutDuration);

      if (kDebugMode) {
        print('📥 Profile response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      if (response.statusCode == 401) {
        if (kDebugMode) print('⚠️ Unauthorized - clearing token');
        await clearToken();
        return null;
      }

      final data = json.decode(utf8.decode(response.bodyBytes));

      if (data['success'] == true && data['data'] != null) {
        return data['data'];
      }

      if (kDebugMode) print('⚠️ Profile fetch failed: ${data['message']}');
      return null;

    } catch (e) {
      if (kDebugMode) print('❌ Get profile error: $e');
      return null;
    }
  }

  /// METTRE À JOUR LE PROFIL
  static Future<Map<String, dynamic>> updateProfile({
    String? firstName,
    String? lastName,
    String? wilaya,
    String? gender,
  }) async {
    try {
      if (kDebugMode) print('📤 Updating profile...');

      final body = <String, dynamic>{};
      if (firstName != null) body['first_name'] = firstName;
      if (lastName != null) body['last_name'] = lastName;
      if (wilaya != null) body['wilaya'] = wilaya;
      if (gender != null) body['gender'] = gender;

      final response = await http.post(
        Uri.parse('$clientBaseUrl/user.php?action=update_profile'),
        headers: _getClientHeaders(),
        body: json.encode(body),
      ).timeout(timeoutDuration);

      if (kDebugMode) {
        print('📥 Update profile response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      final data = json.decode(utf8.decode(response.bodyBytes));
      return data;

    } catch (e) {
      if (kDebugMode) print('❌ Update profile error: $e');
      return {
        'success': false,
        'message': 'خطأ في تحديث البيانات: $e',
      };
    }
  }

  /// UPLOAD D'IMAGE DE PROFIL
  static Future<Map<String, dynamic>> uploadProfileImage(File imageFile) async {
    try {
      if (kDebugMode) print('📤 Uploading profile image...');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$clientBaseUrl/upload.php?action=profile_image'),
      );

      if (_token != null) {
        request.headers['Authorization'] = 'Bearer $_token';
      }

      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print('📥 Upload response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      final data = json.decode(utf8.decode(response.bodyBytes));
      return data;

    } catch (e) {
      if (kDebugMode) print('❌ Upload error: $e');
      return {
        'success': false,
        'message': 'خطأ في تحميل الصورة: $e',
      };
    }
  }

  // ===========================================================================
  // 🛍️ PRODUCTS (CLIENT API - flutter_api/products.php)
  // ===========================================================================

  /// Récupérer tous les produits
  static Future<Map<String, dynamic>> getProducts() async {
    try {
      if (kDebugMode) print('📤 Getting all products from flutter_api...');

      final response = await http.get(
        Uri.parse('$clientBaseUrl/products.php?action=get_all'),
        headers: _getClientHeaders(includeAuth: false),
      ).timeout(timeoutDuration);

      if (kDebugMode) {
        print('📥 Products response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      final data = json.decode(utf8.decode(response.bodyBytes));
      return data;

    } catch (e) {
      if (kDebugMode) print('❌ Get products error: $e');
      return {
        'success': false,
        'message': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  /// Récupérer un produit par ID
  static Future<Map<String, dynamic>> getProductById(String productId) async {
    try {
      if (kDebugMode) print('📤 Getting product by ID: $productId');

      final response = await http.get(
        Uri.parse('$clientBaseUrl/products.php?action=get_by_id&id=$productId'),
        headers: _getClientHeaders(includeAuth: false),
      ).timeout(timeoutDuration);

      if (kDebugMode) {
        print('📥 Product response: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      final data = json.decode(utf8.decode(response.bodyBytes));
      return data;

    } catch (e) {
      if (kDebugMode) print('❌ Get product error: $e');
      return {
        'success': false,
        'message': 'خطأ في الاتصال بالخادم: $e',
      };
    }
  }

  // ===========================================================================
  // 📸 UPLOAD D'IMAGE PRODUIT
  // ===========================================================================

  static Future<Map<String, dynamic>> uploadImage(
      Uint8List imageBytes,
      String filename
      ) async {
    try {
      if (kDebugMode) {
        print("\n📤 ===== UPLOAD IMAGE =====");
        print("➡ URL: $uploadUrl");
        print("➡ Filename: $filename");
        print("➡ Size: ${(imageBytes.length / 1024).toStringAsFixed(2)} KB");
      }

      var request = http.MultipartRequest('POST', Uri.parse(uploadUrl));

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: filename,
        ),
      );

      var streamedResponse = await request.send().timeout(timeoutDuration);
      var response = await http.Response.fromStream(streamedResponse);

      if (kDebugMode) {
        print("📡 Upload Status: ${response.statusCode}");
        print("📦 Upload Body: ${response.body}");
      }

      if (response.statusCode == 200) {
        final decodedResponse = json.decode(response.body);

        if (decodedResponse['success']) {
          if (kDebugMode) {
            print("✅ Image uploaded: ${decodedResponse['data']['url']}");
          }
        } else {
          if (kDebugMode) {
            print("❌ Upload failed: ${decodedResponse['message']}");
          }
        }

        return decodedResponse;
      } else {
        if (kDebugMode) {
          print("❌ Upload failed with status: ${response.statusCode}");
        }
        return {
          'success': false,
          'message': 'Upload failed: ${response.statusCode}'
        };
      }
    } catch (e) {
      if (kDebugMode) print("❌ Upload error: $e");
      return {
        'success': false,
        'message': 'Upload error: $e'
      };
    }
  }

  // ===========================================================================
  // 🖼️ GESTION DES URLs D'IMAGES
  // ===========================================================================

  /// Construire URL complète pour une image
  static String getImageUrl(String relativePath) {
    // Si c'est déjà une URL complète, la retourner telle quelle
    if (relativePath.startsWith('http://') || relativePath.startsWith('https://')) {
      return relativePath;
    }

    // Construire l'URL complète
    String serverUrl = adminBaseUrl.split('/admin_api')[0];
    String fullUrl = '$serverUrl/admin_api/$relativePath';

    if (kDebugMode) {
      print('🖼️ Image URL constructed: $fullUrl');
    }

    return fullUrl;
  }

  /// Vérifier si URL valide
  static bool isValidImageUrl(String url) {
    return url.isNotEmpty &&
        (url.startsWith('http://') ||
            url.startsWith('https://') ||
            url.startsWith('uploads/'));
  }

  // ===========================================================================
  // 🔧 HELPER FUNCTIONS
  // ===========================================================================

  /// Tester la connexion au serveur
  static Future<bool> testConnection() async {
    try {
      if (kDebugMode) print('🔄 Testing server connection...');

      final response = await http.get(
        Uri.parse('$adminBaseUrl/auth/products.php?page=0&limit=1'),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        if (kDebugMode) print('✅ Server connection OK');
        return true;
      } else {
        if (kDebugMode) print('❌ Server returned: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      if (kDebugMode) print('❌ Connection test failed: $e');
      return false;
    }
  }

  /// Obtenir l'URL du serveur
  static String getServerUrl() {
    return adminBaseUrl.split('/admin_api')[0];
  }

  /// Version de l'API
  static String getApiVersion() {
    return '2.0.0';
  }
}