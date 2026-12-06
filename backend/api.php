<?php
error_reporting(0);
ini_set('display_errors', 0);
ob_start();

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

$host = getenv('DB_HOST') ?: 'localhost';
$user = getenv('DB_USER') ?: 'root';
$pass = getenv('DB_PASSWORD') ?: 'kelvin12345';
$dbname = getenv('DB_NAME') ?: 'flexy_db';

$conn = new mysqli($host, $user, $pass, $dbname);
if ($conn->connect_error) {
    echo json_encode(['success' => false, 'message' => 'DB connection failed: ' . $conn->connect_error]);
    exit;
}

$input = json_decode(file_get_contents('php://input'), true) ?? [];
$action = $_GET['action'] ?? '';

function sendJson($data) {
    echo json_encode($data);
    exit;
}

if ($action === 'register') {
    $name = trim($input['name'] ?? '');
    $phone = trim($input['phone'] ?? '');
    $password = $input['password'] ?? '';
    $confirm_password = $input['confirm_password'] ?? '';

    if ($name === '' || $phone === '' || $password === '') {
        sendJson(['success' => false, 'message' => 'All fields are required']);
    }

    if ($password !== $confirm_password) {
        sendJson(['success' => false, 'message' => 'Passwords do not match']);
    }

    $hashed = password_hash($password, PASSWORD_DEFAULT);

    $check = $conn->query("SELECT id FROM users WHERE phone='$phone'");
    if ($check && $check->num_rows > 0) {
        sendJson(['success' => false, 'message' => 'Phone already registered']);
    }

    $conn->query("INSERT INTO users (name, phone, password, user_type) VALUES ('$name', '$phone', '$hashed', 'buyer')");
    sendJson(['success' => true, 'message' => 'Registered successfully']);
}

elseif ($action === 'login') {
    $phone = trim($input['phone'] ?? '');
    $password = $input['password'] ?? '';

    if ($phone === '' || $password === '') {
        sendJson(['success' => false, 'message' => 'Phone and password are required']);
    }

    $result = $conn->query("SELECT * FROM users WHERE phone='$phone'");
    if ($result && $result->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'Invalid phone or password']);
    }

    $user = $result->fetch_assoc();
    if (password_verify($password, $user['password'])) {
        sendJson([
            'success' => true,
            'message' => 'Login successful',
            'user' => [
                'id' => $user['id'],
                'name' => $user['name'],
                'phone' => $user['phone'],
                'user_type' => $user['user_type'],
                'business_name' => $user['business_name'],
                'about_us' => $user['about_us'],
                'address' => $user['address'],
            ]
        ]);
    } else {
        sendJson(['success' => false, 'message' => 'Invalid phone or password']);
    }
}

elseif ($action === 'health') {
    $connected = $conn->connect_error === null;
    sendJson(['success' => $connected, 'database' => $connected ? 'connected' : 'disconnected']);
}

elseif ($action === 'list_users') {
    $result = $conn->query("SELECT id, name, phone, user_type, business_name, about_us, address, latitude, longitude, created_at FROM users ORDER BY created_at DESC");
    $users = [];
    while ($row = $result->fetch_assoc()) {
        $users[] = $row;
    }
    sendJson(['success' => true, 'users' => $users]);
}

elseif ($action === 'set_user_type') {
    $userId = (int)($input['user_id'] ?? 0);
    $userType = $conn->real_escape_string($input['user_type'] ?? '');

    if (!in_array($userType, ['buyer', 'seller', 'admin', 'delivery'])) {
        sendJson(['success' => false, 'message' => 'Invalid user type']);
        exit;
    }

    $conn->query("UPDATE users SET user_type='$userType' WHERE id=$userId");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'User type updated']);
        exit;
    } else {
        sendJson(['success' => false, 'message' => 'User not found']);
        exit;
    }
}

elseif ($action === 'create_seller') {
    $businessName = trim($input['business_name'] ?? '');
    $phone = trim($input['phone'] ?? '');
    $aboutUs = trim($input['about_us'] ?? '');
    $address = trim($input['address'] ?? '');
    $password = $input['password'] ?? '';
    $openingTime = trim($input['opening_time'] ?? '09:00:00');
    $closingTime = trim($input['closing_time'] ?? '18:00:00');
    $daysOpen = trim($input['days_open'] ?? '1,2,3,4,5,6');

    if ($businessName === '' || $phone === '' || $password === '' || $address === '') {
        sendJson(['success' => false, 'message' => 'All fields are required']);
    }

    $check = $conn->query("SELECT id FROM users WHERE phone='$phone'");
    if ($check && $check->num_rows > 0) {
        sendJson(['success' => false, 'message' => 'Phone already registered']);
    }

    $hashed = password_hash($password, PASSWORD_DEFAULT);
    $name = $businessName;

    $conn->query("INSERT INTO users (name, phone, password, user_type, business_name, about_us, address, opening_time, closing_time, days_open) VALUES ('$name', '$phone', '$hashed', 'seller', '$businessName', '$aboutUs', '$address', '$openingTime', '$closingTime', '$daysOpen')");
    sendJson(['success' => true, 'message' => 'Seller created successfully']);
}

elseif ($action === 'reset_password') {
    $userId = (int)($input['user_id'] ?? 0);
    $newPassword = $input['new_password'] ?? '';

    if ($newPassword === '') {
        sendJson(['success' => false, 'message' => 'New password is required']);
    }

    $hashed = password_hash($newPassword, PASSWORD_DEFAULT);

    $conn->query("UPDATE users SET password='$hashed' WHERE id=$userId");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Password reset successfully']);
    } else {
        sendJson(['success' => false, 'message' => 'User not found']);
    }
}

elseif ($action === 'list_services') {
    $sellerId = (int)($input['seller_id'] ?? $_GET['seller_id'] ?? 0);
    $result = $conn->query("SELECT * FROM services WHERE seller_id=$sellerId ORDER BY created_at DESC");
    $services = [];
    while ($row = $result->fetch_assoc()) {
        $services[] = $row;
    }
    sendJson(['success' => true, 'services' => $services]);
}

elseif ($action === 'create_service') {
    $sellerId = (int)($input['seller_id'] ?? 0);
    $name = trim($input['name'] ?? '');
    $description = trim($input['description'] ?? '');
    $price = (float)($input['price'] ?? 0);
    $duration = trim($input['duration'] ?? '30 min');
    $imageUrl = trim($input['image_url'] ?? '');
    $category = trim($input['category'] ?? 'other');

    if ($name === '') {
        sendJson(['success' => false, 'message' => 'Food name is required']);
    }

    $conn->query("INSERT INTO services (seller_id, category, name, description, price, duration, image_url) VALUES ($sellerId, '$category', '$name', '$description', $price, '$duration', '$imageUrl')");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Food created successfully']);
    } else {
        sendJson(['success' => false, 'message' => 'Failed to create food']);
    }
}

elseif ($action === 'update_service') {
    $serviceId = (int)($input['service_id'] ?? 0);
    $name = trim($input['name'] ?? '');
    $description = trim($input['description'] ?? '');
    $price = (float)($input['price'] ?? 0);
    $duration = trim($input['duration'] ?? '30 min');
    $imageUrl = trim($input['image_url'] ?? '');
    $category = trim($input['category'] ?? 'other');

    if ($serviceId === 0) {
        sendJson(['success' => false, 'message' => 'Food ID is required']);
    }

    $conn->query("UPDATE services SET name='$name', description='$description', price=$price, duration='$duration', image_url='$imageUrl', category='$category' WHERE id=$serviceId");

    if ($serviceId === 0) {
        sendJson(['success' => false, 'message' => 'Service ID is required']);
    }

    $conn->query("UPDATE services SET name='$name', description='$description', price=$price, duration='$duration', image_url='$imageUrl' WHERE id=$serviceId");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Service updated successfully']);
    } else {
        sendJson(['success' => false, 'message' => 'Service not found']);
    }
}

elseif ($action === 'delete_service') {
    $serviceId = (int)($input['service_id'] ?? 0);
    $conn->query("DELETE FROM services WHERE id=$serviceId");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Service deleted successfully']);
    } else {
        sendJson(['success' => false, 'message' => 'Service not found']);
    }
}

elseif ($action === 'list_all_services') {
    $userLat = isset($input['user_lat']) ? (float)$input['user_lat'] : null;
    $userLng = isset($input['user_lng']) ? (float)$input['user_lng'] : null;
    $radiusKm = isset($input['radius_km']) ? (float)$input['radius_km'] : 50;

    $result = $conn->query("SELECT s.*, u.name as seller_name, u.phone as seller_phone, u.business_name as seller_business, u.address as seller_address, u.about_us as seller_about, u.latitude, u.longitude, u.opening_time, u.closing_time, u.days_open, COALESCE(AVG(r.rating), 0) as avg_rating, COUNT(r.id) as review_count FROM services s JOIN users u ON s.seller_id = u.id LEFT JOIN reviews r ON r.service_id = s.id GROUP BY s.id ORDER BY s.created_at DESC");
    $services = [];
    while ($row = $result->fetch_assoc()) {
        if ($userLat !== null && $userLng !== null && $row['latitude'] !== null && $row['longitude'] !== null) {
            $dLat = deg2rad($userLat - (float)$row['latitude']);
            $dLng = deg2rad($userLng - (float)$row['longitude']);
            $a = sin($dLat/2) * sin($dLat/2) + cos(deg2rad($userLat)) * cos(deg2rad((float)$row['latitude'])) * sin($dLng/2) * sin($dLng/2);
            $c = 2 * atan2(sqrt($a), sqrt(1-$a));
            $distance = 6371 * $c;
            if ($distance > $radiusKm) continue;
            $row['distance_km'] = round($distance, 2);
        }
        $services[] = $row;
    }
    usort($services, function($a, $b) use ($userLat, $userLng) {
        $da = $a['distance_km'] ?? 999999;
        $db = $b['distance_km'] ?? 999999;
        return $da <=> $db;
    });
    sendJson(['success' => true, 'services' => $services]);
}

elseif ($action === 'get_service_details') {
    $serviceId = (int)($input['service_id'] ?? $_GET['service_id'] ?? 0);
    $result = $conn->query("SELECT s.*, u.id as seller_id, u.name as seller_name, u.phone as seller_phone, u.business_name as seller_business, u.address as seller_address, u.about_us as seller_about, u.opening_time, u.closing_time, u.days_open FROM services s JOIN users u ON s.seller_id = u.id WHERE s.id=$serviceId");
    if ($result && $result->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'Service not found']);
    }
    $service = $result->fetch_assoc();
    
    // Get reviews for this service
    $reviewResult = $conn->query("SELECT r.*, u.name as buyer_name FROM reviews r JOIN users u ON r.buyer_id = u.id WHERE r.service_id=$serviceId ORDER BY r.created_at DESC");
    $reviews = [];
    while ($row = $reviewResult->fetch_assoc()) {
        $reviews[] = $row;
    }
    
    sendJson(['success' => true, 'service' => $service, 'reviews' => $reviews]);
}

elseif ($action === 'add_to_cart') {
    $buyerId = (int)($input['buyer_id'] ?? 0);
    $serviceId = (int)($input['service_id'] ?? 0);
    $quantity = (int)($input['quantity'] ?? 1);
    
    if ($buyerId === 0 || $serviceId === 0) {
        sendJson(['success' => false, 'message' => 'Buyer and service are required']);
    }
    
    // Check if service exists and get its seller
    $check = $conn->query("SELECT * FROM services WHERE id=$serviceId");
    if ($check->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'Service not found']);
    }
    
    // Check if already in cart
    $existing = $conn->query("SELECT id, quantity FROM cart WHERE buyer_id=$buyerId AND service_id=$serviceId");
    if ($existing->num_rows > 0) {
        $row = $existing->fetch_assoc();
        $newQty = $row['quantity'] + $quantity;
        $conn->query("UPDATE cart SET quantity=$newQty WHERE id=" . $row['id']);
    } else {
        $conn->query("INSERT INTO cart (buyer_id, service_id, quantity) VALUES ($buyerId, $serviceId, $quantity)");
    }
    sendJson(['success' => true, 'message' => 'Added to cart']);
}

elseif ($action === 'get_cart') {
    $buyerId = (int)($input['buyer_id'] ?? $_GET['buyer_id'] ?? 0);
    $result = $conn->query("SELECT c.*, s.name as service_name, s.price, s.duration, s.image_url, u.name as seller_name, u.phone as seller_phone, u.business_name as seller_business FROM cart c JOIN services s ON c.service_id = s.id JOIN users u ON s.seller_id = u.id WHERE c.buyer_id=$buyerId ORDER BY c.created_at DESC");
    $items = [];
    $total = 0;
    while ($row = $result->fetch_assoc()) {
        $items[] = $row;
        $total += $row['price'] * $row['quantity'];
    }
    sendJson(['success' => true, 'items' => $items, 'total' => $total]);
}

elseif ($action === 'remove_from_cart') {
    $cartId = (int)($input['cart_id'] ?? 0);
    $conn->query("DELETE FROM cart WHERE id=$cartId");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Removed from cart']);
    } else {
        sendJson(['success' => false, 'message' => 'Item not found']);
    }
}

elseif ($action === 'add_review') {
    $serviceId = (int)($input['service_id'] ?? 0);
    $buyerId = (int)($input['buyer_id'] ?? 0);
    $rating = (int)($input['rating'] ?? 5);
    $comment = trim($input['comment'] ?? '');
    
    if ($serviceId === 0 || $buyerId === 0) {
        sendJson(['success' => false, 'message' => 'Service and buyer are required']);
    }
    
    $conn->query("INSERT INTO reviews (service_id, buyer_id, rating, comment) VALUES ($serviceId, $buyerId, $rating, '$comment')");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Review added']);
    } else {
        sendJson(['success' => false, 'message' => 'Failed to add review']);
    }
}

elseif ($action === 'place_order') {
    $buyerId = (int)($input['buyer_id'] ?? 0);
    $serviceId = (int)($input['service_id'] ?? 0);
    $quantity = (int)($input['quantity'] ?? 1);
    
    if ($buyerId === 0 || $serviceId === 0) {
        sendJson(['success' => false, 'message' => 'Buyer and service are required']);
    }
    
    // Get service price and seller
    $result = $conn->query("SELECT s.*, u.id as seller_id FROM services s JOIN users u ON s.seller_id = u.id WHERE s.id=$serviceId");
    if ($result->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'Service not found']);
    }
    $service = $result->fetch_assoc();
    $totalPrice = $service['price'] * $quantity;
    
    $conn->query("INSERT INTO orders (buyer_id, seller_id, service_id, quantity, total_price, status) VALUES ($buyerId, " . $service['seller_id'] . ", $serviceId, $quantity, $totalPrice, 'placed')");
    if ($conn->affected_rows > 0) {
        $conn->query("DELETE FROM cart WHERE buyer_id=$buyerId");
        sendJson(['success' => true, 'message' => 'Order placed successfully', 'total' => $totalPrice]);
    } else {
        sendJson(['success' => false, 'message' => 'Failed to place order']);
    }
}

elseif ($action === 'update_profile') {
    $userId = (int)($input['user_id'] ?? 0);
    $name = trim($input['name'] ?? '');
    $phone = trim($input['phone'] ?? '');
    $address = trim($input['address'] ?? '');
    $about_us = trim($input['about_us'] ?? '');
    $opening_time = trim($input['opening_time'] ?? '');
    $closing_time = trim($input['closing_time'] ?? '');
    $days_open = trim($input['days_open'] ?? '');
    $latitude = isset($input['latitude']) ? (float)$input['latitude'] : null;
    $longitude = isset($input['longitude']) ? (float)$input['longitude'] : null;

    if ($userId === 0 || $name === '' || $phone === '') {
        sendJson(['success' => false, 'message' => 'Name and phone are required']);
    }

    // Check if phone already taken by another user
    $check = $conn->query("SELECT id FROM users WHERE phone='$phone' AND id!=$userId");
    if ($check && $check->num_rows > 0) {
        sendJson(['success' => false, 'message' => 'Phone already taken']);
    }

    $conn->query("UPDATE users SET name='$name', phone='$phone', address='$address', about_us='$about_us', opening_time='$opening_time', closing_time='$closing_time', days_open='$days_open', latitude=$latitude, longitude=$longitude WHERE id=$userId");
    if ($conn->affected_rows >= 0) {
        sendJson(['success' => true, 'message' => 'Profile updated']);
    } else {
        sendJson(['success' => false, 'message' => 'Update failed']);
    }
}

elseif ($action === 'change_password') {
    $userId = (int)($input['user_id'] ?? 0);
    $currentPassword = $input['current_password'] ?? '';
    $newPassword = $input['new_password'] ?? '';

    if ($userId === 0 || $currentPassword === '' || $newPassword === '') {
        sendJson(['success' => false, 'message' => 'All fields are required']);
    }

    // Get current password hash
    $result = $conn->query("SELECT password FROM users WHERE id=$userId");
    if ($result->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'User not found']);
    }
    $user = $result->fetch_assoc();

    if (!password_verify($currentPassword, $user['password'])) {
        sendJson(['success' => false, 'message' => 'Current password is incorrect']);
    }

    $hashed = password_hash($newPassword, PASSWORD_DEFAULT);
    $conn->query("UPDATE users SET password='$hashed' WHERE id=$userId");
    sendJson(['success' => true, 'message' => 'Password changed successfully']);
}

elseif ($action === 'get_orders') {
    $buyerId = (int)($input['buyer_id'] ?? $_GET['buyer_id'] ?? 0);
    $result = $conn->query("SELECT o.*, s.name as service_name, s.price as service_price, s.duration, s.image_url, u.name as seller_name, u.phone as seller_phone, u.business_name as seller_business FROM orders o JOIN services s ON o.service_id = s.id JOIN users u ON s.seller_id = u.id WHERE o.buyer_id=$buyerId ORDER BY o.created_at DESC");
    $orders = [];
    while ($row = $result->fetch_assoc()) {
        $orders[] = $row;
    }
    sendJson(['success' => true, 'orders' => $orders]);
}

elseif ($action === 'get_seller_stats') {
    $sellerId = (int)($input['seller_id'] ?? $_GET['seller_id'] ?? 0);
    
    // Total earnings
    $result = $conn->query("SELECT COALESCE(SUM(total_price), 0) as total_earnings FROM orders WHERE seller_id=$sellerId");
    $earningsRow = $result->fetch_assoc();
    $totalEarnings = $earningsRow['total_earnings'];
    
    // Total orders
    $result = $conn->query("SELECT COUNT(*) as total_orders FROM orders WHERE seller_id=$sellerId");
    $ordersRow = $result->fetch_assoc();
    $totalOrders = $ordersRow['total_orders'];
    
    // Total reviews
    $result = $conn->query("SELECT COUNT(*) as total_reviews FROM reviews r JOIN services s ON r.service_id = s.id WHERE s.seller_id=$sellerId");
    $reviewsRow = $result->fetch_assoc();
    $totalReviews = $reviewsRow['total_reviews'];
    
    // Active services
    $result = $conn->query("SELECT COUNT(*) as active_services FROM services WHERE seller_id=$sellerId");
    $servicesRow = $result->fetch_assoc();
    $activeServices = $servicesRow['active_services'];
    
    // Average rating
    $result = $conn->query("SELECT COALESCE(AVG(rating), 0) as avg_rating FROM reviews r JOIN services s ON r.service_id = s.id WHERE s.seller_id=$sellerId");
    $ratingRow = $result->fetch_assoc();
    $avgRating = round($ratingRow['avg_rating'], 1);
    
    sendJson([
        'success' => true,
        'stats' => [
            'total_earnings' => $totalEarnings,
            'total_orders' => $totalOrders,
            'total_reviews' => $totalReviews,
            'active_services' => $activeServices,
            'avg_rating' => $avgRating,
        ]
    ]);
}

elseif ($action === 'get_seller_orders') {
    $sellerId = (int)($input['seller_id'] ?? $_GET['seller_id'] ?? 0);
    $result = $conn->query("SELECT o.*, s.name as service_name, s.price as service_price, s.duration, s.image_url, u.name as buyer_name, u.phone as buyer_phone FROM orders o JOIN services s ON o.service_id = s.id JOIN users u ON o.buyer_id = u.id WHERE o.seller_id=$sellerId ORDER BY o.created_at DESC");
    $orders = [];
    while ($row = $result->fetch_assoc()) {
        $orders[] = $row;
    }
    sendJson(['success' => true, 'orders' => $orders]);
}

elseif ($action === 'get_seller_reviews') {
    $sellerId = (int)($input['seller_id'] ?? $_GET['seller_id'] ?? 0);
    $result = $conn->query("SELECT r.*, s.name as service_name, u.name as buyer_name FROM reviews r JOIN services s ON r.service_id = s.id JOIN users u ON r.buyer_id = u.id WHERE s.seller_id=$sellerId ORDER BY r.created_at DESC");
    $reviews = [];
    while ($row = $result->fetch_assoc()) {
        $reviews[] = $row;
    }
    sendJson(['success' => true, 'reviews' => $reviews]);
}

elseif ($action === 'get_delivery_guys') {
    $result = $conn->query("SELECT id, name, phone, about_us FROM users WHERE user_type='delivery' ORDER BY name");
    $guys = [];
    while ($row = $result->fetch_assoc()) {
        $guys[] = $row;
    }
    sendJson(['success' => true, 'delivery_guys' => $guys]);
}

elseif ($action === 'assign_delivery_guy') {
    $orderId = (int)($input['order_id'] ?? 0);
    $deliveryGuyId = (int)($input['delivery_guy_id'] ?? 0);
    
    if ($orderId === 0 || $deliveryGuyId === 0) {
        sendJson(['success' => false, 'message' => 'Order and delivery guy are required']);
        exit;
    }
    
    $conn->query("UPDATE orders SET delivery_guy_id=$deliveryGuyId WHERE id=$orderId");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Delivery guy assigned']);
        exit;
    } else {
        sendJson(['success' => false, 'message' => 'Order not found']);
        exit;
    }
}

elseif ($action === 'update_order_status') {
    $orderId = (int)($input['order_id'] ?? 0);
    $status = $conn->real_escape_string($input['status'] ?? '');
    
    $validStatuses = ['placed', 'accepted', 'on_route', 'arrived', 'completed', 'cancelled'];
    if (!in_array($status, $validStatuses)) {
        sendJson(['success' => false, 'message' => 'Invalid status']);
        exit;
    }
    
    $conn->query("UPDATE orders SET status='$status' WHERE id=$orderId");
    if ($conn->affected_rows > 0) {
        if ($status === 'completed') {
            $conn->query("UPDATE orders SET confirmed_at=NOW() WHERE id=$orderId");
        }
        sendJson(['success' => true, 'message' => 'Order status updated']);
        exit;
    } else {
        sendJson(['success' => false, 'message' => 'Order not found']);
        exit;
    }
}

elseif ($action === 'add_delivery_review') {
    $orderId = (int)($input['order_id'] ?? 0);
    $deliveryGuyId = (int)($input['delivery_guy_id'] ?? 0);
    $buyerId = (int)($input['buyer_id'] ?? 0);
    $rating = (int)($input['rating'] ?? 5);
    $comment = trim($input['comment'] ?? '');
    
    if ($orderId === 0 || $deliveryGuyId === 0 || $buyerId === 0) {
        sendJson(['success' => false, 'message' => 'All fields are required']);
    }
    
    $conn->query("INSERT INTO delivery_reviews (order_id, delivery_guy_id, buyer_id, rating, comment) VALUES ($orderId, $deliveryGuyId, $buyerId, $rating, '$comment')");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Review added']);
    } else {
        sendJson(['success' => false, 'message' => 'Failed to add review']);
    }
}

elseif ($action === 'get_delivery_guy_stats') {
    $deliveryGuyId = (int)($input['delivery_guy_id'] ?? $_GET['delivery_guy_id'] ?? 0);
    
    $result = $conn->query("SELECT COUNT(*) as total_deliveries FROM orders WHERE delivery_guy_id=$deliveryGuyId AND status='completed'");
    $row = $result->fetch_assoc();
    $totalDeliveries = $row['total_deliveries'];
    
    $result = $conn->query("SELECT COUNT(*) as pending_deliveries FROM orders WHERE delivery_guy_id=$deliveryGuyId AND status IN ('accepted', 'on_route', 'arrived')");
    $row = $result->fetch_assoc();
    $pendingDeliveries = $row['pending_deliveries'];
    
    $result = $conn->query("SELECT COALESCE(AVG(rating), 0) as avg_rating FROM delivery_reviews WHERE delivery_guy_id=$deliveryGuyId");
    $row = $result->fetch_assoc();
    $avgRating = round($row['avg_rating'], 1);
    
    sendJson([
        'success' => true,
        'stats' => [
            'total_deliveries' => $totalDeliveries,
            'pending_deliveries' => $pendingDeliveries,
            'avg_rating' => $avgRating,
        ]
    ]);
}

elseif ($action === 'get_delivery_guy_orders') {
    $deliveryGuyId = (int)($input['delivery_guy_id'] ?? $_GET['delivery_guy_id'] ?? 0);
    $result = $conn->query("SELECT o.*, s.name as service_name, s.price as service_price, u.name as buyer_name, u.phone as buyer_phone, u.address as buyer_address, dg.name as delivery_guy_name FROM orders o JOIN services s ON o.service_id = s.id JOIN users u ON o.buyer_id = u.id LEFT JOIN users dg ON o.delivery_guy_id = dg.id WHERE o.delivery_guy_id=$deliveryGuyId ORDER BY o.created_at DESC");
    $orders = [];
    while ($row = $result->fetch_assoc()) {
        $orders[] = $row;
    }
    sendJson(['success' => true, 'orders' => $orders]);
}

elseif ($action === 'create_delivery_guy') {
    $name = trim($input['name'] ?? '');
    $phone = trim($input['phone'] ?? '');
    $password = $input['password'] ?? '';
    $openingTime = trim($input['opening_time'] ?? '09:00:00');
    $closingTime = trim($input['closing_time'] ?? '18:00:00');
    $daysOpen = trim($input['days_open'] ?? '1,2,3,4,5,6');
    
    if ($name === '' || $phone === '' || $password === '') {
        sendJson(['success' => false, 'message' => 'All fields are required']);
    }
    
    $check = $conn->query("SELECT id FROM users WHERE phone='$phone'");
    if ($check && $check->num_rows > 0) {
        sendJson(['success' => false, 'message' => 'Phone already registered']);
    }
    
    $hashed = password_hash($password, PASSWORD_DEFAULT);
    
    $conn->query("INSERT INTO users (name, phone, password, user_type, opening_time, closing_time, days_open) VALUES ('$name', '$phone', '$hashed', 'delivery', '$openingTime', '$closingTime', '$daysOpen')");
    if ($conn->affected_rows > 0) {
        sendJson(['success' => true, 'message' => 'Delivery guy created successfully']);
    } else {
        sendJson(['success' => false, 'message' => 'Failed to create delivery guy']);
    }
}

elseif ($action === 'get_profile') {
    $userId = (int)($input['user_id'] ?? $_GET['user_id'] ?? 0);
    
    if ($userId === 0) {
        sendJson(['success' => false, 'message' => 'User ID is required']);
    }
    
    $result = $conn->query("SELECT id, name, phone, user_type, business_name, about_us, address, opening_time, closing_time, days_open FROM users WHERE id=$userId");
    
    if ($result->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'User not found']);
    }
    
    $user = $result->fetch_assoc();
    
    // Calculate open/closed status
    $isOpen = false;
    $currentDay = (int)date('w'); // 0=Sunday, 1=Monday, ..., 6=Saturday
    $currentTime = date('H:i:s');
    
    $daysOpenArr = explode(',', $user['days_open'] ?? '1,2,3,4,5,6');
    $daysOpenArr = array_map('trim', $daysOpenArr);
    
    if (in_array((string)$currentDay, $daysOpenArr)) {
        $openingTime = $user['opening_time'] ?? '09:00:00';
        $closingTime = $user['closing_time'] ?? '18:00:00';
        
        if ($currentTime >= $openingTime && $currentTime <= $closingTime) {
            $isOpen = true;
        }
    }
    
    $user['is_open'] = $isOpen;
    $user['is_open_text'] = $isOpen ? 'Open' : 'Closed';
    
    sendJson(['success' => true, 'user' => $user]);
}

elseif ($action === 'get_seller_profile') {
    $sellerId = (int)($input['seller_id'] ?? $_GET['seller_id'] ?? 0);
    
    if ($sellerId === 0) {
        sendJson(['success' => false, 'message' => 'Seller ID is required']);
    }
    
    $result = $conn->query("SELECT id, name, phone, user_type, business_name, about_us, address, opening_time, closing_time, days_open FROM users WHERE id=$sellerId AND user_type='seller'");
    
    if ($result->num_rows === 0) {
        sendJson(['success' => false, 'message' => 'Seller not found']);
    }
    
    $seller = $result->fetch_assoc();
    
    // Calculate open/closed status
    $isOpen = false;
    $currentDay = (int)date('w');
    $currentTime = date('H:i:s');
    
    $daysOpenArr = explode(',', $seller['days_open'] ?? '1,2,3,4,5,6');
    $daysOpenArr = array_map('trim', $daysOpenArr);
    
    if (in_array((string)$currentDay, $daysOpenArr)) {
        $openingTime = $seller['opening_time'] ?? '09:00:00';
        $closingTime = $seller['closing_time'] ?? '18:00:00';
        
        if ($currentTime >= $openingTime && $currentTime <= $closingTime) {
            $isOpen = true;
        }
    }
    
    $seller['is_open'] = $isOpen;
    $seller['is_open_text'] = $isOpen ? 'Open' : 'Closed';
    
    // Get seller's services
    $servicesResult = $conn->query("SELECT * FROM services WHERE seller_id=$sellerId ORDER BY created_at DESC");
    $services = [];
    while ($row = $servicesResult->fetch_assoc()) {
        $services[] = $row;
    }
    
    sendJson(['success' => true, 'seller' => $seller, 'services' => $services]);
}

elseif ($action === 'get_delivery_guy_reviews') {
    $deliveryGuyId = (int)($input['delivery_guy_id'] ?? $_GET['delivery_guy_id'] ?? 0);
    $result = $conn->query("SELECT dr.*, o.service_id, s.name as service_name, u.name as buyer_name FROM delivery_reviews dr JOIN orders o ON dr.order_id = o.id JOIN services s ON o.service_id = s.id JOIN users u ON dr.buyer_id = u.id WHERE dr.delivery_guy_id=$deliveryGuyId ORDER BY dr.created_at DESC");
    $reviews = [];
    while ($row = $result->fetch_assoc()) {
        $reviews[] = $row;
    }
    sendJson(['success' => true, 'reviews' => $reviews]);
}

else {
    sendJson(['success' => false, 'message' => 'Unknown action']);
}

$conn->close();
