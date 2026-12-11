class CategoryModel {
  String? id;
  String nameEn;
  String nameAr;
  String imageBase64;
  DateTime createdAt;


  CategoryModel({
    this.id,
    required this.nameEn,
    required this.nameAr,
    required this.imageBase64,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'nameEn': nameEn,
      'nameAr': nameAr,
      'imageBase64': imageBase64,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CategoryModel.fromFirestore(Map<String, dynamic> data, String id) {
    return CategoryModel(
      id: id,
      nameEn: data['nameEn'] ?? '',
      nameAr: data['nameAr'] ?? '',
      imageBase64: data['imageBase64'] ?? '',
      createdAt: DateTime.parse(data['createdAt']),
    );
  }

  String getName(bool isArabic) {
    return isArabic ? nameAr : nameEn;
  }
}