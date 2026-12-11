/// Configuration centralisée de l'application
class AppConfig {
  // ⚙️ Configuration du serveur
  static const String serverBase = 'http://192.168.1.7';

  // ⚙️ URLs de base
  static const String flutterApiBase = '$serverBase/flutter_api';
  static const String adminApiBase = '$serverBase/admin_api';

  // ⚙️ Endpoints API Flutter
  static const String authEndpoint = '$flutterApiBase/auth.php';
  static const String userEndpoint = '$flutterApiBase/user.php';
  static const String uploadEndpoint = '$flutterApiBase/upload.php';
  static const String productsEndpoint = '$flutterApiBase/products.php';
  static const String categoriesEndpoint = '$flutterApiBase/categories.php';
  static const String ordersEndpoint = '$flutterApiBase/orders.php';

  // ⚙️ Chemins des images
  static const String productsImagesPath = '$adminApiBase/uploads/products/';
  static const String categoriesImagesPath = '$adminApiBase/uploads/categories/';
  static const String usersImagesPath = '$adminApiBase/uploads/users/';

  // ⚙️ Configuration du cache
  static const Duration imageCacheDuration = Duration(days: 7);
  static const int maxCacheSize = 100; // en MB

  // ⚙️ Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 2);

  // ⚙️ Pagination
  static const int productsPerPage = 20;
  static const int ordersPerPage = 15;

  // ⚙️ Méthodes utilitaires

  /// Obtenir l'URL complète d'une image produit
  static String getProductImageUrl(String imagePath) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }
    return '$productsImagesPath$imagePath';
  }

  /// Obtenir l'URL complète d'une image catégorie
  static String getCategoryImageUrl(String imagePath) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }
    return '$categoriesImagesPath$imagePath';
  }

  /// Obtenir l'URL complète d'une image utilisateur
  static String getUserImageUrl(String imagePath) {
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }
    return '$usersImagesPath$imagePath';
  }

  /// Mode debug
  static const bool isDebugMode = true;

  /// Logs
  static void log(String message) {
    if (isDebugMode) {
      print('🔧 [AppConfig] $message');
    }
  }
}