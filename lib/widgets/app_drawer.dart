import 'package:flutter/material.dart';

import '../theme.dart';
import '../models/user_session.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final name = (UserSession.user?['name'] ?? 'User') as String;
    final phone = (UserSession.user?['phone'] ?? '') as String;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'U';
    final role = (UserSession.user?['user_type'] ?? 'buyer') as String;
    final roleLabel = role.isNotEmpty ? role[0].toUpperCase() + role.substring(1) : 'User';

    return Drawer(
      backgroundColor: AppColors.black,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: const BoxDecoration(
                color: AppColors.black,
                border: Border(
                  bottom: BorderSide(color: Color(0xFF2A2A2A), width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.yellow,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.black,
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              phone,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.grey,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.yellow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                      child: Text(
                        roleLabel,
                        style: const TextStyle(
                          color: AppColors.black,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  // ───── Primary actions (most used) ─────
                  _DrawerItem(
                    icon: Icons.home_rounded,
                    label: 'Home',
                    onTap: () {
                      Navigator.pop(context);
                      final userType = UserSession.userType;
                      if (userType == 'admin') {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/manage-users',
                          (route) => false,
                        );
                      } else if (userType == 'seller') {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/seller-dashboard',
                          (route) => false,
                        );
                      } else {
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/buyer-dashboard',
                          (route) => false,
                        );
                      }
                    },
                  ),
                  if (!UserSession.isAdmin && !UserSession.isSeller && !UserSession.isDeliveryGuy)
                    _DrawerItem(
                      icon: Icons.explore_rounded,
                      label: 'Browse Services',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/buyer-dashboard');
                      },
                    ),
                  if (!UserSession.isAdmin && !UserSession.isSeller && !UserSession.isDeliveryGuy)
                    _DrawerItem(
                      icon: Icons.restaurant_rounded,
                      label: 'Restaurants',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/restaurants');
                      },
                    ),
                  if (!UserSession.isAdmin && !UserSession.isSeller && !UserSession.isDeliveryGuy)
                    _DrawerItem(
                      icon: Icons.shopping_cart_rounded,
                      label: 'My Cart',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/cart');
                      },
                    ),
                  if (!UserSession.isAdmin && !UserSession.isSeller && !UserSession.isDeliveryGuy)
                    _DrawerItem(
                      icon: Icons.receipt_long_rounded,
                      label: 'My Orders',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/my-orders');
                      },
                    ),
                  if (UserSession.isSeller || UserSession.isAdmin)
                    _DrawerItem(
                      icon: Icons.store_rounded,
                      label: 'My Services',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/manage-services');
                      },
                    ),
                  if (UserSession.isSeller)
                    _DrawerItem(
                      icon: Icons.receipt_long_rounded,
                      label: 'My Orders',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/seller-orders');
                      },
                    ),
                  if (UserSession.isSeller)
                    _DrawerItem(
                      icon: Icons.rate_review_rounded,
                      label: 'My Reviews',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/seller-reviews');
                      },
                    ),
                  if (UserSession.isDeliveryGuy)
                    _DrawerItem(
                      icon: Icons.local_shipping_rounded,
                      label: 'My Deliveries',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/delivery-dashboard');
                      },
                    ),

                  // ───── Secondary actions ─────
                  _DrawerItem(
                    icon: Icons.person_rounded,
                    label: 'Profile',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/profile');
                    },
                  ),
                  if (UserSession.isAdmin)
                    _DrawerItem(
                      icon: Icons.people_alt_rounded,
                      label: 'Manage Users',
                      selected: true,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/manage-users');
                      },
                    ),
                  if (UserSession.isAdmin)
                    _DrawerItem(
                      icon: Icons.delivery_dining_rounded,
                      label: 'Create User',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.pushNamed(context, '/create-user');
                      },
                    ),

                  // ───── Configuration (least used) ─────
                  _DrawerItem(
                    icon: Icons.settings_rounded,
                    label: 'Settings',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/settings');
                    },
                  ),
                ],
              ),
            ),

            // Footer / logout (always last)
            const Divider(color: Color(0xFF2A2A2A), height: 1),
            _DrawerItem(
              icon: Icons.logout_rounded,
              label: 'Logout',
              iconColor: AppColors.yellow,
              textColor: AppColors.yellow,
              onTap: () {
                UserSession.clear();
                Navigator.pop(context);
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color iconColor;
  final Color textColor;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    this.iconColor = AppColors.white,
    this.textColor = AppColors.white,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? AppColors.yellow.withOpacity(0.12)
        : Colors.transparent;
    final ic = selected ? AppColors.yellow : iconColor;
    final tc = selected ? AppColors.yellow : textColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: ic, size: 22),
                const SizedBox(width: 14),
                Text(
                  label,
                  style: TextStyle(
                    color: tc,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                if (selected) ...[
                  const Spacer(),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.yellow,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
