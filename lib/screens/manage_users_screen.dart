import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';
import 'user_profile_screen.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String _filter = 'all';
  final _searchController = TextEditingController();
  String _query = '';

  // create-seller sheet controllers
  final _businessNameController = TextEditingController();
  final _sellerPhoneController = TextEditingController();
  final _aboutUsController = TextEditingController();
  final _addressController = TextEditingController();
  final _sellerPasswordController = TextEditingController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    if (!UserSession.isAdmin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
      });
      return;
    }
    _loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _businessNameController.dispose();
    _sellerPhoneController.dispose();
    _aboutUsController.dispose();
    _addressController.dispose();
    _sellerPasswordController.dispose();
    super.dispose();
  }

  // ---------------- data ----------------

  Future<void> _loadUsers() async {
    if (mounted) setState(() => _loading = true);
    try {
      final result = await ApiService.listUsers();
      if (mounted && result['success'] == true) {
        setState(() {
          _users = List<Map<String, dynamic>>.from(result['users']);
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _changeRole(Map<String, dynamic> user, String newRole) async {
    if (newRole == user['user_type']) return;
    try {
      final result = await ApiService.setUserType(
        userId: int.tryParse(user['id'].toString()) ?? 0,
        userType: newRole,
      );
      if (!mounted) return;
      if (result['success'] == true) {
        _loadUsers();
      } else {
        _snack(result['message'] ?? 'Update failed', isError: true);
      }
    } catch (e) {
      if (mounted) _snack('Error: $e', isError: true);
    }
  }

  Future<void> _createSeller() async {
    setState(() => _creating = true);
    try {
      final result = await ApiService.createSeller(
        businessName: _businessNameController.text,
        phone: _sellerPhoneController.text,
        aboutUs: _aboutUsController.text,
        address: _addressController.text,
        password: _sellerPasswordController.text,
      );
      if (!mounted) return;
      _snack(
        result['message'] ?? 'Seller created',
        isError: result['success'] != true,
      );
      if (result['success'] == true) {
        _businessNameController.clear();
        _sellerPhoneController.clear();
        _aboutUsController.clear();
        _addressController.clear();
        _sellerPasswordController.clear();
        if (Navigator.canPop(context)) Navigator.pop(context);
        _loadUsers();
      }
    } catch (e) {
      if (mounted) _snack('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _snack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? Colors.white : AppColors.yellow,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isError ? Colors.red.shade700 : AppColors.black,
      ),
    );
  }

  // ---------------- derived ----------------

  List<Map<String, dynamic>> get _visibleUsers {
    final q = _query.trim().toLowerCase();
    return _users.where((u) {
      final type = (u['user_type'] ?? 'buyer') as String;
      final matchesFilter = _filter == 'all' || type == _filter;
      final matchesQuery =
          q.isEmpty ||
          ((u['name'] ?? '') as String).toLowerCase().contains(q) ||
          ((u['phone'] ?? '') as String).toLowerCase().contains(q) ||
          ((u['business_name'] ?? '') as String).toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  int _countOf(String role) =>
      _users.where((u) => (u['user_type'] ?? 'buyer') == role).length;

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final visible = _visibleUsers;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Users'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.yellow,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadUsers,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSellerSheet,
        backgroundColor: AppColors.yellow,
        foregroundColor: AppColors.black,
        icon: const Icon(Icons.add_business_rounded),
        label: const Text(
          'New Seller',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.yellow),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStatsStrip(),
                _buildSearchBar(),
                _buildFilterChips(),
                const SizedBox(height: 4),
                Expanded(
                  child: visible.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          color: AppColors.yellow,
                          onRefresh: _loadUsers,
                          child: ListView.builder(
                            padding: const EdgeInsets.only(
                              left: 16,
                              right: 16,
                              top: 4,
                              bottom: 100,
                            ),
                            itemCount: visible.length,
                            itemBuilder: (_, i) => _buildUserCard(visible[i]),
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  // ---------------- widgets ----------------

  Widget _buildStatsStrip() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        children: [
          _statTile('Total', _users.length, Icons.groups_rounded),
          const SizedBox(width: 10),
          _statTile('Buyers', _countOf('buyer'), Icons.shopping_bag_rounded),
          const SizedBox(width: 10),
          _statTile('Sellers', _countOf('seller'), Icons.storefront_rounded),
        ],
      ),
    );
  }

  Widget _statTile(String label, int value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.black),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() => _query = v),
        decoration: InputDecoration(
          hintText: 'Search name, phone, or business',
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

  Widget _buildFilterChips() {
    const items = [
      ('all', 'All'),
      ('buyer', 'Buyers'),
      ('seller', 'Sellers'),
      ('admin', 'Admins'),
      ('delivery', 'Deliveries'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: items.map((entry) {
          final selected = _filter == entry.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(entry.$2),
              selected: selected,
              onSelected: (_) => setState(() => _filter = entry.$1),
              showCheckmark: false,
              backgroundColor: AppColors.inputFill,
              selectedColor: AppColors.yellow,
              labelStyle: TextStyle(
                color: AppColors.black,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: selected ? AppColors.yellow : Colors.transparent,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _roleBadge(String role) {
    late Color bg;
    late Color fg;
    switch (role) {
      case 'seller':
        bg = AppColors.yellow;
        fg = AppColors.black;
        break;
      case 'admin':
        bg = AppColors.black;
        fg = AppColors.yellow;
        break;
      default:
        bg = const Color(0xFFEDEDED);
        fg = AppColors.black;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        role.isNotEmpty ? role[0].toUpperCase() + role.substring(1) : 'User',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final role = (user['user_type'] ?? 'buyer') as String;
    final name = (user['name'] ?? 'Unknown') as String;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    final business = user['business_name'] as String?;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UserProfileScreen(user: user),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.yellow,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.black,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.black,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _roleBadge(role),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_rounded,
                          size: 13,
                          color: AppColors.grey,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          user['phone'] ?? '',
                          style: const TextStyle(
                            color: AppColors.grey,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    if (role == 'seller' &&
                        business != null &&
                        business.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.storefront_rounded,
                              size: 13,
                              color: AppColors.grey,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                business,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Change role',
                icon: const Icon(Icons.more_vert_rounded, color: AppColors.black),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (value) => _changeRole(user, value),
                itemBuilder: (_) => [
                  _menuItem(
                    'buyer',
                    'Set as Buyer',
                    Icons.shopping_bag_rounded,
                    role == 'buyer',
                  ),
                  _menuItem(
                    'seller',
                    'Set as Seller',
                    Icons.storefront_rounded,
                    role == 'seller',
                  ),
                  _menuItem(
                    'admin',
                    'Set as Admin',
                    Icons.shield_rounded,
                    role == 'admin',
                  ),
                  _menuItem(
                    'delivery',
                    'Set as Delivery Guy',
                    Icons.delivery_dining_rounded,
                    role == 'delivery',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    String label,
    IconData icon,
    bool isCurrent,
  ) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: isCurrent ? AppColors.yellow : AppColors.black,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: AppColors.black,
              ),
            ),
          ),
          if (isCurrent)
            const Icon(Icons.check_rounded, size: 16, color: AppColors.yellow),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 76,
            width: 76,
            decoration: BoxDecoration(
              color: AppColors.yellow.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              size: 36,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No users found',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try a different filter or search term',
            style: TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ---------------- create seller sheet ----------------

  void _openCreateSellerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Grabber
                      Center(
                        child: Container(
                          height: 4,
                          width: 42,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            height: 42,
                            width: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.yellow,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.store_rounded,
                              color: AppColors.black,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create New Seller',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.black,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Add a business account to the platform',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _businessNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Business Name',
                          prefixIcon: Icon(Icons.badge_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _sellerPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          prefixIcon: Icon(Icons.phone_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _aboutUsController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'About Us',
                          prefixIcon: Icon(Icons.info_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          labelText: 'Address',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _sellerPasswordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_rounded),
                        ),
                      ),
                      const SizedBox(height: 22),
                      BrandButton(
                        label: 'Create Seller',
                        loading: _creating,
                        icon: Icons.check_circle_rounded,
                        onPressed: () {
                          setSheetState(() {});
                          _createSeller();
                        },
                      ),
                      const SizedBox(height: 8),
                      BrandButton(
                        label: 'Cancel',
                        inverted: true,
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
