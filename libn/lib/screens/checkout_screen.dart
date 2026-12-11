import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../models/cart_item_model.dart';
import '../providers/cart_provider.dart';
import '../providers/auth_provider.dart';
import '../services/order_service.dart';

class CheckoutScreen extends StatefulWidget {
  // ✅ Optionnels: si fournis (ex: panier géré côté serveur dans CartScreen),
  // ils sont utilisés à la place du CartProvider.
  final List<CartItemModel>? cartItems;
  final double? totalPrice;

  const CheckoutScreen({super.key, this.cartItems, this.totalPrice});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _emailController = TextEditingController();
  final _notesController = TextEditingController();

  // GPS State
  double? _latitude;
  double? _longitude;
  bool _isLocating = false;
  String _locationStatus = '';
  bool _locationConfirmed = false;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _prefillUserData();
  }

  void _prefillUserData() {
    final authProvider = context.read<AuthProvider>();
    final user = authProvider.user;
    if (user != null) {
      _nameController.text = '${user.firstName} ${user.lastName}'.trim();
      _phoneController.text = user.phone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // ============================================================
  // 📍 GPS - Activer la position
  // ============================================================
  Future<void> _activateLocation() async {
    setState(() {
      _isLocating = true;
      _locationStatus = 'جاري تحديد موقعك...';
      _locationConfirmed = false;
    });

    try {
      // 1. Vérifier si le service GPS est activé
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationStatus = 'يرجى تفعيل خدمة الموقع في الإعدادات';
          _isLocating = false;
        });
        _showLocationDialog(
          title: 'الموقع معطّل',
          message: 'يرجى تفعيل GPS من إعدادات الجهاز ثم حاول مجدداً.',
          action: () => Geolocator.openLocationSettings(),
          actionLabel: 'فتح الإعدادات',
        );
        return;
      }

      // 2. Vérifier les permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationStatus = 'تم رفض إذن الموقع';
            _isLocating = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationStatus = 'الموقع محظور — يرجى السماح من الإعدادات';
          _isLocating = false;
        });
        _showLocationDialog(
          title: 'إذن الموقع محظور',
          message: 'يرجى السماح لتطبيق تامر بالوصول إلى موقعك من إعدادات التطبيق.',
          action: () => Geolocator.openAppSettings(),
          actionLabel: 'إعدادات التطبيق',
        );
        return;
      }

      // 3. Obtenir la position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationConfirmed = true;
        _locationStatus =
        'تم تحديد موقعك ✓\n${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
        _isLocating = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ تم تحديد موقعك بنجاح'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      // 🔍 DEBUG TEMPORAIRE: affiche la vraie erreur pour diagnostiquer
      // (à retirer une fois le problème identifié)
      // ignore: avoid_print
      print('❌ Erreur GPS réelle: $e');
      setState(() {
        _locationStatus = 'فشل تحديد الموقع: $e';
        _isLocating = false;
      });
    }
  }

  void _clearLocation() {
    setState(() {
      _latitude = null;
      _longitude = null;
      _locationConfirmed = false;
      _locationStatus = '';
    });
  }

  void _showLocationDialog({
    required String title,
    required String message,
    required VoidCallback action,
    required String actionLabel,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title, style: const TextStyle(fontFamily: 'Cairo')),
        content: Text(message, style: const TextStyle(fontFamily: 'Cairo')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              action();
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ✅ تأكيد الطلب — Submit Order
  // ============================================================
  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final authProvider = context.read<AuthProvider>();

      // ✅ Source du panier: paramètre du widget (panier serveur) ou CartProvider
      final cartProvider = widget.cartItems == null ? context.read<CartProvider>() : null;
      final items = widget.cartItems ?? cartProvider!.cartItems;
      final total = widget.totalPrice ?? cartProvider!.totalPrice;

      final products = items.map((item) => {
        'productId': item.productId,
        'nameEn': item.nameEn,
        'nameAr': item.nameAr,
        'price': item.price,
        'quantity': item.quantity,
        'unit': item.unit,
        'totalPrice': item.price * item.quantity,
      }).toList();

      final result = await OrderService.createOrder(
        userId: authProvider.user?.id ?? '',
        customerName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        email: _emailController.text.trim(),
        notes: _notesController.text.trim(),
        totalPrice: total,
        status: 'pending',
        products: products,
        // 📍 GPS — envoyé seulement si activé
        latitude: _latitude,
        longitude: _longitude,
      );

      if (result['success'] == true) {
        // Si le panier vient du CartProvider, on le vide.
        // Si c'est un panier serveur (cart_screen.dart), c'est cet écran d'origine
        // qui se rechargera depuis le serveur après le retour en arrière.
        cartProvider?.clearCart();
        if (!mounted) return;
        _showSuccessDialog();
      } else {
        _showError(result['message'] ?? 'فشل إرسال الطلب');
      }
    } catch (e) {
      _showError('حدث خطأ، يرجى المحاولة مجدداً');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 72),
            const SizedBox(height: 12),
            const Text(
              'تم تأكيد طلبك!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'سنتواصل معك قريباً',
              style: TextStyle(color: Colors.grey, fontFamily: 'Cairo'),
            ),
            if (_locationConfirmed) ...[
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_on, color: Colors.green, size: 16),
                  SizedBox(width: 4),
                  Text(
                    'تم إرسال موقعك',
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pop(context); // back to cart/home
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E88E5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'العودة للمتجر',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Cairo')),
        backgroundColor: Colors.red,
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final cartProvider = widget.cartItems == null ? context.watch<CartProvider>() : null;
    final cartItems = widget.cartItems ?? cartProvider!.cartItems;
    final totalPrice = widget.totalPrice ?? cartProvider!.totalPrice;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'تأكيد الطلب',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Section: معلومات الطلب ──────────────────────────
            _sectionTitle('معلومات التوصيل', Icons.person),
            const SizedBox(height: 12),

            _buildTextField(
              controller: _nameController,
              label: 'الاسم الكامل',
              icon: Icons.person_outline,
              validator: (v) => v!.isEmpty ? 'الاسم مطلوب' : null,
            ),
            const SizedBox(height: 12),

            _buildTextField(
              controller: _phoneController,
              label: 'رقم الهاتف',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              validator: (v) => v!.isEmpty ? 'رقم الهاتف مطلوب' : null,
            ),
            const SizedBox(height: 12),

            _buildTextField(
              controller: _addressController,
              label: 'العنوان',
              icon: Icons.location_on_outlined,
              validator: (v) => v!.isEmpty ? 'العنوان مطلوب' : null,
            ),
            const SizedBox(height: 12),

            _buildTextField(
              controller: _emailController,
              label: 'البريد الإلكتروني (اختياري)',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),

            _buildTextField(
              controller: _notesController,
              label: 'ملاحظات (اختياري)',
              icon: Icons.notes_outlined,
              maxLines: 3,
            ),

            const SizedBox(height: 24),

            // ── Section: 📍 الموقع الجغرافي ──────────────────────
            _sectionTitle('الموقع الجغرافي', Icons.map_outlined),
            const SizedBox(height: 12),

            _buildLocationSection(),

            const SizedBox(height: 24),

            // ── Section: ملخص الطلب ──────────────────────────────
            _sectionTitle('ملخص الطلب', Icons.shopping_bag_outlined),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ...cartItems.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.nameAr,
                            style: const TextStyle(fontFamily: 'Cairo'),
                          ),
                        ),
                        Text(
                          '× ${item.quantity}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${(item.price * item.quantity).toStringAsFixed(0)} دج',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  )),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'المجموع',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${totalPrice.toStringAsFixed(0)} دج',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF1E88E5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Button: تأكيد الطلب ──────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitOrder,
                icon: _isSubmitting
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _isSubmitting ? 'جاري الإرسال...' : 'تأكيد الطلب',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // 📍 Widget Section Localisation
  // ============================================================
  Widget _buildLocationSection() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _locationConfirmed
              ? Colors.green.shade300
              : Colors.grey.shade300,
          width: 1.5,
        ),
        color: _locationConfirmed
            ? Colors.green.shade50
            : Colors.grey.shade50,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _locationConfirmed
                    ? Icons.location_on
                    : Icons.location_off_outlined,
                color: _locationConfirmed ? Colors.green : Colors.grey,
                size: 22,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _locationConfirmed
                      ? 'تم تحديد موقعك بنجاح ✓'
                      : 'مشاركة موقعك لتسهيل التوصيل (اختياري)',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.w600,
                    color: _locationConfirmed
                        ? Colors.green.shade700
                        : Colors.grey.shade700,
                  ),
                ),
              ),
            ],
          ),

          // Afficher les coordonnées si confirmées
          if (_locationConfirmed && _latitude != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.gps_fixed, size: 14, color: Colors.green),
                  const SizedBox(width: 6),
                  Text(
                    'Lat: ${_latitude!.toStringAsFixed(5)}  |  Lng: ${_longitude!.toStringAsFixed(5)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.green,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Message de statut (erreur ou chargement)
          if (_locationStatus.isNotEmpty && !_locationConfirmed) ...[
            const SizedBox(height: 8),
            Text(
              _locationStatus,
              style: TextStyle(
                fontSize: 12,
                color: _locationStatus.contains('فشل') ||
                    _locationStatus.contains('رفض') ||
                    _locationStatus.contains('محظور')
                    ? Colors.red
                    : Colors.blue.shade700,
                fontFamily: 'Cairo',
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Boutons
          Row(
            children: [
              // Bouton: تحديد الموقع
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLocating ? null : _activateLocation,
                  icon: _isLocating
                      ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.my_location, size: 18),
                  label: Text(
                    _isLocating
                        ? 'جاري التحديد...'
                        : _locationConfirmed
                        ? 'تحديث الموقع'
                        : 'تحديد موقعي',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _locationConfirmed
                        ? Colors.green
                        : const Color(0xFF1E88E5),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),

              // Bouton: إلغاء الموقع (si confirmé)
              if (_locationConfirmed) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _clearLocation,
                  icon: const Icon(Icons.close, size: 16, color: Colors.red),
                  label: const Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: Colors.red,
                      fontSize: 13,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Helpers UI
  // ============================================================
  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF1E88E5), size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      textDirection: TextDirection.rtl,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(fontFamily: 'Cairo'),
        prefixIcon: Icon(icon, color: const Color(0xFF1E88E5)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF1E88E5), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}