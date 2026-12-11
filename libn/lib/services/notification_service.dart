import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:async';

class NotificationService {
  static const String baseUrl = 'http://192.168.1.7/flutter_api';

  // Stream controller pour les mises à jour en temps réel
  final _unreadCountController = StreamController<int>.broadcast();
  Timer? _pollingTimer;

  NotificationService() {
    // Démarrer le polling pour les mises à jour en temps réel
    _startPolling();
  }

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      final count = await getUnreadNotificationsCount();
      _unreadCountController.add(count);
    });
  }

  void dispose() {
    _pollingTimer?.cancel();
    _unreadCountController.close();
  }

  // Obtenir le stream du nombre de notifications non lues
  Stream<int> getUnreadNotificationsCountStream() {
    // Émettre la valeur initiale
    getUnreadNotificationsCount().then((count) {
      _unreadCountController.add(count);
    });

    return _unreadCountController.stream;
  }

  // Obtenir toutes les notifications
  Future<Map<String, dynamic>> getAllNotifications({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications.php?action=getAllNotifications&limit=$limit&offset=$offset'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load notifications');
      }
    } catch (e) {
      print('Error getting notifications: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Obtenir les notifications par type
  Future<Map<String, dynamic>> getNotificationsByType(String type) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/notifications.php?action=getNotificationsByType&type=$type'),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load notifications');
      }
    } catch (e) {
      print('Error getting notifications by type: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Obtenir le nombre de notifications non lues
  Future<int> getUnreadNotificationsCount({String? type}) async {
    try {
      String url = '$baseUrl/notifications.php?action=getUnreadCount';
      if (type != null) {
        url += '&type=$type';
      }

      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          return data['count'] ?? 0;
        }
        return 0;
      } else {
        throw Exception('Failed to load unread count');
      }
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }

  // Marquer une notification comme lue
  Future<Map<String, dynamic>> markAsRead(int notificationId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/notifications.php?action=markAsRead'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'notificationId': notificationId}),
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        // Mettre à jour le stream
        final newCount = await getUnreadNotificationsCount();
        _unreadCountController.add(newCount);
        return result;
      } else {
        throw Exception('Failed to mark as read');
      }
    } catch (e) {
      print('Error marking as read: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Marquer toutes les notifications comme lues
  Future<Map<String, dynamic>> markAllAsRead({String? type}) async {
    try {
      final body = type != null ? {'type': type} : {};

      final response = await http.post(
        Uri.parse('$baseUrl/notifications.php?action=markAllAsRead'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        // Mettre à jour le stream
        _unreadCountController.add(0);
        return result;
      } else {
        throw Exception('Failed to mark all as read');
      }
    } catch (e) {
      print('Error marking all as read: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Alias pour la compatibilité avec notification_icon_widget
  Future<Map<String, dynamic>> markAllMessagesAsRead() async {
    return await markAllAsRead();
  }

  // Supprimer une notification
  Future<Map<String, dynamic>> deleteNotification(int notificationId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/notifications.php?action=deleteNotification&notificationId=$notificationId'),
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        // Mettre à jour le stream
        final newCount = await getUnreadNotificationsCount();
        _unreadCountController.add(newCount);
        return result;
      } else {
        throw Exception('Failed to delete notification');
      }
    } catch (e) {
      print('Error deleting notification: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Supprimer toutes les notifications
  Future<Map<String, dynamic>> deleteAllNotifications({String? type}) async {
    try {
      String url = '$baseUrl/notifications.php?action=deleteAllNotifications';
      if (type != null) {
        url += '&type=$type';
      }

      final response = await http.delete(Uri.parse(url));

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        // Mettre à jour le stream
        _unreadCountController.add(0);
        return result;
      } else {
        throw Exception('Failed to delete all notifications');
      }
    } catch (e) {
      print('Error deleting all notifications: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  // Créer une notification (pour l'admin)
  Future<Map<String, dynamic>> createNotification({
    required String type,
    required String title,
    required String message,
    String? relatedId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/notifications.php?action=createNotification'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'type': type,
          'title': title,
          'message': message,
          'relatedId': relatedId,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create notification');
      }
    } catch (e) {
      print('Error creating notification: $e');
      return {'success': false, 'message': e.toString()};
    }
  }
}