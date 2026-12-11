import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  String _currentLanguage = 'ar'; // Changé de 'en' à 'ar' pour démarrer en arabe

  String get currentLanguage => _currentLanguage;
  bool get isArabic => _currentLanguage == 'ar';

  // Direction du texte
  TextDirection get textDirection => isArabic ? TextDirection.rtl : TextDirection.ltr;

  // Propriétés pour la localisation
  String get languageCode => _currentLanguage;
  String get countryCode => _currentLanguage == 'ar' ? 'DZ' : 'US';

  // Constructeur avec chargement des préférences
  LanguageProvider() {
    _loadLanguagePreference();
  }

  // Charger les préférences sauvegardées
  Future<void> _loadLanguagePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Si aucune préférence n'est sauvegardée, reste en arabe ('ar' par défaut)
      _currentLanguage = prefs.getString('language') ?? 'ar';
      notifyListeners();
    } catch (e) {
      print('Erreur lors du chargement des préférences de langue: $e');
      // En cas d'erreur, reste en arabe
      _currentLanguage = 'ar';
    }
  }

  // Sauvegarder les préférences
  Future<void> _saveLanguagePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', _currentLanguage);
    } catch (e) {
      print('Erreur lors de la sauvegarde des préférences de langue: $e');
    }
  }

  // Changer la langue avec sauvegarde
  Future<void> changeLanguage(String language) async {
    if (_currentLanguage != language) {
      _currentLanguage = language;
      await _saveLanguagePreference();
      notifyListeners();
    }
  }

  // Basculer entre les langues
  Future<void> toggleLanguage() async {
    String newLanguage = _currentLanguage == 'ar' ? 'en' : 'ar';
    await changeLanguage(newLanguage);
  }

  // Dictionnaire de traductions étendu
  final Map<String, Map<String, String>> _translations = {
    'Home': {'en': 'Home', 'ar': 'الرئيسية'},
    'Orders': {'en': 'Orders', 'ar': 'الطلبات'},
    'Profile': {'en': 'Profile', 'ar': 'الملف الشخصي'},
    'Categories': {'en': 'Categories', 'ar': 'الفئات'},
    'Popular Products': {'en': 'Popular Products', 'ar': 'المنتجات الشائعة'},
    'Special Offers': {'en': 'Special Offers', 'ar': 'العروض الخاصة'},
    'View All': {'en': 'View All', 'ar': 'عرض الكل'},
    'View Details': {'en': 'View Details', 'ar': 'عرض التفاصيل'},
    'Search for products...': {'en': 'Search for products...', 'ar': 'البحث عن المنتجات...'},
    'Search Results': {'en': 'Search Results', 'ar': 'نتائج البحث'},
    'Please enter a search term': {'en': 'Please enter a search term', 'ar': 'الرجاء إدخال كلمة البحث'},
    'All Products': {'en': 'All Products', 'ar': 'جميع المنتجات'},
    'No products available': {'en': 'No products available', 'ar': 'لا توجد منتجات متاحة'},
    'Error loading categories': {'en': 'Error loading categories', 'ar': 'خطأ في تحميل الفئات'},
    'No categories found': {'en': 'No categories found', 'ar': 'لم يتم العثور على فئات'},
    'Added to favorites': {'en': 'Added to favorites', 'ar': 'تمت الإضافة إلى المفضلة'},
    'Removed from favorites': {'en': 'Removed from favorites', 'ar': 'تمت الإزالة من المفضلة'},
    'Special Offer': {'en': 'Special Offer', 'ar': 'عرض خاص'},
    'Up to 30% off': {'en': 'Up to 30% off', 'ar': 'خصم يصل إلى 30%'},
    'category_details': {'en': 'Category Details', 'ar': 'تفاصيل الفئة'},
    'add_to_cart': {'en': 'Add to Cart', 'ar': 'إضافة إلى السلة'},
    'added_to_cart': {'en': 'Added to cart', 'ar': 'تمت الإضافة إلى السلة'},
    'currency': {'en': 'DA', 'ar': 'د.ج'},

    // Traductions supplémentaires pour l'interface
    'Language': {'en': 'Language', 'ar': 'اللغة'},
    'Choose Language': {'en': 'Choose Language', 'ar': 'اختر اللغة'},
    'English': {'en': 'English', 'ar': 'إنجليزي'},
    'Arabic': {'en': 'Arabic', 'ar': 'العربية'},
    'Cancel': {'en': 'Cancel', 'ar': 'إلغاء'},
    'Loading...': {'en': 'Loading...', 'ar': 'جاري التحميل...'},
    'Connection Error': {'en': 'Connection Error', 'ar': 'خطأ في الاتصال'},
    'Error:': {'en': 'Error:', 'ar': 'خطأ:'},
    'Retry': {'en': 'Retry', 'ar': 'إعادة المحاولة'},

    // Notifications
    'Notifications': {'en': 'Notifications', 'ar': 'الإشعارات'},
    'Mark all as read': {'en': 'Mark all as read', 'ar': 'تحديد الكل كمقروء'},
    'No notifications yet': {'en': 'No notifications yet', 'ar': 'لا توجد إشعارات بعد'},
    'When you receive notifications, they will appear here': {
      'en': 'When you receive notifications, they will appear here',
      'ar': 'عندما تتلقى إشعارات، ستظهر هنا'
    },
  };

  // Méthode principale pour obtenir le texte traduit
  String getText(String key, [String? fallbackArabic]) {
    // Si la clé existe dans le dictionnaire, utiliser la traduction
    if (_translations.containsKey(key)) {
      return _translations[key]![_currentLanguage] ?? key;
    }

    // Sinon, utiliser l'ancienne méthode avec fallback
    if (fallbackArabic != null) {
      return _currentLanguage == 'ar' ? fallbackArabic : key;
    }

    // Retourner la clé si aucune traduction n'est trouvée
    return key;
  }

  // Méthode pour obtenir le texte selon la langue courante
  String getTextByLanguage(String englishText, String arabicText) {
    return _currentLanguage == 'ar' ? arabicText : englishText;
  }

  // Obtenir le nom de la langue actuelle
  String getCurrentLanguageName() {
    return _currentLanguage == 'ar' ? 'العربية' : 'English';
  }

  // Obtenir le nom de l'autre langue
  String getOtherLanguageName() {
    return _currentLanguage == 'ar' ? 'English' : 'العربية';
  }

  // Réinitialiser aux paramètres par défaut (arabe)
  Future<void> resetToDefault() async {
    await changeLanguage('ar');
  }
}

// Classe pour les traductions des notifications (inchangée)
class NotificationTranslations {
  static const Map<String, Map<String, String>> translations = {
    // Notifications générales
    'Notifications': {
      'en': 'Notifications',
      'ar': 'الإشعارات',
    },
    'Mark all as read': {
      'en': 'Mark all as read',
      'ar': 'تحديد الكل كمقروء',
    },
    'No notifications yet': {
      'en': 'No notifications yet',
      'ar': 'لا توجد إشعارات بعد',
    },
    'When you receive notifications, they will appear here': {
      'en': 'When you receive notifications, they will appear here',
      'ar': 'عندما تتلقى إشعارات، ستظهر هنا',
    },
    'You have \${count} unread notification\${plural}': {
      'en': 'You have \${count} unread notification\${plural}',
      'ar': 'لديك \${count} إشعار\${plural} غير مقروء\${pluralAr}',
    },
    'From: \${name}': {
      'en': 'From: \${name}',
      'ar': 'من: \${name}',
    },

    // Types de messages
    'General': {
      'en': 'General',
      'ar': 'عام',
    },
    'Announcement': {
      'en': 'Announcement',
      'ar': 'إعلان',
    },
    'Promotion': {
      'en': 'Promotion',
      'ar': 'عرض ترويجي',
    },
    'Warning': {
      'en': 'Warning',
      'ar': 'تحذير',
    },
    'Maintenance': {
      'en': 'Maintenance',
      'ar': 'صيانة',
    },
    'Update': {
      'en': 'Update',
      'ar': 'تحديث',
    },

    // Priorités
    'Low': {
      'en': 'Low',
      'ar': 'منخفض',
    },
    'Normal': {
      'en': 'Normal',
      'ar': 'عادي',
    },
    'High': {
      'en': 'High',
      'ar': 'عالي',
    },
    'Urgent': {
      'en': 'Urgent',
      'ar': 'عاجل',
    },

    // Messages d'état
    'Loading notifications...': {
      'en': 'Loading notifications...',
      'ar': 'جاري تحميل الإشعارات...',
    },
    'Error loading notifications': {
      'en': 'Error loading notifications',
      'ar': 'خطأ في تحميل الإشعارات',
    },
    'Notification marked as read': {
      'en': 'Notification marked as read',
      'ar': 'تم تحديد الإشعار كمقروء',
    },
    'All notifications marked as read': {
      'en': 'All notifications marked as read',
      'ar': 'تم تحديد جميع الإشعارات كمقروءة',
    },

    // Temps relatifs
    'just now': {
      'en': 'just now',
      'ar': 'الآن',
    },
    '\${count} minute\${plural} ago': {
      'en': '\${count} minute\${plural} ago',
      'ar': 'منذ \${count} دقيقة\${plural}',
    },
    '\${count} hour\${plural} ago': {
      'en': '\${count} hour\${plural} ago',
      'ar': 'منذ \${count} ساعة\${plural}',
    },
    '\${count} day\${plural} ago': {
      'en': '\${count} day\${plural} ago',
      'ar': 'منذ \${count} يوم\${plural}',
    },

    // Actions
    'Refresh': {
      'en': 'Refresh',
      'ar': 'تحديث',
    },
    'Mark as read': {
      'en': 'Mark as read',
      'ar': 'تحديد كمقروء',
    },
    'View details': {
      'en': 'View details',
      'ar': 'عرض التفاصيل',
    },
    'Close': {
      'en': 'Close',
      'ar': 'إغلاق',
    },

    // Messages d'erreur
    'Failed to load notifications': {
      'en': 'Failed to load notifications',
      'ar': 'فشل في تحميل الإشعارات',
    },
    'Failed to mark as read': {
      'en': 'Failed to mark as read',
      'ar': 'فشل في تحديد كمقروء',
    },
    'Network error': {
      'en': 'Network error',
      'ar': 'خطأ في الشبكة',
    },
    'Try again': {
      'en': 'Try again',
      'ar': 'حاول مرة أخرى',
    },
  };

  // Méthode utilitaire pour obtenir le texte avec gestion des paramètres
  static String getText(String key, String language, {Map<String, dynamic>? params}) {
    String text = translations[key]?[language] ?? key;

    if (params != null) {
      params.forEach((paramKey, paramValue) {
        text = text.replaceAll('\${$paramKey}', paramValue.toString());
      });
    }

    return text;
  }

  // Méthode pour gérer les pluriels en arabe
  static String getPlural(int count, String language) {
    if (language == 'ar') {
      if (count == 1) return '';
      if (count == 2) return 'ان';
      if (count <= 10) return 'ات';
      return 'اً';
    } else {
      return count > 1 ? 's' : '';
    }
  }

  // Méthode pour gérer les pluriels masculins en arabe
  static String getPluralMasculine(int count, String language) {
    if (language == 'ar') {
      if (count == 1) return '';
      if (count == 2) return 'ان';
      if (count <= 10) return 'ة';
      return 'اً';
    } else {
      return count > 1 ? 's' : '';
    }
  }
}