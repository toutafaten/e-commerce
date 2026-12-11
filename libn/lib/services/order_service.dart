import 'dart:convert';
import 'package:http/http.dart' as http;

class OrderService {
  static const String baseUrl = 'http://192.168.1.5/flutter_api';// Changez cette URL

  // Créer une nouvelle commande
  static Future<Map<String, dynamic>> createOrder({
    required String userId,
    required String customerName,
    required String phone,
    required String address,
    String email = '',
    required List<Map<String, dynamic>> products,
    required double totalPrice,
    String status = 'pending',
    String notes = '',
    double? latitude,
    double? longitude,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/orders.php'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': userId,
          'customerName': customerName,
          'phone': phone,
          'address': address,
          'email': email,
          'products': products,
          'totalPrice': totalPrice,
          'status': status,
          'notes': notes,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create order: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating order: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Récupérer toutes les commandes
  static Future<Map<String, dynamic>> getAllOrders() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders.php'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load orders');
      }
    } catch (e) {
      print('Error getting orders: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Récupérer une commande spécifique
  static Future<Map<String, dynamic>> getOrder(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load order');
      }
    } catch (e) {
      print('Error getting order: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Récupérer les commandes d'un utilisateur
  static Future<Map<String, dynamic>> getUserOrders(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/orders.php?userId=$userId'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load user orders');
      }
    } catch (e) {
      print('Error getting user orders: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Mettre à jour une commande
  static Future<Map<String, dynamic>> updateOrder(
      String orderId,
      Map<String, dynamic> orderData,
      ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(orderData),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to update order');
      }
    } catch (e) {
      print('Error updating order: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Annuler une commande (restaure le stock)
  static Future<Map<String, dynamic>> cancelOrder(String orderId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/orders.php?id=$orderId&action=cancel'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to cancel order');
      }
    } catch (e) {
      print('Error cancelling order: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Supprimer une commande
  static Future<Map<String, dynamic>> deleteOrder(String orderId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to delete order');
      }
    } catch (e) {
      print('Error deleting order: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Changer le statut d'une commande
  static Future<Map<String, dynamic>> updateOrderStatus(
      String orderId,
      String status,
      ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/orders.php?id=$orderId'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'status': status}),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to update order status');
      }
    } catch (e) {
      print('Error updating order status: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}