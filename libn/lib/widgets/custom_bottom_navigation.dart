import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../screens/user_home_screen.dart';
import '../screens/my_orders_screen.dart';
import '../screens/profile_screen.dart';

class CustomBottomNavigation extends StatelessWidget {
  final int currentIndex;

  const CustomBottomNavigation({
    Key? key,
    required this.currentIndex,
  }) : super(key: key);

  void _onItemTapped(BuildContext context, int index) {
    // Si on clique sur l'onglet actuel, ne rien faire
    if (index == currentIndex) return;

    // Navigation selon l'index
    switch (index) {
      case 0: // Home
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const UserHomeScreen()),
              (route) => false,
        );
        break;
      case 1: // Orders
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const MyOrdersScreen()),
              (route) => false,
        );
        break;
      case 2: // Profile
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
              (route) => false,
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return BottomNavigationBar(
      currentIndex: currentIndex,
      onTap: (index) => _onItemTapped(context, index),
      type: BottomNavigationBarType.fixed,
      selectedItemColor: const Color(0xFF1E88E5),
      unselectedItemColor: Colors.grey,
      backgroundColor: Colors.white,
      elevation: 8,
      items: [
        BottomNavigationBarItem(
          icon: const Icon(Icons.home),
          label: languageProvider.getText('Home', 'الرئيسية'),
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.shopping_bag),
          label: languageProvider.getText('Orders', 'الطلبات'),
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.person),
          label: languageProvider.getText('Profile', 'الملف الشخصي'),
        ),
      ],
    );
  }
}