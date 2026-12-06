import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'https://gilgali.co.tz/api';

  static Future<Map<String, dynamic>> register({
    required String name,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'phone': phone,
        'password': password,
        'confirm_password': confirmPassword,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'password': password}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> listUsers() async {
    final response = await http.get(Uri.parse('$baseUrl?action=list_users'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> listSellers() async {
    final response = await http.get(Uri.parse('$baseUrl?action=list_users'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getProfile({required int userId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_profile&user_id=$userId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getSellerProfile({required int sellerId}) async {
    final response = await http.get(
      Uri.parse('$baseUrl?action=get_seller_profile&seller_id=$sellerId'),
    ).timeout(const Duration(seconds: 10));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> createSeller({
    required String businessName,
    required String phone,
    required String aboutUs,
    required String address,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=create_seller'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'business_name': businessName,
        'phone': phone,
        'about_us': aboutUs,
        'address': address,
        'password': password,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> setUserType({
    required int userId,
    required String userType,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=set_user_type'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'user_id': userId, 'user_type': userType}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> resetPassword({
    required int userId,
    required String newPassword,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=reset_password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'new_password': newPassword,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> listServices({
    required int sellerId,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl?action=list_services&seller_id=$sellerId'),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> listAllServices({double? userLat, double? userLng, double radiusKm = 50}) async {
    final uri = Uri.parse('$baseUrl').replace(queryParameters: {
      'action': 'list_all_services',
      if (userLat != null) 'user_lat': userLat.toString(),
      if (userLng != null) 'user_lng': userLng.toString(),
      'radius_km': radiusKm.toString(),
    });
    final response = await http.get(uri);
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getServiceDetails({required int serviceId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_service_details&service_id=$serviceId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> createService({
    required int sellerId,
    required String name,
    required String description,
    required double price,
    required String duration,
    String? imageUrl,
    String category = 'other',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=create_service'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'seller_id': sellerId,
        'name': name,
        'description': description,
        'price': price,
        'duration': duration,
        'image_url': imageUrl,
        'category': category,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> updateService({
    required int serviceId,
    required String name,
    required String description,
    required double price,
    required String duration,
    String? imageUrl,
    String category = 'other',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=update_service'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'service_id': serviceId,
        'name': name,
        'description': description,
        'price': price,
        'duration': duration,
        'image_url': imageUrl,
        'category': category,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> deleteService({
    required int serviceId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=delete_service'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'service_id': serviceId,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> checkHealth() async {
    final response = await http.get(Uri.parse('$baseUrl?action=health'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addToCart({
    required int buyerId,
    required int serviceId,
    int quantity = 1,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=add_to_cart'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'buyer_id': buyerId, 'service_id': serviceId, 'quantity': quantity}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getCart({required int buyerId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_cart&buyer_id=$buyerId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> removeFromCart({required int cartId}) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=remove_from_cart'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'cart_id': cartId}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addReview({
    required int serviceId,
    required int buyerId,
    int rating = 5,
    String comment = '',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=add_review'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'service_id': serviceId, 'buyer_id': buyerId, 'rating': rating, 'comment': comment}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> placeOrder({
    required int buyerId,
    required int serviceId,
    int quantity = 1,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=place_order'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'buyer_id': buyerId, 'service_id': serviceId, 'quantity': quantity}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> updateProfile({
    required int userId,
    required String name,
    required String phone,
    required String address,
    required String aboutUs,
    required String openingTime,
    required String closingTime,
    required String daysOpen,
    double? latitude,
    double? longitude,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=update_profile'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'name': name,
        'phone': phone,
        'address': address,
        'about_us': aboutUs,
        'opening_time': openingTime,
        'closing_time': closingTime,
        'days_open': daysOpen,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=change_password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getOrders({required int buyerId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_orders&buyer_id=$buyerId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getSellerStats({required int sellerId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_seller_stats&seller_id=$sellerId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getSellerOrders({required int sellerId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_seller_orders&seller_id=$sellerId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getSellerReviews({required int sellerId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_seller_reviews&seller_id=$sellerId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getDeliveryGuys() async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_delivery_guys'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> assignDeliveryGuy({
    required int orderId,
    required int deliveryGuyId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=assign_delivery_guy'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'order_id': orderId, 'delivery_guy_id': deliveryGuyId}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> cancelOrder({
    required int orderId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=cancel_order'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'order_id': orderId}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> updateOrderStatus({
    required int orderId,
    required String status,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=update_order_status'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'order_id': orderId, 'status': status}),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> addDeliveryReview({
    required int orderId,
    required int deliveryGuyId,
    required int buyerId,
    int rating = 5,
    String comment = '',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=add_delivery_review'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'order_id': orderId,
        'delivery_guy_id': deliveryGuyId,
        'buyer_id': buyerId,
        'rating': rating,
        'comment': comment,
      }),
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getDeliveryGuyStats({required int deliveryGuyId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_delivery_guy_stats&delivery_guy_id=$deliveryGuyId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getDeliveryGuyOrders({required int deliveryGuyId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_delivery_guy_orders&delivery_guy_id=$deliveryGuyId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> getDeliveryGuyReviews({required int deliveryGuyId}) async {
    final response = await http.get(Uri.parse('$baseUrl?action=get_delivery_guy_reviews&delivery_guy_id=$deliveryGuyId'));
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> createDeliveryGuy({
    required String name,
    required String phone,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl?action=create_delivery_guy'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'phone': phone,
        'password': password,
      }),
    );
    return jsonDecode(response.body);
  }
}
