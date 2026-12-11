import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../providers/cart_provider.dart';
import '../services/http_service.dart';
import '../services/auth_service.dart';
import '../models/product_model.dart';
import '../models/cart_item_model.dart';
import '../widgets/network_image_widget.dart';
import 'products_screen.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'product_detail_screen.dart';
import 'my_orders_screen.dart';
import 'notification_screen.dart';
import '../widgets/notification_icon_widget.dart';
import '../widgets/cart_icon_widget.dart';

class UserHomeScreen extends StatefulWidget {
  final Map<String, dynamic>? editingOrder;

  const UserHomeScreen({Key? key, this.editingOrder}) : super(key: key);

  @override
  _UserHomeScreenState createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  int _currentIndex = 0;
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  // ✅ Variables pour la pagination et lazy loading
  final ScrollController _scrollController = ScrollController();
  List<Map<String, dynamic>> _popularProducts = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  Set<String> _favoriteProducts = <String>{};

  bool _isLoadingProducts = true;
  bool _isLoadingMore = false; // Pour le chargement de pages supplémentaires
  bool _hasMoreProducts = true; // Y a-t-il encore des produits à charger
  int _currentPage = 1;
  final int _pageSize = 30;

  bool _isInEditMode = false;
  Map<String, dynamic>? _currentEditingOrder;
  List<Map<String, dynamic>> _editingOrderItems = [];
  bool _isLoading = false;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _initializeUser();
    _loadPopularProducts(page: 1, isRefresh: true);
    _initializeEditMode();

    // ✅ Ajouter le listener pour le lazy loading
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ✅ Détecter le scroll pour charger plus de produits
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMoreProducts &&
        _searchController.text.isEmpty) {
      print('🔄 Loading more products...');
      _loadPopularProducts(page: _currentPage + 1);
    }
  }

  Future<void> _initializeUser() async {
    final user = await _authService.getCurrentUser();
    if (user != null) {
      setState(() {
        _currentUserId = user['id'];
      });
      _loadFavorites();
    }
  }

  void _initializeEditMode() {
    if (widget.editingOrder != null) {
      setState(() {
        _isInEditMode = true;
        _currentEditingOrder = widget.editingOrder;
        _editingOrderItems = List<Map<String, dynamic>>.from(
            widget.editingOrder!['items'] ?? []
        );
      });
      print('🔧 Mode édition activé avec ${_editingOrderItems.length} items');
    }
  }

  void _filterProducts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredProducts = _popularProducts;
      } else {
        _filteredProducts = _popularProducts.where((product) {
          final nameEn = product['nameEn']?.toString().toLowerCase() ?? '';
          final nameAr = product['nameAr']?.toString().toLowerCase() ?? '';
          final searchQuery = query.toLowerCase();
          return nameEn.contains(searchQuery) || nameAr.contains(searchQuery);
        }).toList();
      }
    });
  }

  // ✅ Méthode optimisée pour charger les produits avec pagination
  Future<void> _loadPopularProducts({int page = 1, bool isRefresh = false}) async {
    // Éviter les chargements multiples simultanés
    if (_isLoadingMore && !isRefresh) return;

    try {
      setState(() {
        if (isRefresh) {
          _isLoadingProducts = true;
          _currentPage = 1;
          _hasMoreProducts = true;
        } else {
          _isLoadingMore = true;
        }
      });

      print('🔄 Loading products - Page: $page, Refresh: $isRefresh');

      final response = await HttpService.getProducts(
        page: page,
        limit: _pageSize,
      );

      print('📦 Response received: ${response.toString()}');

      if (response['success'] == true && response['data'] != null) {
        final productsData = response['data']['products'];
        final paginationData = response['data']['pagination'];

        if (productsData != null && productsData is List) {
          List<Map<String, dynamic>> loadedProducts =
          List<Map<String, dynamic>>.from(productsData);

          print('✅ Loaded ${loadedProducts.length} products for page $page');

          if (mounted) {
            setState(() {
              if (isRefresh) {
                // Remplacer tous les produits lors d'un refresh
                _popularProducts = loadedProducts;
                _filteredProducts = loadedProducts;
              } else {
                // Ajouter les nouveaux produits à la liste existante
                _popularProducts.addAll(loadedProducts);
                _filteredProducts = _popularProducts;
              }

              // Mettre à jour les infos de pagination
              _currentPage = paginationData['currentPage'] ?? page;
              _hasMoreProducts = paginationData['hasMore'] ?? false;

              _isLoadingProducts = false;
              _isLoadingMore = false;
            });

            print('✅ Total products in list: ${_popularProducts.length}');
            print('📊 Has more: $_hasMoreProducts, Current page: $_currentPage');
          }
        } else {
          throw Exception('Products data is not a valid list');
        }
      } else {
        throw Exception(response['message'] ?? 'Failed to load products');
      }
    } catch (e) {
      print('❌ Error loading products: $e');
      if (mounted) {
        setState(() {
          _isLoadingProducts = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  // ✅ Méthode pour rafraîchir les produits (pull to refresh)
  Future<void> _refreshProducts() async {
    await _loadPopularProducts(page: 1, isRefresh: true);
  }

  Future<void> _loadFavorites() async {
    if (_currentUserId == null) return;

    try {
      final response = await HttpService.getUser(_currentUserId!);

      if (response['success'] == true && response['data'] != null) {
        final userData = response['data'];
        setState(() {
          _favoriteProducts = Set<String>.from(userData['favorites'] ?? []);
        });
      }
    } catch (e) {
      print('Error loading favorites: $e');
    }
  }

  Future<void> _toggleFavorite(String productId) async {
    if (_currentUserId == null) return;

    try {
      setState(() {
        if (_favoriteProducts.contains(productId)) {
          _favoriteProducts.remove(productId);
        } else {
          _favoriteProducts.add(productId);
        }
      });

      final response = await HttpService.toggleFavorite(_currentUserId!, productId);

      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _favoriteProducts.contains(productId)
                  ? languageProvider.getText('Added to favorites', 'تمت الإضافة إلى المفضلة')
                  : languageProvider.getText('Removed from favorites', 'تمت الإزالة من المفضلة'),
            ),
            backgroundColor: _favoriteProducts.contains(productId) ? const Color(0xFF1E88E5) : Colors.grey,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('Error toggling favorite: $e');
    }
  }

  Future<void> _addToCartFromGrid(Map<String, dynamic> product) async {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

    if (_currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText(
                'Please login to add items to cart',
                'يرجى تسجيل الدخول لإضافة العناصر إلى السلة'
            ),
          ),
          backgroundColor: const Color(0xFF1E88E5),
        ),
      );
      return;
    }

    final productId = product['id'];
    final availableStock = _parseInt(product['quantity']);

    if (availableStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText('Product out of stock', 'المنتج غير متوفر في المخزون'),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      final cartItemData = {
        'productId': productId,
        'nameEn': product['nameEn'] ?? '',
        'nameAr': product['nameAr'] ?? '',
        'categoryNameEn': product['categoryNameEn'] ?? '',
        'categoryNameAr': product['categoryNameAr'] ?? '',
        'price': _parseDouble(product['price']),
        'quantity': 1,
        'unit': _parseInt(product['unit']),
        'imageUrl': product['images']?.isNotEmpty == true ? product['images'][0] : '',
      };

      final response = await HttpService.addToCart(_currentUserId!, cartItemData);

      if (response['success'] == true) {
        setState(() {
          for (int i = 0; i < _popularProducts.length; i++) {
            if (_popularProducts[i]['id'] == productId) {
              _popularProducts[i]['quantity'] = availableStock - 1;
              break;
            }
          }
          for (int i = 0; i < _filteredProducts.length; i++) {
            if (_filteredProducts[i]['id'] == productId) {
              _filteredProducts[i]['quantity'] = availableStock - 1;
              break;
            }
          }
        });

        final cartProvider = Provider.of<CartProvider>(context, listen: false);
        CartItemModel cartItem = CartItemModel(
          productId: productId,
          nameEn: product['nameEn'] ?? '',
          nameAr: product['nameAr'] ?? '',
          categoryNameEn: product['categoryNameEn'] ?? '',
          categoryNameAr: product['categoryNameAr'] ?? '',
          price: _parseDouble(product['price']),
          quantity: 1,
          unit: _parseInt(product['unit']),
          image: product['images']?.isNotEmpty == true ? product['images'][0] : '',
        );
        cartProvider.addToCart(cartItem);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageProvider.getText(
                  'Added to cart successfully!',
                  'تم الإضافة للسلة بنجاح!'
              ),
            ),
            backgroundColor: const Color(0xFF1E88E5),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      print('Error adding to cart: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText(
                'Error adding to cart',
                'خطأ في الإضافة للسلة'
            ),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 1),
        ),
      );
    }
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

  void _navigateToProductDetail(Map<String, dynamic> product) {
    final quantity = _parseInt(product['quantity']);
    final isOutOfStock = quantity == 0;
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

    if (isOutOfStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText('This product is out of stock', 'هذا المنتج غير متوفر'),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_isInEditMode) {
      _addProductToEditingOrder(product);
      return;
    }

    try {
      final productModel = _mapToProductModel(product);
      final productsToShow = _filteredProducts.isEmpty ? _popularProducts : _filteredProducts;
      final productModels = productsToShow.map((p) => _mapToProductModel(p)).toList();
      int initialIndex = productModels.indexWhere((p) => p.id == productModel.id);
      if (initialIndex < 0) initialIndex = 0;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ProductDetailScreen(
            products: productModels,
            initialIndex: initialIndex,
          ),
        ),
      );
    } catch (e) {
      print('Error creating product model: $e');
    }
  }

  ProductModel _mapToProductModel(Map<String, dynamic> productData) {
    DateTime createdAt;

    try {
      var createdAtField = productData['createdAt'];
      if (createdAtField is String) {
        createdAt = DateTime.tryParse(createdAtField) ?? DateTime.now();
      } else {
        createdAt = DateTime.now();
      }
    } catch (e) {
      print('Error parsing createdAt: $e');
      createdAt = DateTime.now();
    }

    return ProductModel(
      id: productData['id'] ?? '',
      nameEn: productData['nameEn'] ?? '',
      nameAr: productData['nameAr'] ?? '',
      descriptionEn: productData['descriptionEn'] ?? '',
      descriptionAr: productData['descriptionAr'] ?? '',
      price: _parseDouble(productData['price']),
      quantity: _parseInt(productData['quantity']),
      unit: _parseInt(productData['unit']),
      categoryId: productData['categoryId'] ?? '',
      categoryNameEn: productData['categoryNameEn'] ?? '',
      categoryNameAr: productData['categoryNameAr'] ?? '',
      images: productData['images'] is List ? List<String>.from(productData['images']) : [],
      createdAt: createdAt,
    );
  }

  void _addProductToEditingOrder(Map<String, dynamic> product) {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

    if (!_isInEditMode) return;

    final productId = product['id'];
    final availableStock = _parseInt(product['quantity']);

    if (availableStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText('Product out of stock', 'المنتج غير متوفر في المخزون'),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    final existingIndex = _editingOrderItems.indexWhere(
            (item) => item['productId'] == productId
    );

    setState(() {
      if (existingIndex >= 0) {
        final currentQuantity = _parseInt(_editingOrderItems[existingIndex]['quantity']);
        if (currentQuantity < availableStock) {
          _editingOrderItems[existingIndex]['quantity'] = currentQuantity + 1;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                languageProvider.getText(
                    'Maximum stock reached: $availableStock',
                    'تم الوصول للحد الأقصى: $availableStock'
                ),
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
      } else {
        _editingOrderItems.add({
          'productId': productId,
          'nameEn': product['nameEn'] ?? '',
          'nameAr': product['nameAr'] ?? '',
          'price': _parseDouble(product['price']),
          'quantity': 1,
          'unit': _parseInt(product['unit']),
          'imageUrl': product['images']?.isNotEmpty == true ? product['images'][0] : '',
        });
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          languageProvider.getText(
              'Product added to order',
              'تمت إضافة المنتج إلى الطلب'
          ),
        ),
        backgroundColor: const Color(0xFF1E88E5),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _removeFromEditingOrder(int index) {
    if (index >= 0 && index < _editingOrderItems.length) {
      setState(() {
        _editingOrderItems.removeAt(index);
      });
    }
  }

  void _updateQuantityInEditingOrder(int index, int newQuantity) {
    if (index < 0 || index >= _editingOrderItems.length) return;

    if (newQuantity <= 0) {
      _removeFromEditingOrder(index);
      return;
    }

    final item = _editingOrderItems[index];
    final product = _popularProducts.firstWhere(
            (p) => p['id'] == item['productId'],
        orElse: () => <String, dynamic>{}
    );

    final availableStock = _parseInt(product['quantity'] ?? 0);

    if (newQuantity > availableStock) {
      final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText(
                'Maximum stock: $availableStock',
                'المخزون الأقصى: $availableStock'
            ),
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }

    setState(() {
      _editingOrderItems[index]['quantity'] = newQuantity;
    });
  }

  double _calculateEditingOrderTotal() {
    return _editingOrderItems.fold(0.0, (total, item) {
      return total + (_parseDouble(item['price']) * _parseInt(item['quantity']));
    });
  }

  Future<void> _saveOrderChanges() async {
    if (!_isInEditMode || _currentEditingOrder == null) return;

    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);

    setState(() {
      _isLoading = true;
    });

    try {
      final orderId = _currentEditingOrder!['orderId'];
      final newTotal = _calculateEditingOrderTotal();

      final orderData = {
        'customerName': _currentEditingOrder!['customerName'],
        'phone': _currentEditingOrder!['phone'],
        'address': _currentEditingOrder!['address'],
        'email': _currentEditingOrder!['email'] ?? '',
        'totalPrice': newTotal,
        'status': _currentEditingOrder!['status'],
        'notes': _currentEditingOrder!['notes'] ?? '',
        'products': _editingOrderItems.map((item) => {
          'productId': item['productId'],
          'nameEn': item['nameEn'],
          'nameAr': item['nameAr'],
          'price': item['price'],
          'quantity': item['quantity'],
          'unit': item['unit'],
          'imageUrl': item['imageUrl'],
          'totalPrice': item['price'] * item['quantity'],
        }).toList(),
      };

      final response = await HttpService.updateOrder(orderId, orderData);

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              languageProvider.getText(
                  'Order updated successfully',
                  'تم تحديث الطلب بنجاح'
              ),
            ),
            backgroundColor: const Color(0xFF1E88E5),
          ),
        );

        Navigator.of(context).pop(true);
      } else {
        throw Exception(response['message'] ?? 'Update failed');
      }
    } catch (e) {
      print('❌ Error saving: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            languageProvider.getText(
                'Error updating order: ${e.toString()}',
                'خطأ في تحديث الطلب: ${e.toString()}'
            ),
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _cancelEditing() {
    setState(() {
      _isInEditMode = false;
      _currentEditingOrder = null;
      _editingOrderItems.clear();
    });
  }

  void _navigateToNotifications() async {
    if (_isInEditMode) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => NotificationScreen()),
    );
  }

  void _navigateToCart() {
    if (_isInEditMode) return;

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => CartScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return WillPopScope(
      onWillPop: () async {
        if (_isInEditMode) {
          final shouldLeave = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(languageProvider.getText('Leave Edit Mode?', 'الخروج من وضع التعديل؟')),
              content: Text(
                languageProvider.getText(
                    'You have unsaved changes. Are you sure you want to leave?',
                    'لديك تغييرات غير محفوظة. هل أنت متأكد من أنك تريد الخروج؟'
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(languageProvider.getText('Stay', 'البقاء')),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(true);
                    _cancelEditing();
                  },
                  child: Text(languageProvider.getText('Leave', 'الخروج')),
                ),
              ],
            ),
          );

          if (shouldLeave == true) {
            _cancelEditing();
          }
          return false;
        }
        return true;
      },
      child: Directionality(
        textDirection: languageProvider.textDirection,
        child: Scaffold(
          backgroundColor: const Color(0xFFF7F9FC),
          appBar: AppBar(
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            flexibleSpace: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                ),
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            automaticallyImplyLeading: _isInEditMode,
            leading: _isInEditMode ? IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () async {
                final shouldLeave = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(languageProvider.getText('Leave Edit Mode?', 'الخروج من وضع التعديل؟')),
                    content: Text(
                      languageProvider.getText(
                          'You have unsaved changes. Are you sure you want to leave?',
                          'لديك تغييرات غير محفوظة. هل أنت متأكد من أنك تريد الخروج؟'
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(languageProvider.getText('Stay', 'البقاء')),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop(true);
                          _cancelEditing();
                        },
                        child: Text(languageProvider.getText('Leave', 'الخروج')),
                      ),
                    ],
                  ),
                );
              },
            ) : null,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_isInEditMode) ...[
                  const Text('🛍️', style: TextStyle(fontSize: 20)),
                  const SizedBox(width: 6),
                ],
                Text(
                  _isInEditMode
                      ? languageProvider.getText('Edit Order', 'تعديل الطلب')
                      : languageProvider.getText('Products', 'المنتجات'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
            centerTitle: true,
            actions: _isInEditMode ? [
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  '${_editingOrderItems.length}',
                  style: const TextStyle(
                    color: Color(0xFF1E88E5),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ] : [
              NotificationIconWidget(
                onPressed: _navigateToNotifications,
                isSmallScreen: isSmallScreen,
                iconColor: Colors.white,
                badgeColor: Colors.orangeAccent,
              ),
              const SizedBox(width: 4),
              CartIconWidget(
                onPressed: _navigateToCart,
                isSmallScreen: isSmallScreen,
                iconColor: Colors.white,
                badgeColor: Colors.orangeAccent,
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: _buildHomeContent(),
          bottomNavigationBar: _isInEditMode ? _buildEditModeBottomBar() : _buildNormalBottomBar(),
        ),
      ),
    );
  }

  Widget _buildEditModeBottomBar() {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final total = _calculateEditingOrderTotal();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Liste horizontale des produits sélectionnés
          if (_editingOrderItems.isNotEmpty) ...[
            Container(
              height: 140,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _editingOrderItems.length,
                itemBuilder: (context, index) {
                  final item = _editingOrderItems[index];
                  final imageUrl = item['imageUrl'] ?? item['image'] ?? '';
                  final quantity = _parseInt(item['quantity']);
                  final itemName = languageProvider.isArabic
                      ? (item['nameAr'] ?? item['nameEn'] ?? '')
                      : (item['nameEn'] ?? item['nameAr'] ?? '');

                  return Container(
                    width: 120,
                    margin: const EdgeInsets.only(right: 12),
                    child: Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        children: [
                          // Image du produit
                          Expanded(
                            flex: 3,
                            child: Container(
                              width: double.infinity,
                              decoration: const BoxDecoration(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                              ),
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                                child: NetworkImageWidget(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  placeholderColor: Colors.grey[200],
                                  iconSize: 24,
                                ),
                              ),
                            ),
                          ),

                          // Nom du produit
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Text(
                              itemName,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),

                          // Contrôles de quantité
                          Expanded(
                            flex: 1,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  // Bouton -
                                  GestureDetector(
                                    onTap: () => _updateQuantityInEditingOrder(index, quantity - 1),
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(
                                        color: Colors.redAccent,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '-',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Quantité
                                  Text(
                                    '$quantity',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),

                                  // Bouton +
                                  GestureDetector(
                                    onTap: () => _updateQuantityInEditingOrder(index, quantity + 1),
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF1E88E5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '+',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Total et bouton de sauvegarde
          Row(
            children: [
              // Section du total
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      languageProvider.getText('Total:', 'المجموع:'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${total.toStringAsFixed(0)} DA',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E88E5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),

              // Bouton de sauvegarde
              Expanded(
                child: ElevatedButton(
                  onPressed: _editingOrderItems.isNotEmpty ? _saveOrderChanges : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _editingOrderItems.isNotEmpty
                        ? const Color(0xFF1E88E5)
                        : Colors.grey[400],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    elevation: _editingOrderItems.isNotEmpty ? 4 : 0,
                    shadowColor: const Color(0xFF1E88E5).withOpacity(0.5),
                  ),
                  child: Text(
                    languageProvider.getText('Save Changes', 'حفظ التغييرات'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNormalBottomBar() {
    final languageProvider = Provider.of<LanguageProvider>(context);

    void _onTapNav(int index) {
      setState(() {
        _currentIndex = index;
      });

      switch (index) {
        case 0:
          break;
        case 1:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => MyOrdersScreen()),
          ).then((_) {
            setState(() {
              _currentIndex = 0;
            });
          });
          break;
        case 2:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ProfileScreen()),
          ).then((_) {
            setState(() {
              _currentIndex = 0;
            });
          });
          break;
      }
    }

    final navItems = [
      {'icon': Icons.home_rounded, 'label': languageProvider.getText('Home', 'الرئيسية')},
      {'icon': Icons.shopping_bag_rounded, 'label': languageProvider.getText('Orders', 'الطلبات')},
      {'icon': Icons.person_rounded, 'label': languageProvider.getText('Profile', 'الملف الشخصي')},
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E88E5).withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(navItems.length, (index) {
          final isSelected = _currentIndex == index;
          return GestureDetector(
            onTap: () => _onTapNav(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutBack,
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 18 : 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(
                  colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                )
                    : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    navItems[index]['icon'] as IconData,
                    color: isSelected ? Colors.white : Colors.grey[400],
                    size: 24,
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: isSelected
                        ? Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        navItems[index]['label'] as String,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHomeContent() {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refreshProducts,
        color: const Color(0xFF1E88E5),
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            if (!_isInEditMode) ...[
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1E88E5), Color(0xFFF7F9FC)],
                      stops: [0.0, 1.0],
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    isSmallScreen ? 12 : 16,
                    isSmallScreen ? 8 : 10,
                    isSmallScreen ? 12 : 16,
                    isSmallScreen ? 16 : 20,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0D47A1).withOpacity(0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      textAlign: languageProvider.isArabic ? TextAlign.right : TextAlign.left,
                      onChanged: _filterProducts,
                      decoration: InputDecoration(
                        hintText: languageProvider.getText('Search for products...', 'البحث عن المنتجات...'),
                        hintStyle: TextStyle(
                          fontSize: isSmallScreen ? 14 : 16,
                          color: Colors.grey[500],
                        ),
                        prefixIcon: Container(
                          margin: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E88E5).withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(Icons.tune, color: const Color(0xFF1E88E5), size: isSmallScreen ? 18 : 20),
                            onPressed: () {},
                          ),
                        ),
                        suffixIcon: Container(
                          margin: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(Icons.search, color: Colors.white, size: isSmallScreen ? 18 : 20),
                            onPressed: () => _filterProducts(_searchController.text),
                          ),
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: isSmallScreen ? 16 : 20,
                          vertical: isSmallScreen ? 8 : 10,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 8)),
            ],

            if (_isInEditMode) ...[
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E88E5).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF1E88E5).withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Color(0xFF1E88E5),
                        size: 30,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        languageProvider.getText(
                            'Tap on any product below to add it to your order',
                            'اضغط على أي منتج أدناه لإضافته إلى طلبك'
                        ),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1E88E5),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (!_isInEditMode)
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProductsScreen(
                                  title: languageProvider.getText('All Products', 'جميع المنتجات'),
                                ),
                              ),
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            languageProvider.getText('View All', 'عرض الكل'),
                            style: const TextStyle(
                              color: Color(0xFF1E88E5),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 22,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF1E88E5), Color(0xFF42A5F5)],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isInEditMode
                              ? languageProvider.getText('Add Products', 'إضافة منتجات')
                              : languageProvider.getText('Popular Products', 'المنتجات الشائعة'),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E),
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),

            _buildPopularProductsGrid(languageProvider),

            // ✅ Indicateur de chargement pour le lazy loading
            if (_isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF1E88E5),
                    ),
                  ),
                ),
              ),

            // ✅ Message "Plus de produits"
            if (!_hasMoreProducts && _popularProducts.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      languageProvider.getText(
                          'You\'ve seen all products',
                          'لقد شاهدت جميع المنتجات'
                      ),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),

            SliverToBoxAdapter(
              child: SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPopularProductsGrid(LanguageProvider languageProvider) {
    if (_isLoadingProducts) {
      return const SliverToBoxAdapter(
        child: SizedBox(
          height: 200,
          child: Center(
            child: CircularProgressIndicator(
              color: Color(0xFF1E88E5),
            ),
          ),
        ),
      );
    }

    List<Map<String, dynamic>> productsToShow = _filteredProducts.isEmpty ? _popularProducts : _filteredProducts;

    if (productsToShow.isEmpty) {
      return SliverToBoxAdapter(
        child: SizedBox(
          height: 100,
          child: Center(
            child: Text(
              languageProvider.getText('No products available', 'لا توجد منتجات متاحة'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;

    // ✅ Plus de paliers pour vraiment couvrir tous les téléphones
    // (petits écrans, écrans standards, grands téléphones, tablettes)
    int crossAxisCount;
    if (screenWidth >= 900) {
      crossAxisCount = 4;
    } else if (screenWidth >= 600) {
      crossAxisCount = 3;
    } else {
      crossAxisCount = 2;
    }

    // ✅ Calcul dynamique de la hauteur de la carte au lieu d'un ratio figé.
    // On calcule la largeur réelle d'une carte, puis on fixe une hauteur en
    // dur (mainAxisExtent) suffisante pour le contenu -> plus jamais
    // d'overflow, quel que soit l'écran ou l'échelle de police du système.
    const horizontalPadding = 16.0;
    const crossSpacing = 16.0;
    final totalSpacing = horizontalPadding * 2 + crossSpacing * (crossAxisCount - 1);
    final cardWidth = (screenWidth - totalSpacing) / crossAxisCount;

    // Hauteur image (proportionnelle à la largeur) + hauteur bloc infos fixe
    final imageHeight = cardWidth * 1.05;
    // On respecte l'échelle de police du système pour la zone de texte,
    // avec une limite pour éviter les cartes disproportionnées.
    final textScale = MediaQuery.of(context).textScaler.scale(1.0).clamp(1.0, 1.3);
    final infoHeight = 92.0 * textScale;
    final cardHeight = imageHeight + infoHeight;

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: crossSpacing,
          mainAxisSpacing: 16,
          mainAxisExtent: cardHeight,
        ),
        delegate: SliverChildBuilderDelegate(
              (context, index) {
            return _buildProductItem(productsToShow[index], languageProvider);
          },
          childCount: productsToShow.length,
        ),
      ),
    );
  }

  Widget _buildProductItem(Map<String, dynamic> product, LanguageProvider languageProvider) {
    final isArabic = languageProvider.isArabic;
    final imageUrl = product['images']?.isNotEmpty == true ? product['images'][0] : null;
    final isFavorite = _favoriteProducts.contains(product['id']);
    final quantity = _parseInt(product['quantity']);
    final unit = _parseInt(product['unit']);
    final price = _parseDouble(product['price']);
    final isOutOfStock = quantity == 0;

    return GestureDetector(
      onTap: () {
        if (_isInEditMode) {
          if (!isOutOfStock) {
            _addProductToEditingOrder(product);
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1E88E5).withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 10),
              spreadRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
              spreadRadius: 0,
            ),
          ],
          border: Border.all(
            color: _isInEditMode
                ? (isOutOfStock ? Colors.red.withOpacity(0.3) : const Color(0xFF1E88E5).withOpacity(0.4))
                : (isOutOfStock ? Colors.red.withOpacity(0.3) : Colors.transparent),
            width: _isInEditMode ? 1.5 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: () => _navigateToProductDetail(product),
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        color: Color(0xFFFAFAFA),
                      ),
                      child: NetworkImageWidget(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        placeholderColor: const Color(0xFFFAFAFA),
                      ),
                    ),
                  ),

                  if (isOutOfStock)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              languageProvider.getText('Out of Stock', 'نفد المخزون'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ),

                  if (_isInEditMode && !isOutOfStock)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5).withOpacity(0.15),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E88E5),
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF1E88E5).withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_shopping_cart,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),

                  if (!_isInEditMode)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _toggleFavorite(product['id']),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: isFavorite ? const Color(0xFFFF5C7A) : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (isFavorite ? const Color(0xFFFF5C7A) : Colors.black).withOpacity(0.18),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.white : Colors.grey[500],
                            size: 16,
                          ),
                        ),
                      ),
                    ),

                ],
              ),
            ),

            SizedBox(
              height: 92.0 * MediaQuery.of(context).textScaler.scale(1.0).clamp(1.0, 1.3),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        isArabic ? product['nameAr'] ?? '' : product['nameEn'] ?? '',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          color: isOutOfStock ? Colors.grey[500] : Colors.black,
                          height: 1.3,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    const SizedBox(height: 6),

                    // ✅ Ligne prix + bouton : hauteur fixe, avec FittedBox
                    // en filet de sécurité pour ne JAMAIS déborder, même si
                    // la police du système est agrandie au maximum.
                    SizedBox(
                      height: 32,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isOutOfStock
                                        ? Colors.grey.withOpacity(0.15)
                                        : const Color(0xFF0D47A1).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${price.toStringAsFixed(0)} DA',
                                    style: TextStyle(
                                      color: isOutOfStock
                                          ? Colors.grey[500]
                                          : const Color(0xFF0D47A1),
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          if (!_isInEditMode) ...[
                            const SizedBox(width: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: ElevatedButton(
                                  onPressed: isOutOfStock ? null : () => _addToCartFromGrid(product),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isOutOfStock ? Colors.grey[300] : const Color(0xFF1E88E5),
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    shape: const CircleBorder(),
                                    elevation: isOutOfStock ? 0 : 4,
                                    shadowColor: const Color(0xFF1E88E5).withOpacity(0.5),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Icon(
                                    Icons.add,
                                    size: 18,
                                    color: isOutOfStock ? Colors.grey[500] : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

}