import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';
import 'order_detail_screen.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final user = UserSession.user;
    if (user == null) return;
    setState(() => _loading = true);
    try {
      final result = await ApiService.getSellerOrders(
        sellerId: int.tryParse(user['id'].toString()) ?? 0,
      );
      if (mounted && result['success'] == true) {
        setState(() {
          _orders = List<Map<String, dynamic>>.from(result['orders'] ?? []);
        });
      }
    } catch (_) {}
    setState(() => _loading = false);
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
          _loadOrders();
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

  Widget _statusBadge(String status) {
    Color color;
    switch (status) {
      case 'placed': color = Colors.grey; break;
      case 'accepted': color = Colors.blue; break;
      case 'on_route': color = Colors.orange; break;
      case 'arrived': color = Colors.purple; break;
      case 'completed': color = Colors.green; break;
      case 'cancelled': color = Colors.red; break;
      default: color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders', style: TextStyle(fontWeight: FontWeight.bold)),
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
          : _orders.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long_rounded, size: 64, color: AppColors.grey),
                      SizedBox(height: 16),
                      Text('No orders yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black)),
                      SizedBox(height: 8),
                      Text('Start selling to receive orders', style: TextStyle(color: AppColors.grey)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.yellow,
                  backgroundColor: AppColors.black,
                  onRefresh: _loadOrders,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _orders.length,
                    itemBuilder: (context, index) {
                      final o = _orders[index];
                      final status = o['status'] ?? 'placed';
                      return InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OrderDetailScreen(order: o),
                          ),
                        ),
                        child: Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: const EdgeInsets.all(14),
                                leading: o['image_url'] != null && o['image_url'].toString().isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(o['image_url'], width: 60, height: 60, fit: BoxFit.cover),
                                      )
                                    : CircleAvatar(
                                        backgroundColor: AppColors.yellow,
                                        child: const Icon(Icons.store_rounded, color: AppColors.black),
                                      ),
                                title: Text(
                                  o['service_name'] ?? 'Service',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.black),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 6),
                                    Text(
                                      'Buyer: ${o['buyer_name'] ?? 'Unknown'}',
                                      style: const TextStyle(color: AppColors.grey, fontSize: 12),
                                    ),
                                    Text(
                                      'Qty: ${o['quantity']}  •  TSh ${double.tryParse(o['total_price'].toString()) ?? 0}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.black),
                                    ),
                                    Text(
                                      'Date: ${o['created_at'] ?? ''}',
                                      style: const TextStyle(color: AppColors.grey, fontSize: 11),
                                    ),
                                  ],
                                ),
                                trailing: _statusBadge(status),
                              ),
                              if (status == 'placed' || status == 'accepted') ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (status == 'placed') ...[
                                        SizedBox(
                                          width: double.infinity,
                                          height: 40,
                                          child: OutlinedButton(
                                            onPressed: () => _updateOrderStatus(int.tryParse(o['id'].toString()) ?? 0, 'accepted'),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.green,
                                              side: const BorderSide(color: Colors.green),
                                            ),
                                            child: const Text('Accept', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 40,
                                          child: OutlinedButton(
                                            onPressed: () => _updateOrderStatus(int.tryParse(o['id'].toString()) ?? 0, 'cancelled'),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.red,
                                              side: const BorderSide(color: Colors.red),
                                            ),
                                            child: const Text('Deny', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                          ),
                                        ),
                                      ],
                                      if (status == 'accepted') ...[
                                        SizedBox(
                                          width: double.infinity,
                                          height: 40,
                                          child: BrandButton(
                                            label: 'Assign Delivery Guy',
                                            icon: Icons.local_shipping_rounded,
                                            onPressed: () => _showAssignDeliveryGuyDialog(o),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Future<void> _showAssignDeliveryGuyDialog(Map<String, dynamic> order) {
    return showDialog(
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
                      _assignDeliveryGuy(int.tryParse(guy['id'].toString()) ?? 0, int.tryParse(order['id'].toString()) ?? 0);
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

  Future<void> _assignDeliveryGuy(int deliveryGuyId, int orderId) async {
    setState(() => _loading = true);
    try {
      final result = await ApiService.assignDeliveryGuy(orderId: orderId, deliveryGuyId: deliveryGuyId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Delivery guy assigned')),
        );
        if (result['success'] == true) {
          _loadOrders();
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
