import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import '../models/app_settings.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';

class SettingsScreen extends StatefulWidget {
  final bool isDark;
  final ValueChanged<bool> onToggleDark;

  const SettingsScreen({
    super.key,
    required this.isDark,
    required this.onToggleDark,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = LocalAuthentication();
  bool _isBiometricAvailable = false;
  bool _isBiometricEnabled = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    try {
      _isBiometricAvailable = await _auth.canCheckBiometrics;
      _isBiometricEnabled = AppSettings.isBiometricEnabled;
    } catch (_) {
      _isBiometricAvailable = false;
    }
    setState(() => _checking = false);
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_isBiometricAvailable) {
      final didAuthenticate = await _auth.authenticate(
        localizedReason: 'Authenticate to enable biometric login',
        options: const AuthenticationOptions(stickyAuth: true),
      );
      if (didAuthenticate) {
        setState(() => _isBiometricEnabled = value);
        await AppSettings.setBiometricEnabled(value);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Biometric authentication failed'), backgroundColor: Colors.red),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Biometric not available on this device'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.bold)),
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
      body: _checking
          ? const Center(child: CircularProgressIndicator(color: AppColors.yellow))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Theme section
                const Text(
                  'Theme',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                ),
                const SizedBox(height: 12),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: Icon(widget.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: AppColors.yellow),
                    title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(widget.isDark ? 'Dark theme enabled' : 'Light theme enabled'),
                    trailing: Switch(
                      value: widget.isDark,
                      onChanged: widget.onToggleDark,
                      activeThumbColor: AppColors.yellow,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Biometric section
                const Text(
                  'Security',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                ),
                const SizedBox(height: 12),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: Icon(_isBiometricAvailable ? Icons.fingerprint_rounded : Icons.error_outline_rounded,
                        color: _isBiometricAvailable ? AppColors.yellow : Colors.grey),
                    title: const Text('Biometric Login', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(_isBiometricAvailable ? 'Use fingerprint/face to log in' : 'Biometric not available'),
                    trailing: Switch(
                      value: _isBiometricEnabled,
                      onChanged: _isBiometricAvailable ? _toggleBiometric : null,
                      activeThumbColor: AppColors.yellow,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // About section
                const Text(
                  'About',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                ),
                const SizedBox(height: 12),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.info_rounded, color: AppColors.yellow),
                        title: const Text('App Version', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('Flexy Delivery v1.0.0'),
                      ),
                      ListTile(
                        leading: const Icon(Icons.logout_rounded, color: Colors.red),
                        title: const Text('Logout', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
                        onTap: () {
                          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }
}
