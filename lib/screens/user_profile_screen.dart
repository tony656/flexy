import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class UserProfileScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const UserProfileScreen({super.key, required this.user});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _editing = false;
  bool _saving = false;
  bool _changingPassword = false;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _aboutUsController = TextEditingController();

  // Password change controllers
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _openingTimeController = TextEditingController();
  final _closingTimeController = TextEditingController();
  final _daysOpenController = TextEditingController();
  bool _isOpen = false;
  bool _isSellerOrDelivery = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.user['name'] ?? '';
    _phoneController.text = widget.user['phone'] ?? '';
    _addressController.text = widget.user['address'] ?? '';
    _aboutUsController.text = widget.user['about_us'] ?? '';
    _openingTimeController.text = widget.user['opening_time'] ?? '09:00';
    _closingTimeController.text = widget.user['closing_time'] ?? '18:00';
    _daysOpenController.text = widget.user['days_open'] ?? '1,2,3,4,5,6';
    _isOpen = widget.user['is_open'] ?? false;
    _isSellerOrDelivery = widget.user['user_type'] == 'seller' || widget.user['user_type'] == 'delivery';
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      final result = await ApiService.updateProfile(
        userId: (widget.user['id'] as num).toInt(),
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        aboutUs: _aboutUsController.text.trim(),
        openingTime: _openingTimeController.text.trim(),
        closingTime: _closingTimeController.text.trim(),
        daysOpen: _daysOpenController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Profile updated'),
            backgroundColor: result['success'] == true ? AppColors.yellow : Colors.red,
          ),
        );
        if (result['success'] == true) {
          setState(() => _editing = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changePassword() async {
    final currentPassword = _currentPasswordController.text.trim();
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All password fields are required'), backgroundColor: Colors.red),
      );
      return;
    }
    if (newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('New passwords do not match'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _changingPassword = true);
    try {
      final result = await ApiService.changePassword(
        userId: (widget.user['id'] as num).toInt(),
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Password changed'),
            backgroundColor: result['success'] == true ? AppColors.yellow : Colors.red,
          ),
        );
        if (result['success'] == true) {
          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();
          setState(() => _changingPassword = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _aboutUsController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _openingTimeController.dispose();
    _closingTimeController.dispose();
    _daysOpenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final role = (user['user_type'] ?? 'buyer') as String;
    final roleLabel = role.isNotEmpty ? role[0].toUpperCase() + role.substring(1) : 'User';
    final name = user['name'] ?? 'Unknown';
    final phone = user['phone'] ?? '';
    final businessName = user['business_name'] ?? '';
    final aboutUs = user['about_us'] ?? '';
    final address = user['address'] ?? '';
    final imageUrl = user['image_url'] ?? '';
    final isAdmin = UserSession.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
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
            icon: const Icon(Icons.logout_rounded),
            onPressed: () {
              UserSession.clear();
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.yellow,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'U',
                style: const TextStyle(
                  color: AppColors.black,
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: role == 'admin'
                    ? AppColors.yellow.withValues(alpha: 0.15)
                    : AppColors.black.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
                child: Text(
                  roleLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: role == 'admin' ? AppColors.yellow : AppColors.black,
                  ),
              ),
            ),
            const SizedBox(height: 24),
            _ProfileField(
              icon: Icons.phone_rounded,
              label: 'Phone Number',
              value: phone,
            ),
            const SizedBox(height: 16),
            if (businessName.isNotEmpty) ...[
              _ProfileField(
                icon: Icons.store_rounded,
                label: 'Business Name',
                value: businessName,
              ),
              const SizedBox(height: 16),
            ],
            if (address.isNotEmpty) ...[
              _ProfileField(
                icon: Icons.location_on_rounded,
                label: 'Address',
                value: address,
              ),
              const SizedBox(height: 16),
            ],
            if (_isSellerOrDelivery) ...[
              _ProfileField(
                icon: Icons.access_time_rounded,
                label: 'Opening Hours',
                value: '${_openingTimeController.text} - ${_closingTimeController.text}',
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _isOpen
                      ? Colors.green.withValues(alpha: 0.1)
                      : Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _isOpen ? Icons.check_circle_rounded : Icons.lock_rounded,
                      color: _isOpen ? Colors.green : Colors.red,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isOpen ? 'Open Now' : 'Closed Now',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _isOpen ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (aboutUs.isNotEmpty) ...[
              _ProfileField(
                icon: Icons.info_rounded,
                label: 'About Us',
                value: aboutUs,
                isMultiline: true,
              ),
              const SizedBox(height: 24),
            ],

            // Edit section (only for logged-in user)
            if (_editing) ...[
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Edit Profile',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(labelText: 'Full Name'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(labelText: 'Phone Number'),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(labelText: 'Address'),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _aboutUsController,
                        decoration: const InputDecoration(labelText: 'About Us'),
                        maxLines: 3,
                      ),
                      if (_isSellerOrDelivery) ...[
                        const SizedBox(height: 12),
                      TextFormField(
                        controller: _openingTimeController,
                        decoration: const InputDecoration(labelText: 'Opening Time', hintText: 'e.g., 09:00'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _closingTimeController,
                        decoration: const InputDecoration(labelText: 'Closing Time', hintText: 'e.g., 18:00'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _daysOpenController,
                        decoration: const InputDecoration(labelText: 'Days Open', hintText: 'e.g., 1,2,3,4,5,6'),
                      ),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: BrandButton(
                          label: _saving ? 'Saving...' : 'Save Changes',
                          loading: _saving,
                          onPressed: _saveProfile,
                          icon: Icons.save_rounded,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: TextButton(
                          onPressed: () => setState(() => _editing = false),
                          child: const Text('Cancel', style: TextStyle(color: AppColors.grey)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ] else ...[
              // Edit button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: BrandButton(
                  label: 'Edit Profile',
                  icon: Icons.edit_rounded,
                  onPressed: () => setState(() => _editing = true),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Role change section (admin only)
            if (isAdmin && role == 'seller') ...[
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Set as Buyer',
                  inverted: true,
                  onPressed: () => _updateRole('buyer'),
                  icon: Icons.person_rounded,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Set as Admin',
                  icon: Icons.admin_panel_settings_rounded,
                  onPressed: () => _updateRole('admin'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Reset Password',
                  icon: Icons.lock_reset_rounded,
                  onPressed: _showResetPasswordDialog,
                ),
              ),
            ] else if (isAdmin && role == 'buyer') ...[
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Set as Seller',
                  icon: Icons.store_rounded,
                  onPressed: () => _updateRole('seller'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Set as Admin',
                  icon: Icons.admin_panel_settings_rounded,
                  onPressed: () => _updateRole('admin'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Reset Password',
                  icon: Icons.lock_reset_rounded,
                  onPressed: _showResetPasswordDialog,
                ),
              ),
            ] else if (isAdmin && role == 'admin') ...[
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Set as Buyer',
                  inverted: true,
                  onPressed: () => _updateRole('buyer'),
                  icon: Icons.person_rounded,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Set as Seller',
                  icon: Icons.store_rounded,
                  onPressed: () => _updateRole('seller'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: BrandButton(
                  label: 'Reset Password',
                  icon: Icons.lock_reset_rounded,
                  onPressed: _showResetPasswordDialog,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Change Password section (all users)
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Change Password',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _currentPasswordController,
                      decoration: const InputDecoration(labelText: 'Current Password'),
                      obscureText: true,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _newPasswordController,
                      decoration: const InputDecoration(labelText: 'New Password'),
                      obscureText: true,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmPasswordController,
                      decoration: const InputDecoration(labelText: 'Confirm New Password'),
                      obscureText: true,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: BrandButton(
                        label: _changingPassword ? 'Changing...' : 'Change Password',
                        loading: _changingPassword,
                        onPressed: _changePassword,
                        icon: Icons.lock_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _updateRole(String newRole) async {
    try {
      final result = await ApiService.setUserType(
        userId: (widget.user['id'] as num).toInt(),
        userType: newRole,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Role updated')),
        );
        if (result['success'] == true) {
          Navigator.pop(context, true);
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

  void _showResetPasswordDialog() {
    final newPasswordController = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: newPasswordController,
              decoration: const InputDecoration(labelText: 'New Password'),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          BrandButton(
            label: 'Reset',
            inverted: true,
            onPressed: () async {
              final newPassword = newPasswordController.text.trim();
              if (newPassword.isEmpty) return;
              try {
                final result = await ApiService.resetPassword(
                  userId: (widget.user['id'] as num).toInt(),
                  newPassword: newPassword,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(result['message'] ?? 'Password reset')),
                  );
                  if (result['success'] == true) {
                    Navigator.pop(context);
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isMultiline;

  const _ProfileField({
    required this.icon,
    required this.label,
    required this.value,
    this.isMultiline = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: isMultiline ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.yellow.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.yellow, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value.isEmpty ? '-' : value,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.black,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
