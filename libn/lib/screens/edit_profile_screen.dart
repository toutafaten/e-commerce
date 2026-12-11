import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/auth_service.dart';
import '../services/http_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditProfileScreen({super.key, required this.userData});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  late TextEditingController _wilayaController;

  String? _selectedGender;
  bool _isLoading = false;

  final List<String> _algerianWilayas = [
    'Adrar', 'Chlef', 'Laghouat', 'Oum El Bouaghi', 'Batna', 'Béjaïa',
    'Biskra', 'Béchar', 'Blida', 'Bouira', 'Tamanrasset', 'Tébessa',
    'Tlemcen', 'Tiaret', 'Tizi Ouzou', 'Alger', 'Djelfa', 'Jijel',
    'Sétif', 'Saïda', 'Skikda', 'Sidi Bel Abbès', 'Annaba', 'Guelma',
    'Constantine', 'Médéa', 'Mostaganem', 'M\'Sila', 'Mascara', 'Ouargla',
    'Oran', 'El Bayadh', 'Illizi', 'Bordj Bou Arréridj', 'Boumerdès',
    'El Tarf', 'Tindouf', 'Tissemsilt', 'El Oued', 'Khenchela', 'Souk Ahras',
    'Tipaza', 'Mila', 'Aïn Defla', 'Naâma', 'Aïn Témouchent', 'Ghardaïa',
    'Relizane', 'Timimoun', 'Bordj Badji Mokhtar', 'Ouled Djellal',
    'Béni Abbès', 'In Salah', 'In Guezzam', 'Touggourt', 'Djanet',
    'El M\'Ghair', 'El Meniaa'
  ];

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.userData['firstName'] ?? '');
    _lastNameController = TextEditingController(text: widget.userData['lastName'] ?? '');
    _phoneController = TextEditingController(text: widget.userData['phone'] ?? '');
    _wilayaController = TextEditingController(text: widget.userData['wilaya'] ?? '');

    // Gérer le genre
    final gender = widget.userData['gender']?.toString().toLowerCase();
    if (gender == 'male') {
      _selectedGender = 'male';
    } else if (gender == 'female') {
      _selectedGender = 'female';
    } else {
      _selectedGender = 'other';
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _wilayaController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = await _authService.getCurrentUser();
      if (user == null) {
        _showErrorSnackBar('User not found');
        setState(() => _isLoading = false);
        return;
      }

      // Préparer les données à envoyer
      final updateData = {
        'first_name': _firstNameController.text.trim(),
        'last_name': _lastNameController.text.trim(),
        'wilaya': _wilayaController.text.trim(),
        'gender': _selectedGender,
      };

      print('📤 Sending update data: $updateData');

      // Appel à l'API via profile.php
      final response = await HttpService.updateProfile(user['id'], updateData);

      print('📥 Update response: $response');

      if (response['success'] == true) {
        // Mettre à jour les données locales
        final updatedUserData = response['data'];
        await _authService.updateUser(updatedUserData);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                Provider.of<LanguageProvider>(context, listen: false)
                    .getText('Profile updated successfully', 'تم تحديث الملف الشخصي بنجاح'),
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Retourner true pour indiquer la mise à jour
        }
      } else {
        _showErrorSnackBar(response['message'] ?? 'Update failed');
      }
    } catch (e) {
      print('❌ Update error: $e');
      _showErrorSnackBar('Error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Directionality(
      textDirection: languageProvider.textDirection,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: const Color(0xFF1E88E5),
          elevation: 0,
          title: Text(
            languageProvider.getText('Edit Profile', 'تعديل الملف الشخصي'),
            style: const TextStyle(
              color: Colors.black,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // Photo de profil (non éditable pour l'instant)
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
                        child: const Icon(
                          Icons.person,
                          size: 60,
                          color: Color(0xFF1E88E5),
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
                            border: Border.all(color: Colors.white, width: 2),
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

                const SizedBox(height: 32),

                // Prénom
                _buildTextField(
                  controller: _firstNameController,
                  label: languageProvider.getText('First Name', 'الاسم الأول'),
                  icon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return languageProvider.getText(
                        'Please enter your first name',
                        'الرجاء إدخال الاسم الأول',
                      );
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Nom
                _buildTextField(
                  controller: _lastNameController,
                  label: languageProvider.getText('Last Name', 'اسم العائلة'),
                  icon: Icons.person_outline,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return languageProvider.getText(
                        'Please enter your last name',
                        'الرجاء إدخال اسم العائلة',
                      );
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // Téléphone (lecture seule)
                _buildTextField(
                  controller: _phoneController,
                  label: languageProvider.getText('Phone', 'الهاتف'),
                  icon: Icons.phone_outlined,
                  enabled: false,
                ),

                const SizedBox(height: 16),

                // Genre
                _buildGenderDropdown(languageProvider),

                const SizedBox(height: 16),

                // Wilaya
                _buildWilayaDropdown(languageProvider),

                const SizedBox(height: 32),

                // Bouton de sauvegarde
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _updateProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E88E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.grey[300],
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                        : Text(
                      languageProvider.getText('Save Changes', 'حفظ التغييرات'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: const Color(0xFF1E88E5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey[300]!),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF1E88E5), width: 2),
        ),
        filled: true,
        fillColor: enabled ? Colors.grey[50] : Colors.grey[200],
      ),
    );
  }

  Widget _buildGenderDropdown(LanguageProvider languageProvider) {
    return DropdownButtonFormField<String>(
      value: _selectedGender,
      decoration: InputDecoration(
        labelText: languageProvider.getText('Gender', 'الجنس'),
        prefixIcon: const Icon(Icons.wc, color: Color(0xFF1E88E5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      items: [
        DropdownMenuItem(
          value: 'male',
          child: Text(languageProvider.getText('Male', 'ذكر')),
        ),
        DropdownMenuItem(
          value: 'female',
          child: Text(languageProvider.getText('Female', 'أنثى')),
        ),
        DropdownMenuItem(
          value: 'other',
          child: Text(languageProvider.getText('Other', 'آخر')),
        ),
      ],
      onChanged: (value) {
        setState(() => _selectedGender = value);
      },
    );
  }

  Widget _buildWilayaDropdown(LanguageProvider languageProvider) {
    return DropdownButtonFormField<String>(
      value: _algerianWilayas.contains(_wilayaController.text)
          ? _wilayaController.text
          : null,
      decoration: InputDecoration(
        labelText: languageProvider.getText('Wilaya', 'الولاية'),
        prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFF1E88E5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        filled: true,
        fillColor: Colors.grey[50],
      ),
      items: _algerianWilayas.map((wilaya) {
        return DropdownMenuItem(
          value: wilaya,
          child: Text(wilaya),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          _wilayaController.text = value;
        }
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return languageProvider.getText(
            'Please select a wilaya',
            'الرجاء اختيار الولاية',
          );
        }
        return null;
      },
    );
  }
}