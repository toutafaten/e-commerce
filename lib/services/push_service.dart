// À placer dans : client/lib/services/push_service.dart
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import 'api_service.dart';

/// Appelé par Android/iOS quand l'app est fermée ou en arrière-plan.
/// Doit être une fonction de haut niveau (pas dans une classe).
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Les messages avec "notification" sont affichés automatiquement par le système.
}

class PushService {
  static final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _local =
  FlutterLocalNotificationsPlugin();

  // Doit être identique à channel_id dans push_helper.php
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'messages_channel',
    'Messages',
    description: 'Notifications des messages du magasin',
    importance: Importance.high,
  );

  static bool _started = false;

  /// À appeler UNE FOIS dans main(), après Firebase.initializeApp().
  static Future<void> init() async {
    if (_started) return;
    _started = true;

    // Permission (obligatoire Android 13+ et iOS)
    final settings =
    await _fcm.requestPermission(alert: true, badge: true, sound: true);
    debugPrint('🔔 FCM permission: ${settings.authorizationStatus}');

    // Canal Android + notifications locales (pour l'app ouverte)
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await _local
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // iOS : afficher aussi la bannière quand l'app est ouverte
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Android : app ouverte -> il faut afficher la notification soi-même
    FirebaseMessaging.onMessage.listen(_showForeground);

    // Si Firebase change le token, on prévient le serveur
    _fcm.onTokenRefresh.listen(_sendTokenToServer);
  }

  static Future<void> _showForeground(RemoteMessage message) async {
    final n = message.notification;
    if (n == null || !Platform.isAndroid) return;

    await _local.show(
      id: n.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
    );
  }

  /// À appeler APRÈS un login réussi (et au démarrage si déjà connecté).
  static Future<void> registerToken() async {
    try {
      debugPrint('🔔 FCM registerToken() appelé');
      final token = await _fcm.getToken();
      if (token == null) {
        debugPrint('❌ FCM getToken() a retourné null (google-services.json / Play Services ?)');
        return;
      }
      await _sendTokenToServer(token);
    } catch (e) {
      debugPrint('❌ FCM getToken error: $e');
    }
  }

  /// À appeler AVANT le logout (il faut encore le token d'auth).
  static Future<void> unregisterToken() async {
    try {
      await _post({'token': ''});
      await _fcm.deleteToken();
    } catch (e) {
      debugPrint('❌ FCM unregister error: $e');
    }
  }

  static Future<void> _sendTokenToServer(String token) async {
    debugPrint('🔔 FCM token du téléphone: ${token.substring(0, 20)}...');
    final res = await _post({'token': token, 'platform': Platform.isIOS ? 'ios' : 'android'});
    if (res == null) return;
    if (res.statusCode == 200) {
      debugPrint('✅ FCM token enregistré sur le serveur');
    } else {
      debugPrint('❌ FCM serveur a répondu ${res.statusCode}: ${res.body}');
    }
  }

  static Future<http.Response?> _post(Map<String, dynamic> body) async {
    final auth = ApiService.getToken();
    if (auth == null || auth.isEmpty) {
      debugPrint('⚠️ FCM: pas de token de connexion (utilisateur non connecté ?)');
      return null;
    }
    try {
      return await http
          .post(
        Uri.parse('${ApiService.adminBaseUrl}/auth/fcm_token.php'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Bearer $auth',
        },
        body: jsonEncode(body),
      )
          .timeout(ApiService.timeoutDuration);
    } catch (e) {
      debugPrint('❌ FCM: erreur réseau: $e');
      return null;
    }
  }
}