import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class HttpService {
  static const String baseUrl = 'http://192.168.1.7/flutter_api';

  // 🔐 AUTHENTICATION
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth.php?action=login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Login error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phone,
    String? wilaya,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth.php?action=register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'firstName': firstName,
          'lastName': lastName,
          'phone': phone ?? '',
          'wilaya': wilaya ?? '',
        }),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Register error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> logout() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth.php?action=logout'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Logout error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 👤 USERS

  static Future<Map<String, dynamic>> getUser(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user.php?id=$userId'), // ✅ user.php SANS 's'
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get user error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // ✅ MÉTHODE CORRIGÉE - Update user profile
  static Future<Map<String, dynamic>> updateProfile(
      String userId,
      Map<String, dynamic> profileData
      ) async {
    try {
      print('📤 Updating user: $userId');
      print('📤 Profile data: $profileData');
      print('📤 URL: $baseUrl/user.php?id=$userId');

      final response = await http.put(
        Uri.parse('$baseUrl/user.php?id=$userId'), // ✅ user.php SANS 's'
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(profileData),
      );

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      return _handleResponse(response);
    } catch (e) {
      print('❌ Update profile error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> toggleFavorite(String userId, String productId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/user.php?id=$userId&action=toggle_favorite'), // ✅ user.php SANS 's'
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'productId': productId}),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Toggle favorite error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 📦 PRODUCTS
  static Future<Map<String, dynamic>> getProducts({
    int page = 1,
    int limit = 30,
    String? searchQuery,
  }) async {
    try {
      // Construire l'URL avec les paramètres de pagination
      var uri = Uri.parse('$baseUrl/products.php');

      final queryParams = {
        'action': 'get_all',
        'page': page.toString(),
        'limit': limit.toString(),
      };

      if (searchQuery != null && searchQuery.isNotEmpty) {
        queryParams['search'] = searchQuery;
      }

      uri = uri.replace(queryParameters: queryParams);

      print('📡 Fetching products: $uri');

      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Request timeout');
        },
      );

      print('📊 Response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final decodedResponse = json.decode(response.body);
        print('✅ Products loaded successfully');
        return decodedResponse;
      } else {
        throw Exception('Failed to load products: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getProducts: $e');
      return {
        'success': false,
        'message': e.toString(),
        'data': {
          'products': [],
          'pagination': {
            'currentPage': page,
            'totalPages': 0,
            'totalProducts': 0,
            'limit': limit,
            'hasMore': false,
            'nextPage': null,
          }
        }
      };
    }
  }

  static Future<Map<String, dynamic>> getProduct(String productId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/products.php?action=get_by_id&id=$productId'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get product error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createProduct(Map<String, dynamic> productData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/products.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(productData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Create product error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateProduct(String productId, Map<String, dynamic> productData) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/products.php?id=$productId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(productData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Update product error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteProduct(String productId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/products.php?id=$productId'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Delete product error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 🏷️ CATEGORIES
  static Future<Map<String, dynamic>> getCategories() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/categories.php'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get categories error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createCategory(Map<String, dynamic> categoryData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/categories.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(categoryData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Create category error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateCategory(String categoryId, Map<String, dynamic> categoryData) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/categories.php?id=$categoryId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(categoryData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Update category error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteCategory(String categoryId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/categories.php?id=$categoryId'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Delete category error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 🛒 CART
  static Future<Map<String, dynamic>> getCart(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/cart.php?action=get&userId=$userId'),
      );
      print('📦 Get cart response: ${response.body}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get cart error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> addToCart(
      String userId,
      Map<String, dynamic> cartItemData
      ) async {
    try {
      final url = Uri.parse('$baseUrl/cart.php?action=add');
      final body = {
        'userId': userId,
        'productId': cartItemData['productId'],
        'quantity': cartItemData['quantity'],
      };
      print('🛒 Add to cart body: $body');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );
      print('📦 Add to cart response: ${response.body}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Add to cart error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateCartQuantity(
      String userId,
      String productId,
      int quantity
      ) async {
    try {
      final url = Uri.parse('$baseUrl/cart.php?action=update');
      final body = {
        'userId': userId,
        'productId': productId,
        'quantity': quantity,
      };
      print('🔄 Update cart body: $body');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );
      print('📦 Update cart response: ${response.body}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Update cart error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> removeFromCart(
      String userId,
      String productId
      ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/cart.php?action=remove&userId=$userId&productId=$productId'),
      );
      print('📦 Remove from cart response: ${response.body}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Remove from cart error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> clearCart(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/cart.php?action=clear&userId=$userId'),
      );
      print('📦 Clear cart response: ${response.body}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Clear cart error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> clearCartAfterOrder(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/cart.php?action=clear_after_order&userId=$userId'),
      );
      print('📦 Clear cart after order response: ${response.body}');
      return _handleResponse(response);
    } catch (e) {
      print('❌ Clear cart after order error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 🛍️ ORDERS
  static Future<Map<String, dynamic>> getOrders() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders.php'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get orders error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOrder(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get order error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createOrder(Map<String, dynamic> orderData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(orderData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Create order error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> updateOrder(String orderId, Map<String, dynamic> orderData) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(orderData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Update order error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> cancelOrder(String orderId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/orders.php?id=$orderId&action=cancel'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Cancel order error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteOrder(String orderId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Delete order error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 💬 MESSAGES
  static Future<Map<String, dynamic>> getMessages() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/messages.php'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get messages error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getUnreadMessages() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/messages.php?action=unread'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get unread messages error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> getMessageStats() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/messages.php?action=stats'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Get message stats error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> createMessage(Map<String, dynamic> messageData) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/messages.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(messageData),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Create message error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> markMessageAsRead(String messageId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/messages.php?id=$messageId&action=mark_read'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Mark as read error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  static Future<Map<String, dynamic>> deleteMessage(String messageId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/messages.php?id=$messageId'),
      );
      return _handleResponse(response);
    } catch (e) {
      print('❌ Delete message error: $e');
      return {'success': false, 'message': 'Connection error: $e'};
    }
  }

  // 🔧 UTILITY METHODS
  static Map<String, dynamic> _handleResponse(http.Response response) {
    print('📡 Response status: ${response.statusCode}');
    print('📡 Response body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        return jsonDecode(response.body);
      } catch (e) {
        print('❌ JSON decode error: $e');
        return {'success': false, 'message': 'Invalid JSON response'};
      }
    } else {
      return {
        'success': false,
        'message': 'HTTP Error ${response.statusCode}',
        'body': response.body
      };
    }
  }
}