import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  bool _showCreateForm = false;
  String _filter = 'all'; // all | buyer | seller | admin
  final _searchController = TextEditingController();
  String _query = '';

  // form controllers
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

  List<Map<String, dynamic>> get _visibleUsers {
    return _users.where((u) {
      final type = (u['user_type'] ?? 'buyer') as String;
      final matchesFilter = _filter == 'all' || type == _filter;
      final q = _query.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          ((u['name'] ?? '') as String).toLowerCase().contains(q) ||
          ((u['phone'] ?? '') as String).toLowerCase().contains(q) ||
          ((u['business_name'] ?? '') as String).toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();
  }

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

  Future<void> _toggleUserType(
    int userId,
    String currentType,
    String newType,
  ) async {
    try {
      final result = await ApiService.setUserType(
        userId: userId,
        userType: newType,
      );
      if (!mounted) return;
      if (result['success'] == true) {
        _loadUsers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Update failed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Seller created')),
      );
      if (result['success'] == true) {
        _businessNameController.clear();
        _sellerPhoneController.clear();
        _aboutUsController.clear();
        _addressController.clear();
        _sellerPasswordController.clear();
        setState(() => _showCreateForm = false);
        _loadUsers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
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

  // -------- UI pieces --------

  Widget _roleChip(String role) {
    final colors = {
      'seller': (AppColors.yellow, AppColors.black),
      'admin': (AppColors.black, AppColors.yellow),
      'buyer': (AppColors.inputFill, AppColors.black),
    };
    final (bg, fg) = colors[role] ?? (AppColors.inputFill, AppColors.black);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        role[0].toUpperCase() + role.substring(1),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final role = (user['user_type'] ?? 'buyer') as String;
    final name = (user['name'] ?? 'Unknown') as String;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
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
            const SizedBox(width: 14),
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
                      _roleChip(role),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user['phone'] ?? '',
                    style: const TextStyle(color: AppColors.grey, fontSize: 13),
                  ),
                  if (role == 'seller' && user['business_name'] != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront_rounded,
                          size: 14,
                          color: AppColors.grey,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            user['business_name'],
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.grey,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: AppColors.black),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onSelected: (value) {
                if (value != role) {
                  _toggleUserType(user['id'], role, value);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'buyer', child: Text('Set as Buyer')),
                PopupMenuItem(value: 'seller', child: Text('Set as Seller')),
                PopupMenuItem(value: 'admin', child: Text('Set as Admin')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateSellerForm() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.yellow, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.yellow.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 40,
                width: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.yellow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store_rounded, color: AppColors.black),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Create New Seller',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _showCreateForm = false),
                icon: const Icon(Icons.close_rounded, color: AppColors.grey),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _businessNameController,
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
          const SizedBox(height: 20),
          BrandButton(
            label: 'Create Seller',
            loading: _creating,
            onPressed: _createSeller,
            icon: Icons.check_circle_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    const items = [
      ('all', 'All'),
      ('buyer', 'Buyers'),
      ('seller', 'Sellers'),
      ('admin', 'Admins'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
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

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 72,
            width: 72,
            decoration: BoxDecoration(
              color: AppColors.yellow.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              color: AppColors.black,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No users found',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try a different filter or search',
            style: TextStyle(color: AppColors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }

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
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: _loadUsers,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.yellow),
            )
          : Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Search by name, phone or business',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                _buildFilters(),
                const SizedBox(height: 8),

                // Add seller button or form
                if (_showCreateForm)
                  _buildCreateSellerForm()
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: BrandButton(
                      label: 'Add Seller',
                      icon: Icons.add_business_rounded,
                      onPressed: () => setState(() => _showCreateForm = true),
                    ),
                  ),

                const SizedBox(height: 8),

                // User list
                Expanded(
                  child: visible.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 24),
                          itemCount: visible.length,
                          itemBuilder: (_, i) => _buildUserCard(visible[i]),
                        ),
                ),
              ],
            ),
    );
  }
}
