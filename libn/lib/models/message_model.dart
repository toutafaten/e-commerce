class MessageModel {
  final String id;
  final String title;
  final String content;
  final String titleAr;
  final String contentAr;
  final String senderName;
  final String senderEmail;
  final DateTime timestamp;
  final MessageType type;
  final List<String> targetUsers; // Si vide, le message est pour tous les utilisateurs
  final MessagePriority priority;
  final bool isActive;
  final bool isRead; // ✅ Champ isRead bien présent

  MessageModel({
    required this.id,
    required this.title,
    required this.content,
    required this.titleAr,
    required this.contentAr,
    required this.senderName,
    required this.senderEmail,
    required this.timestamp,
    required this.type,
    this.targetUsers = const [],
    this.priority = MessagePriority.normal,
    this.isActive = true,
    this.isRead = false, // ✅ Valeur par défaut false
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      titleAr: json['titleAr'] ?? json['title'] ?? '', // Fallback vers title si titleAr est null
      contentAr: json['contentAr'] ?? json['content'] ?? '', // Fallback vers content si contentAr est null
      senderName: json['senderName'] ?? '',
      senderEmail: json['senderEmail'] ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(json['timestamp'])
          : DateTime.now(),
      type: MessageType.values.firstWhere(
            (e) => e.toString() == 'MessageType.${json['type']}',
        orElse: () => MessageType.general,
      ),
      targetUsers: json['targetUsers'] != null
          ? List<String>.from(json['targetUsers'])
          : [],
      priority: MessagePriority.values.firstWhere(
            (e) => e.toString() == 'MessagePriority.${json['priority']}',
        orElse: () => MessagePriority.normal,
      ),
      isActive: json['isActive'] is bool ? json['isActive'] : true,
      isRead: json['isRead'] is bool ? json['isRead'] : false, // Vérification stricte du type
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'titleAr': titleAr,
      'contentAr': contentAr,
      'senderName': senderName,
      'senderEmail': senderEmail,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'type': type.toString().split('.').last,
      'targetUsers': targetUsers,
      'priority': priority.toString().split('.').last,
      'isActive': isActive,
      'isRead': isRead, // Sérialisation du champ isRead
    };
  }

  MessageModel copyWith({
    String? id,
    String? title,
    String? content,
    String? titleAr,
    String? contentAr,
    String? senderName,
    String? senderEmail,
    DateTime? timestamp,
    MessageType? type,
    List<String>? targetUsers,
    MessagePriority? priority,
    bool? isActive,
    bool? isRead, // Ajout du paramètre isRead dans copyWith
  }) {
    return MessageModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      titleAr: titleAr ?? this.titleAr,
      contentAr: contentAr ?? this.contentAr,
      senderName: senderName ?? this.senderName,
      senderEmail: senderEmail ?? this.senderEmail,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      targetUsers: targetUsers ?? this.targetUsers,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      isRead: isRead ?? this.isRead,
    );
  }
}

enum MessageType {
  general,
  announcement,
  promotion,
  warning,
  maintenance,
  update,
}

enum MessagePriority {
  low,
  normal,
  high,
  urgent,
}