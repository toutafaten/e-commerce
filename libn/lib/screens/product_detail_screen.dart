import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/http_service.dart';
import '../services/auth_service.dart';
import '../models/product_model.dart';
import '../providers/language_provider.dart';
import '../widgets/network_image_widget.dart';
import 'full_screen_image_viewer.dart';

const Color _primaryColor = Color(0xFF1E88E5);
const Color _lightBackground = Color(0xFFFBFBFB);
const Color _cardBackground = Colors.white;
const Color _textPrimary = Color(0xFF2D3748);
const Color _textSecondary = Color(0xFF718096);

class ProductDetailScreen extends StatefulWidget {
  final List<ProductModel> products;
  final int initialIndex;

  const ProductDetailScreen({
    Key? key,
    required this.products,
    this.initialIndex = 0,
  }) : super(key: key);

  @override
  _ProductDetailScreenState createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.products.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Sauter directement à un produit (depuis la liste "autres produits" en bas)
  void _jumpToProduct(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBackground,
      // ✅ Glisser à droite ou à gauche (comme la galerie d'images) pour voir
      // le produit précédent / suivant
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.products.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, index) {
          return _ProductPage(
            key: ValueKey(widget.products[index].id),
            product: widget.products[index],
            allProducts: widget.products,
            currentIndex: index,
            onJumpToProduct: _jumpToProduct,
          );
        },
      ),
    );
  }
}

class _ProductPage extends StatefulWidget {
  final ProductModel product;
  final List<ProductModel> allProducts;
  final int currentIndex;
  final void Function(int index) onJumpToProduct;

  const _ProductPage({
    Key? key,
    required this.product,
    required this.allProducts,
    required this.currentIndex,
    required this.onJumpToProduct,
  }) : super(key: key);

  @override
  _ProductPageState createState() => _ProductPageState();
}

class _ProductPageState extends State<_ProductPage> {
  int _currentImageIndex = 0;
  bool _isLoading = false;

  final AuthService _authService = AuthService();
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _initializeUser();
  }

  Future<void> _initializeUser() async {
    try {
      final user = await _authService.getCurrentUser();
      if (user != null && user['id'] != null && mounted) {
        setState(() {
          _currentUserId = user['id'];
        });
      }
    } catch (e) {
      print('⚠️ Could not initialize user: $e');
    }
  }

  String _getLocalizedText(String en, String ar) {
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    return languageProvider.isArabic ? ar : en;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : _primaryColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showFullScreenImage(int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullScreenImageViewer(
          images: widget.product.images,
          initialIndex: initialIndex,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _addToCart() async {
    if (_currentUserId == null) {
      _showSnackBar(
        _getLocalizedText(
            'Please login to add items to cart',
            'يرجى تسجيل الدخول لإضافة العناصر إلى السلة'),
        isError: true,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final cartItemData = {
        'productId': widget.product.id!,
        'quantity': 1,
      };

      final addResponse = await HttpService.addToCart(_currentUserId!, cartItemData);

      if (addResponse['success'] == true) {
        _showSnackBar(
          _getLocalizedText('Added to cart successfully!', 'تم الإضافة للسلة بنجاح!'),
        );
      } else {
        throw Exception(addResponse['message'] ?? 'Failed to add to cart');
      }
    } catch (e) {
      String errorMessage = e.toString().replaceAll('Exception: ', '');
      _showSnackBar(
        _getLocalizedText('Error: $errorMessage', 'خطأ: $errorMessage'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final product = widget.product;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 480,
          pinned: true,
          backgroundColor: _primaryColor,
          iconTheme: const IconThemeData(color: Colors.white),
          flexibleSpace: FlexibleSpaceBar(
            background: _buildImageCarousel(product),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            decoration: const BoxDecoration(
              color: _cardBackground,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    languageProvider.isArabic ? product.nameAr : product.nameEn,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${product.price.toStringAsFixed(2)} DZD',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _primaryColor,
                    ),
                  ),
                  if (product.descriptionEn.isNotEmpty || product.descriptionAr.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      languageProvider.getText('Description', 'الوصف'),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      languageProvider.isArabic ? product.descriptionAr : product.descriptionEn,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _addToCart,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                      minimumSize: const Size(double.infinity, 0),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_cart_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          languageProvider.getText('Add to Cart', 'إضافة للسلة'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (widget.allProducts.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Center(
                        child: Text(
                          languageProvider.getText(
                              '← Swipe to see next product →',
                              '← مرر يمينًا أو يسارًا لرؤية منتج آخر →'),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // ---- Liste des autres produits (clic = aller directement au produit) ----
        if (widget.allProducts.length > 1) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Text(
                languageProvider.getText('Other products', 'منتجات أخرى'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.72,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                    (context, gridIndex) {
                  final realIndex =
                  gridIndex < widget.currentIndex ? gridIndex : gridIndex + 1;
                  final other = widget.allProducts[realIndex];
                  return _buildOtherProductCard(other, realIndex, languageProvider);
                },
                childCount: widget.allProducts.length - 1,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOtherProductCard(
      ProductModel product, int index, LanguageProvider languageProvider) {
    return GestureDetector(
      onTap: () => widget.onJumpToProduct(index),
      child: Container(
        decoration: BoxDecoration(
          color: _cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _primaryColor.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Container(
                  width: double.infinity,
                  color: Colors.grey[100],
                  child: product.images.isNotEmpty
                      ? NetworkImageWidget(
                    imageUrl: product.images[0],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    placeholderColor: Colors.grey[200],
                    iconSize: 36,
                  )
                      : Icon(Icons.image_outlined, size: 36, color: Colors.grey[400]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      languageProvider.isArabic ? product.nameAr : product.nameEn,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.price.toStringAsFixed(2)} DZD',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageCarousel(ProductModel product) {
    if (product.images.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No images available',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      );
    }

    // Une seule image : pas de PageView nécessaire, évite tout conflit
    // avec le swipe horizontal entre produits.
    if (product.images.length == 1) {
      return GestureDetector(
        onTap: () => _showFullScreenImage(0),
        child: NetworkImageWidget(
          imageUrl: product.images[0],
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          placeholderColor: Colors.grey[200],
          iconSize: 80,
        ),
      );
    }

    return Stack(
      children: [
        PageView.builder(
          itemCount: product.images.length,
          onPageChanged: (index) => setState(() => _currentImageIndex = index),
          itemBuilder: (context, index) {
            final imageUrl = product.images[index];
            return GestureDetector(
              onTap: () => _showFullScreenImage(index),
              child: NetworkImageWidget(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                placeholderColor: Colors.grey[200],
                iconSize: 80,
              ),
            );
          },
        ),
        Positioned(
          bottom: 20,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              product.images.length,
                  (index) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _currentImageIndex == index ? 12 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _currentImageIndex == index
                      ? Colors.white
                      : Colors.white.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(4),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}