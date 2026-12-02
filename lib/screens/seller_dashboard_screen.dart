import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = UserSession.user;
    if (user == null) return;
    final sellerId = int.tryParse(user['id'].toString()) ?? 0;
    setState(() => _loading = true);

    try {
      final statsResult = await ApiService.getSellerStats(sellerId: sellerId);

      if (mounted) {
        setState(() {
          _stats = statsResult['success'] == true ? (statsResult['stats'] ?? {}) : {};
          _loading = false;
        });
      }
    } catch (_) {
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

  @override
  Widget build(BuildContext context) {
    final user = UserSession.user;
    final sellerName = user?['name'] ?? 'Seller';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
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
                                sellerName,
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
                            (sellerName.isNotEmpty ? sellerName[0] : 'U').toUpperCase(),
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
                        _statCard('Total Earnings',
                            '${_stats['total_earnings'] ?? 0}',
                            Icons.local_shipping_rounded, AppColors.yellow),
                        _statCard('Total Orders',
                            '${_stats['total_orders'] ?? 0}',
                            Icons.receipt_long_rounded, AppColors.black),
                        _statCard('Total Reviews',
                            '${_stats['total_reviews'] ?? 0}',
                            Icons.rate_review_rounded, Colors.orange),
                        _statCard('Active Services',
                            '${_stats['active_services'] ?? 0}',
                            Icons.store_rounded, Colors.green),
                        _statCard('Avg Rating',
                            '${_stats['avg_rating'] ?? 0} stars',
                            Icons.star_rounded, Colors.amber),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
