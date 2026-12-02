import 'package:flutter/material.dart';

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
  bool _loading = true;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await ApiService.listAllServices();
      if (mounted && result['success'] == true) {
        setState(() {
          _services = List<Map<String, dynamic>>.from(result['services'] ?? []);
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<Map<String, dynamic>> get _filteredServices {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _services;
    return _services.where((s) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover Services'),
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
          : Column(
              children: [
                _buildHeader(),
                _buildSearchBar(),
                const SizedBox(height: 8),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.yellow,
                    onRefresh: _loadServices,
                    child: _filteredServices.isEmpty
                        ? _buildEmptyState()
                        : _buildGrid(context),
                  ),
                ),
              ],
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
                  'What do you need today?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_services.length} services available',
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
          hintText: 'Search services, sellers, businesses…',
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
        final textBlockHeight = 136.0;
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
                searching ? 'No matches' : 'No services yet',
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
                    : 'Check back soon — sellers are joining daily',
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
                                    'name': name,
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
