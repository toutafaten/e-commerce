import '../services/api_service.dart';

class ProductModel {
  String? id;
  String nameEn;        // ⬅️ Changé en non-nullable avec défaut
  String nameAr;
  String descriptionEn; // ⬅️ Changé en non-nullable avec défaut
  String descriptionAr; // ⬅️ Changé en non-nullable avec défaut
  double price;
  int quantity;
  int unit;            // ⬅️ Changé de double à int
  String categoryId;   // ⬅️ AJOUTÉ pour compatibilité
  String categoryNameEn; // ⬅️ AJOUTÉ
  String categoryNameAr; // ⬅️ AJOUTÉ
  List<String> images;

  DateTime createdAt;

  ProductModel({
    this.id,
    this.nameEn = '',    // ⬅️ Valeur par défaut
    required this.nameAr,
    this.descriptionEn = '', // ⬅️ Valeur par défaut
    this.descriptionAr = '', // ⬅️ Valeur par défaut
    required this.price,
    required this.quantity,
    required this.unit,
    this.categoryId = '',    // ⬅️ AJOUTÉ avec défaut
    this.categoryNameEn = '', // ⬅️ AJOUTÉ avec défaut
    this.categoryNameAr = '', // ⬅️ AJOUTÉ avec défaut
    required this.images,
    required this.createdAt,
  });

  // ✅ DEPUIS API
  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] as String?,
      nameEn: json['nameEn'] as String? ?? '',
      nameAr: json['nameAr'] as String? ?? '',
      descriptionEn: json['descriptionEn'] as String? ?? '',
      descriptionAr: json['descriptionAr'] as String? ?? '',
      price: _parseDouble(json['price']),
      quantity: _parseInt(json['quantity']),
      unit: _parseInt(json['unit']),              // ⬅️ Changé de _parseDouble à _parseInt
      categoryId: json['categoryId'] as String? ?? '',
      categoryNameEn: json['categoryNameEn'] as String? ?? '',
      categoryNameAr: json['categoryNameAr'] as String? ?? '',
      images: _parseImages(json['images']),
      createdAt: _parseDateTime(json['createdAt']),
    );
  }

  // ✅ HELPERS DE PARSING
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
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static List<String> _parseImages(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      // ✅ Les images viennent déjà avec URLs complètes du serveur
      return value.map((e) => e.toString()).toList();
    }
    return [];
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  // ✅ GETTERS
  String getName(bool isArabic) {
    if (isArabic) {
      return nameAr.isEmpty ? nameEn : nameAr;
    }
    return nameEn.isEmpty ? nameAr : nameEn;
  }

  String getDescription(bool isArabic) {
    if (isArabic) {
      return descriptionAr.isEmpty ? descriptionEn : descriptionAr;
    }
    return descriptionEn.isEmpty ? descriptionAr : descriptionEn;
  }

  String getCategoryName(bool isArabic) {
    if (isArabic) {
      return categoryNameAr.isEmpty ? categoryNameEn : categoryNameAr;
    }
    return categoryNameEn.isEmpty ? categoryNameAr : categoryNameEn;
  }

  // ✅ FONCTIONS POUR LES IMAGES
  /// Obtenir URL d'une image par index (déjà complète depuis le serveur)
  String getImageUrl(int index) {
    if (index >= 0 && index < images.length) {
      // ✅ Les URLs sont déjà complètes depuis le serveur PHP
      return images[index];
    }
    return '';
  }

  /// Obtenir toutes les URLs des images
  List<String> getFullImageUrls() {
    // ✅ Les URLs sont déjà complètes
    return images;
  }

  /// Vérifier si le produit a des images
  bool hasImages() {
    return images.isNotEmpty;
  }

  /// Obtenir la première image URL
  String? getFirstImageUrl() {
    if (hasImages()) {
      return images[0];
    }
    return null;
  }

  /// Obtenir le nombre d'images
  int getImageCount() {
    return images.length;
  }

  // ✅ STOCK
  bool isInStock() {
    return quantity > 0;
  }

  bool isLowStock({int threshold = 10}) {
    return quantity > 0 && quantity < threshold;
  }

  bool isOutOfStock() {
    return quantity == 0;
  }

  String getStockStatus(bool isArabic) {
    if (isOutOfStock()) {
      return isArabic ? 'نفذ من المخزون' : 'Out of Stock';
    } else if (isLowStock()) {
      return isArabic ? 'مخزون منخفض' : 'Low Stock';
    } else {
      return isArabic ? 'متوفر' : 'In Stock';
    }
  }

  double getTotalStockValue() {
    return price * quantity;
  }

  // ✅ PRIX
  String getFormattedPrice({bool showCurrency = true}) {
    String formattedPrice = price.toStringAsFixed(2);
    if (showCurrency) {
      return '$formattedPrice DA';
    }
    return formattedPrice;
  }

  double getPriceWithDiscount(double discountPercent) {
    return price * (1 - discountPercent / 100);
  }

  String getFormattedDiscountedPrice(double discountPercent) {
    final discountedPrice = getPriceWithDiscount(discountPercent);
    return '${discountedPrice.toStringAsFixed(2)} DA';
  }

  // ✅ COPIER
  ProductModel copyWith({
    String? id,
    String? nameEn,
    String? nameAr,
    String? descriptionEn,
    String? descriptionAr,
    double? price,
    int? quantity,
    int? unit,
    String? categoryId,
    String? categoryNameEn,
    String? categoryNameAr,
    List<String>? images,
    DateTime? createdAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      nameEn: nameEn ?? this.nameEn,
      nameAr: nameAr ?? this.nameAr,
      descriptionEn: descriptionEn ?? this.descriptionEn,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      categoryId: categoryId ?? this.categoryId,
      categoryNameEn: categoryNameEn ?? this.categoryNameEn,
      categoryNameAr: categoryNameAr ?? this.categoryNameAr,
      images: images ?? this.images,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ✅ VALIDATION
  bool isValid() {
    return nameAr.isNotEmpty &&
        price >= 0 &&
        quantity >= 0 &&
        unit > 0;
  }

  List<String> getValidationErrors(bool isArabic) {
    List<String> errors = [];

    if (nameAr.isEmpty) {
      errors.add(isArabic ? 'الاسم العربي مطلوب' : 'Arabic name is required');
    }

    if (price < 0) {
      errors.add(isArabic ? 'السعر يجب أن يكون موجب' : 'Price must be positive');
    }

    if (quantity < 0) {
      errors.add(isArabic ? 'الكمية يجب أن تكون موجبة' : 'Quantity must be positive');
    }

    if (unit <= 0) {
      errors.add(isArabic ? 'الوحدة يجب أن تكون أكبر من صفر' : 'Unit must be greater than zero');
    }

    return errors;
  }

  // ✅ RECHERCHE
  bool matchesSearch(String query, bool isArabic) {
    if (query.isEmpty) return true;

    final lowercaseQuery = query.toLowerCase();
    final name = getName(isArabic).toLowerCase();
    final description = getDescription(isArabic).toLowerCase();
    final priceStr = price.toString();

    return name.contains(lowercaseQuery) ||
        description.contains(lowercaseQuery) ||
        priceStr.contains(lowercaseQuery);
  }

  // ✅ DEBUG
  @override
  String toString() {
    return '''
ProductModel(
  id: $id,
  nameAr: $nameAr,
  nameEn: $nameEn,
  price: $price DA,
  quantity: $quantity,
  unit: $unit,
  images: ${images.length} images,
  stock: ${getStockStatus(false)},
  createdAt: ${createdAt.toString().substring(0, 19)},
)''';
  }

  String toShortString() {
    return '$nameAr (${getFormattedPrice()}) - Qty: $quantity';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is ProductModel &&
        other.id == id &&
        other.nameAr == nameAr &&
        other.price == price &&
        other.quantity == quantity;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    nameAr.hashCode ^
    price.hashCode ^
    quantity.hashCode;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nameEn': nameEn,
      'nameAr': nameAr,
      'descriptionEn': descriptionEn,
      'descriptionAr': descriptionAr,
      'price': price,
      'quantity': quantity,
      'unit': unit,
      'categoryId': categoryId,
      'categoryNameEn': categoryNameEn,
      'categoryNameAr': categoryNameAr,
      'images': images,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toMap() {
    return toJson();
  }
}