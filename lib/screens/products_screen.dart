import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/http_service.dart';
import '../models/product_model.dart';
import '../widgets/product_grid.dart';
import '../widgets/custom_bottom_navigation.dart';

class ProductsScreen extends StatefulWidget {
  final String? categoryId;
  final String? searchQuery;
  final String title;

  const ProductsScreen({
    Key? key,
    this.categoryId,
    this.searchQuery,
    required this.title,
  }) : super(key: key);

  @override
  _ProductsScreenState createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _currentSearchQuery = '';
  bool _isSearching = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMoreProducts = true;

  List<ProductModel> _products = [];
  int _currentPage = 1;
  final int _pageSize = 30;
  String? _errorMessage;

  static const Color primaryColor = Color(0xFF1E88E5);
  static const Color lightBackground = Color(0xFFFBFBFB);
  static const Color cardBackground = Colors.white;
  static const Color textPrimary = Color(0xFF2D3748);
  static const Color textSecondary = Color(0xFF718096);

  @override
  void initState() {
    super.initState();
    _currentSearchQuery = widget.searchQuery ?? '';
    _searchController.text = _currentSearchQuery;
    if (_currentSearchQuery.isNotEmpty) {
      _isSearching = true;
    }
    _loadProducts(page: 1, isRefresh: true);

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
        _hasMoreProducts) {
      print('🔄 Loading more products...');
      _loadProducts(page: _currentPage + 1);
    }
  }

  // ✅ Méthode optimisée pour charger les produits avec pagination
  Future<void> _loadProducts({int page = 1, bool isRefresh = false}) async {
    if (_isLoadingMore && !isRefresh) return;

    setState(() {
      if (isRefresh) {
        _isLoading = true;
        _currentPage = 1;
        _hasMoreProducts = true;
        _errorMessage = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      print('🔄 Chargement des produits - Page: $page...');

      final response = await HttpService.getProducts(
        page: page,
        limit: _pageSize,
        searchQuery: _currentSearchQuery.isNotEmpty ? _currentSearchQuery : null,
      );

      print('📦 Response: ${response.toString()}');

      if (response['success'] == true && response['data'] != null) {
        final productsData = response['data']['products'];
        final paginationData = response['data']['pagination'];

        print('📊 Products data type: ${productsData.runtimeType}');
        print('📊 Products count: ${productsData?.length ?? 0}');

        if (productsData != null && productsData is List) {
          List<ProductModel> loadedProducts = [];

          for (var data in productsData) {
            try {
              final product = ProductModel(
                id: data['id'] ?? '',
                nameEn: data['nameEn'] ?? '',
                nameAr: data['nameAr'] ?? '',
                descriptionEn: data['descriptionEn'] ?? '',
                descriptionAr: data['descriptionAr'] ?? '',
                price: _parseDouble(data['price']),
                quantity: _parseInt(data['quantity']),
                unit: _parseDouble(data['unit']).toInt(),
                categoryId: '',
                categoryNameEn: '',
                categoryNameAr: '',
                images: data['images'] is List
                    ? List<String>.from(data['images'])
                    : [],
                createdAt: _parseDateTime(data['createdAt']),
              );
              loadedProducts.add(product);
            } catch (e) {
              print('❌ Erreur pour un produit: $e');
            }
          }

          print('✅ Total produits chargés: ${loadedProducts.length}');

          setState(() {
            if (isRefresh) {
              _products = loadedProducts;
            } else {
              _products.addAll(loadedProducts);
            }

            _currentPage = paginationData['currentPage'] ?? page;
            _hasMoreProducts = paginationData['hasMore'] ?? false;
            _isLoading = false;
            _isLoadingMore = false;
          });

          print('✅ Total products in list: ${_products.length}');
          print('📊 Has more: $_hasMoreProducts, Current page: $_currentPage');
        } else {
          throw Exception('Format de données invalide');
        }
      } else {
        throw Exception(response['message'] ?? 'Échec du chargement');
      }
    } catch (e) {
      print('❌ Erreur complète: $e');
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  void _performSearch(String query) {
    setState(() {
      _currentSearchQuery = query.trim();
      _isSearching = query.trim().isNotEmpty;
    });
    _loadProducts(page: 1, isRefresh: true);
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _currentSearchQuery = '';
      _isSearching = false;
    });
    _loadProducts(page: 1, isRefresh: true);
  }

  Future<void> _refreshProducts() async {
    await _loadProducts(page: 1, isRefresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: lightBackground,
      body: RefreshIndicator(
        onRefresh: _refreshProducts,
        color: primaryColor,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            // AppBar moderne
            SliverAppBar(
              expandedHeight: 120,
              floating: false,
              pinned: true,
              backgroundColor: primaryColor,
              iconTheme: const IconThemeData(color: Colors.white),
              elevation: 0,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        primaryColor,
                        primaryColor.withOpacity(0.8),
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 24,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (_isSearching)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                languageProvider.getText(
                                    'Search results for "$_currentSearchQuery"',
                                    'نتائج البحث عن "$_currentSearchQuery"'
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Barre de recherche
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cardBackground,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.1),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: primaryColor.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _performSearch,
                  decoration: InputDecoration(
                    hintText: languageProvider.getText(
                        'Search products...',
                        'البحث عن المنتجات...'
                    ),
                    prefixIcon: Container(
                      margin: const EdgeInsets.all(12),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.search_rounded,
                        color: primaryColor,
                        size: 20,
                      ),
                    ),
                    suffixIcon: _currentSearchQuery.isNotEmpty
                        ? IconButton(
                      onPressed: _clearSearch,
                      icon: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.clear_rounded,
                          color: Colors.grey[600],
                          size: 16,
                        ),
                      ),
                    )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                  ),
                ),
              ),
            ),

            // Contenu des produits
            _buildProductContent(languageProvider),

            // Indicateur de chargement pour le lazy loading
            if (_isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: primaryColor,
                    ),
                  ),
                ),
              ),

            // Message "Plus de produits"
            if (!_hasMoreProducts && _products.isNotEmpty)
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
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomNavigation(currentIndex: 0),
    );
  }

  Widget _buildProductContent(LanguageProvider languageProvider) {
    if (_isLoading) {
      return _buildLoadingState(languageProvider);
    }

    if (_errorMessage != null) {
      return _buildErrorState(languageProvider, _errorMessage!);
    }

    if (_products.isEmpty) {
      return _buildEmptyState(languageProvider);
    }

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildResultsHeader(languageProvider, _products.length),
            const SizedBox(height: 16),
            ProductGrid(products: _products),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsHeader(LanguageProvider languageProvider, int productCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: primaryColor.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  languageProvider.getText('Products Found', 'المنتجات الموجودة'),
                  style: const TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '$productCount ${languageProvider.getText("products", "منتج")}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(LanguageProvider languageProvider) {
    return SliverToBoxAdapter(
      child: Container(
        height: 400,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const CircularProgressIndicator(
                  color: primaryColor,
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                languageProvider.getText('Loading products...', 'جاري تحميل المنتجات...'),
                style: const TextStyle(
                  color: textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(LanguageProvider languageProvider, String error) {
    return SliverToBoxAdapter(
      child: Container(
        height: 400,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 60,
                color: Colors.red,
              ),
              const SizedBox(height: 24),
              Text(
                languageProvider.getText(
                  'Error loading products',
                  'خطأ في تحميل المنتجات',
                ),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => _loadProducts(page: 1, isRefresh: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  languageProvider.getText('Retry', 'إعادة المحاولة'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(LanguageProvider languageProvider) {
    return SliverToBoxAdapter(
      child: Container(
        height: 400,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _currentSearchQuery.isNotEmpty
                    ? Icons.search_off_rounded
                    : Icons.shopping_bag_outlined,
                size: 60,
                color: primaryColor,
              ),
              const SizedBox(height: 16),
              Text(
                _currentSearchQuery.isNotEmpty
                    ? languageProvider.getText(
                    'No products found',
                    'لم يتم العثور على منتجات'
                )
                    : languageProvider.getText(
                    'No products available',
                    'لا توجد منتجات متاحة'
                ),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
              if (_currentSearchQuery.isNotEmpty) ...[
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _clearSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    languageProvider.getText('Clear Search', 'مسح البحث'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}