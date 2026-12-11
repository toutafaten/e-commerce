import 'package:flutter/material.dart';
import '../providers/language_provider.dart';
import '../services/order_service.dart';
import '../widgets/network_image_widget.dart';

class EditOrderScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  final List<Map<String, dynamic>> orderItems;
  final List<Map<String, dynamic>> availableProducts;
  final LanguageProvider languageProvider;
  final Function(Map<String, dynamic>) onOrderUpdated;

  const EditOrderScreen({
    Key? key,
    required this.order,
    required this.orderItems,
    required this.availableProducts,
    required this.languageProvider,
    required this.onOrderUpdated,
  }) : super(key: key);

  @override
  State<EditOrderScreen> createState() => _EditOrderScreenState();
}

class _EditOrderScreenState extends State<EditOrderScreen> {
  late List<Map<String, dynamic>> _selectedItems;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    // Clone les items existants
    _selectedItems = widget.orderItems.map((item) {
      // ✅ Debug: Afficher les données reçues
      print('📦 Order item loaded:');
      print('   - nameEn: ${item['nameEn']}');
      print('   - quantity: ${item['quantity']}');
      print('   - price: ${item['price']}');
      print('   - imageUrl: ${item['imageUrl']}');
      print('   - image: ${item['image']}');

      return Map<String, dynamic>.from(item);
    }).toList();

    print('✅ Total items loaded: ${_selectedItems.length}');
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

  void _addProduct(Map<String, dynamic> product) {
    setState(() {
      final existingIndex = _selectedItems.indexWhere(
            (item) => item['productId'] == product['id'],
      );

      if (existingIndex != -1) {
        // Augmenter la quantité
        _selectedItems[existingIndex]['quantity'] =
            _parseInt(_selectedItems[existingIndex]['quantity']) + 1;
        _selectedItems[existingIndex]['totalPrice'] =
            _parseInt(_selectedItems[existingIndex]['quantity']) *
                _parseDouble(_selectedItems[existingIndex]['price']) *
                _parseDouble(_selectedItems[existingIndex]['unit']);
      } else {
        // Ajouter nouveau produit
        final price = _parseDouble(product['price']);
        final unit = _parseDouble(product['unit']);

        // ✅ Récupérer l'image depuis plusieurs sources possibles
        String imageUrl = '';
        if (product['imageUrl'] != null && product['imageUrl'].toString().isNotEmpty) {
          imageUrl = product['imageUrl'].toString();
        } else if (product['image'] != null && product['image'].toString().isNotEmpty) {
          imageUrl = product['image'].toString();
        } else if (product['images'] != null && product['images'] is List && (product['images'] as List).isNotEmpty) {
          imageUrl = product['images'][0].toString();
        }

        print('➕ Adding product: ${product['nameEn']}, image: $imageUrl');

        _selectedItems.add({
          'productId': product['id'],
          'nameEn': product['nameEn'] ?? 'Unknown',
          'nameAr': product['nameAr'] ?? 'منتج غير معروف',
          'price': price,
          'unit': unit,
          'quantity': 1,
          'totalPrice': price * unit,
          'imageUrl': imageUrl,
          'image': imageUrl,
        });
      }
    });
  }

  void _removeProduct(int index) {
    setState(() {
      _selectedItems.removeAt(index);
    });
  }

  void _updateQuantity(int index, int newQuantity) {
    if (newQuantity <= 0) {
      _removeProduct(index);
      return;
    }

    setState(() {
      _selectedItems[index]['quantity'] = newQuantity;
      _selectedItems[index]['totalPrice'] =
          newQuantity *
              _parseDouble(_selectedItems[index]['price']) *
              _parseDouble(_selectedItems[index]['unit']);
    });
  }

  double _calculateTotal() {
    return _selectedItems.fold(0.0, (sum, item) {
      return sum + _parseDouble(item['totalPrice']);
    });
  }

  Future<void> _saveOrder() async {
    if (_selectedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.languageProvider.getText(
              'Please add at least one product',
              'يرجى إضافة منتج واحد على الأقل',
            ),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('💾 Saving order...');
      print('📦 Products to save: ${_selectedItems.length}');

      final orderData = {
        'customerName': widget.order['customerName'] ?? '',
        'phone': widget.order['phone'] ?? '',
        'address': widget.order['address'] ?? '',
        'email': widget.order['email'] ?? '',
        'status': widget.order['status'] ?? 'pending',
        'notes': widget.order['notes'] ?? '',
        'products': _selectedItems.map((item) {
          final productData = {
            'productId': item['productId'],
            'nameEn': item['nameEn'],
            'nameAr': item['nameAr'],
            'quantity': item['quantity'],
            'price': item['price'],
            'unit': item['unit'],
            'totalPrice': item['totalPrice'],
          };

          print('   - ${item['nameEn']}: qty=${item['quantity']}, total=${item['totalPrice']}');

          return productData;
        }).toList(),
        'totalPrice': _calculateTotal(),
      };

      print('💰 Total price: ${_calculateTotal()}');

      final response = await OrderService.updateOrder(
        widget.order['id'],
        orderData,
      );

      print('📡 Response: $response');

      if (response['success'] == true) {
        final updatedOrder = {
          ...widget.order,
          'products': _selectedItems,
          'totalPrice': _calculateTotal(),
        };

        widget.onOrderUpdated(updatedOrder);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.languageProvider.getText(
                  'Order updated successfully',
                  'تم تحديث الطلب بنجاح',
                ),
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context);
        }
      } else {
        throw Exception(response['message'] ?? 'Failed to update order');
      }
    } catch (e) {
      print('❌ Error updating order: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.languageProvider.getText('Failed to update order', 'فشل تحديث الطلب')}: $e',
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

  @override
  Widget build(BuildContext context) {
    final total = _calculateTotal();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(
          widget.languageProvider.getText('Edit Order', 'تعديل الطلب'),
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
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveOrder,
            child: Text(
              widget.languageProvider.getText('Save', 'حفظ'),
              style: const TextStyle(
                color: Color.fromRGBO(185, 82, 89, 1),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: Color.fromRGBO(185, 82, 89, 1),
        ),
      )
          : Column(
        children: [
          // Selected Items Section
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    '${widget.languageProvider.getText('Selected Products', 'المنتجات المختارة')} (${_selectedItems.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: _selectedItems.isEmpty
                      ? Center(
                    child: Text(
                      widget.languageProvider.getText(
                        'No products selected',
                        'لا توجد منتجات مختارة',
                      ),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _selectedItems.length,
                    itemBuilder: (context, index) {
                      return _buildSelectedItem(index);
                    },
                  ),
                ),
              ],
            ),
          ),

          // Divider
          Container(
            height: 8,
            color: Colors.grey[200],
          ),

          // Available Products Section
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    widget.languageProvider.getText(
                      'Available Products',
                      'المنتجات المتاحة',
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: widget.availableProducts.length,
                    itemBuilder: (context, index) {
                      return _buildAvailableProduct(
                        widget.availableProducts[index],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Total Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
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
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedItem(int index) {
    final item = _selectedItems[index];
    final quantity = _parseInt(item['quantity']);
    final price = _parseDouble(item['price']);
    final unit = _parseDouble(item['unit']);
    final totalPrice = _parseDouble(item['totalPrice']);
    final nameEn = item['nameEn'] ?? 'Unknown';
    final nameAr = item['nameAr'] ?? 'منتج غير معروف';

    // ✅ Essayer plusieurs clés pour l'image
    String imageUrl = '';
    if (item['imageUrl'] != null && item['imageUrl'].toString().isNotEmpty) {
      imageUrl = item['imageUrl'].toString();
    } else if (item['image'] != null && item['image'].toString().isNotEmpty) {
      imageUrl = item['image'].toString();
    } else if (item['images'] != null && item['images'] is List && (item['images'] as List).isNotEmpty) {
      imageUrl = item['images'][0].toString();
    }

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
          // Image avec NetworkImageWidget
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
                  widget.languageProvider.currentLanguage == 'ar' ? nameAr : nameEn,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'DA ${price.toStringAsFixed(0)} × ${unit.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                // Quantity Controls
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _updateQuantity(index, quantity - 1),
                      icon: const Icon(Icons.remove_circle_outline),
                      iconSize: 24,
                      color: const Color.fromRGBO(185, 82, 89, 1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(185, 82, 89, 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$quantity',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color.fromRGBO(185, 82, 89, 1),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _updateQuantity(index, quantity + 1),
                      icon: const Icon(Icons.add_circle_outline),
                      iconSize: 24,
                      color: const Color.fromRGBO(185, 82, 89, 1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Price and Delete
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () => _removeProduct(index),
                icon: const Icon(Icons.close),
                iconSize: 20,
                color: Colors.red,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(height: 8),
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
        ],
      ),
    );
  }

  Widget _buildAvailableProduct(Map<String, dynamic> product) {
    final nameEn = product['nameEn'] ?? 'Unknown';
    final nameAr = product['nameAr'] ?? 'منتج غير معروف';
    final price = _parseDouble(product['price']);
    final unit = _parseDouble(product['unit']);
    final stock = _parseInt(product['quantity'] ?? product['stock']);

    // ✅ Récupérer l'image depuis plusieurs sources possibles
    String imageUrl = '';
    if (product['imageUrl'] != null && product['imageUrl'].toString().isNotEmpty) {
      imageUrl = product['imageUrl'].toString();
    } else if (product['image'] != null && product['image'].toString().isNotEmpty) {
      imageUrl = product['image'].toString();
    } else if (product['images'] != null && product['images'] is List && (product['images'] as List).isNotEmpty) {
      imageUrl = product['images'][0].toString();
    }

    final isSelected = _selectedItems.any(
          (item) => item['productId'] == product['id'],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? const Color.fromRGBO(185, 82, 89, 0.5)
              : Colors.grey.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          // Image avec NetworkImageWidget
          NetworkImageWidget(
            imageUrl: imageUrl,
            width: 50,
            height: 50,
            borderRadius: BorderRadius.circular(8),
            placeholderColor: Colors.grey[200],
            iconSize: 20,
          ),
          const SizedBox(width: 12),

          // Product Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.languageProvider.currentLanguage == 'ar' ? nameAr : nameEn,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'DA ${price.toStringAsFixed(0)} × ${unit.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF0D47A1),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.languageProvider.getText('Stock', 'المخزون')}: $stock',
                  style: TextStyle(
                    fontSize: 11,
                    color: stock > 0 ? Colors.green[600] : Colors.red[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Add Button
          IconButton(
            onPressed: stock > 0 ? () => _addProduct(product) : null,
            icon: Icon(
              isSelected ? Icons.check_circle : Icons.add_circle_outline,
              color: stock > 0
                  ? (isSelected
                  ? const Color.fromRGBO(185, 82, 89, 1)
                  : Colors.blue)
                  : Colors.grey,
            ),
            iconSize: 28,
          ),
        ],
      ),
    );
  }
}