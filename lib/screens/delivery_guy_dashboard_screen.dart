import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class DeliveryGuyDashboardScreen extends StatefulWidget {
  const DeliveryGuyDashboardScreen({super.key});

  @override
  State<DeliveryGuyDashboardScreen> createState() => _DeliveryGuyDashboardScreenState();
}

class _DeliveryGuyDashboardScreenState extends State<DeliveryGuyDashboardScreen> {
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _reviews = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = UserSession.user;
    if (user == null) return;
    final deliveryGuyId = int.tryParse(user['id'].toString()) ?? 0;
    setState(() => _loading = true);

    try {
      final statsResult = await ApiService.getDeliveryGuyStats(deliveryGuyId: deliveryGuyId);
      final ordersResult = await ApiService.getDeliveryGuyOrders(deliveryGuyId: deliveryGuyId);
      final reviewsResult = await ApiService.getDeliveryGuyReviews(deliveryGuyId: deliveryGuyId);

      if (mounted) {
        setState(() {
          _stats = statsResult['success'] == true ? (statsResult['stats'] ?? {}) : {};
          _orders = ordersResult['success'] == true ? (ordersResult['orders'] ?? []) : [];
          _reviews = reviewsResult['success'] == true ? (reviewsResult['reviews'] ?? []) : [];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateOrderStatus(int orderId, String status) async {
    setState(() => _loading = true);
    try {
      final result = await ApiService.updateOrderStatus(orderId: orderId, status: status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Status updated')),
        );
        if (result['success'] == true) {
          _loadData();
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

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.grey)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.black)),
        ],
      ),
    );
  }

  Widget _orderItem(Map<String, dynamic> o) {
    final status = o['status'] ?? 'placed';
    final statusColor = status == 'completed' ? Colors.green : status == 'cancelled' ? Colors.red : AppColors.yellow;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: AppColors.yellow,
          child: Text(
            (o['buyer_name'] ?? 'U')[0].toUpperCase(),
            style: const TextStyle(color: AppColors.black, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          o['service_name'] ?? 'Service',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.black),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Buyer: ${o['buyer_name'] ?? 'Unknown'}',
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
            Text(
              'Qty: ${o['quantity']}  x  TSh ${double.tryParse(o['total_price'].toString()) ?? 0}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.black),
            ),
            Text(
              'Address: ${o['buyer_address'] ?? 'Not provided'}',
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            status,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
          ),
        ),
      ),
    );
  }

  Widget _reviewItem(Map<String, dynamic> r) {
    final rating = int.tryParse(r['rating']?.toString() ?? '5') ?? 5;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: AppColors.yellow,
          child: Text(
            (r['buyer_name'] ?? 'U')[0].toUpperCase(),
            style: const TextStyle(color: AppColors.black, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          r['service_name'] ?? 'Service',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.black),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: List.generate(5, (i) => Icon(
                i < rating ? Icons.star : Icons.star_border,
                color: AppColors.yellow,
                size: 16,
              )),
            ),
            if (r['comment'] != null && r['comment'].toString().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(r['comment'], style: const TextStyle(fontSize: 13, color: AppColors.grey)),
            ],
          ],
        ),
        trailing: Text(
          r['created_at'] ?? '',
          style: const TextStyle(fontSize: 11, color: AppColors.grey),
        ),
      ),
    );
  }

  Widget _buildOrdersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'My Deliveries',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black),
        ),
        const SizedBox(height: 12),
        if (_orders.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No deliveries yet', style: TextStyle(color: AppColors.grey)),
            ),
          ),
        if (_orders.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _orders.length,
            itemBuilder: (context, index) {
              final o = _orders[index];
              final status = o['status'] ?? 'placed';
              return InkWell(
                onTap: () {
                  if (status == 'accepted') {
                    _updateOrderStatus(int.tryParse(o['id'].toString()) ?? 0, 'on_route');
                  } else if (status == 'on_route') {
                    _updateOrderStatus(int.tryParse(o['id'].toString()) ?? 0, 'arrived');
                  }
                },
                child: _orderItem(o),
              );
            },
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildReviewsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'My Reviews',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.black),
        ),
        const SizedBox(height: 12),
        if (_reviews.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('No reviews yet', style: TextStyle(color: AppColors.grey)),
            ),
          ),
        if (_reviews.isNotEmpty)
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _reviews.length,
            itemBuilder: (context, index) => _reviewItem(_reviews[index]),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = UserSession.user;
    final deliveryGuyName = user?['name'] ?? 'Delivery Guy';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Delivery Dashboard'),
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
          : RefreshIndicator(
              color: AppColors.yellow,
              backgroundColor: AppColors.black,
              onRefresh: _loadData,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text('Welcome back,',
                                  style: TextStyle(fontSize: 16, color: AppColors.grey)),
                              Text(
                                deliveryGuyName,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CircleAvatar(
                          backgroundColor: AppColors.yellow,
                          child: Text(
                            (deliveryGuyName.isNotEmpty ? deliveryGuyName[0] : 'U').toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.6,
                      children: <Widget>[
                        _statCard('Total Deliveries',
                            '${_stats['total_deliveries'] ?? 0}',
                            Icons.local_shipping_rounded, AppColors.yellow),
                        _statCard('Pending',
                            '${_stats['pending_deliveries'] ?? 0}',
                            Icons.pending_actions_rounded, AppColors.black),
                        _statCard('Avg Rating',
                            '${_stats['avg_rating'] ?? 0} stars',
                            Icons.star_rounded, Colors.amber),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildOrdersSection(),
                    const SizedBox(height: 24),
                    _buildReviewsSection(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
