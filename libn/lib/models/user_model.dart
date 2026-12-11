class UserModel {
  final String id;
  final String firstName;
  final String lastName;
  final String fullName;
  final String phone;
  final String gender;
  final String genderDisplay; // Genre en arabe pour l'affichage
  final String wilaya;
  final String? profileImage;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.phone,
    required this.gender,
    required this.genderDisplay,
    required this.wilaya,
    this.profileImage,
    required this.createdAt,
    required this.updatedAt,
  });

  /// ✅ Créer UserModel à partir de JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    print('🔄 Parsing UserModel from JSON: $json');

    // ✅ Gérer le nom complet
    String fullName = json['fullName'] ??
        json['name'] ??
        '${json['firstName'] ?? ''} ${json['lastName'] ?? ''}'.trim();

    // ✅ Gérer le genre (anglais et arabe)
    String gender = json['gender'] ?? 'other';
    String genderDisplay = json['genderDisplay'] ?? json['gender'] ?? 'آخر';

    // Si on a seulement le genre en anglais, convertir en arabe
    if (json['genderDisplay'] == null) {
      if (gender == 'male') {
        genderDisplay = 'ذكر';
      } else if (gender == 'female') {
        genderDisplay = 'أنثى';
      } else {
        genderDisplay = 'آخر';
      }
    }

    // ✅ Parser les dates
    DateTime createdAt;
    try {
      createdAt = json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now();
    } catch (e) {
      print('⚠️ Error parsing createdAt: $e');
      createdAt = DateTime.now();
    }

    DateTime updatedAt;
    try {
      updatedAt = json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : DateTime.now();
    } catch (e) {
      print('⚠️ Error parsing updatedAt: $e');
      updatedAt = DateTime.now();
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      fullName: fullName,
      phone: json['phone']?.toString() ?? '',
      gender: gender,
      genderDisplay: genderDisplay,
      wilaya: json['wilaya']?.toString() ?? '',
      profileImage: json['profileImage']?.toString(),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  /// ✅ Convertir UserModel en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'fullName': fullName,
      'phone': phone,
      'gender': gender,
      'genderDisplay': genderDisplay,
      'wilaya': wilaya,
      'profileImage': profileImage,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// ✅ Getter pour le genre en arabe (alias pour compatibilité)
  String get genderInArabic => genderDisplay;

  /// ✅ Copier avec modifications
  UserModel copyWith({
    String? id,
    String? firstName,
    String? lastName,
    String? fullName,
    String? phone,
    String? gender,
    String? genderDisplay,
    String? wilaya,
    String? profileImage,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      gender: gender ?? this.gender,
      genderDisplay: genderDisplay ?? this.genderDisplay,
      wilaya: wilaya ?? this.wilaya,
      profileImage: profileImage ?? this.profileImage,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() {
    return 'UserModel{id: $id, fullName: $fullName, phone: $phone, wilaya: $wilaya}';
  }
}