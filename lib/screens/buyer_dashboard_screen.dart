import 'dart:math';

import 'package:flutter/material.dart';

import '../models/user_session.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../screens/seller_profile_screen.dart';

class BuyerDashboardScreen extends StatefulWidget {
  const BuyerDashboardScreen({super.key});

  @override
  State<BuyerDashboardScreen> createState() => _BuyerDashboardScreenState();
}

class _BuyerDashboardScreenState extends State<BuyerDashboardScreen> {
  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _restaurants = [];
  List<Map<String, dynamic>> _allServices = [];
  List<Map<String, dynamic>> _allRestaurants = [];
  bool _loading = true;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboard() async {
    if (mounted) setState(() => _loading = true);
    try {
      final serviceResult = await ApiService.listAllServices(
        userLat: UserSession.userLat,
        userLng: UserSession.userLng,
        radiusKm: 50,
      );
      final restaurantResult = await ApiService.listSellers();
      if (mounted) {
        final allServices = List<Map<String, dynamic>>.from(
          serviceResult['success'] == true ? serviceResult['services'] ?? [] : [],
        );
        final allUsers = List<Map<String, dynamic>>.from(
          restaurantResult['success'] == true ? restaurantResult['users'] ?? [] : [],
        );
        final sellers = allUsers.where((u) => (u['user_type'] ?? '') == 'seller').toList();
        setState(() {
          _allServices = allServices;
          _allRestaurants = sellers;
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<Map<String, dynamic>> get _filteredServices {
    final q = _query.trim().toLowerCase();
    final userLat = UserSession.userLat;
    final userLng = UserSession.userLng;
    List<Map<String, dynamic>> list = _allServices;

    if (q.isNotEmpty) {
      list = list.where((s) {
        final name = (s['name'] ?? '').toString().toLowerCase();
        final desc = (s['description'] ?? '').toString().toLowerCase();
        final seller = (s['seller_name'] ?? '').toString().toLowerCase();
        final business = (s['seller_business'] ?? '').toString().toLowerCase();
        return name.contains(q) ||
            desc.contains(q) ||
            seller.contains(q) ||
            business.contains(q);
      }).toList();
    }

    if (userLat != null && userLng != null) {
      list = list.where((s) {
        final lat = double.tryParse(s['latitude']?.toString() ?? '');
        final lng = double.tryParse(s['longitude']?.toString() ?? '');
        if (lat == null || lng == null) return false;
        return _haversineKm(userLat, userLng, lat, lng) <= 50;
      }).toList();
    }

    return list.take(5).toList();
  }

  List<Map<String, dynamic>> get _filteredRestaurants {
    final q = _query.trim().toLowerCase();
    final userLat = UserSession.userLat;
    final userLng = UserSession.userLng;
    List<Map<String, dynamic>> list = _allRestaurants;

    if (q.isNotEmpty) {
      list = list.where((r) {
        final name = (r['business_name'] ?? r['name'] ?? '').toString().toLowerCase();
        final about = (r['about_us'] ?? '').toString().toLowerCase();
        return name.contains(q) || about.contains(q);
      }).toList();
    }

    if (userLat != null && userLng != null) {
      list = list.where((r) {
        final lat = double.tryParse(r['latitude']?.toString() ?? '');
        final lng = double.tryParse(r['longitude']?.toString() ?? '');
        if (lat == null || lng == null) return false;
        return _haversineKm(userLat, userLng, lat, lng) <= 50;
      }).toList();
    }

    return list.take(5).toList();
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) *
        sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _deg2rad(double deg) => deg * pi / 180;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Discover Food'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.yellow,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                tooltip: 'Cart',
                icon: const Icon(Icons.shopping_cart_rounded),
                onPressed: () => Navigator.pushNamed(context, '/cart'),
              ),
            ],
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const _ServicesSkeleton()
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  _buildSearchBar(),
                  const SizedBox(height: 12),
                  // Featured Food
                  if (_filteredServices.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Featured Food',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.black,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/buyer-dashboard'),
                            child: const Text('View all'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 260,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _filteredServices.length,
                        itemBuilder: (_, i) => _ServiceCardHorizontal(service: _services[i]),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  // Top Restaurants
                  if (_filteredRestaurants.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Top Restaurants',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.black,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/restaurants'),
                            child: const Text('View all'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _filteredRestaurants.length,
                      itemBuilder: (_, i) => _RestaurantCardHorizontal(restaurant: _restaurants[i]),
                    ),
                  ],
                  if (_filteredServices.isEmpty && _filteredRestaurants.isEmpty)
                    _buildEmptyState(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  // ---------------- header ----------------

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.yellow, AppColors.yellowLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.yellow.withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'What are you craving?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_services.length} food items available',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.black.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: AppColors.black,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.delivery_dining_rounded,
              color: AppColors.yellow,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- search ----------------

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search food, sellers, restaurants…',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                )
              : null,
        ),
      ),
    );
  }

  // ---------------- grid ----------------

  Widget _buildGrid(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 4 : (width >= 600 ? 3 : 2);

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 14.0;
        const horizontalPad = 16.0;
        final cardWidth =
            (constraints.maxWidth -
                (horizontalPad * 2) -
                (spacing * (crossAxisCount - 1))) /
            crossAxisCount;
        // card height = image (square-ish) + text block
        final imageHeight = cardWidth * 0.82;
        final textBlockHeight = 152.0;
        final itemHeight = imageHeight + textBlockHeight;

        return GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            horizontalPad,
            8,
            horizontalPad,
            24,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
            childAspectRatio: cardWidth / itemHeight,
          ),
          itemCount: _filteredServices.length,
          itemBuilder: (_, i) => _ServiceCard(service: _filteredServices[i]),
        );
      },
    );
  }

  // ---------------- empty ----------------

  Widget _buildEmptyState() {
    final searching = _query.isNotEmpty;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 80),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 84,
                width: 84,
                decoration: BoxDecoration(
                  color: AppColors.yellow.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  searching
                      ? Icons.search_off_rounded
                      : Icons.storefront_outlined,
                  size: 40,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                searching ? 'No matches' : 'No food items yet',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                searching
                    ? 'Try a different keyword'
                    : 'Check back soon — sellers are adding daily',
                style: const TextStyle(color: AppColors.grey, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- card ----------------

class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  const _ServiceCard({required this.service});

  @override
  Widget build(BuildContext context) {
    final imageUrl = (service['image_url'] ?? '') as String;
    final price = service['price'] ?? 0;
    final duration = (service['duration'] ?? '30 min') as String;
    final business = (service['seller_business'] ?? '') as String;
    final name = (service['name'] ?? 'Service') as String;
    final sellerId = int.tryParse(service['seller_id']?.toString() ?? '0') ?? 0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () =>
            Navigator.pushNamed(context, '/service-detail', arguments: service),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.07)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image
                AspectRatio(
                  aspectRatio: 1.25,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl.isNotEmpty)
                        Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _imageFallback(),
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: AppColors.inputFill,
                              child: Center(
                                child: SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.yellow,
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      else
                        _imageFallback(),
                      // Price pill
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.black,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'TSh $price',
                            style: const TextStyle(
                              color: AppColors.yellow,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Text block
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: AppColors.black,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (business.isNotEmpty)
                          InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SellerProfileScreen(
                                  seller: {
                                    'id': sellerId,
                                    'name': service['seller_name'] ?? business,
                                    'phone': service['seller_phone'] ?? '',
                                    'business_name': business,
                                    'about_us': service['about_us'] ?? '',
                                    'address': service['address'] ?? '',
                                    'opening_time': service['opening_time'] ?? '',
                                    'closing_time': service['closing_time'] ?? '',
                                    'days_open': service['days_open'] ?? '1,2,3,4,5,6',
                                  },
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.storefront_rounded,
                                  size: 12,
                                  color: AppColors.yellow,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    business,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.yellow,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 6),
                        _buildOpenStatusAndRating(service),
                        const SizedBox(height: 6),
                        _durationChip(duration),
                        const Spacer(),
                        SizedBox(
                          height: 36,
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.yellow,
                              foregroundColor: AppColors.black,
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () => Navigator.pushNamed(
                              context,
                              '/service-detail',
                              arguments: service,
                            ),
                            child: const Text('View details'),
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
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: AppColors.inputFill,
      child: Center(
        child: Icon(
          Icons.local_shipping_rounded,
          size: 42,
          color: AppColors.grey.withOpacity(0.6),
        ),
      ),
    );
  }

  Widget _durationChip(String duration) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.yellow.withOpacity(0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule_rounded, size: 11, color: AppColors.black),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              duration,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.black,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOpenStatusAndRating(Map<String, dynamic> service) {
    final isOpen = _isSellerOpen(service);
    final rating = double.tryParse(service['avg_rating']?.toString() ?? '0') ?? 0.0;
    final reviewCount = int.tryParse(service['review_count']?.toString() ?? '0') ?? 0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: isOpen ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isOpen ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                isOpen ? 'Open' : 'Closed',
                style: TextStyle(
                  fontSize: 10,
                  color: isOpen ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _buildStarRating(rating, reviewCount),
      ],
    );
  }

  Widget _buildStarRating(double rating, int count) {
    final filledStars = rating.floor();
    final hasHalfStar = (rating - filledStars) >= 0.5;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          if (i < filledStars) {
            return const Icon(Icons.star, color: Colors.amber, size: 14);
          } else if (i == filledStars && hasHalfStar) {
            return const Icon(Icons.star_half, color: Colors.amber, size: 14);
          } else {
            return const Icon(Icons.star_border, color: Colors.amber, size: 14);
          }
        }),
        const SizedBox(width: 4),
        Text(
          '${rating.toStringAsFixed(1)} ($count)',
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.black,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ---------------- horizontal service card ----------------

bool _isSellerOpen(Map<String, dynamic> service) {
    final daysOpen = (service['days_open'] ?? '1,2,3,4,5,6') as String;
    final openingTime = (service['opening_time'] ?? '09:00:00') as String;
    final closingTime = (service['closing_time'] ?? '18:00:00') as String;

    final daysList = daysOpen.split(',').map((d) => d.trim()).toList();
    final currentDay = DateTime.now().weekday % 7;

    if (!daysList.contains(currentDay.toString())) return false;

    int toMinutes(String t) {
      final parts = t.split(':');
      return int.parse(parts[0]) * 60 + int.parse(parts[1]);
    }

    final now = DateTime.now();
    final currentMinutes = toMinutes(
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}');
    final openMinutes = toMinutes(openingTime);
    final closeMinutes = toMinutes(closingTime);

    return currentMinutes >= openMinutes && currentMinutes <= closeMinutes;
  }

class _ServiceCardHorizontal extends StatelessWidget {
  final Map<String, dynamic> service;
  const _ServiceCardHorizontal({required this.service});

  @override
  Widget build(BuildContext context) {
    final imageUrl = (service['image_url'] ?? '') as String;
    final price = service['price'] ?? 0;
    final name = (service['name'] ?? 'Food Item') as String;
    final business = (service['seller_business'] ?? '') as String;
    final isOpen = _isSellerOpen(service);
    final rating = double.tryParse(service['avg_rating']?.toString() ?? '0') ?? 0.0;

    return SizedBox(
      width: 170,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () =>
            Navigator.pushNamed(context, '/service-detail', arguments: service),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imageUrl.isNotEmpty)
                        Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: AppColors.inputFill,
                            child: const Icon(Icons.local_shipping_rounded,
                                color: AppColors.grey),
                          ),
                        )
                      else
                        Container(
                          color: AppColors.inputFill,
                          child: const Icon(Icons.local_shipping_rounded,
                              color: AppColors.grey),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.black,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (business.isNotEmpty)
                      Text(
                        business,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.yellow,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: isOpen ? Colors.green : Colors.red,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isOpen ? 'Open' : 'Closed',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ...List.generate(5, (i) {
                          if (i < rating.floor()) {
                            return const Icon(Icons.star,
                                color: Colors.amber, size: 12);
                          } else {
                            return const Icon(Icons.star_border,
                                color: Colors.amber, size: 12);
                          }
                        }),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- horizontal restaurant card ----------------

class _RestaurantCardHorizontal extends StatelessWidget {
  final Map<String, dynamic> restaurant;
  const _RestaurantCardHorizontal({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    final business = (restaurant['business_name'] ?? restaurant['name'] ?? 'Restaurant') as String;
    final about = (restaurant['about_us'] ?? '') as String;
    final rating = double.tryParse(restaurant['avg_rating']?.toString() ?? '0') ?? 0.0;
    final reviewCount = int.tryParse(restaurant['review_count']?.toString() ?? '0') ?? 0;
    final isOpen = _isSellerOpen(restaurant);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.yellow.withOpacity(0.2),
          child: const Icon(Icons.storefront_rounded, color: AppColors.black),
        ),
        title: Text(
          business,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 2),
            if (about.isNotEmpty)
              Text(
                about,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.grey),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: isOpen ? Colors.green : Colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isOpen ? 'Open' : 'Closed',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ...List.generate(5, (i) {
                  if (i < rating.floor()) {
                    return const Icon(Icons.star, color: Colors.amber, size: 14);
                  } else {
                    return const Icon(Icons.star_border, color: Colors.amber, size: 14);
                  }
                }),
                const SizedBox(width: 4),
                Text('$rating ($reviewCount)', style: const TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.grey),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SellerProfileScreen(
              seller: {
                'id': int.tryParse(restaurant['id']?.toString() ?? '0') ?? 0,
                'name': business,
                'phone': restaurant['phone'] ?? '',
                'business_name': business,
                'about_us': about,
                'address': restaurant['address'] ?? '',
                'opening_time': restaurant['opening_time'] ?? '',
                'closing_time': restaurant['closing_time'] ?? '',
                'days_open': restaurant['days_open'] ?? '1,2,3,4,5,6',
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- skeleton ----------------

class _ServicesSkeleton extends StatelessWidget {
  const _ServicesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.62,
        ),
        itemCount: 4,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
