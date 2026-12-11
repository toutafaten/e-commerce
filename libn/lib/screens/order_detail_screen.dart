import 'package:flutter/material.dart';
import '../providers/language_provider.dart';
import '../services/http_service.dart';
import '../services/order_service.dart';
import '../widgets/network_image_widget.dart'; // ✅ Import widget
import '../screens/edit_order_screen.dart';
class OrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  final Function(String) onOrderDeleted;
  final Future<void> Function() reloadOrders;
  final LanguageProvider languageProvider;

  const OrderDetailScreen({
    Key? key,
    required this.order,
    required this.onOrderDeleted,
    required this.reloadOrders,
    required this.languageProvider,
  }) : super(key: key);

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Map<String, dynamic> _currentOrder;
  bool _isLoading = false;
  bool _isLoadingProducts = true;
  List<Map<String, dynamic>> _availableProducts = [];
  List<Map<String, dynamic>> _orderItems = [];
  String? _productLoadError;

  @override
  void initState() {
    super.initState();
    _currentOrder = Map.from(widget.order);
    _orderItems = List<Map<String, dynamic>>.from(
      (_currentOrder['products'] ?? _currentOrder['items'] ?? []),
    );
    _loadAvailableProducts();
  }

  Future<void> _loadAvailableProducts() async {
    setState(() {
      _isLoadingProducts = true;
      _productLoadError = null;
    });

    try {
      print('🔍 Loading available products from HttpService...');
      final response = await HttpService.getProducts();
      print('📦 Products response received: ${response['success']}');

      if (response['success'] == true) {
        final productsData = response['data'];

        if (productsData != null) {
          List<Map<String, dynamic>> products;

          if (productsData is List) {
            products = List<Map<String, dynamic>>.from(productsData);
          } else if (productsData is Map && productsData['products'] != null) {
            products = List<Map<String, dynamic>>.from(productsData['products']);
          } else {
            throw Exception('Invalid products data structure');
          }

          print('✅ Loaded ${products.length} products successfully');

          if (products.isNotEmpty) {
            print('📋 First product structure: ${products[0].keys.toList()}');
            print('📋 First product: ${products[0]['nameEn']}');
          }

          if (mounted) {
            setState(() {
              _availableProducts = products;
              _isLoadingProducts = false;
            });
          }
        } else {
          print('⚠️ Response data is null');
          if (mounted) {
            setState(() {
              _productLoadError = 'No products data received';
              _isLoadingProducts = false;
            });
          }
        }
      } else {
        print('❌ Failed to load products: ${response['message']}');
        if (mounted) {
          setState(() {
            _productLoadError = response['message'] ?? 'Failed to load products';
            _isLoadingProducts = false;
          });
        }
      }
    } catch (e) {
      print('❌ Exception loading products: $e');
      if (mounted) {
        setState(() {
          _productLoadError = 'Error: $e';
          _isLoadingProducts = false;
        });
      }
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

  String _parseStatus(dynamic value) {
    if (value == null) return 'pending';
    if (value is String) return value.toLowerCase();
    return 'pending';
  }

  bool _canEditOrDeleteOrder(String status) {
    return status == 'pending' || status == 'confirmed' || status == 'confirmed_by_seller';
  }

  String _formatOrderId(String orderId) {
    if (orderId.isEmpty) return 'N/A';
    String cleanId = orderId.replaceAll('order_', '');
    return cleanId.length > 8 ? cleanId.substring(0, 8) : cleanId;
  }

  Widget _buildStatusChip(String status, LanguageProvider languageProvider) {
    Color chipColor;
    String statusText;

    switch (status.toLowerCase()) {
      case 'pending':
        chipColor = Colors.orange;
        statusText = languageProvider.getText('Pending', 'قيد الانتظار');
        break;
      case 'confirmed':
      case 'confirmed_by_seller':
        chipColor = Colors.blue;
        statusText = languageProvider.getText('Confirmed', 'مؤكد');
        break;
      case 'completed':
      case 'delivered':
        chipColor = Colors.green;
        statusText = languageProvider.getText('Delivered', 'تم التسليم');
        break;
      case 'cancelled':
        chipColor = Colors.red;
        statusText = languageProvider.getText('Cancelled', 'ملغى');
        break;
      default:
        chipColor = Colors.orange;
        statusText = languageProvider.getText('Pending', 'قيد الانتظار');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: chipColor.withOpacity(0.3)),
      ),
      child: Text(
        statusText,
        style: TextStyle(
          color: chipColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Future<void> _deleteOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.languageProvider.getText('Delete Order', 'حذف الطلب'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.languageProvider.getText(
                'Are you sure you want to delete this order?',
                'هل أنت متأكد من أنك تريد حذف هذا الطلب؟',
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.languageProvider.getText(
                        'Stock will be restored automatically',
                        'سيتم استعادة المخزون تلقائياً',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              widget.languageProvider.getText('Cancel', 'إلغاء'),
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(widget.languageProvider.getText('Delete', 'حذف')),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await OrderService.deleteOrder(_currentOrder['id']);

      if (response['success'] == true) {
        widget.onOrderDeleted(_currentOrder['id']);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.languageProvider.getText(
                  'Order deleted successfully',
                  'تم حذف الطلب بنجاح',
                ),
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        throw Exception(response['message'] ?? 'Failed to delete order');
      }
    } catch (e) {
      print('Error deleting order: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.languageProvider.getText(
                'Failed to delete order',
                'فشل حذف الطلب',
              ),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showEditOrderScreen() {
    print('🔄 Opening edit screen...');
    print('📦 Available products: ${_availableProducts.length}');
    print('🛒 Current items: ${_orderItems.length}');

    if (_isLoadingProducts) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.languageProvider.getText(
              'Loading products, please wait...',
              'جاري تحميل المنتجات، يرجى الانتظار...',
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    if (_availableProducts.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            widget.languageProvider.getText('No Products Available', 'لا توجد منتجات متاحة'),
          ),
          content: Text(
            _productLoadError ?? widget.languageProvider.getText(
              'Failed to load products. Would you like to retry?',
              'فشل تحميل المنتجات. هل تريد المحاولة مرة أخرى؟',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(widget.languageProvider.getText('Cancel', 'إلغاء')),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _loadAvailableProducts();
              },
              child: Text(widget.languageProvider.getText('Retry', 'إعادة المحاولة')),
            ),
          ],
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditOrderScreen(
          order: _currentOrder,
          orderItems: _orderItems,
          availableProducts: _availableProducts,
          languageProvider: widget.languageProvider,
          onOrderUpdated: (updatedOrder) {
            setState(() {
              _currentOrder = updatedOrder;
              _orderItems = List<Map<String, dynamic>>.from(
                (updatedOrder['products'] ?? updatedOrder['items'] ?? []),
              );
            });
            widget.reloadOrders();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = _parseStatus(_currentOrder['status']);
    final canEdit = _canEditOrDeleteOrder(status);
    final total = _parseDouble(_currentOrder['totalPrice']);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(
          widget.languageProvider.getText('Order Details', 'تفاصيل الطلب'),
          style: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: canEdit
            ? [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _isLoading ? null : _deleteOrder,
          ),
          IconButton(
            icon: _isLoadingProducts
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.edit, color: Colors.blue),
            onPressed: _isLoading ? null : _showEditOrderScreen,
          ),
        ]
            : null,
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: Color.fromRGBO(185, 82, 89, 1),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order Header Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${widget.languageProvider.getText('Order', 'طلب')} #${_formatOrderId(_currentOrder['id'])}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      _buildStatusChip(status, widget.languageProvider),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _currentOrder['createdAt'] ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Status Banner (if editable)
            if (canEdit)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.languageProvider.getText(
                          'Click edit to add products to your order',
                          'انقر على تعديل لإضافة المنتجات إلى طلبك',
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Customer Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.languageProvider.getText('Status:', 'الحالة:'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _getStatusText(status, widget.languageProvider),
                    style: TextStyle(
                      fontSize: 15,
                      color: _getStatusColor(status),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Products Section
            Text(
              '${widget.languageProvider.getText('Products', 'المنتجات:')} (${_orderItems.length})',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // Products List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _orderItems.length,
              itemBuilder: (context, index) {
                final item = _orderItems[index];
                return _buildProductItem(item);
              },
            ),

            const SizedBox(height: 16),

            // Total Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF0D47A1).withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.languageProvider.getText('Total:', 'المجموع:'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'DA ${total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0D47A1),
                    ),
                  ),
                ],
              ),
            ),

            // Action Buttons (if editable)
            if (canEdit) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _deleteOrder,
                      icon: const Icon(Icons.delete),
                      label: Text(widget.languageProvider.getText('Delete', 'حذف')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _showEditOrderScreen,
                      icon: _isLoadingProducts
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Icon(Icons.edit),
                      label: Text(widget.languageProvider.getText('Edit Order', 'تعديل الطلب')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ✅ WIDGET POUR AFFICHER UN PRODUIT AVEC URL
  Widget _buildProductItem(Map<String, dynamic> item) {
    final quantity = _parseInt(item['quantity']);
    final price = _parseDouble(item['price']);
    final unit = _parseDouble(item['unit']);
    final totalPrice = _parseDouble(item['totalPrice']);
    final nameEn = item['nameEn'] ?? 'Unknown';
    // ✅ Récupérer URL au lieu de base64
    final imageUrl = item['imageUrl'] ?? item['image'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          // ✅ Product Image avec NetworkImageWidget
          NetworkImageWidget(
            imageUrl: imageUrl,
            width: 60,
            height: 60,
            borderRadius: BorderRadius.circular(8),
            placeholderColor: Colors.grey[200],
            iconSize: 24,
          ),
          const SizedBox(width: 12),

          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nameEn,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'DA ${price.toStringAsFixed(0)} ${widget.languageProvider.getText('per unit', 'لكل وحدة')}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(185, 82, 89, 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'x$quantity',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color.fromRGBO(185, 82, 89, 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Price
          Text(
            'DA ${totalPrice.toStringAsFixed(0)}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D47A1),
            ),
          ),
        ],
      ),
    );
  }

  String _getStatusText(String status, LanguageProvider languageProvider) {
    switch (status.toLowerCase()) {
      case 'pending':
        return languageProvider.getText('Pending', 'قيد الانتظار');
      case 'confirmed':
      case 'confirmed_by_seller':
        return languageProvider.getText('Confirmed', 'مؤكد');
      case 'completed':
      case 'delivered':
        return languageProvider.getText('Delivered', 'تم التسليم');
      case 'cancelled':
        return languageProvider.getText('Cancelled', 'ملغى');
      default:
        return languageProvider.getText('Pending', 'قيد الانتظار');
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
      case 'confirmed_by_seller':
        return Colors.blue;
      case 'completed':
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }
}

// Note: EditOrderScreen serait trop long pour cet artifact
// Il suivrait le même pattern: remplacer base64Decode par NetworkImageWidget