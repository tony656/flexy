import 'package:flutter/material.dart';
import '../theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateToLogin();
  }

  Future<void> _navigateToLogin() async {
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/flexy.png',
              width: 120,
              height: 120,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.yellow,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(Icons.store_rounded, size: 56, color: AppColors.black),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'Flexy Delivery',
              style: fascinate.copyWith(fontSize: 32, color: AppColors.yellow),
            ),
            const SizedBox(height: 8),
            Text(
              'starting..',
              style: oswald(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
