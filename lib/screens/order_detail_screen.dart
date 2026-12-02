import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _loading = false;
  bool _showReview = false;
  int _reviewRating = 5;
  final _reviewCommentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkAutoConfirm();
  }

  void _checkAutoConfirm() {
    final status = widget.order['status'];
    final createdAt = widget.order['created_at'];
    if (status == 'arrived' && createdAt != null) {
      try {
        final arrivedTime = DateTime.tryParse(createdAt.toString()) ?? DateTime.now();
        final thirtyMinAgo = DateTime.now().subtract(const Duration(minutes: 30));
        if (arrivedTime.isBefore(thirtyMinAgo)) {
          _autoConfirmOrder();
        }
      } catch (_) {}
    }
  }

  Future<void> _autoConfirmOrder() async {
    final orderId = int.tryParse(widget.order['id'].toString()) ?? 0;
    try {
      await ApiService.updateOrderStatus(orderId: orderId, status: 'completed');
      if (mounted) {
        setState(() {
          widget.order['status'] = 'completed';
        });
      }
    } catch (_) {}
  }

  Future<void> _updateStatus(String status) async {
    final orderId = int.tryParse(widget.order['id'].toString()) ?? 0;
    setState(() => _loading = true);
    try {
      final result = await ApiService.updateOrderStatus(orderId: orderId, status: status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Status updated')),
        );
        if (result['success'] == true) {
          setState(() {
            widget.order['status'] = status;
          });
          if (status == 'completed') {
            setState(() => _showReview = true);
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancelOrder() async {
    final orderId = int.tryParse(widget.order['id'].toString()) ?? 0;
    setState(() => _loading = true);
    try {
      final result = await ApiService.updateOrderStatus(orderId: orderId, status: 'cancelled');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Order cancelled')),
        );
        if (result['success'] == true) {
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _callPhone(String? phone) {
    if (phone == null || phone.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Calling $phone...')),
    );
  }

  Future<void> _submitDeliveryReview() async {
    final orderId = int.tryParse(widget.order['id'].toString()) ?? 0;
    final buyer = UserSession.user;
    final deliveryGuyId = int.tryParse(widget.order['delivery_guy_id']?.toString() ?? '0') ?? 0;

    if (buyer == null || deliveryGuyId == 0) return;

    setState(() => _loading = true);
    try {
      final result = await ApiService.addDeliveryReview(
        orderId: orderId,
        deliveryGuyId: deliveryGuyId,
        buyerId: int.tryParse(buyer['id'].toString()) ?? 0,
        rating: _reviewRating,
        comment: _reviewCommentController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Review submitted')),
        );
        if (result['success'] == true) {
          setState(() => _showReview = false);
          _reviewCommentController.clear();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _normalizeStatus(String status) {
    if (status == 'pending') return 'placed';
    return status;
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'placed': return 'Order Placed';
      case 'accepted': return 'Order Accepted';
      case 'on_route': return 'On Route';
      case 'arrived': return 'Arrived';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default: return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'placed': return Colors.grey;
      case 'accepted': return Colors.blue;
      case 'on_route': return Colors.orange;
      case 'arrived': return Colors.purple;
      case 'completed': return Colors.green;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }

  int _getStatusIndex(String status) {
    switch (status) {
      case 'placed': return 0;
      case 'accepted': return 1;
      case 'on_route': return 2;
      case 'arrived': return 3;
      case 'completed': return 4;
      default: return 0;
    }
  }

  Widget _InfoRow({required IconData icon, required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.yellow.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: AppColors.yellow, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 12, color: AppColors.grey, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 14, color: AppColors.black, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final status = order['status'] ?? 'placed';
    final normalizedStatus = _normalizeStatus(status);
    final buyerName = order['buyer_name'] ?? 'Unknown';
    final sellerName = order['seller_name'] ?? 'Unknown';
    final deliveryGuyName = order['delivery_guy_name'] ?? 'Not assigned';
    final deliveryGuyPhone = order['delivery_guy_phone'] ?? '';
    final sellerPhone = order['seller_phone'] ?? '';
    final serviceName = order['service_name'] ?? 'Service';
    final price = double.tryParse(order['total_price'].toString()) ?? 0;
    final quantity = int.tryParse(order['quantity'].toString()) ?? 1;
    final imageUrl = order['image_url'] ?? '';
    final isBuyer = UserSession.userType == 'buyer';
    final isSeller = UserSession.userType == 'seller';
    final isDeliveryGuy = UserSession.userType == 'delivery';
    final isCompleted = normalizedStatus == 'completed';
    final isCancelled = normalizedStatus == 'cancelled';
    final canConfirm = isBuyer && normalizedStatus == 'arrived' && !isCompleted;
    final deliveryGuyAssigned = widget.order['delivery_guy_id'] != null && widget.order['delivery_guy_id'] != 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.yellow,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.yellow))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Order #${order['id']}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: _getStatusColor(status).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _getStatusLabel(status),
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _getStatusColor(status)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ...List.generate(5, (index) {
                          final statuses = ['placed', 'accepted', 'on_route', 'arrived', 'completed'];
                          final s = statuses[index];
                          final isActive = _getStatusIndex(status) >= index;
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: isActive ? _getStatusColor(s) : Colors.grey.withValues(alpha: 0.2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${index + 1}',
                                        style: TextStyle(
                                          color: isActive ? Colors.white : Colors.grey,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (index < 4)
                                    Container(
                                      width: 1,
                                      height: 24,
                                      color: isActive ? _getStatusColor(s) : Colors.grey.withValues(alpha: 0.2),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _getStatusLabel(s),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isActive ? _getStatusColor(s) : Colors.grey,
                                ),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text('Order Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                  const SizedBox(height: 12),
                  _InfoRow(icon: Icons.store_rounded, label: 'Seller', value: sellerName),
                  const SizedBox(height: 8),
                  _InfoRow(icon: Icons.person_rounded, label: 'Buyer', value: buyerName),
                  if (deliveryGuyAssigned) ...[
                    const SizedBox(height: 8),
                    _InfoRow(icon: Icons.local_shipping_rounded, label: 'Delivery Guy', value: deliveryGuyName),
                  ],
                  const SizedBox(height: 8),
                  _InfoRow(icon: Icons.shopping_cart_rounded, label: 'Service', value: serviceName),
                  const SizedBox(height: 8),
                  _InfoRow(icon: Icons.numbers_rounded, label: 'Quantity', value: '$quantity'),
                  const SizedBox(height: 8),
                  _InfoRow(icon: Icons.attach_money_rounded, label: 'Total', value: 'TSh ${price.toStringAsFixed(2)}'),
                  const SizedBox(height: 24),
                  if (isBuyer && !isCompleted && !isCancelled) ...[
                    const Text('Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: BrandButton(
                              label: deliveryGuyAssigned ? 'Call Delivery Guy' : 'Call Seller',
                              icon: Icons.phone_rounded,
                              onPressed: () => _callPhone(deliveryGuyAssigned ? deliveryGuyPhone : sellerPhone),
                              inverted: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: BrandButton(
                              label: 'Suspend Order',
                              icon: Icons.pause_rounded,
                              onPressed: () => _updateStatus('cancelled'),
                              inverted: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (canConfirm) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: BrandButton(
                          label: 'Confirm Delivery',
                          icon: Icons.check_circle_rounded,
                          onPressed: () => setState(() => _showReview = true),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ] else if (isSeller && normalizedStatus == 'placed' && !isCompleted) ...[
                    const Text('Seller Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: BrandButton(
                        label: 'Accept Order',
                        icon: Icons.check_rounded,
                        onPressed: () => _updateStatus('accepted'),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else if (isSeller && normalizedStatus == 'accepted' && !isCompleted) ...[
                    const Text('Seller Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: BrandButton(
                        label: 'Assign Delivery Guy',
                        icon: Icons.local_shipping_rounded,
                        onPressed: () => _showAssignDeliveryGuyDialog(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else if (isSeller && normalizedStatus == 'on_route' && !isCompleted) ...[
                    const Text('Seller Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: BrandButton(
                        label: 'Assign Delivery Guy',
                        icon: Icons.local_shipping_rounded,
                        onPressed: () => _showAssignDeliveryGuyDialog(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else if (isSeller && normalizedStatus == 'arrived' && !isCompleted) ...[
                    const Text('Seller Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: BrandButton(
                        label: 'Assign Delivery Guy',
                        icon: Icons.local_shipping_rounded,
                        onPressed: () => _showAssignDeliveryGuyDialog(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else if (isDeliveryGuy && normalizedStatus != 'completed' && normalizedStatus != 'cancelled') ...[
                    const Text('Delivery Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    if (normalizedStatus == 'accepted') ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: BrandButton(
                          label: 'Start Delivery (On Route)',
                          icon: Icons.directions_rounded,
                          onPressed: () => _updateStatus('on_route'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (normalizedStatus == 'on_route') ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: BrandButton(
                          label: 'Mark as Arrived',
                          icon: Icons.location_on_rounded,
                          onPressed: () => _updateStatus('arrived'),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                  const SizedBox(height: 24),
                  if (_showReview) ...[
                    const Text('Rate Delivery Guy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black)),
                    const SizedBox(height: 12),
                    Text('How was your delivery experience?', style: const TextStyle(fontSize: 14, color: AppColors.grey)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) => IconButton(
                        icon: Icon(
                          i < _reviewRating ? Icons.star : Icons.star_border,
                          color: AppColors.yellow,
                          size: 32,
                        ),
                        onPressed: () => setState(() => _reviewRating = i + 1),
                      )),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _reviewCommentController,
                      decoration: const InputDecoration(
                        labelText: 'Comment (optional)',
                        hintText: 'Tell us about your delivery...',
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: BrandButton(
                        label: _loading ? 'Submitting...' : 'Submit Review',
                        loading: _loading,
                        onPressed: _submitDeliveryReview,
                        icon: Icons.rate_review_rounded,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ],
              ),
            ),
    );
  }

  void _showAssignDeliveryGuyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Delivery Guy'),
        content: FutureBuilder<Map<String, dynamic>>(
          future: ApiService.getDeliveryGuys(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || !snapshot.data!['success']) {
              return const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final guys = snapshot.data!['delivery_guys'] as List;
            if (guys.isEmpty) {
              return const SizedBox(
                height: 100,
                child: Center(child: Text('No delivery guys available')),
              );
            }
            return SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: guys.length,
                itemBuilder: (context, index) {
                  final guy = guys[index];
                  return ListTile(
                    title: Text(guy['name'] ?? 'Unknown'),
                    subtitle: Text(guy['phone'] ?? ''),
                    onTap: () {
                      Navigator.pop(context);
                      _assignDeliveryGuy(int.tryParse(guy['id'].toString()) ?? 0);
                    },
                  );
                },
              ),
            );
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ],
      ),
    );
  }

  Future<void> _assignDeliveryGuy(int deliveryGuyId) async {
    final orderId = int.tryParse(widget.order['id'].toString()) ?? 0;
    setState(() => _loading = true);
    try {
      final result = await ApiService.assignDeliveryGuy(orderId: orderId, deliveryGuyId: deliveryGuyId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Delivery guy assigned')),
        );
        if (result['success'] == true) {
          setState(() {
            widget.order['delivery_guy_id'] = deliveryGuyId;
          });
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
