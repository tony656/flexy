import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import 'seller_profile_screen.dart';

class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key});

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _sellers = [];
  bool _loading = true;
  String _query = '';
  String _sortBy = 'rating'; // 'rating' | 'name' | 'reviews'
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _loadSellers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadSellers() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await ApiService.listSellers();
      if (mounted && result['success'] == true) {
        final all = List<Map<String, dynamic>>.from(result['users'] ?? []);
        final sellers = all
            .where((u) => (u['user_type'] ?? '') == 'seller')
            .toList();
        setState(() => _sellers = sellers);
        _animController.forward(from: 0);
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  List<Map<String, dynamic>> get _filteredSellers {
    final q = _query.trim().toLowerCase();
    var list = _sellers;
    if (q.isNotEmpty) {
      list = list.where((s) {
        final name = (s['name'] ?? '').toString().toLowerCase();
        final business = (s['business_name'] ?? '').toString().toLowerCase();
        final about = (s['about_us'] ?? '').toString().toLowerCase();
        return name.contains(q) || business.contains(q) || about.contains(q);
      }).toList();
    }

    final sorted = List<Map<String, dynamic>>.from(list);
    switch (_sortBy) {
      case 'name':
        sorted.sort(
          (a, b) => (a['business_name'] ?? a['name'] ?? '')
              .toString()
              .toLowerCase()
              .compareTo(
                (b['business_name'] ?? b['name'] ?? '')
                    .toString()
                    .toLowerCase(),
              ),
        );
        break;
      case 'reviews':
        sorted.sort((a, b) {
          final ra = int.tryParse(a['review_count']?.toString() ?? '0') ?? 0;
          final rb = int.tryParse(b['review_count']?.toString() ?? '0') ?? 0;
          return rb.compareTo(ra);
        });
        break;
      default: // rating
        sorted.sort((a, b) {
          final ra = double.tryParse(a['avg_rating']?.toString() ?? '0') ?? 0.0;
          final rb = double.tryParse(b['avg_rating']?.toString() ?? '0') ?? 0.0;
          return rb.compareTo(ra);
        });
    }
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        title: const Text(
          'Restaurants',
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
            onPressed: _loadSellers,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.yellow),
            )
          : RefreshIndicator(
              color: AppColors.yellow,
              onRefresh: _loadSellers,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ── Search & Sort Header ─────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSearchBar(),
                          const SizedBox(height: 12),
                          _buildResultHeader(),
                          const SizedBox(height: 12),
                          _buildSortChips(),
                        ],
                      ),
                    ),
                  ),

                  // ── Content ──────────────────────────────────────
                  if (_filteredSellers.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildEmptyState(),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          final seller = _filteredSellers[index];
                          return FadeTransition(
                            opacity: _fadeAnimation,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _SellerCard(seller: seller),
                            ),
                          );
                        }, childCount: _filteredSellers.length),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search restaurants, cuisine…',
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.black),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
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

  Widget _buildResultHeader() {
    final count = _filteredSellers.length;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.yellow.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '$count ${count == 1 ? 'place' : 'places'}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (_query.isNotEmpty)
          Expanded(
            child: Text(
              'for "$_query"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSortChips() {
    final options = [
      {'key': 'rating', 'label': 'Top Rated', 'icon': Icons.star_rounded},
      {'key': 'reviews', 'label': 'Most Reviewed', 'icon': Icons.forum_rounded},
      {'key': 'name', 'label': 'A–Z', 'icon': Icons.sort_by_alpha_rounded},
    ];

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final opt = options[i];
          final selected = _sortBy == opt['key'];
          return GestureDetector(
            onTap: () => setState(() => _sortBy = opt['key'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.black : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? AppColors.black : Colors.grey.shade200,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    opt['icon'] as IconData,
                    size: 14,
                    color: selected ? AppColors.yellow : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    opt['label'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.yellow : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    final searching = _query.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                color: AppColors.yellow.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                searching
                    ? Icons.search_off_rounded
                    : Icons.storefront_outlined,
                size: 48,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              searching ? 'No restaurants found' : 'No restaurants yet',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 17,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              searching
                  ? 'Try a different search term'
                  : 'Check back soon for new places',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            if (searching) ...[
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _query = '');
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Clear search'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.black,
                  backgroundColor: AppColors.yellow.withValues(alpha: 0.2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// Redesigned Seller Card
// ═══════════════════════════════════════════════════════════════

class _SellerCard extends StatelessWidget {
  final Map<String, dynamic> seller;
  const _SellerCard({required this.seller});

  @override
  Widget build(BuildContext context) {
    final business =
        (seller['business_name'] ?? seller['name'] ?? 'Restaurant') as String;
    final about = (seller['about_us'] ?? '') as String;
    final sellerId = int.tryParse(seller['id']?.toString() ?? '0') ?? 0;
    final rating =
        double.tryParse(seller['avg_rating']?.toString() ?? '0') ?? 0.0;
    final reviewCount =
        int.tryParse(seller['review_count']?.toString() ?? '0') ?? 0;
    final address = (seller['address'] ?? '') as String;
    final isOpen = _isCurrentlyOpen(seller);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openSeller(context),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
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
              // ── Top Row: Avatar + Name + Rating ────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.yellow,
                          AppColors.yellow.withValues(alpha: 0.6),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.black,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                business,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: AppColors.black,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            if (isOpen)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'OPEN',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.green,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _RatingBar(rating: rating, reviewCount: reviewCount),
                      ],
                    ),
                  ),
                ],
              ),

              // ── About ──────────────────────────────────────────
              if (about.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  about,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                    height: 1.4,
                  ),
                ),
              ],

              // ── Address ────────────────────────────────────────
              if (address.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 14,
                      color: Colors.grey.shade500,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // ── Footer ─────────────────────────────────────────
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.restaurant_menu_rounded,
                    size: 16,
                    color: AppColors.black,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'View Menu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.black,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.yellow.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSeller(BuildContext context) {
    final business =
        (seller['business_name'] ?? seller['name'] ?? 'Restaurant') as String;
    final about = (seller['about_us'] ?? '') as String;
    final sellerId = int.tryParse(seller['id']?.toString() ?? '0') ?? 0;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerProfileScreen(
          seller: {
            'id': sellerId,
            'name': business,
            'phone': seller['phone'] ?? '',
            'business_name': business,
            'about_us': about,
            'address': seller['address'] ?? '',
            'opening_time': seller['opening_time'] ?? '',
            'closing_time': seller['closing_time'] ?? '',
            'days_open': seller['days_open'] ?? '1,2,3,4,5,6',
          },
        ),
      ),
    );
  }

  static bool _isCurrentlyOpen(Map<String, dynamic> seller) {
    try {
      final opening = seller['opening_time']?.toString() ?? '';
      final closing = seller['closing_time']?.toString() ?? '';
      final days = seller['days_open']?.toString() ?? '';
      if (opening.isEmpty || closing.isEmpty) return false;

      final now = DateTime.now();
      // days_open is "1,2,3,4,5,6" where 1=Monday
      if (days.isNotEmpty) {
        final allowed = days.split(',').map((d) => d.trim()).toSet();
        if (!allowed.contains(now.weekday.toString())) return false;
      }

      final openParts = opening.split(':');
      final closeParts = closing.split(':');
      if (openParts.length < 2 || closeParts.length < 2) return false;

      final openMinutes =
          int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
      final closeMinutes =
          int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
      final nowMinutes = now.hour * 60 + now.minute;

      if (closeMinutes < openMinutes) {
        // Overnight hours
        return nowMinutes >= openMinutes || nowMinutes <= closeMinutes;
      }
      return nowMinutes >= openMinutes && nowMinutes <= closeMinutes;
    } catch (_) {
      return false;
    }
  }
}

class _RatingBar extends StatelessWidget {
  final double rating;
  final int reviewCount;

  const _RatingBar({required this.rating, required this.reviewCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ...List.generate(5, (i) {
          if (i < rating.floor()) {
            return const Icon(
              Icons.star_rounded,
              color: Colors.amber,
              size: 16,
            );
          } else if (i == rating.floor() && (rating - rating.floor()) >= 0.5) {
            return const Icon(
              Icons.star_half_rounded,
              color: Colors.amber,
              size: 16,
            );
          }
          return Icon(
            Icons.star_border_rounded,
            color: Colors.grey.shade300,
            size: 16,
          );
        }),
        const SizedBox(width: 6),
        Text(
          rating > 0 ? rating.toStringAsFixed(1) : 'New',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.black,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '($reviewCount)',
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade500,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
