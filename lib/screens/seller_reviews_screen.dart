import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class SellerReviewsScreen extends StatefulWidget {
  const SellerReviewsScreen({super.key});

  @override
  State<SellerReviewsScreen> createState() => _SellerReviewsScreenState();
}

class _SellerReviewsScreenState extends State<SellerReviewsScreen> {
  List<Map<String, dynamic>> _reviews = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final user = UserSession.user;
    if (user == null) return;
    final sellerId = int.tryParse(user['id'].toString()) ?? 0;
    setState(() => _loading = true);

    try {
      final result = await ApiService.getSellerReviews(sellerId: sellerId);
      if (mounted && result['success'] == true) {
        setState(() {
          _reviews = List<Map<String, dynamic>>.from(result['reviews'] ?? []);
        });
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reviews', style: TextStyle(fontWeight: FontWeight.bold)),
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
          : _reviews.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.rate_review_rounded, size: 64, color: AppColors.grey),
                      SizedBox(height: 16),
                      Text('No reviews yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black)),
                      SizedBox(height: 8),
                      Text('Your customers will leave reviews here', style: TextStyle(color: AppColors.grey)),
                    ],
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.yellow,
                  backgroundColor: AppColors.black,
                  onRefresh: _loadReviews,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _reviews.length,
                    itemBuilder: (context, index) {
                      final r = _reviews[index];
                      final rating = int.tryParse(r['rating']?.toString() ?? '5') ?? 5;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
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
                              Text(
                                'By ${r['buyer_name'] ?? 'Unknown'}',
                                style: const TextStyle(fontSize: 11, color: AppColors.grey, fontStyle: FontStyle.italic),
                              ),
                            ],
                          ),
                          trailing: Text(
                            r['created_at'] ?? '',
                            style: const TextStyle(fontSize: 11, color: AppColors.grey),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
