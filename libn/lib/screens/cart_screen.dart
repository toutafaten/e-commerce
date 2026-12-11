import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/cart_item_model.dart';
import '../providers/language_provider.dart';
import '../services/http_service.dart';
import '../services/auth_service.dart';
import '../widgets/custom_bottom_navigation.dart';
import '../screens/checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({Key? key}) : super(key: key);

  @override
  _CartScreenState createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final AuthService _authService = AuthService();
  bool _isLoading = false;
  bool _isInitialLoading = true;
  List<CartItemModel> _cartItems = [];
  String? _userId;

  Map<String, TextEditingController> _quantityControllers = {};
  Map<String, int> _availableStock = {};

  @override
  void initState() {
    super.initState();
    _loadCartItems();
  }

  @override
  void dispose() {
    _quantityControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  Future<void> _loadCartItems() async {
    try {
      final user = await _authService.getCurrentUser();

      if (user == null) {
        setState(() {
          _isInitialLoading = false;
        });
        return;
      }

      setState(() {
        _userId = user['id'];
      });

      final response = await HttpService.getCart(_userId!);

      if (response['success'] == true && response['data'] != null) {
        final cartItemsData = List<Map<String, dynamic>>.from(response['data']);

        List<CartItemModel> cartItems = [];

        for (var itemData in cartItemsData) {
          // Créer le CartItemModel
          CartItemModel item = CartItemModel(
            productId: itemData['productId'] ?? itemData['product_id'] ?? '',
            nameEn: itemData['nameEn'] ?? '',
            nameAr: itemData['nameAr'] ?? '',
            categoryNameEn: itemData['categoryNameEn'] ?? '',
            categoryNameAr: itemData['categoryNameAr'] ?? '',
            price: _parseDouble(itemData['price']),
            quantity: _parseInt(itemData['quantity']),
            unit: _parseInt(itemData['unit']),
            image: itemData['image'] ?? '',
          );

          cartItems.add(item);

          // Initialiser le controller de quantité
          if (!_quantityControllers.containsKey(item.productId)) {
            _quantityControllers[item.productId] =
                TextEditingController(text: item.quantity.toString());
          }

          // ✅ CORRECTION : Utiliser availableStock du serveur
          // Le serveur calcule déjà : stockInDatabase - quantityInCart
          int availableStockFromServer = _parseInt(itemData['availableStock']);

          // Le stock total disponible pour ce produit =
          // ce qui est déjà dans le panier + ce qui reste en stock
          _availableStock[item.productId] = availableStockFromServer + item.quantity;

          print('📊 ${item.nameEn}: In cart=${item.quantity}, Available=${availableStockFromServer}, Total=${_availableStock[item.productId]}');
        }

        setState(() {
          _cartItems = cartItems;
          _isInitialLoading = false;
        });
      } else {
        setState(() {
          _cartItems = [];
          _isInitialLoading = false;
        });
      }
    } catch (e) {
      print('Error loading cart: $e');
      setState(() {
        _isInitialLoading = false;
      });
    }
  }

  TextEditingController _getQuantityController(String productId, int initialQuantity) {
    if (!_quantityControllers.containsKey(productId)) {
      _quantityControllers[productId] = TextEditingController(text: initialQuantity.toString());
    }
    return _quantityControllers[productId]!;
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final languageProvider = Provider.of<LanguageProvider>(context);

    if (_userId == null) {
      return _buildLoginRequiredScreen(languageProvider);
    }

    if (_isInitialLoading) {
      return Scaffold(
        backgroundColor: Color(0xFFFBFBFB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.black),
          title: Text(
            languageProvider.getText('Shopping Cart', 'سلة التسوق'),
            style: TextStyle(
              color: Colors.black,
              fontSize: screenWidth > 400 ? 24 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF1E88E5),
          ),
        ),
        bottomNavigationBar: const CustomBottomNavigation(currentIndex: 2),
      );
    }

    return Scaffold(
      backgroundColor: Color(0xFFFBFBFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        title: Text(
          languageProvider.getText('Shopping Cart', 'سلة التسوق'),
          style: TextStyle(
            color: Colors.black,
            fontSize: screenWidth > 400 ? 24 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline),
            onPressed: () => _showClearCartDialog(context, languageProvider),
          ),
        ],
      ),
      body: _cartItems.isEmpty
          ? _buildEmptyCart(languageProvider)
          : Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(
                horizontal: screenWidth * 0.04,
                vertical: 16,
              ),
              itemCount: _cartItems.length,
              itemBuilder: (context, index) {
                return _buildCartItemCard(
                  _cartItems[index],
                  languageProvider,
                );
              },
            ),
          ),
          _buildCheckoutSection(_calculateTotalPrice(), _cartItems, languageProvider),
        ],
      ),
      bottomNavigationBar: const CustomBottomNavigation(currentIndex: 2),
    );
  }

  double _calculateTotalPrice() {
    return _cartItems.fold(0.0, (sum, item) {
      int unitsPerBox = item.unit;
      int numberOfBoxes;
      final controller = _quantityControllers[item.productId];
      if (controller != null && controller.text.isNotEmpty) {
        numberOfBoxes = int.tryParse(controller.text) ?? item.quantity;
      } else {
        numberOfBoxes = item.quantity;
      }
      double pricePerUnit = item.price;
      double itemTotal = unitsPerBox * numberOfBoxes * pricePerUnit;
      return sum + itemTotal;
    });
  }

  Widget _buildLoginRequiredScreen(LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Color(0xFFFBFBFB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        title: Text(
          languageProvider.getText('Shopping Cart', 'سلة التسوق'),
          style: TextStyle(
            color: Colors.black,
            fontSize: screenWidth > 400 ? 24 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.all(screenWidth * 0.04),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.login,
                size: screenWidth * 0.25,
                color: Colors.grey[400],
              ),
              SizedBox(height: 24),
              Text(
                languageProvider.getText(
                  'Please login to view your cart',
                  'يرجى تسجيل الدخول لعرض سلة التسوق',
                ),
                style: TextStyle(
                  fontSize: screenWidth > 400 ? 18 : 16,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              SizedBox(
                width: screenWidth * 0.6,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/login');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF1E88E5),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    languageProvider.getText('Login', 'تسجيل الدخول'),
                    style: TextStyle(
                      fontSize: screenWidth > 400 ? 16 : 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const CustomBottomNavigation(currentIndex: 2),
    );
  }

  Widget _buildEmptyCart(LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: EdgeInsets.all(screenWidth * 0.04),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: screenWidth * 0.25,
              color: Colors.grey[400],
            ),
            SizedBox(height: 24),
            Text(
              languageProvider.getText(
                'Your cart is empty',
                'سلة التسوق فارغة',
              ),
              style: TextStyle(
                fontSize: screenWidth > 400 ? 24 : 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 16),
            Text(
              languageProvider.getText(
                'Add some products to get started',
                'أضف بعض المنتجات للبدء',
              ),
              style: TextStyle(
                fontSize: screenWidth > 400 ? 16 : 14,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32),
            SizedBox(
              width: screenWidth * 0.6,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/home');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  languageProvider.getText('Start Shopping', 'ابدأ التسوق'),
                  style: TextStyle(
                    fontSize: screenWidth > 400 ? 16 : 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartItemCard(CartItemModel item, LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 380;

    int unitsPerBox = item.unit;
    int numberOfBoxes;
    final controller = _quantityControllers[item.productId];
    if (controller != null && controller.text.isNotEmpty) {
      numberOfBoxes = int.tryParse(controller.text) ?? item.quantity;
    } else {
      numberOfBoxes = item.quantity;
    }

    double pricePerUnit = item.price;
    double itemTotalPrice = unitsPerBox * numberOfBoxes * pricePerUnit;
    int availableStock = _availableStock[item.productId] ?? 0;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[300]!,
          width: 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            // Section image et info produit
            Container(
              padding: EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Image
                  Container(
                    width: screenWidth * 0.2,
                    height: screenWidth * 0.2,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Color(0xFF1E88E5),
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: _buildSafeImage(item.image),
                    ),
                  ),
                  SizedBox(width: 12),
                  // Info produit
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          languageProvider.getText(item.nameEn, item.nameAr),
                          style: TextStyle(
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3748),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 6),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Color(0xFF1E88E5).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            languageProvider.getText(
                                '$unitsPerBox units per box',
                                '$unitsPerBox وحدة لكل علبة'
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF1E88E5),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          languageProvider.getText(
                              'Total: ${numberOfBoxes * unitsPerBox} units',
                              'الإجمالي: ${numberOfBoxes * unitsPerBox} وحدة'
                          ),
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF718096),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          languageProvider.getText(
                              'Available: $availableStock boxes',
                              'متوفر: $availableStock علبة'
                          ),
                          style: TextStyle(
                            fontSize: 10,
                            color: availableStock <= 5 ? Colors.orange : Colors.green,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Bouton supprimer
                  IconButton(
                    icon: Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    onPressed: () => _removeFromCart(item),
                    padding: EdgeInsets.all(4),
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),

            // Section prix et quantité
            Container(
              padding: EdgeInsets.all(12),
              child: Row(
                children: [
                  // Section prix
                  Expanded(
                    flex: 3,
                    child: Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Color(0xFF1E88E5).withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${pricePerUnit.toStringAsFixed(0)} DA',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 14 : 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2D3748),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '$unitsPerBox × $numberOfBoxes × ${pricePerUnit.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF718096),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            '${itemTotalPrice.toStringAsFixed(0)} DA',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E88E5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(width: 16),

                  // Champ quantité
                  Column(
                    children: [
                      Text(
                        languageProvider.getText('Qty', 'الكمية'),
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF718096),
                        ),
                      ),
                      SizedBox(height: 4),
                      Container(
                        width: isSmallScreen ? 60 : 70,
                        height: isSmallScreen ? 36 : 40,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Color(0xFF1E88E5),
                            width: 1.5,
                          ),
                        ),
                        child: TextField(
                          controller: _getQuantityController(item.productId, item.quantity),
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2D3748),
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 8),
                            isDense: true,
                          ),
                          onChanged: (value) {
                            if (value.isNotEmpty) {
                              int? newQty = int.tryParse(value);
                              int maxStock = availableStock;

                              if (newQty != null && newQty > maxStock) {
                                _quantityControllers[item.productId]?.text = maxStock.toString();
                                _quantityControllers[item.productId]?.selection = TextSelection.fromPosition(
                                    TextPosition(offset: maxStock.toString().length)
                                );

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      languageProvider.getText(
                                          'Maximum available: $maxStock boxes',
                                          'الحد الأقصى المتاح: $maxStock علبة'
                                      ),
                                    ),
                                    backgroundColor: Colors.orange,
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              } else if (newQty != null && newQty <= 0) {
                                _quantityControllers[item.productId]?.text = '1';
                              }
                            }
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckoutSection(double totalPrice, List<CartItemModel> cartItems,
      LanguageProvider languageProvider) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Container(
      padding: EdgeInsets.all(screenWidth * 0.06),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey[300]!, width: 1),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  languageProvider.getText('Total:', 'المجموع:'),
                  style: TextStyle(
                    fontSize: screenWidth > 400 ? 20 : 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  '${totalPrice.toStringAsFixed(0)} DA',
                  style: TextStyle(
                    fontSize: screenWidth > 400 ? 24 : 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E88E5),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => _proceedToCheckout(cartItems, totalPrice),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  disabledBackgroundColor: Colors.grey[300],
                ),
                child: _isLoading
                    ? SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
                    : Text(
                  languageProvider.getText('Proceed to Checkout', 'متابعة الدفع'),
                  style: TextStyle(
                    fontSize: screenWidth > 400 ? 18 : 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ REMPLACEZ UNIQUEMENT CES FONCTIONS dans votre cart_screen.dart

// Fonction pour construire l'image - CORRIGÉE pour gérer les URLs
  Widget _buildSafeImage(String imageString) {
    if (imageString.isEmpty) {
      return _buildImagePlaceholder();
    }

    // ✅ Vérifier si c'est une URL
    if (imageString.startsWith('http://') || imageString.startsWith('https://')) {
      print('📸 Loading image from URL: $imageString');

      return Image.network(
        imageString,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;

          return Container(
            color: Colors.grey[200],
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                color: Color(0xFF1E88E5),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          print('❌ Error loading image from URL: $error');
          return _buildImagePlaceholder();
        },
      );
    }

    // ✅ Si ce n'est pas une URL, c'est peut-être du base64 (ancien format)
    try {


      String cleanBase64 = imageString;
      if (cleanBase64.contains(',')) {
        cleanBase64 = cleanBase64.split(',').last;
      }
      cleanBase64 = cleanBase64.replaceAll(RegExp(r'\s+'), '');

      Uint8List imageBytes = base64Decode(cleanBase64);

      return Image.memory(
        imageBytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          print('❌ Error decoding base64: $error');
          return _buildImagePlaceholder();
        },
      );
    } catch (e) {
      print('❌ Error processing image: $e');
      return _buildImagePlaceholder();
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Colors.grey[200],
      child: Icon(
        Icons.image_not_supported,
        size: 30,
        color: Colors.grey[400],
      ),
    );
  }

  void _removeFromCart(CartItemModel item) async {
    if (_userId == null) return;

    try {
      final response = await HttpService.removeFromCart(_userId!, item.productId);

      if (response['success'] == true) {
        _quantityControllers.remove(item.productId)?.dispose();
        _availableStock.remove(item.productId);

        await _loadCartItems();

        final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageProvider.getText(
                'Item removed from cart',
                'تم حذف العنصر من السلة',
              ),
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText(
              'Error removing item: $e',
              'خطأ في حذف العنصر: $e',
            ),
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _showClearCartDialog(BuildContext context, LanguageProvider languageProvider) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(languageProvider.getText('Clear Cart', 'مسح السلة')),
          content: Text(
            languageProvider.getText(
              'Are you sure you want to clear all items from your cart?',
              'هل أنت متأكد من أنك تريد مسح جميع العناصر من سلة التسوق؟',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(languageProvider.getText('Cancel', 'إلغاء')),
            ),
            TextButton(
              onPressed: () async {
                Navigator.of(context).pop();

                if (_userId == null) return;

                try {
                  final response = await HttpService.clearCart(_userId!);

                  if (response['success'] == true) {
                    _quantityControllers.values.forEach((controller) => controller.dispose());
                    _quantityControllers.clear();
                    _availableStock.clear();

                    await _loadCartItems();

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          languageProvider.getText(
                            'Cart cleared successfully',
                            'تم مسح السلة بنجاح',
                          ),
                        ),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 1),
                      ),
                    );
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error clearing cart: $e'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 1),
                    ),
                  );
                }
              },
              child: Text(
                languageProvider.getText('Clear', 'مسح'),
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _proceedToCheckout(List<CartItemModel> cartItems, double totalPrice) async {
    if (_userId == null) return;

    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
    });

    try {
      // Mettre à jour les quantités dans le panier si elles ont changé
      for (var item in cartItems) {
        final controller = _quantityControllers[item.productId];

        if (controller != null && controller.text.isNotEmpty) {
          int newQty = int.tryParse(controller.text) ?? item.quantity;

          if (newQty != item.quantity) {
            await HttpService.updateCartQuantity(_userId!, item.productId, newQty);
          }
        }
      }

      setState(() {
        _isLoading = false;
      });

      // Recharger le panier avec les quantités mises à jour
      final cartResponse = await HttpService.getCart(_userId!);

      if (cartResponse['success'] == true && cartResponse['data'] != null) {
        final updatedCartData = List<Map<String, dynamic>>.from(cartResponse['data']);

        List<CartItemModel> updatedCartItems = updatedCartData.map((itemData) {
          return CartItemModel(
            productId: itemData['productId'] ?? itemData['product_id'] ?? '',
            nameEn: itemData['nameEn'] ?? '',
            nameAr: itemData['nameAr'] ?? '',
            categoryNameEn: itemData['categoryNameEn'] ?? '',
            categoryNameAr: itemData['categoryNameAr'] ?? '',
            price: _parseDouble(itemData['price']),
            quantity: _parseInt(itemData['quantity']),
            unit: _parseInt(itemData['unit']),
            image: itemData['image'] ?? '',
          );
        }).toList();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CheckoutScreen(
              cartItems: updatedCartItems,
              totalPrice: totalPrice,
            ),
          ),
        );
      }

    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText(
              'Error processing cart. Please try again.',
              'خطأ في معالجة السلة. يرجى المحاولة مرة أخرى.',
            ),
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }
}