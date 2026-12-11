import 'package:flutter/foundation.dart';

class Order {
  final String id;
  final String customerName;
  final String phone;
  final String address;
  final String email;
  final List<OrderProduct> products;
  final double totalPrice;
  final String status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? notes;

  Order({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.address,
    this.email = '',
    required this.products,
    required this.totalPrice,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.notes,
  });

  // ✅ Conversion vers JSON avec URL
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerName': customerName,
      'phone': phone,
      'address': address,
      'email': email,
      'products': products.map((product) => product.toJson()).toList(),
      'totalPrice': totalPrice,
      'status': status,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt?.millisecondsSinceEpoch,
      'notes': notes,
    };
  }

  // ✅ Création depuis JSON avec URL
  factory Order.fromJson(Map<String, dynamic> json) {
    try {
      // Gestion des dates
      DateTime parseDate(dynamic dateField) {
        if (dateField == null) return DateTime.now();
        if (dateField is int) return DateTime.fromMillisecondsSinceEpoch(dateField);
        if (dateField is String) return DateTime.tryParse(dateField) ?? DateTime.now();
        if (dateField is DateTime) return dateField;
        return DateTime.now();
      }

      // ✅ Gestion des produits avec URL
      List<OrderProduct> parseProducts(List<dynamic>? productsJson) {
        if (productsJson == null) return [];
        return productsJson.map((productJson) {
          return OrderProduct.fromJson(productJson);
        }).toList();
      }

      return Order(
        id: json['id'] ?? '',
        customerName: json['customerName'] ?? json['name'] ?? 'Unknown Customer',
        phone: json['phone'] ?? '',
        address: json['address'] ?? '',
        email: json['email'] ?? '',
        products: parseProducts(json['products'] as List<dynamic>?),
        totalPrice: _parseDouble(json['totalPrice'] ?? json['totalAmount'] ?? 0),
        status: json['status'] ?? 'pending',
        createdAt: parseDate(json['createdAt']),
        updatedAt: json['updatedAt'] != null ? parseDate(json['updatedAt']) : null,
        notes: json['notes'],
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error parsing Order from JSON: $e');
        print('JSON data: $json');
      }
      rethrow;
    }
  }

  // Méthode pour créer une copie avec des valeurs modifiées
  Order copyWith({
    String? id,
    String? customerName,
    String? phone,
    String? address,
    String? email,
    List<OrderProduct>? products,
    double? totalPrice,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notes,
  }) {
    return Order(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      email: email ?? this.email,
      products: products ?? this.products,
      totalPrice: totalPrice ?? this.totalPrice,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  String toString() {
    return 'Order(id: $id, customer: $customerName, total: $totalPrice, status: $status, products: ${products.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Order && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

// ✅ OrderProduct avec URL au lieu de base64
class OrderProduct {
  final String productId;
  final String nameEn;
  final String nameAr;
  final double price;
  final int quantity;
  final int unit; // ✅ Changé de double à int
  final String imageUrl; // ✅ URL au lieu de base64
  final double totalPrice;

  OrderProduct({
    required this.productId,
    required this.nameEn,
    required this.nameAr,
    required this.price,
    required this.quantity,
    required this.unit,
    required this.imageUrl, // ✅ URL
    required this.totalPrice,
  });

  // ✅ Conversion vers JSON avec URL
  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'nameEn': nameEn,
      'nameAr': nameAr,
      'price': price,
      'quantity': quantity,
      'unit': unit,
      'imageUrl': imageUrl, // ✅ Sauvegarder URL
      'totalPrice': totalPrice,
    };
  }

  // ✅ Création depuis JSON avec URL
  factory OrderProduct.fromJson(Map<String, dynamic> json) {
    try {
      return OrderProduct(
        productId: json['productId'] ?? '',
        nameEn: json['nameEn'] ?? 'Unknown Product',
        nameAr: json['nameAr'] ?? 'منتج غير معروف',
        price: _parseDouble(json['price'] ?? json['priceAtPurchase'] ?? 0),
        quantity: _parseInt(json['quantity'] ?? 1),
        unit: _parseInt(json['unit'] ?? 1),
        // ✅ Support à la fois 'imageUrl' et 'image' pour compatibilité
        imageUrl: json['imageUrl'] ?? json['image'] ?? '',
        totalPrice: _parseDouble(json['totalPrice'] ?? json['itemTotal'] ?? 0),
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error parsing OrderProduct from JSON: $e');
        print('Product JSON data: $json');
      }
      rethrow;
    }
  }

  // Méthode pour créer une copie avec des valeurs modifiées
  OrderProduct copyWith({
    String? productId,
    String? nameEn,
    String? nameAr,
    double? price,
    int? quantity,
    int? unit,
    String? imageUrl,
    double? totalPrice,
  }) {
    return OrderProduct(
      productId: productId ?? this.productId,
      nameEn: nameEn ?? this.nameEn,
      nameAr: nameAr ?? this.nameAr,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      imageUrl: imageUrl ?? this.imageUrl,
      totalPrice: totalPrice ?? this.totalPrice,
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  // ✅ Vérifier si l'URL d'image est valide
  bool hasValidImage() {
    return imageUrl.isNotEmpty &&
        (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'));
  }

  @override
  String toString() {
    return 'OrderProduct(nameEn: $nameEn, quantity: $quantity, total: $totalPrice, hasImage: ${hasValidImage()})';
  }
}