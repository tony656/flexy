class UserSession {
  static Map<String, dynamic>? user;
  static bool get isLoggedIn => user != null;
  static String? get userType => user?['user_type'];
  static bool get isAdmin => user?['user_type'] == 'admin';
  static bool get isSeller => user?['user_type'] == 'seller';
  static bool get isDeliveryGuy => user?['user_type'] == 'delivery';

  static void setUser(Map<String, dynamic>? userData) {
    user = userData;
  }

  static void clear() {
    user = null;
  }
}
