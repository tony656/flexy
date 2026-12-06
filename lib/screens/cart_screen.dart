import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  List<Map<String, dynamic>> _items = [];
  double _total = 0;
  bool _loading = true;
  final Set<int> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  Future<void> _loadCart() async {
    final buyer = UserSession.user;
    if (buyer == null) return;
    setState(() => _loading = true);
    try {
      final result = await ApiService.getCart(
        buyerId: int.tryParse(buyer['id'].toString()) ?? 0,
      );
      if (mounted && result['success'] == true) {
        setState(() {
          _items = List<Map<String, dynamic>>.from(result['items'] ?? []);
          _total = (result['total'] ?? 0).toDouble();
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _removeItem(int cartId) async {
    if (_processingIds.contains(cartId)) return;
    setState(() => _processingIds.add(cartId));
    try {
      final result = await ApiService.removeFromCart(cartId: cartId);
      if (mounted && result['success'] == true) {
        await _loadCart();
        _showSnack('Removed from cart', AppColors.yellow, Icons.delete_rounded);
      }
    } catch (_) {
      _showSnack('Failed to remove item', Colors.red, Icons.error_outline);
    } finally {
      if (mounted) setState(() => _processingIds.remove(cartId));
    }
  }

  Future<void> _placeOrder(Map<String, dynamic> item) async {
    final buyer = UserSession.user;
    if (buyer == null) return;
    final cartId = int.tryParse(item['id'].toString()) ?? 0;
    if (_processingIds.contains(cartId)) return;
    setState(() => _processingIds.add(cartId));

    try {
      final result = await ApiService.placeOrder(
        buyerId: int.tryParse(buyer['id'].toString()) ?? 0,
        serviceId: int.tryParse(item['service_id'].toString()) ?? 0,
        quantity: int.tryParse(item['quantity'].toString()) ?? 1,
      );
      if (mounted) {
        _showSnack(
          result['message'] ?? 'Order placed',
          result['success'] == true ? AppColors.yellow : Colors.red,
          result['success'] == true
              ? Icons.check_circle_rounded
              : Icons.error_outline,
        );
        if (result['success'] == true) await _loadCart();
      }
    } catch (e) {
      _showSnack('Error: $e', Colors.red, Icons.error_outline);
    } finally {
      if (mounted) setState(() => _processingIds.remove(cartId));
    }
  }

  Future<void> _placeAllOrders() async {
    final itemsToOrder = List<Map<String, dynamic>>.from(_items);
    for (final item in itemsToOrder) {
      await _placeOrder(item);
    }
  }

  void _showSnack(String message, Color bg, IconData icon) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: bg,
          content: Row(
            children: [
              Icon(icon, color: AppColors.black, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final imageUrl = item['image_url']?.toString() ?? '';
    final cartId = int.tryParse(item['id'].toString()) ?? 0;
    final qty = int.tryParse(item['quantity'].toString()) ?? 1;
    final price = double.tryParse(item['price'].toString()) ?? 0;
    final isProcessing = _processingIds.contains(cartId);

    return Dismissible(
      key: ValueKey('cart_item_$cartId'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        await _removeItem(cartId);
        return false;
      },
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.only(right: 28),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
      ),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: isProcessing ? 0.55 : 1,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.black.withValues(alpha: 0.05)),
            boxShadow: [
              BoxShadow(
                color: AppColors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: isProcessing ? null : () => Navigator.pushNamed(
                context,
                '/service-detail',
                arguments: item,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product image
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: imageUrl.startsWith('http')
                          ? Image.network(
                              imageUrl,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _imagePlaceholder(),
                            )
                          : _imagePlaceholder(),
                    ),
                    const SizedBox(width: 12),
                    // Details
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['service_name'] ?? 'Food Item',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.black,
                              fontSize: 15,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.storefront_rounded,
                                size: 13,
                                color: AppColors.grey,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  item['seller_name'] ?? 'Unknown',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.black.withValues(
                                    alpha: 0.06,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Qty $qty',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.black,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Text(
                                'TSh ${(price * qty).toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.yellow,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Actions
                    Column(
                      children: [
                        _actionButton(
                          icon: Icons.close_rounded,
                          color: Colors.red.shade400,
                          onTap: isProcessing
                              ? null
                              : () => _removeItem(cartId),
                        ),
                        const SizedBox(height: 6),
                        _actionButton(
                          icon: Icons.check_rounded,
                          color: AppColors.black,
                          bg: AppColors.yellow,
                          onTap: isProcessing ? null : () => Navigator.pushNamed(
                            context,
                            '/service-detail',
                            arguments: item,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [
            AppColors.yellow.withValues(alpha: 0.35),
            AppColors.yellow.withValues(alpha: 0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Icon(Icons.store_rounded, color: AppColors.black, size: 30),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required Color color,
    Color? bg,
    VoidCallback? onTap,
  }) {
    return Material(
      color: bg ?? color.withValues(alpha: 0.1),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            color: bg != null ? AppColors.black : color,
            size: 18,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: AppBar(
        title: const Text(
          'My Cart',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.yellow,
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          if (_items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_items.length} item${_items.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      color: AppColors.black,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.yellow),
            )
          : _items.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.yellow,
                    backgroundColor: AppColors.black,
                    onRefresh: _loadCart,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(top: 12, bottom: 12),
                      itemCount: _items.length,
                      itemBuilder: (context, index) =>
                          _buildItem(_items[index]),
                    ),
                  ),
                ),
                _buildCheckoutBar(),
              ],
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.yellow.withValues(alpha: 0.25),
                    AppColors.yellow.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(
                Icons.shopping_cart_outlined,
                size: 52,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your cart is empty',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Browse the dashboard and add food items\nto get started.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.grey,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 220,
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.black,
                  foregroundColor: AppColors.yellow,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
                label: const Text(
                  'Continue Shopping',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckoutBar() {
    final isAnyProcessing = _processingIds.isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'TSh ${_total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.black,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_items.length} item${_items.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    foregroundColor: AppColors.yellow,
                    disabledBackgroundColor: AppColors.black.withValues(
                      alpha: 0.5,
                    ),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: isAnyProcessing ? null : _placeAllOrders,
                  child: isAnyProcessing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation(
                              AppColors.yellow,
                            ),
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_bag_rounded, size: 20),
                            SizedBox(width: 8),
                            Text(
                              'Place All Orders',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
