class CartItemModel {
  final String productId;
  final String nameEn;
  final String nameAr;
  final String categoryNameEn;
  final String categoryNameAr;
  final double price;
  int quantity;
  final int unit;
  final String image; // ✅ Maintenant c'est une URL complète

  CartItemModel({
    required this.productId,
    required this.nameEn,
    required this.nameAr,
    required this.categoryNameEn,
    required this.categoryNameAr,
    required this.price,
    required this.quantity,
    required this.unit,
    required this.image,
  });

  // ✅ Vérifier si l'image est une URL valide
  bool get hasValidImage {
    return image.isNotEmpty &&
        (image.startsWith('http://') || image.startsWith('https://'));
  }

  // ✅ Obtenir l'URL de l'image (déjà complète)
  String get imageUrl => image;

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'nameEn': nameEn,
      'nameAr': nameAr,
      'categoryNameEn': categoryNameEn,
      'categoryNameAr': categoryNameAr,
      'price': price,
      'quantity': quantity,
      'unit': unit,
      'image': image, // ✅ Sauvegarde l'URL telle quelle
    };
  }

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      productId: map['productId'] ?? '',
      nameEn: map['nameEn'] ?? '',
      nameAr: map['nameAr'] ?? '',
      categoryNameEn: map['categoryNameEn'] ?? '',
      categoryNameAr: map['categoryNameAr'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] ?? 1,
      unit: map['unit'] ?? 1,
      image: map['image'] ?? '', // ✅ Récupère l'URL
    );
  }

  // ✅ Calculer le prix total pour cet item
  double get totalPrice {
    return unit * quantity * price;
  }

  // ✅ Calculer le nombre total d'unités
  int get totalUnits {
    return unit * quantity;
  }

  @override
  String toString() {
    return 'CartItemModel(productId: $productId, nameAr: $nameAr, quantity: $quantity, unit: $unit, price: $price, image: $image)';
  }
}