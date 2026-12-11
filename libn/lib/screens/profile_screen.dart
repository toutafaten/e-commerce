import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/auth_service.dart';
import '../services/http_service.dart';
import '../widgets/custom_bottom_navigation.dart';
import 'user_home_screen.dart';
import 'my_orders_screen.dart';
import 'edit_profile_screen.dart'; // ✅ AJOUT DE L'IMPORT

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  /// ✅ Charger le profil au démarrage
  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Récupérer l'utilisateur depuis SharedPreferences
      final user = await _authService.getCurrentUser();

      if (user == null) {
        setState(() {
          _errorMessage = 'No user found';
          _isLoading = false;
        });
        return;
      }

      print('✅ User loaded from SharedPreferences: ${user['id']}');

      // Optionnel: Récupérer les dernières données depuis l'API
      try {
        final response = await HttpService.getUser(user['id']);
        if (response['success'] == true && response['data'] != null) {
          // Mettre à jour avec les données de l'API
          final apiUserData = response['data'];
          await _authService.updateUser(apiUserData);

          setState(() {
            _userData = apiUserData;
            _isLoading = false;
          });
          print('✅ Profile updated from API');
        } else {
          // Utiliser les données locales si l'API échoue
          setState(() {
            _userData = user;
            _isLoading = false;
          });
        }
      } catch (e) {
        print('⚠️ API error, using local data: $e');
        // Utiliser les données locales
        setState(() {
          _userData = user;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('❌ Error loading profile: $e');
      setState(() {
        _errorMessage = 'Error loading profile: $e';
        _isLoading = false;
      });
    }
  }

  String _getGenderDisplay(LanguageProvider languageProvider) {
    if (_userData == null || _userData!['gender'] == null) {
      return languageProvider.getText('Not specified', 'غير محدد');
    }

    final gender = _userData!['gender'].toString().toLowerCase();

    if (languageProvider.isArabic) {
      switch (gender) {
        case 'male':
          return 'ذكر';
        case 'female':
          return 'أنثى';
        default:
          return 'غير محدد';
      }
    } else {
      switch (gender) {
        case 'male':
          return 'Male';
        case 'female':
          return 'Female';
        default:
          return 'Not specified';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) {
          _navigateToHome();
        }
      },
      child: Directionality(
        textDirection: languageProvider.textDirection,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: const Color(0xFF1E88E5),
            elevation: 0,
            title: Text(
              languageProvider.getText('Profile', 'الملف الشخصي'),
              style: const TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
              onPressed: _navigateToHome,
            ),
          ),
          body: _isLoading
              ? const Center(
            child: CircularProgressIndicator(
              color: Color(0xFF1E88E5),
            ),
          )
              : _userData == null
              ? _buildErrorState(languageProvider)
              : _buildProfileContent(_userData!, languageProvider),
          bottomNavigationBar: const CustomBottomNavigation(currentIndex: 2),
        ),
      ),
    );
  }

  void _navigateToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const UserHomeScreen()),
          (route) => false,
    );
  }

  /// ✅ État d'erreur
  Widget _buildErrorState(LanguageProvider languageProvider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            languageProvider.getText(
              'Unable to load profile',
              'تعذر تحميل الملف الشخصي',
            ),
            style: const TextStyle(
              fontSize: 18,
              color: Colors.grey,
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.red,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadProfile,
            icon: const Icon(Icons.refresh),
            label: Text(
              languageProvider.getText('Retry', 'إعادة المحاولة'),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E88E5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// ✅ Contenu du profil
  Widget _buildProfileContent(
      Map<String, dynamic> userData,
      LanguageProvider languageProvider,
      ) {
    final firstName = userData['firstName'] ?? '';
    final lastName = userData['lastName'] ?? '';
    final fullName = '$firstName $lastName'.trim();
    final phone = userData['phone'] ?? languageProvider.getText('Not specified', 'غير محدد');
    final email = userData['email'] ?? languageProvider.getText('Not specified', 'غير محدد');
    final wilaya = userData['wilaya'] ?? languageProvider.getText('Not specified', 'غير محدد');

    return RefreshIndicator(
      onRefresh: _loadProfile,
      color: const Color(0xFF1E88E5),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // ✅ Photo de profil
              Center(
                child: Stack(
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1E88E5).withOpacity(0.2),
                        border: Border.all(
                          color: const Color(0xFF1E88E5),
                          width: 3,
                        ),
                      ),
                      child: Icon(
                        Icons.person,
                        size: 60,
                        color: const Color(0xFF1E88E5),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ✅ Nom complet
              Text(
                fullName.isNotEmpty ? fullName : languageProvider.getText('User', 'مستخدم'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              // ✅ Email
              Text(
                email,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),

              const SizedBox(height: 32),

              // ✅ Informations du profil
              _buildInfoCard(
                languageProvider,
                Icons.person_outline,
                languageProvider.getText('First Name', 'الاسم الأول'),
                firstName.isNotEmpty ? firstName : languageProvider.getText('Not specified', 'غير محدد'),
              ),

              const SizedBox(height: 16),

              _buildInfoCard(
                languageProvider,
                Icons.person_outline,
                languageProvider.getText('Last Name', 'اسم العائلة'),
                lastName.isNotEmpty ? lastName : languageProvider.getText('Not specified', 'غير محدد'),
              ),

              const SizedBox(height: 16),

              _buildInfoCard(
                languageProvider,
                Icons.phone_outlined,
                languageProvider.getText('Phone', 'الهاتف'),
                phone,
              ),

              const SizedBox(height: 16),

              _buildInfoCard(
                languageProvider,
                Icons.wc,
                languageProvider.getText('Gender', 'الجنس'),
                _getGenderDisplay(languageProvider),
              ),

              const SizedBox(height: 16),

              _buildInfoCard(
                languageProvider,
                Icons.location_on_outlined,
                languageProvider.getText('Wilaya', 'الولاية'),
                wilaya,
              ),

              const SizedBox(height: 32),

              // ✅ Bouton d'édition - MODIFIÉ POUR NAVIGUER VERS EditProfileScreen
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Navigation vers EditProfileScreen
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditProfileScreen(
                          userData: _userData!,
                        ),
                      ),
                    );

                    // Si la modification a réussi (result == true), recharger le profil
                    if (result == true && mounted) {
                      _loadProfile();
                    }
                  },
                  icon: const Icon(Icons.edit),
                  label: Text(
                    languageProvider.getText('Edit Profile', 'تعديل الملف الشخصي'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E88E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ✅ Bouton de déconnexion
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(
                          languageProvider.getText('Logout', 'تسجيل الخروج'),
                        ),
                        content: Text(
                          languageProvider.getText(
                            'Are you sure you want to logout?',
                            'هل أنت متأكد من تسجيل الخروج؟',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(
                              languageProvider.getText('Cancel', 'إلغاء'),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(
                              languageProvider.getText('Logout', 'تسجيل الخروج'),
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && mounted) {
                      await _authService.logout();
                      if (mounted) {
                        Navigator.pushReplacementNamed(context, '/login');
                      }
                    }
                  },
                  icon: const Icon(Icons.logout),
                  label: Text(
                    languageProvider.getText('Logout', 'تسجيل الخروج'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ✅ Carte d'information
  Widget _buildInfoCard(
      LanguageProvider languageProvider,
      IconData icon,
      String label,
      String value,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[200]!,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E88E5).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF1E88E5),
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}