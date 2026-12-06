import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../models/user_session.dart';

class SellerProfileScreen extends StatefulWidget {
  final Map<String, dynamic> seller;
  const SellerProfileScreen({super.key, required this.seller});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _services = [];
  bool _loading = true;
  bool _editingHours = false;
  String _serviceFilter = 'all';
  final _openingController = TextEditingController();
  final _closingController = TextEditingController();
  final List<String> _selectedDays = [];
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  final List<Map<String, String>> _days = const [
    {"key": "0", "label": "Sun"},
    {"key": "1", "label": "Mon"},
    {"key": "2", "label": "Tue"},
    {"key": "3", "label": "Wed"},
    {"key": "4", "label": "Thu"},
    {"key": "5", "label": "Fri"},
    {"key": "6", "label": "Sat"},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _loadSellerProfile();
  }

  @override
  void dispose() {
    _animController.dispose();
    _openingController.dispose();
    _closingController.dispose();
    super.dispose();
  }

  Future<void> _loadSellerProfile() async {
    final sellerId = widget.seller['id'] ?? 0;
    setState(() => _loading = true);
    try {
      if (sellerId != 0) {
        final result = await ApiService.getSellerProfile(sellerId: sellerId);
        if (mounted && result['success'] == true) {
          setState(() {
            _services = List<Map<String, dynamic>>.from(
              result['services'] ?? [],
            );
          });
          _animController.forward(from: 0);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  bool get _canEditHours {
    final viewerId = UserSession.user?['id'];
    final sellerId = widget.seller['id'];
    return UserSession.isAdmin || (viewerId != null && viewerId.toString() == sellerId.toString());
  }

  void _toggleEdit() {
    if (!_editingHours) {
      final rawDays = (widget.seller['days_open'] ?? '1,2,3,4,5,6') as String;
      _selectedDays.clear();
      _selectedDays.addAll(rawDays.split(','));
      _openingController.text = widget.seller['opening_time'] ?? '';
      _closingController.text = widget.seller['closing_time'] ?? '';
    } else {
      _openingController.clear();
      _closingController.clear();
      _selectedDays.clear();
    }
    setState(() => _editingHours = !_editingHours);
  }

  Future<void> _saveHours() async {
    final sellerId = widget.seller['id'] ?? 0;
    if (sellerId == 0) return;
    if (_openingController.text.isEmpty || _closingController.text.isEmpty) {
      _showSnack('Please set both opening and closing time', isError: true);
      return;
    }
    if (_selectedDays.isEmpty) {
      _showSnack('Select at least one opening day', isError: true);
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await ApiService.updateProfile(
        userId: sellerId,
        name: widget.seller['name'] ?? '',
        phone: widget.seller['phone'] ?? '',
        address: widget.seller['address'] ?? '',
        aboutUs: widget.seller['about_us'] ?? '',
        openingTime: _openingController.text.trim(),
        closingTime: _closingController.text.trim(),
        daysOpen: _selectedDays.join(','),
      );
      if (mounted && result['success'] == true) {
        _showSnack('Hours updated successfully');
        setState(() {
          widget.seller['opening_time'] = _openingController.text.trim();
          widget.seller['closing_time'] = _closingController.text.trim();
          widget.seller['days_open'] = _selectedDays.join(',');
        });
        _toggleEdit();
      } else if (mounted) {
        _showSnack(result['message'] ?? 'Update failed', isError: true);
      }
    } catch (e) {
      if (mounted) _showSnack('Error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : null,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seller = widget.seller;
    final isOpen = seller['is_open'] ?? false;
    final isOpenText = seller['is_open_text'] ?? 'Unknown';
    final rawName = (seller['name'] ?? '') as String;
    final rawBusiness = (seller['business_name'] ?? '') as String;
    final name = rawName.isNotEmpty && rawName != 'Unknown'
        ? rawName
        : (rawBusiness.isNotEmpty ? rawBusiness : 'Unknown');
    final businessName = rawBusiness;
    final phone = seller['phone'] ?? '';
    final aboutUs = seller['about_us'] ?? '';
    final address = seller['address'] ?? '';
    final openingTime = seller['opening_time'] ?? '';
    final closingTime = seller['closing_time'] ?? '';
    final openColor = isOpen ? Colors.green : Colors.red;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          businessName.isNotEmpty ? businessName : name,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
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
            onPressed: _loadSellerProfile,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.yellow),
            )
          : FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Hero Header ────────────────────────────
                    _HeroHeader(
                      name: name,
                      businessName: businessName,
                      isOpen: isOpen,
                      isOpenText: isOpenText,
                      openColor: openColor,
                      serviceCount: _services.length,
                      openingTime: openingTime,
                      closingTime: closingTime,
                    ),
                    const SizedBox(height: 20),

                    // ── Quick Stats ────────────────────────────
                    Row(
                      children: [
                        _StatTile(
                          icon: Icons.restaurant_menu_rounded,
                          value: '${_services.length}',
                          label: 'Menu Items',
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        _StatTile(
                          icon: Icons.star_rounded,
                          value: (seller['avg_rating']?.toString() ?? '0.0'),
                          label: 'Rating',
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 12),
                        _StatTile(
                          icon: Icons.schedule_rounded,
                          value: openingTime.isNotEmpty
                              ? '$openingTime–$closingTime'
                              : 'N/A',
                          label: 'Hours',
                          color: Colors.blue,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ── Opening Hours ──────────────────────────
                    _SectionHeader(
                      title: 'Opening Hours',
                      icon: Icons.access_time_rounded,
                      action: !_editingHours && _canEditHours
                          ? TextButton.icon(
                              onPressed: _toggleEdit,
                              icon: const Icon(Icons.edit_rounded, size: 16),
                              label: const Text('Edit'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.black,
                                backgroundColor: AppColors.yellow.withValues(
                                  alpha: 0.2,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 10),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _editingHours
                          ? _buildHoursEditor()
                          : _buildHoursDisplay(
                              openingTime,
                              closingTime,
                              openColor,
                            ),
                    ),
                    const SizedBox(height: 20),

                    // ── Contact Details ────────────────────────
                    _SectionHeader(
                      title: 'Contact & Info',
                      icon: Icons.contact_phone_rounded,
                    ),
                    const SizedBox(height: 10),
                    _InfoTile(
                      icon: Icons.phone_rounded,
                      label: 'Phone Number',
                      value: phone,
                      color: Colors.green,
                      onTap: phone.isNotEmpty
                          ? () => _showSnack('Calling $phone...')
                          : null,
                    ),
                    if (address.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _InfoTile(
                        icon: Icons.location_on_rounded,
                        label: 'Address',
                        value: address,
                        color: Colors.red,
                      ),
                    ],
                    if (aboutUs.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _InfoTile(
                        icon: Icons.info_rounded,
                        label: 'About Us',
                        value: aboutUs,
                        color: Colors.purple,
                        isMultiline: true,
                      ),
                    ],
                    const SizedBox(height: 24),

                    // ── Services ───────────────────────────────
                    _SectionHeader(
                      title: 'Menu',
                      icon: Icons.restaurant_rounded,
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.yellow.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_services.length} items',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_services.isEmpty)
                      _EmptyServices()
                    else
                      ..._services.asMap().entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ServiceCard(
                            service: entry.value,
                            index: entry.key,
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/service-detail',
                              arguments: entry.value,
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHoursDisplay(
    String openingTime,
    String closingTime,
    Color openColor,
  ) {
    final hasHours = openingTime.isNotEmpty && closingTime.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.white, AppColors.yellow.withValues(alpha: 0.04)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: openColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.access_time_filled_rounded,
              color: openColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasHours ? '$openingTime – $closingTime' : 'Hours not set',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatDays(widget.seller['days_open']),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHoursEditor() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.yellow.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.yellow.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _TimeField(
                  controller: _openingController,
                  label: 'Opens',
                  hint: '09:00',
                  icon: Icons.wb_sunny_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeField(
                  controller: _closingController,
                  label: 'Closes',
                  hint: '18:00',
                  icon: Icons.nightlight_round,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'OPENING DAYS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.grey,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _days.map((day) {
              final isSelected = _selectedDays.contains(day['key']);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedDays.remove(day['key']!);
                    } else {
                      _selectedDays.add(day['key']!);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.black : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.black
                          : Colors.grey.shade200,
                    ),
                  ),
                  child: Text(
                    day['label']!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: isSelected
                          ? AppColors.yellow
                          : Colors.grey.shade600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: BrandButton(
                    label: _loading ? 'Saving...' : 'Save Changes',
                    loading: _loading,
                    icon: Icons.check_rounded,
                    onPressed: _saveHours,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 46,
                width: 46,
                child: Material(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _toggleEdit,
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDays(String? raw) {
    if (raw == null || raw.isEmpty) return 'No days configured';
    final keys = raw.split(',').map((e) => e.trim()).toSet();
    const dayNames = {
      '0': 'Sun',
      '1': 'Mon',
      '2': 'Tue',
      '3': 'Wed',
      '4': 'Thu',
      '5': 'Fri',
      '6': 'Sat',
    };
    final labels = keys
        .map((k) => dayNames[k] ?? k)
        .where((s) => s.isNotEmpty)
        .toList();
    if (labels.length == 7) return 'Open every day';
    return 'Open ${labels.join(', ')}';
  }
}

// ═══════════════════════════════════════════════════════════════
// Reusable Widgets
// ═══════════════════════════════════════════════════════════════

class _HeroHeader extends StatelessWidget {
  final String name;
  final String businessName;
  final bool isOpen;
  final String isOpenText;
  final Color openColor;
  final int serviceCount;
  final String openingTime;
  final String closingTime;

  const _HeroHeader({
    required this.name,
    required this.businessName,
    required this.isOpen,
    required this.isOpenText,
    required this.openColor,
    required this.serviceCount,
    required this.openingTime,
    required this.closingTime,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(28),
        bottomRight: Radius.circular(28),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.black, const Color(0xFF2A2A2A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.yellow.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 46,
                    backgroundColor: AppColors.yellow,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        color: AppColors.black,
                        fontWeight: FontWeight.w800,
                        fontSize: 34,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: openColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.black, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: openColor.withValues(alpha: 0.5),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            if (businessName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                businessName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.yellow.withValues(alpha: 0.85),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: openColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: openColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isOpen ? Icons.check_circle_rounded : Icons.lock_rounded,
                    color: openColor,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isOpenText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: openColor,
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

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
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
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.black,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? action;
  final Widget? trailing;

  const _SectionHeader({
    required this.title,
    required this.icon,
    this.action,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.yellow.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 16, color: AppColors.black),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.black,
            letterSpacing: -0.2,
          ),
        ),
        const Spacer(),
        if (action != null) action!,
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool isMultiline;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.isMultiline = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      value.isEmpty ? '-' : value,
                      maxLines: isMultiline ? null : 2,
                      overflow: isMultiline ? null : TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Icon(Icons.call_rounded, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  final int index;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.service,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = (service['name'] ?? 'Food Item').toString();
    final price = service['price'] ?? 0;
    final description = (service['description'] ?? '').toString();
    final imageUrl = (service['image_url'] ?? '').toString();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              // Thumbnail or gradient initial
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _initialThumb(name),
                      )
                    : _initialThumb(name),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.black,
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.yellow.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'TSh $price',
                            style: const TextStyle(
                              color: AppColors.black,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.yellow.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.add_shopping_cart_rounded,
                  color: AppColors.black,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _initialThumb(String name) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.yellow, AppColors.yellow.withValues(alpha: 0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'S',
        style: const TextStyle(
          color: AppColors.black,
          fontWeight: FontWeight.w800,
          fontSize: 22,
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;

  const _TimeField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 18),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.yellow, width: 2),
        ),
      ),
    );
  }
}

class _EmptyServices extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.yellow.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.restaurant_menu_rounded,
              size: 36,
              color: AppColors.yellow.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No food items available',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'This restaurant hasn\'t added items yet',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
