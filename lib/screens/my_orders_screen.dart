import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../widgets/custom_bottom_navigation.dart';
import 'user_home_screen.dart';
import '../services/order_service.dart';
import '../services/auth_service.dart';
import 'order_detail_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({Key? key}) : super(key: key);

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  bool _isLoading = false;
  List<Map<String, dynamic>> _userOrders = [];
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();
  final AuthService _authService = AuthService();
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeUser();
    });
  }

  Future<void> _initializeUser() async {
    try {
      final user = await _authService.getCurrentUser();
      if (user != null && user['id'] != null) {
        setState(() {
          _currentUserId = user['id'];
        });
        await _loadUserOrders();
      }
    } catch (e) {
      print('Error initializing user: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadUserOrders() async {
    if (_currentUserId == null) {
      print('❌ No user logged in');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    print('🔍 Current User ID: $_currentUserId');

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      print('🔄 Fetching orders from MySQL...');

      final response = await OrderService.getUserOrders(_currentUserId!);

      if (response['success'] == true && response['data'] != null) {
        List<Map<String, dynamic>> loadedOrders =
        List<Map<String, dynamic>>.from(response['data']);

        // Trier par date
        loadedOrders.sort((a, b) {
          try {
            final dateA = _getOrderDate(a);
            final dateB = _getOrderDate(b);
            return dateB.compareTo(dateA);
          } catch (e) {
            return 0;
          }
        });

        print('✅ Final orders count: ${loadedOrders.length}');

        if (mounted) {
          setState(() {
            _userOrders = loadedOrders;
            _isLoading = false;
          });
        }
      } else {
        throw Exception(response['message'] ?? 'Failed to load orders');
      }
    } catch (e) {
      print('❌ Global error loading orders: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des commandes: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _removeOrderLocally(String orderId) {
    if (mounted) {
      setState(() {
        _userOrders.removeWhere((order) => order['id'] == orderId);
      });
    }
  }

  void _removeOrderFromDateGroup(String orderId, String dateKey) {
    if (mounted) {
      setState(() {
        _userOrders.removeWhere((order) => order['id'] == orderId);
      });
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
            title: Text(
              languageProvider.getText('My Orders', 'طلباتي'),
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
              onPressed: _navigateToHome,
            ),
            actions: [
              IconButton(
                icon: _isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
                    : const Icon(Icons.refresh, color: Colors.black),
                onPressed: _isLoading ? null : () => _loadUserOrders(),
              ),
              IconButton(
                icon: const Icon(Icons.home, color: Colors.black),
                onPressed: _navigateToHome,
              ),
            ],
          ),
          body: _isLoading
              ? const Center(
            child: CircularProgressIndicator(
              color: Color.fromRGBO(185, 82, 89, 1),
            ),
          )
              : _userOrders.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  languageProvider.getText('No Orders', 'لا توجد طلبات'),
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _loadUserOrders(),
                  icon: const Icon(Icons.refresh),
                  label: Text(languageProvider.getText('Refresh', 'تحديث')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromRGBO(185, 82, 89, 1),
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          )
              : RefreshIndicator(
            key: _refreshIndicatorKey,
            onRefresh: _loadUserOrders,
            child: _buildOrdersList(languageProvider),
          ),
          bottomNavigationBar: const CustomBottomNavigation(currentIndex: 1),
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

  DateTime _getOrderDate(Map<String, dynamic> data) {
    try {
      var createdAtField = data['createdAt'];
      if (createdAtField is String) {
        return DateTime.tryParse(createdAtField) ?? DateTime.now();
      } else {
        return DateTime.now();
      }
    } catch (_) {
      return DateTime.now();
    }
  }

  double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Widget _buildOrdersList(LanguageProvider languageProvider) {
    Map<String, List<Map<String, dynamic>>> groupedOrders = {};
    Map<String, double> totalPerDate = {};
    Map<String, DateTime> dateMap = {};

    for (var order in _userOrders) {
      DateTime date = _getOrderDate(order);
      String dateKey =
          '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

      groupedOrders.putIfAbsent(dateKey, () => []);
      groupedOrders[dateKey]!.add(order);
      dateMap[dateKey] = date;

      totalPerDate[dateKey] = (totalPerDate[dateKey] ?? 0) + _parseDouble(order['totalPrice']);
    }

    List<String> sortedDates = groupedOrders.keys.toList();
    sortedDates.sort((a, b) {
      DateTime dateA = dateMap[a] ?? DateTime.now();
      DateTime dateB = dateMap[b] ?? DateTime.now();
      return dateB.compareTo(dateA);
    });

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: sortedDates.length,
      itemBuilder: (context, index) {
        String dateKey = sortedDates[index];
        double total = totalPerDate[dateKey] ?? 0;
        List<Map<String, dynamic>> ordersForDate = groupedOrders[dateKey]!;

        return GestureDetector(
          onTap: () {
            _showOrdersForDate(context, ordersForDate, dateKey, languageProvider);
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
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
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color.fromRGBO(185, 82, 89, 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.shopping_basket_outlined,
                    color: Color.fromRGBO(185, 82, 89, 1),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  languageProvider.getText('Orders', 'الطلبات') +
                                      ' (${ordersForDate.length})',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  dateKey,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            languageProvider.getText('Multiple orders', 'عدة طلبات'),
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            '${total.toStringAsFixed(0)} DA',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showOrdersForDate(BuildContext context, List<Map<String, dynamic>> orders, String dateKey,
      LanguageProvider languageProvider) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrdersForDateScreen(
          orders: orders,
          dateKey: dateKey,
          languageProvider: languageProvider,
          onOrderDeleted: (deletedOrderId) {
            _removeOrderFromDateGroup(deletedOrderId, dateKey);
          },
          reloadOrders: _loadUserOrders,
        ),
      ),
    );
  }
}

// ===== OrdersForDateScreen =====
class OrdersForDateScreen extends StatefulWidget {
  final List<Map<String, dynamic>> orders;
  final String dateKey;
  final LanguageProvider languageProvider;
  final Function(String) onOrderDeleted;
  final Future<void> Function() reloadOrders;

  const OrdersForDateScreen({
    Key? key,
    required this.orders,
    required this.dateKey,
    required this.languageProvider,
    required this.onOrderDeleted,
    required this.reloadOrders,
  }) : super(key: key);

  @override
  State<OrdersForDateScreen> createState() => _OrdersForDateScreenState();
}

class _OrdersForDateScreenState extends State<OrdersForDateScreen> {
  late List<Map<String, dynamic>> _currentOrders;

  @override
  void initState() {
    super.initState();
    _currentOrders = List.from(widget.orders);
  }

  void _removeOrder(String orderId) {
    setState(() {
      _currentOrders.removeWhere((order) => order['id'] == orderId);
    });
    widget.onOrderDeleted(orderId);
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: chipColor.withOpacity(0.3)),
      ),
      child: Text(
        statusText,
        style: TextStyle(
          color: chipColor,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  String _formatOrderId(String orderId) {
    if (orderId.isEmpty) return 'N/A';
    String cleanId = orderId.replaceAll('order_', '');
    return cleanId.length > 8 ? cleanId.substring(0, 8) : cleanId;
  }

  @override
  Widget build(BuildContext context) {
    double totalForDate = _currentOrders.fold(0, (sum, order) {
      return sum + _parseDouble(order['totalPrice']);
    });

    return Directionality(
      textDirection: widget.languageProvider.textDirection,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F5F5),
        appBar: AppBar(
          title: Text('${widget.languageProvider.getText('Orders for', 'طلبات')} ${widget.dateKey}'),
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.black),
              onPressed: () async {
                await widget.reloadOrders();
                if (mounted) {
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_currentOrders.length} ${widget.languageProvider.getText('Orders', 'طلبات')}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(widget.dateKey, style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                    Text(
                      '${totalForDate.toStringAsFixed(0)} DA',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0D47A1),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.languageProvider.getText('Individual Orders:', 'الطلبات الفردية:'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _currentOrders.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.languageProvider.getText('No Orders', 'لا توجد طلبات'),
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
                    : ListView.builder(
                  itemCount: _currentOrders.length,
                  itemBuilder: (context, index) {
                    final order = _currentOrders[index];
                    return _buildOrderItem(order);
                  },
                ),
              ),
            ],
          ),
        ),
        // ✅ Pas de bottomNavigationBar ici car c'est un écran de détail
      ),
    );
  }

  Widget _buildOrderItem(Map<String, dynamic> order) {
    final orderId = order['id'] ?? 'N/A';
    final status = _parseStatus(order['status']);
    final total = _parseDouble(order['totalPrice']);
    final items = (order['items'] ?? order['products'] ?? []) as List<dynamic>;

    bool canEdit = _canEditOrDeleteOrder(status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OrderDetailScreen(
              order: order,
              onOrderDeleted: _removeOrder,
              reloadOrders: widget.reloadOrders,
              languageProvider: widget.languageProvider,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${widget.languageProvider.getText('Order', 'طلب')} #${_formatOrderId(orderId)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _buildStatusChip(status, widget.languageProvider),
              ],
            ),
            const SizedBox(height: 8),
            if (order['customerName'] != null &&
                order['customerName'].toString().isNotEmpty &&
                order['customerName'] != 'Unknown')
              Text(
                '${widget.languageProvider.getText('Customer:', 'العميل:')} ${order['customerName']}',
                style: const TextStyle(
                  color: Color.fromRGBO(185, 82, 89, 1),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (order['phone'] != null && order['phone'].toString().isNotEmpty)
              Text(
                '${widget.languageProvider.getText('Phone:', 'الهاتف:')} ${order['phone']}',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 13,
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${items.length} ${widget.languageProvider.getText('items', 'منتجات')}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${total.toStringAsFixed(0)} DA',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0D47A1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  widget.languageProvider.getText('View Details', 'عرض التفاصيل'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}