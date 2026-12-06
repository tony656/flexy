class UserSession {
  static Map<String, dynamic>? user;
  static bool get isLoggedIn => user != null;
  static String? get userType => user?['user_type'];
  static bool get isAdmin => user?['user_type'] == 'admin';
  static bool get isSeller => user?['user_type'] == 'seller';
  static bool get isDeliveryGuy => user?['user_type'] == 'delivery';
  static double? get userLat => user?['latitude'] != null ? double.tryParse(user!['latitude'].toString()) : null;
  static double? get userLng => user?['longitude'] != null ? double.tryParse(user!['longitude'].toString()) : null;
  static bool get hasLocation => userLat != null && userLng != null;

  static void setUser(Map<String, dynamic>? userData) {
    user = userData;
  }

  static void setLocation(double lat, double lng) {
    if (user != null) {
      user!['latitude'] = lat;
      user!['longitude'] = lng;
    }
  }

  static void clear() {
    user = null;
  }
}
