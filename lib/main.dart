import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/manage_users_screen.dart';
import 'screens/manage_services_screen.dart';
import 'screens/user_profile_screen.dart';
import 'screens/buyer_dashboard_screen.dart';
import 'screens/service_detail_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/seller_dashboard_screen.dart';
import 'screens/seller_orders_screen.dart';
import 'screens/seller_reviews_screen.dart';
import 'screens/seller_profile_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/restaurants_screen.dart';
import 'screens/location_picker_screen.dart';
import 'screens/delivery_guy_dashboard_screen.dart';
import 'screens/create_user_screen.dart';
import 'models/user_session.dart';
import 'models/app_settings.dart';
import 'theme.dart';
import 'widgets/db_status_indicator.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSettings.init();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isDark = false;

  @override
  void initState() {
    super.initState();
    _isDark = AppSettings.isDarkMode;
  }

  void _toggleDarkMode(bool value) {
    setState(() => _isDark = value);
    AppSettings.setDarkMode(value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flexy Delivery',
      theme: buildAppTheme(isDark: _isDark),
      debugShowCheckedModeBanner: false,
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/login': (context) => DbStatusIndicator(child: const LoginScreen()),
        '/register': (context) => DbStatusIndicator(child: const RegisterScreen()),
        '/home': (context) => DbStatusIndicator(child: const HomeScreen()),
        '/manage-users': (context) => DbStatusIndicator(child: const ManageUsersScreen()),
        '/admin': (context) => DbStatusIndicator(child: const ManageUsersScreen()),
        '/profile': (context) => DbStatusIndicator(child: UserProfileScreen(user: UserSession.user ?? {})),
        '/manage-services': (context) => DbStatusIndicator(child: const ManageServicesScreen()),
        '/buyer-dashboard': (context) => DbStatusIndicator(child: const BuyerDashboardScreen()),
        '/cart': (context) => DbStatusIndicator(child: const CartScreen()),
        '/service-detail': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          return DbStatusIndicator(child: ServiceDetailScreen(service: (args as Map<String, dynamic>? ?? {})));
        },
        '/settings': (context) => DbStatusIndicator(child: SettingsScreen(
          isDark: _isDark,
          onToggleDark: _toggleDarkMode,
        )),
        '/my-orders': (context) => DbStatusIndicator(child: const MyOrdersScreen()),
        '/seller-orders': (context) => DbStatusIndicator(child: const SellerOrdersScreen()),
        '/seller-dashboard': (context) => DbStatusIndicator(child: const SellerDashboardScreen()),
        '/seller-reviews': (context) => DbStatusIndicator(child: const SellerReviewsScreen()),
        '/seller-profile': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          return DbStatusIndicator(child: SellerProfileScreen(seller: (args as Map<String, dynamic>? ?? {})));
        },
        '/order-detail': (context) {
          final args = ModalRoute.of(context)!.settings.arguments;
          return DbStatusIndicator(child: OrderDetailScreen(order: (args as Map<String, dynamic>? ?? {})));
        },
        '/delivery-dashboard': (context) => DbStatusIndicator(child: const DeliveryGuyDashboardScreen()),
        '/restaurants': (context) => DbStatusIndicator(child: const RestaurantsScreen()),
        '/location-picker': (context) => const LocationPickerScreen(),
        '/create-user': (context) => DbStatusIndicator(child: const CreateUserScreen()),
      },
    );
  }
}
