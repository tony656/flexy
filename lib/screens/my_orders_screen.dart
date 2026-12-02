import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';
import 'order_detail_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final buyer = UserSession.user;
    if (buyer == null) return;
    setState(() => _loading = true);
    try {
      final result = await ApiService.getOrders(
        buyerId: int.tryParse(buyer['id'].toString()) ?? 0,
      );
      if (mounted && result['success'] == true) {
        setState(() {
          _orders = List<Map<String, dynamic>>.from(result['orders'] ?? []);
        });
      }
    } catch (_) {}
    setState(() => _loading = false);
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
                      Text('Start ordering from the dashboard', style: TextStyle(color: AppColors.grey)),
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
                      final statusColor = o['status'] == 'completed' ? Colors.green : o['status'] == 'cancelled' ? Colors.red : AppColors.yellow;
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
                          child: ListTile(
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
                                  'Seller: ${o['seller_name'] ?? 'Unknown'}',
                                  style: const TextStyle(color: AppColors.grey, fontSize: 12),
                                ),
                                Text(
                                  'Qty: ${o['quantity']}  •  Total: TSh ${double.tryParse(o['total_price'].toString()) ?? 0}',
                                  style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.black),
                                ),
                                Text(
                                  'Date: ${o['created_at'] ?? ''}',
                                  style: const TextStyle(color: AppColors.grey, fontSize: 11),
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
                                o['status'] ?? 'pending',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
