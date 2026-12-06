import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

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

class _OrderDetailScreenState extends State<OrderDetailScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = false;
  bool _showReview = false;
  int _reviewRating = 5;
  final _reviewCommentController = TextEditingController();
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _animController.forward();
    _checkAutoConfirm();
  }

  @override
  void dispose() {
    _animController.dispose();
    _reviewCommentController.dispose();
    super.dispose();
  }

  // ── Helper methods ──────────────────────────────────────────

  String _normalizeStatus(String status) {
    final s = status.toLowerCase().trim();
    if (s.contains('placed') || s.contains('new')) return 'placed';
    if (s.contains('accepted') || s.contains('confirmed')) return 'accepted';
    if (s.contains('on_route') || s.contains('on-route') || s.contains('shipping')) return 'on_route';
    if (s.contains('arrived') || s.contains('delivering')) return 'arrived';
    if (s.contains('completed') || s.contains('done')) return 'completed';
    if (s.contains('cancelled') || s.contains('canceled') || s.contains('suspended')) return 'cancelled';
    return s;
  }

  int _getStatusIndex(String status) {
    final statuses = ['placed', 'accepted', 'on_route', 'arrived', 'completed'];
    return statuses.indexOf(_normalizeStatus(status));
  }

  Color _getStatusColor(String status) {
    switch (_normalizeStatus(status)) {
      case 'placed': return Colors.blue;
      case 'accepted': return Colors.green;
      case 'on_route': return Colors.orange;
      case 'arrived': return Colors.purple;
      case 'completed': return Colors.teal;
      case 'cancelled': return Colors.red;
      default: return Colors.grey;
    }
  }

  String _getStatusLabel(String status) {
    switch (_normalizeStatus(status)) {
      case 'placed': return 'Order Placed';
      case 'accepted': return 'Accepted';
      case 'on_route': return 'On the Way';
      case 'arrived': return 'Arrived';
      case 'completed': return 'Completed';
      case 'cancelled': return 'Cancelled';
      default: return status;
    }
  }

  void _checkAutoConfirm() {
    // Placeholder for auto-confirm logic
  }

  Future<void> _callPhone(String phone) async {
    final url = 'tel:$phone';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not launch phone dialer')),
        );
      }
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    final orderId = int.tryParse(widget.order['id']?.toString() ?? '0') ?? 0;
    if (orderId == 0) return;
    try {
      final result = await ApiService.updateOrderStatus(
        orderId: orderId,
        status: newStatus,
      );
      if (mounted && result['success'] == true) {
        setState(() {
          widget.order['status'] = newStatus;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order status updated to $newStatus')),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Update failed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _cancelOrder() async {
    final orderId = int.tryParse(widget.order['id']?.toString() ?? '0') ?? 0;
    if (orderId == 0) return;
    try {
      final result = await ApiService.cancelOrder(orderId: orderId);
      if (mounted && result['success'] == true) {
        setState(() {
          widget.order['status'] = 'cancelled';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order cancelled')),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Cancel failed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showAssignDeliveryGuyDialog() {
    // Placeholder for delivery guy assignment dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Delivery guy assignment coming soon')),
    );
  }

  Future<void> _submitDeliveryReview() async {
    final orderId = int.tryParse(widget.order['id']?.toString() ?? '0') ?? 0;
    if (orderId == 0) return;
    try {
      final result = await ApiService.addDeliveryReview(
        orderId: orderId,
        deliveryGuyId: int.tryParse(widget.order['delivery_guy_id']?.toString() ?? '0') ?? 0,
        buyerId: int.tryParse(widget.order['buyer_id']?.toString() ?? '0') ?? 0,
        rating: _reviewRating,
        comment: _reviewCommentController.text.trim(),
      );
      if (mounted && result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review submitted')),
        );
        setState(() => _showReview = false);
        _reviewCommentController.clear();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Review failed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  // ──────────────────────────────────────────────────────────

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
    final deliveryGuyAssigned =
        order['delivery_guy_id'] != null && order['delivery_guy_id'] != 0;
    final statusColor = _getStatusColor(status);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        title: const Text(
          'Order Details',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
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
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.yellow),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Status Hero Card ──────────────────────────────
                    _StatusHeroCard(
                      status: status,
                      statusColor: statusColor,
                      orderId: order['id'].toString(),
                      price: price,
                      serviceName: serviceName,
                      imageUrl: imageUrl,
                      getStatusLabel: _getStatusLabel,
                      getStatusIndex: _getStatusIndex,
                      getStatusColor: _getStatusColor,
                    ),
                    const SizedBox(height: 16),

                    // ── Progress Timeline ─────────────────────────────
                    _ProgressTimeline(
                      status: status,
                      getStatusIndex: _getStatusIndex,
                      getStatusColor: _getStatusColor,
                      getStatusLabel: _getStatusLabel,
                    ),
                    const SizedBox(height: 16),

                    // ── People / Info Card ────────────────────────────
                    _SectionCard(
                      title: 'Order Information',
                      icon: Icons.receipt_long_rounded,
                      children: [
                        _ModernInfoRow(
                          icon: Icons.store_rounded,
                          label: 'Seller',
                          value: sellerName,
                          color: Colors.blue,
                          onTap: sellerPhone.isNotEmpty
                              ? () => _callPhone(sellerPhone)
                              : null,
                        ),
                        _ModernInfoRow(
                          icon: Icons.person_rounded,
                          label: 'Buyer',
                          value: buyerName,
                          color: Colors.purple,
                        ),
                        if (deliveryGuyAssigned)
                          _ModernInfoRow(
                            icon: Icons.local_shipping_rounded,
                            label: 'Delivery Guy',
                            value: deliveryGuyName,
                            color: Colors.orange,
                            onTap: deliveryGuyPhone.isNotEmpty
                                ? () => _callPhone(deliveryGuyPhone)
                                : null,
                          ),
                        _ModernInfoRow(
                          icon: Icons.shopping_bag_rounded,
                          label: 'Service',
                          value: serviceName,
                          color: Colors.teal,
                        ),
                        _ModernInfoRow(
                          icon: Icons.numbers_rounded,
                          label: 'Quantity',
                          value: '$quantity',
                          color: Colors.indigo,
                        ),
                        _ModernInfoRow(
                          icon: Icons.payments_rounded,
                          label: 'Total Amount',
                          value: 'TSh ${price.toStringAsFixed(2)}',
                          color: Colors.green,
                          isHighlight: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Actions ───────────────────────────────────────
                    ..._buildActionSection(
                      context: context,
                      isBuyer: isBuyer,
                      isSeller: isSeller,
                      isDeliveryGuy: isDeliveryGuy,
                      isCompleted: isCompleted,
                      isCancelled: isCancelled,
                      canConfirm: canConfirm,
                      deliveryGuyAssigned: deliveryGuyAssigned,
                      deliveryGuyPhone: deliveryGuyPhone,
                      sellerPhone: sellerPhone,
                      normalizedStatus: normalizedStatus,
                    ),

                    // ── Review Section ────────────────────────────────
                    if (_showReview) ...[
                      const SizedBox(height: 16),
                      _ReviewCard(
                        rating: _reviewRating,
                        commentController: _reviewCommentController,
                        loading: _loading,
                        onRatingChanged: (v) =>
                            setState(() => _reviewRating = v),
                        onSubmit: _submitDeliveryReview,
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  List<Widget> _buildActionSection({
    required BuildContext context,
    required bool isBuyer,
    required bool isSeller,
    required bool isDeliveryGuy,
    required bool isCompleted,
    required bool isCancelled,
    required bool canConfirm,
    required bool deliveryGuyAssigned,
    required String deliveryGuyPhone,
    required String sellerPhone,
    required String normalizedStatus,
  }) {
    final widgets = <Widget>[];

    Widget sectionTitle(String title) => Padding(
      padding: const EdgeInsets.only(bottom: 12, top: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.black,
          letterSpacing: -0.2,
        ),
      ),
    );

    if (isBuyer && !isCompleted && !isCancelled) {
      widgets.add(sectionTitle('Quick Actions'));
      widgets.add(
        Row(
          children: [
            Expanded(
              child: _ActionTile(
                icon: Icons.phone_rounded,
                label: deliveryGuyAssigned ? 'Call Driver' : 'Call Seller',
                color: Colors.blue,
                onTap: () => _callPhone(
                  deliveryGuyAssigned ? deliveryGuyPhone : sellerPhone,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionTile(
                icon: Icons.pause_circle_rounded,
                label: 'Suspend',
                color: Colors.red,
                onTap: () => _confirmCancel(),
              ),
            ),
          ],
        ),
      );
      if (canConfirm) {
        widgets.add(const SizedBox(height: 16));
        widgets.add(
          SizedBox(
            width: double.infinity,
            height: 52,
            child: BrandButton(
              label: 'Confirm Delivery',
              icon: Icons.check_circle_rounded,
              onPressed: () => setState(() => _showReview = true),
            ),
          ),
        );
      }
    } else if (isSeller && !isCompleted && !isCancelled) {
      widgets.add(sectionTitle('Seller Actions'));
      if (normalizedStatus == 'placed') {
        widgets.add(
          SizedBox(
            width: double.infinity,
            height: 52,
            child: BrandButton(
              label: 'Accept Order',
              icon: Icons.check_rounded,
              onPressed: () => _updateStatus('accepted'),
            ),
          ),
        );
      } else {
        widgets.add(
          SizedBox(
            width: double.infinity,
            height: 52,
            child: BrandButton(
              label: 'Assign Delivery Guy',
              icon: Icons.local_shipping_rounded,
              onPressed: () => _showAssignDeliveryGuyDialog(),
            ),
          ),
        );
      }
    } else if (isDeliveryGuy && !isCompleted && !isCancelled) {
      widgets.add(sectionTitle('Delivery Actions'));
      if (normalizedStatus == 'accepted') {
        widgets.add(
          SizedBox(
            width: double.infinity,
            height: 52,
            child: BrandButton(
              label: 'Start Delivery',
              icon: Icons.directions_rounded,
              onPressed: () => _updateStatus('on_route'),
            ),
          ),
        );
      } else if (normalizedStatus == 'on_route') {
        widgets.add(
          SizedBox(
            width: double.infinity,
            height: 52,
            child: BrandButton(
              label: 'Mark as Arrived',
              icon: Icons.location_on_rounded,
              onPressed: () => _updateStatus('arrived'),
            ),
          ),
        );
      }
    }

    return widgets;
  }

  Future<void> _confirmCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Suspend Order?'),
        content: const Text(
          'Are you sure you want to suspend this order? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Order'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Suspend', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) _cancelOrder();
  }
}

// ═══════════════════════════════════════════════════════════════
// Reusable UI Components
// ═══════════════════════════════════════════════════════════════

class _StatusHeroCard extends StatelessWidget {
  final String status;
  final Color statusColor;
  final String orderId;
  final double price;
  final String serviceName;
  final String imageUrl;
  final String Function(String) getStatusLabel;
  final int Function(String) getStatusIndex;
  final Color Function(String) getStatusColor;

  const _StatusHeroCard({
    required this.status,
    required this.statusColor,
    required this.orderId,
    required this.price,
    required this.serviceName,
    required this.imageUrl,
    required this.getStatusLabel,
    required this.getStatusIndex,
    required this.getStatusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.black, const Color(0xFF2A2A2A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      getStatusLabel(status).toUpperCase(),
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '#$orderId',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            serviceName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'TSh ',
                style: TextStyle(
                  color: AppColors.yellow.withValues(alpha: 0.8),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                price.toStringAsFixed(2),
                style: const TextStyle(
                  color: AppColors.yellow,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressTimeline extends StatelessWidget {
  final String status;
  final int Function(String) getStatusIndex;
  final Color Function(String) getStatusColor;
  final String Function(String) getStatusLabel;

  const _ProgressTimeline({
    required this.status,
    required this.getStatusIndex,
    required this.getStatusColor,
    required this.getStatusLabel,
  });

  @override
  Widget build(BuildContext context) {
    final statuses = ['placed', 'accepted', 'on_route', 'arrived', 'completed'];
    final currentIndex = getStatusIndex(status);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: List.generate(statuses.length, (index) {
          final s = statuses[index];
          final isActive = currentIndex >= index;
          final isCurrent = currentIndex == index;
          final color = getStatusColor(s);

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isActive ? color : Colors.grey.shade200,
                        shape: BoxShape.circle,
                        border: isCurrent
                            ? Border.all(
                                color: color.withValues(alpha: 0.3),
                                width: 3,
                              )
                            : null,
                        boxShadow: isCurrent
                            ? [
                                BoxShadow(
                                  color: color.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        isActive ? Icons.check_rounded : Icons.circle,
                        color: isActive ? Colors.white : Colors.grey.shade400,
                        size: 16,
                      ),
                    ),
                    if (index < statuses.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: currentIndex > index
                                ? color
                                : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: index < statuses.length - 1 ? 24 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getStatusLabel(s),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isCurrent
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: isActive
                                ? AppColors.black
                                : Colors.grey.shade500,
                          ),
                        ),
                        if (isCurrent)
                          Text(
                            'Current status',
                            style: TextStyle(
                              fontSize: 11,
                              color: color,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.yellow.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.black, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _ModernInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback? onTap;
  final bool isHighlight;

  const _ModernInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.onTap,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: isHighlight ? 16 : 14,
                      color: isHighlight ? AppColors.black : Colors.black87,
                      fontWeight: isHighlight
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.call_rounded, size: 18, color: color)
            else if (isHighlight)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'PAID',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final int rating;
  final TextEditingController commentController;
  final bool loading;
  final ValueChanged<int> onRatingChanged;
  final VoidCallback onSubmit;

  const _ReviewCard({
    required this.rating,
    required this.commentController,
    required this.loading,
    required this.onRatingChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.yellow.withValues(alpha: 0.15), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.yellow.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.rate_review_rounded,
                  color: AppColors.black,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Rate Your Delivery',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final filled = i < rating;
                return GestureDetector(
                  onTap: () => onRatingChanged(i + 1),
                  child: AnimatedScale(
                    scale: filled ? 1.0 : 0.9,
                    duration: const Duration(milliseconds: 200),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        filled ? Icons.star_rounded : Icons.star_border_rounded,
                        color: filled ? AppColors.yellow : Colors.grey.shade400,
                        size: 40,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: commentController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Share your experience (optional)...',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.yellow, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: BrandButton(
              label: loading ? 'Submitting...' : 'Submit Review',
              loading: loading,
              onPressed: onSubmit,
              icon: Icons.send_rounded,
            ),
          ),
        ],
      ),
    );
  }
}

