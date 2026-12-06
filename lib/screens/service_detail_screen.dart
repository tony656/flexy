import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class ServiceDetailScreen extends StatefulWidget {
  final Map<String, dynamic> service;
  const ServiceDetailScreen({super.key, required this.service});

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  List<Map<String, dynamic>> _reviews = [];
  bool _loading = true;
  int _rating = 5;
  final _commentController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    final serviceId = int.tryParse(widget.service['id'].toString()) ?? 0;
    setState(() => _loading = true);
    try {
      final result = await ApiService.getServiceDetails(serviceId: serviceId);
      if (mounted && result['success'] == true) {
        setState(() {
          _reviews = List<Map<String, dynamic>>.from(result['reviews'] ?? []);
        });
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _addToCart() async {
    final buyer = UserSession.user;
    if (buyer == null) return;
    final serviceId = int.tryParse(widget.service['id'].toString()) ?? 0;
    final quantity = int.tryParse(_quantityController.text) ?? 1;
    try {
      final result = await ApiService.addToCart(
        buyerId: int.tryParse(buyer['id'].toString()) ?? 0,
        serviceId: serviceId,
        quantity: quantity,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Added to cart')),
        );
        if (result['success'] == true) {
          Navigator.pushNamed(context, '/cart');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _addReview() async {
    if (_commentController.text.trim().isEmpty) return;
    final buyer = UserSession.user;
    if (buyer == null) return;
    final serviceId = int.tryParse(widget.service['id'].toString()) ?? 0;
    try {
      final result = await ApiService.addReview(
        serviceId: serviceId,
        buyerId: int.tryParse(buyer['id'].toString()) ?? 0,
        rating: _rating,
        comment: _commentController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Review added')),
        );
        if (result['success'] == true) {
          _commentController.clear();
          _loadDetails();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _callSeller() {
    final phone = widget.service['seller_phone'] ?? '';
    if (phone.isEmpty) return;
    _launchPhone(phone);
  }

  Future<void> _launchPhone(String phone) async {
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

  @override
  void dispose() {
    _commentController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Widget _buildBody() {
    final service = widget.service;
    final price = service['price'] ?? 0;
    final duration = service['duration'] ?? '30 min';
    final sellerName = service['seller_name'] ?? 'Unknown';
    final sellerBusiness = service['seller_business'] ?? '';
    final sellerAddress = service['seller_address'] ?? '';
    final sellerAbout = service['seller_about'] ?? '';
    final imageUrl = service['image_url'] ?? '';

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      color: AppColors.yellow,
      backgroundColor: AppColors.black,
      onRefresh: _loadDetails,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(18),
                  image: imageUrl.isNotEmpty
                      ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                      : null,
                ),
                child: imageUrl.isEmpty
                    ? const Center(
                        child: Icon(Icons.store_rounded, size: 64, color: AppColors.grey),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              service['name'] ?? 'Food Item',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.black),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  'TSh ${price}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.yellow),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.yellow.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    duration,
                    style: const TextStyle(fontSize: 12, color: AppColors.black, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              service['description'] ?? '',
              style: const TextStyle(fontSize: 15, color: AppColors.grey, height: 1.5),
            ),
            const SizedBox(height: 24),
            const Text(
              'Seller Profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                final sellerId = int.tryParse(service['seller_id']?.toString() ?? '0') ?? 0;
                Navigator.pushNamed(context, '/seller-profile', arguments: {
                  'id': sellerId,
                  'name': sellerName,
                  'phone': service['seller_phone'] ?? '',
                  'business_name': sellerBusiness,
                  'about_us': sellerAbout,
                  'address': sellerAddress,
                  'opening_time': service['opening_time'] ?? '',
                  'closing_time': service['closing_time'] ?? '',
                  'days_open': service['days_open'] ?? '1,2,3,4,5,6',
                });
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.yellow,
                          child: Text(
                            sellerName.isNotEmpty ? sellerName[0].toUpperCase() : 'U',
                            style: const TextStyle(color: AppColors.black, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sellerName,
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.black, fontSize: 16),
                              ),
                              if (sellerBusiness.isNotEmpty)
                                Text(
                                  sellerBusiness,
                                  style: const TextStyle(color: AppColors.yellow, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.phone_rounded, color: AppColors.yellow),
                          onPressed: _callSeller,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (sellerAddress.isNotEmpty)
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, size: 16, color: AppColors.grey),
                          const SizedBox(width: 8),
                          Expanded(child: Text(sellerAddress, style: const TextStyle(color: AppColors.grey, fontSize: 13))),
                        ],
                      ),
                    if (sellerAbout.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(sellerAbout, style: const TextStyle(color: AppColors.grey, fontSize: 13)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.black,
                        foregroundColor: AppColors.yellow,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _addToCart,
                      child: const Text('Add to Cart', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Reviews',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                ),
                if (_reviews.isNotEmpty)
                  Text(
                    '${_reviews.length} reviews',
                    style: const TextStyle(color: AppColors.grey, fontSize: 14),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_reviews.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No reviews yet', style: TextStyle(color: AppColors.grey)),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _reviews.length,
                itemBuilder: (context, index) {
                  final r = _reviews[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.yellow,
                      child: Text(
                        (r['buyer_name'] ?? 'U')[0].toUpperCase(),
                        style: const TextStyle(color: AppColors.black, fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      r['buyer_name'] ?? 'User',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.black),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: List.generate(5, (i) => Icon(
                            i < (int.tryParse(r['rating']?.toString() ?? '5') ?? 5) ? Icons.star : Icons.star_border,
                            color: AppColors.yellow,
                            size: 16,
                          )),
                        ),
                        if (r['comment'] != null && r['comment'].toString().isNotEmpty)
                          Text(r['comment'], style: const TextStyle(color: AppColors.grey, fontSize: 13)),
                      ],
                    ),
                    trailing: Text(
                      r['created_at'] ?? '',
                      style: const TextStyle(color: AppColors.grey, fontSize: 11),
                    ),
                  );
                },
              ),
            const SizedBox(height: 24),
            const Text(
              'Leave a Review',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Rating: ', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.black)),
                ...List.generate(5, (i) => IconButton(
                  icon: Icon(
                    i < _rating ? Icons.star : Icons.star_border,
                    color: AppColors.yellow,
                  ),
                  onPressed: () => setState(() => _rating = i + 1),
                )),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _commentController,
              decoration: const InputDecoration(
                labelText: 'Comment',
                hintText: 'Write your review...',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.black,
                  foregroundColor: AppColors.yellow,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _addReview,
                child: const Text('Submit Review', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Food Details'),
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
      body: _buildBody(),
    );
  }
}
