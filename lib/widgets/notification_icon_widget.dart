// lib/widgets/notification_icon_widget.dart

import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class NotificationIconWidget extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isSmallScreen;
  final Color iconColor;
  final Color badgeColor;
  final double iconSize;

  const NotificationIconWidget({
    Key? key,
    required this.onPressed,
    this.isSmallScreen = false,
    this.iconColor = Colors.white,
    this.badgeColor = Colors.red,
    double? iconSize,
  }) : iconSize = iconSize ?? (isSmallScreen ? 20 : 24),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    final NotificationService notificationService = NotificationService();

    return StreamBuilder<int>(
      stream: notificationService.getUnreadNotificationsCountStream(),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return Stack(
          children: [
            IconButton(
              icon: Icon(
                Icons.notifications,
                color: iconColor,
                size: iconSize,
              ),
              onPressed: () async {
                // Marquer les messages comme lus quand on clique sur l'icône
                if (unreadCount > 0) {
                  try {
                    await notificationService.markAllMessagesAsRead();
                    print('Messages marqués comme lus après clic sur l\'icône');
                  } catch (e) {
                    print('Erreur lors du marquage: $e');
                  }
                }
                onPressed();
              },
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// Widget alternatif avec gestion d'état interne (sans StreamBuilder)
class NotificationIconStateful extends StatefulWidget {
  final VoidCallback onPressed;
  final bool isSmallScreen;
  final Color iconColor;
  final Color badgeColor;
  final bool markAsReadOnClick; // Nouveau paramètre pour contrôler le marquage

  const NotificationIconStateful({
    Key? key,
    required this.onPressed,
    this.isSmallScreen = false,
    this.iconColor = Colors.white,
    this.badgeColor = Colors.red,
    this.markAsReadOnClick = true, // Par défaut, marquer comme lu
  }) : super(key: key);

  @override
  _NotificationIconStatefulState createState() => _NotificationIconStatefulState();
}

class _NotificationIconStatefulState extends State<NotificationIconStateful> {
  final NotificationService _notificationService = NotificationService();
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotificationCount();
  }

  Future<void> _loadNotificationCount() async {
    final count = await _notificationService.getUnreadNotificationsCount();
    if (mounted) {
      setState(() {
        _unreadCount = count;
      });
    }
  }

  // Méthode publique pour forcer la mise à jour
  void refreshCount() {
    _loadNotificationCount();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          icon: Icon(
            Icons.notifications,
            color: widget.iconColor,
            size: widget.isSmallScreen ? 20 : 24,
          ),
          onPressed: () async {
            // Marquer les messages comme lus quand on clique sur l'icône (si activé)
            if (widget.markAsReadOnClick && _unreadCount > 0) {
              try {
                await _notificationService.markAllMessagesAsRead();
                print('Messages marqués comme lus après clic sur l\'icône');
                // Mettre à jour le compteur immédiatement
                setState(() {
                  _unreadCount = 0;
                });
              } catch (e) {
                print('Erreur lors du marquage: $e');
              }
            }
            widget.onPressed();
          },
        ),
        if (_unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: widget.badgeColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                _unreadCount > 99 ? '99+' : '$_unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

// Widget d'icône avec Stream pour une mise à jour en temps réel
class NotificationIconWithStream extends StatelessWidget {
  final VoidCallback onPressed;
  final bool isSmallScreen;
  final Color iconColor;
  final Color badgeColor;
  final double iconSize;
  final bool markAsReadOnClick;

  const NotificationIconWithStream({
    Key? key,
    required this.onPressed,
    this.isSmallScreen = false,
    this.iconColor = Colors.white,
    this.badgeColor = Colors.red,
    double? iconSize,
    this.markAsReadOnClick = true,
  }) : iconSize = iconSize ?? (isSmallScreen ? 20 : 24),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    final NotificationService notificationService = NotificationService();

    return StreamBuilder<int>(
      stream: notificationService.getUnreadNotificationsCountStream(),
      builder: (context, snapshot) {
        // Afficher un indicateur de chargement pendant la première récupération
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return Stack(
            children: [
              IconButton(
                icon: Icon(
                  Icons.notifications,
                  color: iconColor,
                  size: iconSize,
                ),
                onPressed: onPressed,
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(badgeColor),
                  ),
                ),
              ),
            ],
          );
        }

        final unreadCount = snapshot.data ?? 0;

        return Stack(
          children: [
            IconButton(
              icon: Icon(
                Icons.notifications,
                color: iconColor,
                size: iconSize,
              ),
              onPressed: () async {
                // Marquer les messages comme lus quand on clique sur l'icône (si activé)
                if (markAsReadOnClick && unreadCount > 0) {
                  try {
                    await notificationService.markAllMessagesAsRead();
                    print('Messages marqués comme lus après clic sur l\'icône');
                  } catch (e) {
                    print('Erreur lors du marquage: $e');
                  }
                }
                onPressed();
              },
            ),
            if (unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: AnimatedContainer(
                  duration: Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: badgeColor.withOpacity(0.3),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  } }