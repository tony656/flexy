const express = require("express");
const cors = require("cors");
const bcrypt = require("bcryptjs");
const mysql = require("mysql2/promise");

const app = express();
const PORT = process.env.PORT || 8090;

app.use(cors());
app.use(express.json());

// ── Database pool ───────────────────────────────────────────
const pool = mysql.createPool({
  host: process.env.DB_HOST || "https://server146.web-hosting.com",
  user: process.env.DB_USER || "nizelzxk_flexy",
  password: process.env.DB_PASSWORD || "flexy2026@",
  database: process.env.DB_NAME || "nizelzxk_flexy",
  port: parseInt(process.env.DB_PORT || "3306", 10),
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  dateStrings: true,
});

// ── Helpers ─────────────────────────────────────────────────
const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type',
};

const sendJson = (res, data, status = 200) => {
  res.set(corsHeaders);
  res.status(status).json(data);
};

// Escape helper for safe string interpolation (mirrors mysqli real_escape_string)
async function esc(conn, value) {
  return conn.escape(value);
}

// Reusable open/closed calculator
function calculateOpenStatus(user) {
  const now = new Date();
  const currentDay = String(now.getDay()); // 0=Sun ... 6=Sat
  const currentTime = now.toTimeString().slice(0, 8); // HH:MM:SS

  const daysOpenArr = String(user.days_open || "1,2,3,4,5,6")
    .split(",")
    .map((d) => d.trim());

  let isOpen = false;
  if (daysOpenArr.includes(currentDay)) {
    const openingTime = user.opening_time || "09:00:00";
    const closingTime = user.closing_time || "18:00:00";
    if (currentTime >= openingTime && currentTime <= closingTime) {
      isOpen = true;
    }
  }

  user.is_open = isOpen;
  user.is_open_text = isOpen ? "Open" : "Closed";
  return user;
}

// ── Main router (all actions go through ?action=...) ────────
app.all(["/", "/node.php", "/api", "/api/"], async (req, res) => {
  // ── CORS preflight ────────────────────────────────────────
  if (req.method === "OPTIONS") {
    res.set(corsHeaders);
    return res.status(204).end();
  }

  const input = { ...req.query, ...req.body };
  const action = req.query.action || "";

  let conn;
  try {
    conn = await pool.getConnection();

    // ── register ────────────────────────────────────────────
    if (action === "register") {
      const name = (input.name || "").trim();
      const phone = (input.phone || "").trim();
      const password = input.password || "";
      const confirmPassword = input.confirm_password || "";

      if (!name || !phone || !password) {
        return sendJson(res, {
          success: false,
          message: "All fields are required",
        });
      }
      if (password !== confirmPassword) {
        return sendJson(res, {
          success: false,
          message: "Passwords do not match",
        });
      }

      const [check] = await conn.query("SELECT id FROM users WHERE phone = ?", [
        phone,
      ]);
      if (check.length > 0) {
        return sendJson(res, {
          success: false,
          message: "Phone already registered",
        });
      }

      const hashed = await bcrypt.hash(password, 10);
      await conn.query(
        "INSERT INTO users (name, phone, password, user_type) VALUES (?, ?, ?, ?)",
        [name, phone, hashed, "buyer"],
      );
      return sendJson(res, {
        success: true,
        message: "Registered successfully",
      });
    }

    // ── login ───────────────────────────────────────────────
    if (action === "login") {
      const phone = (input.phone || "").trim();
      const password = input.password || "";

      if (!phone || !password) {
        return sendJson(res, {
          success: false,
          message: "Phone and password are required",
        });
      }

      const [rows] = await conn.query("SELECT * FROM users WHERE phone = ?", [
        phone,
      ]);
      if (rows.length === 0) {
        return sendJson(res, {
          success: false,
          message: "Invalid phone or password",
        });
      }

      const user = rows[0];
      let ok = false;
      try {
        ok = await bcrypt.compare(password, user.password || "");
      } catch (bcryptErr) {
        console.error("Bcrypt compare error:", bcryptErr);
        return sendJson(res, {
          success: false,
          message: "Invalid phone or password",
        });
      }
      if (!ok) {
        return sendJson(res, {
          success: false,
          message: "Invalid phone or password",
        });
      }

      return sendJson(res, {
        success: true,
        message: "Login successful",
        user: {
          id: user.id,
          name: user.name,
          phone: user.phone,
          user_type: user.user_type,
          business_name: user.business_name,
          about_us: user.about_us,
          address: user.address,
        },
      });
    }

    // ── health ──────────────────────────────────────────────
    if (action === "health") {
      try {
        await pool.query("SELECT 1 AS connected");
        return sendJson(res, { success: true, database: "connected" });
      } catch (err) {
        return sendJson(res, {
          success: false,
          database: "disconnected",
          code: err.code,
          message: err.message,
        });
      }
    }

    // ── list_users ──────────────────────────────────────────
    if (action === "list_users") {
      const userType = input.user_type || "";
      let query = `SELECT id, name, phone, user_type, business_name, about_us, address, latitude, longitude, opening_time, closing_time, days_open, created_at
                   FROM users`;
      const params = [];
      if (userType) {
        query += ` WHERE user_type = ?`;
        params.push(userType);
      }
      query += ` ORDER BY created_at DESC`;
      const [users] = await conn.query(query, params);
      return sendJson(res, { success: true, users });
    }

    // ── set_user_type ───────────────────────────────────────
    if (action === "set_user_type") {
      const userId = parseInt(input.user_id || 0, 10);
      const userType = input.user_type || "";

      if (!["buyer", "seller", "admin", "delivery"].includes(userType)) {
        return sendJson(res, { success: false, message: "Invalid user type" });
      }

      const [result] = await conn.query(
        "UPDATE users SET user_type = ? WHERE id = ?",
        [userType, userId],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, { success: true, message: "User type updated" });
      }
      return sendJson(res, { success: false, message: "User not found" });
    }

    // ── create_seller ───────────────────────────────────────
    if (action === "create_seller") {
      const businessName = (input.business_name || "").trim();
      const phone = (input.phone || "").trim();
      const aboutUs = (input.about_us || "").trim();
      const address = (input.address || "").trim();
      const password = input.password || "";
      const openingTime = (input.opening_time || "09:00:00").trim();
      const closingTime = (input.closing_time || "18:00:00").trim();
      const daysOpen = (input.days_open || "1,2,3,4,5,6").trim();

      if (!businessName || !phone || !password || !address) {
        return sendJson(res, {
          success: false,
          message: "All fields are required",
        });
      }

      const [check] = await conn.query("SELECT id FROM users WHERE phone = ?", [
        phone,
      ]);
      if (check.length > 0) {
        return sendJson(res, {
          success: false,
          message: "Phone already registered",
        });
      }

      const hashed = await bcrypt.hash(password, 10);
      await conn.query(
        `INSERT INTO users
          (name, phone, password, user_type, business_name, about_us, address, opening_time, closing_time, days_open)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
          businessName,
          phone,
          hashed,
          "seller",
          businessName,
          aboutUs,
          address,
          openingTime,
          closingTime,
          daysOpen,
        ],
      );
      return sendJson(res, {
        success: true,
        message: "Seller created successfully",
      });
    }

    // ── reset_password ──────────────────────────────────────
    if (action === "reset_password") {
      const userId = parseInt(input.user_id || 0, 10);
      const newPassword = input.new_password || "";

      if (!newPassword) {
        return sendJson(res, {
          success: false,
          message: "New password is required",
        });
      }

      const hashed = await bcrypt.hash(newPassword, 10);
      const [result] = await conn.query(
        "UPDATE users SET password = ? WHERE id = ?",
        [hashed, userId],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, {
          success: true,
          message: "Password reset successfully",
        });
      }
      return sendJson(res, { success: false, message: "User not found" });
    }

    // ── list_services ───────────────────────────────────────
    if (action === "list_services") {
      const sellerId = parseInt(input.seller_id || 0, 10);
      const [services] = await conn.query(
        "SELECT * FROM services WHERE seller_id = ? ORDER BY created_at DESC",
        [sellerId],
      );
      return sendJson(res, { success: true, services });
    }

    // ── create_service ──────────────────────────────────────
    if (action === "create_service") {
      const sellerId = parseInt(input.seller_id || 0, 10);
      const name = (input.name || "").trim();
      const description = (input.description || "").trim();
      const price = parseFloat(input.price || 0);
      const duration = (input.duration || "30 min").trim();
      const imageUrl = (input.image_url || "").trim();
      const category = (input.category || "other").trim();

      if (!name) {
        return sendJson(res, {
          success: false,
          message: "Food name is required",
        });
      }

      const [result] = await conn.query(
        `INSERT INTO services (seller_id, category, name, description, price, duration, image_url)
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [sellerId, category, name, description, price, duration, imageUrl],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, {
          success: true,
          message: "Service created successfully",
        });
      }
      return sendJson(res, {
        success: false,
        message: "Failed to create service",
      });
    }

    // ── update_service ──────────────────────────────────────
    if (action === "update_service") {
      const serviceId = parseInt(input.service_id || 0, 10);
      const name = (input.name || "").trim();
      const description = (input.description || "").trim();
      const price = parseFloat(input.price || 0);
      const duration = (input.duration || "30 min").trim();
      const imageUrl = (input.image_url || "").trim();
      const category = (input.category || "other").trim();

      if (serviceId === 0) {
        return sendJson(res, {
          success: false,
          message: "Food ID is required",
        });
      }

      const [result] = await conn.query(
        `UPDATE services SET name = ?, description = ?, price = ?, duration = ?, image_url = ?, category = ?
         WHERE id = ?`,
        [name, description, price, duration, imageUrl, category, serviceId],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, {
          success: true,
          message: "Service updated successfully",
        });
      }
      return sendJson(res, { success: false, message: "Service not found" });
    }

    // ── delete_service ──────────────────────────────────────
    if (action === "delete_service") {
      const serviceId = parseInt(input.service_id || 0, 10);
      const [result] = await conn.query("DELETE FROM services WHERE id = ?", [
        serviceId,
      ]);
      if (result.affectedRows > 0) {
        return sendJson(res, {
          success: true,
          message: "Service deleted successfully",
        });
      }
      return sendJson(res, { success: false, message: "Service not found" });
    }

    // ── list_all_services ───────────────────────────────────
    if (action === "list_all_services") {
      const userLat = parseFloat(input.user_lat);
      const userLng = parseFloat(input.user_lng);
      const radiusKm = parseFloat(input.radius_km || 50);

      let query = `SELECT s.*, u.name as seller_name, u.phone as seller_phone,
              u.business_name as seller_business, u.address as seller_address,
              u.about_us as seller_about, u.latitude, u.longitude,
              u.opening_time, u.closing_time, u.days_open,
              COALESCE(AVG(r.rating), 0) as avg_rating,
              COUNT(r.id) as review_count
       FROM services s
       JOIN users u ON s.seller_id = u.id
       LEFT JOIN reviews r ON r.service_id = s.id`;

      const params = [];
      if (!isNaN(userLat) && !isNaN(userLng)) {
        query += `,
              (6371 * ACOS(
                COS(RADIANS(?)) * COS(RADIANS(u.latitude)) *
                COS(RADIANS(u.longitude) - RADIANS(?)) +
                SIN(RADIANS(?)) * SIN(RADIANS(u.latitude))
              )) AS distance_km`;
        params.push(userLat, userLng, userLat);
      }
      query += ` GROUP BY s.id`;

      if (!isNaN(userLat) && !isNaN(userLng)) {
        query += ` HAVING distance_km <= ?`;
        params.push(radiusKm);
      }

      query += ` ORDER BY ${!isNaN(userLat) && !isNaN(userLng) ? 'distance_km' : 's.created_at'} DESC`;

      const [services] = await conn.query(query, params);
      return sendJson(res, { success: true, services });
    }

    // ── get_service_details ─────────────────────────────────
    if (action === "get_service_details") {
      const serviceId = parseInt(input.service_id || 0, 10);
      const [rows] = await conn.query(
        `SELECT s.*, u.id as seller_id, u.name as seller_name, u.phone as seller_phone,
                u.business_name as seller_business, u.address as seller_address,
                u.about_us as seller_about, u.opening_time, u.closing_time, u.days_open
         FROM services s JOIN users u ON s.seller_id = u.id
         WHERE s.id = ?`,
        [serviceId],
      );
      if (rows.length === 0) {
        return sendJson(res, { success: false, message: "Service not found" });
      }

      const [reviews] = await conn.query(
        `SELECT r.*, u.name as buyer_name
         FROM reviews r JOIN users u ON r.buyer_id = u.id
         WHERE r.service_id = ? ORDER BY r.created_at DESC`,
        [serviceId],
      );
      return sendJson(res, { success: true, service: rows[0], reviews });
    }

    // ── add_to_cart ─────────────────────────────────────────
    if (action === "add_to_cart") {
      const buyerId = parseInt(input.buyer_id || 0, 10);
      const serviceId = parseInt(input.service_id || 0, 10);
      const quantity = parseInt(input.quantity || 1, 10);

      if (!buyerId || !serviceId) {
        return sendJson(res, {
          success: false,
          message: "Buyer and service are required",
        });
      }

      const [check] = await conn.query("SELECT * FROM services WHERE id = ?", [
        serviceId,
      ]);
      if (check.length === 0) {
        return sendJson(res, { success: false, message: "Service not found" });
      }

      const [existing] = await conn.query(
        "SELECT id, quantity FROM cart WHERE buyer_id = ? AND service_id = ?",
        [buyerId, serviceId],
      );
      if (existing.length > 0) {
        const newQty = existing[0].quantity + quantity;
        await conn.query("UPDATE cart SET quantity = ? WHERE id = ?", [
          newQty,
          existing[0].id,
        ]);
      } else {
        await conn.query(
          "INSERT INTO cart (buyer_id, service_id, quantity) VALUES (?, ?, ?)",
          [buyerId, serviceId, quantity],
        );
      }
      return sendJson(res, { success: true, message: "Added to cart" });
    }

    // ── get_cart ────────────────────────────────────────────
    if (action === "get_cart") {
      const buyerId = parseInt(input.buyer_id || 0, 10);
      const [items] = await conn.query(
        `SELECT c.*, s.name as service_name, s.price, s.duration, s.image_url,
                u.name as seller_name, u.phone as seller_phone,
                u.business_name as seller_business
         FROM cart c
         JOIN services s ON c.service_id = s.id
         JOIN users u ON s.seller_id = u.id
         WHERE c.buyer_id = ? ORDER BY c.created_at DESC`,
        [buyerId],
      );
      const total = items.reduce((sum, it) => sum + it.price * it.quantity, 0);
      return sendJson(res, { success: true, items, total });
    }

    // ── remove_from_cart ────────────────────────────────────
    if (action === "remove_from_cart") {
      const cartId = parseInt(input.cart_id || 0, 10);
      const [result] = await conn.query("DELETE FROM cart WHERE id = ?", [
        cartId,
      ]);
      if (result.affectedRows > 0) {
        return sendJson(res, { success: true, message: "Removed from cart" });
      }
      return sendJson(res, { success: false, message: "Item not found" });
    }

    // ── add_review ──────────────────────────────────────────
    if (action === "add_review") {
      const serviceId = parseInt(input.service_id || 0, 10);
      const buyerId = parseInt(input.buyer_id || 0, 10);
      const rating = parseInt(input.rating || 5, 10);
      const comment = (input.comment || "").trim();

      if (!serviceId || !buyerId) {
        return sendJson(res, {
          success: false,
          message: "Service and buyer are required",
        });
      }

      const [result] = await conn.query(
        "INSERT INTO reviews (service_id, buyer_id, rating, comment) VALUES (?, ?, ?, ?)",
        [serviceId, buyerId, rating, comment],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, { success: true, message: "Review added" });
      }
      return sendJson(res, { success: false, message: "Failed to add review" });
    }

    // ── place_order ─────────────────────────────────────────
    if (action === "place_order") {
      const buyerId = parseInt(input.buyer_id || 0, 10);
      const serviceId = parseInt(input.service_id || 0, 10);
      const quantity = parseInt(input.quantity || 1, 10);

      if (!buyerId || !serviceId) {
        return sendJson(res, {
          success: false,
          message: "Buyer and service are required",
        });
      }

      const [rows] = await conn.query(
        `SELECT s.*, u.id as seller_id
         FROM services s JOIN users u ON s.seller_id = u.id
         WHERE s.id = ?`,
        [serviceId],
      );
      if (rows.length === 0) {
        return sendJson(res, { success: false, message: "Service not found" });
      }

      const service = rows[0];
      const totalPrice = service.price * quantity;

      const [result] = await conn.query(
        `INSERT INTO orders (buyer_id, seller_id, service_id, quantity, total_price, status)
         VALUES (?, ?, ?, ?, ?, 'placed')`,
        [buyerId, service.seller_id, serviceId, quantity, totalPrice],
      );
      if (result.affectedRows > 0) {
        await conn.query("DELETE FROM cart WHERE buyer_id = ?", [buyerId]);
        return sendJson(res, {
          success: true,
          message: "Order placed successfully",
          total: totalPrice,
        });
      }
      return sendJson(res, {
        success: false,
        message: "Failed to place order",
      });
    }

    // ── update_profile ──────────────────────────────────────
    if (action === "update_profile") {
      const userId = parseInt(input.user_id || 0, 10);
      const name = (input.name || "").trim();
      const phone = (input.phone || "").trim();
      const address = (input.address || "").trim();
      const aboutUs = (input.about_us || "").trim();
      const openingTime = (input.opening_time || "").trim();
      const closingTime = (input.closing_time || "").trim();
      const daysOpen = (input.days_open || "").trim();
      const latitude = parseFloat(input.latitude);
      const longitude = parseFloat(input.longitude);

      if (!userId || !name || !phone) {
        return sendJson(res, {
          success: false,
          message: "Name and phone are required",
        });
      }

      const [check] = await conn.query(
        "SELECT id FROM users WHERE phone = ? AND id != ?",
        [phone, userId],
      );
      if (check.length > 0) {
        return sendJson(res, {
          success: false,
          message: "Phone already taken",
        });
      }

      await conn.query(
        `UPDATE users
         SET name = ?, phone = ?, address = ?, about_us = ?,
             opening_time = ?, closing_time = ?, days_open = ?,
             latitude = ?, longitude = ?
         WHERE id = ?`,
        [
          name,
          phone,
          address,
          aboutUs,
          openingTime,
          closingTime,
          daysOpen,
          latitude,
          longitude,
          userId,
        ],
      );
      return sendJson(res, { success: true, message: "Profile updated" });
    }

    // ── change_password ─────────────────────────────────────
    if (action === "change_password") {
      const userId = parseInt(input.user_id || 0, 10);
      const currentPassword = input.current_password || "";
      const newPassword = input.new_password || "";

      if (!userId || !currentPassword || !newPassword) {
        return sendJson(res, {
          success: false,
          message: "All fields are required",
        });
      }

      const [rows] = await conn.query(
        "SELECT password FROM users WHERE id = ?",
        [userId],
      );
      if (rows.length === 0) {
        return sendJson(res, { success: false, message: "User not found" });
      }

      const ok = await bcrypt.compare(currentPassword, rows[0].password);
      if (!ok) {
        return sendJson(res, {
          success: false,
          message: "Current password is incorrect",
        });
      }

      const hashed = await bcrypt.hash(newPassword, 10);
      await conn.query("UPDATE users SET password = ? WHERE id = ?", [
        hashed,
        userId,
      ]);
      return sendJson(res, {
        success: true,
        message: "Password changed successfully",
      });
    }

    // ── get_orders ──────────────────────────────────────────
    if (action === "get_orders") {
      const buyerId = parseInt(input.buyer_id || 0, 10);
      const [orders] = await conn.query(
        `SELECT o.*, s.name as service_name, s.price as service_price,
                s.duration, s.image_url, u.name as seller_name,
                u.phone as seller_phone, u.business_name as seller_business
         FROM orders o
         JOIN services s ON o.service_id = s.id
         JOIN users u ON s.seller_id = u.id
         WHERE o.buyer_id = ? ORDER BY o.created_at DESC`,
        [buyerId],
      );
      return sendJson(res, { success: true, orders });
    }

    // ── get_seller_stats ────────────────────────────────────
    if (action === "get_seller_stats") {
      const sellerId = parseInt(input.seller_id || 0, 10);

      const [[earningsRow]] = await conn.query(
        "SELECT COALESCE(SUM(total_price), 0) as total_earnings FROM orders WHERE seller_id = ?",
        [sellerId],
      );
      const [[ordersRow]] = await conn.query(
        "SELECT COUNT(*) as total_orders FROM orders WHERE seller_id = ?",
        [sellerId],
      );
      const [[reviewsRow]] = await conn.query(
        `SELECT COUNT(*) as total_reviews
         FROM reviews r JOIN services s ON r.service_id = s.id
         WHERE s.seller_id = ?`,
        [sellerId],
      );
      const [[servicesRow]] = await conn.query(
        "SELECT COUNT(*) as active_services FROM services WHERE seller_id = ?",
        [sellerId],
      );
      const [[ratingRow]] = await conn.query(
        `SELECT COALESCE(AVG(rating), 0) as avg_rating
         FROM reviews r JOIN services s ON r.service_id = s.id
         WHERE s.seller_id = ?`,
        [sellerId],
      );

      return sendJson(res, {
        success: true,
        stats: {
          total_earnings: earningsRow.total_earnings,
          total_orders: ordersRow.total_orders,
          total_reviews: reviewsRow.total_reviews,
          active_services: servicesRow.active_services,
          avg_rating: Math.round(ratingRow.avg_rating * 10) / 10,
        },
      });
    }

    // ── get_seller_orders ───────────────────────────────────
    if (action === "get_seller_orders") {
      const sellerId = parseInt(input.seller_id || 0, 10);
      const [orders] = await conn.query(
        `SELECT o.*, s.name as service_name, s.price as service_price,
                s.duration, s.image_url, u.name as buyer_name, u.phone as buyer_phone
         FROM orders o
         JOIN services s ON o.service_id = s.id
         JOIN users u ON o.buyer_id = u.id
         WHERE o.seller_id = ? ORDER BY o.created_at DESC`,
        [sellerId],
      );
      return sendJson(res, { success: true, orders });
    }

    // ── get_seller_reviews ──────────────────────────────────
    if (action === "get_seller_reviews") {
      const sellerId = parseInt(input.seller_id || 0, 10);
      const [reviews] = await conn.query(
        `SELECT r.*, s.name as service_name, u.name as buyer_name
         FROM reviews r
         JOIN services s ON r.service_id = s.id
         JOIN users u ON r.buyer_id = u.id
         WHERE s.seller_id = ? ORDER BY r.created_at DESC`,
        [sellerId],
      );
      return sendJson(res, { success: true, reviews });
    }

    // ── get_delivery_guys ───────────────────────────────────
    if (action === "get_delivery_guys") {
      const [guys] = await conn.query(
        "SELECT id, name, phone, about_us FROM users WHERE user_type = 'delivery' ORDER BY name",
      );
      return sendJson(res, { success: true, delivery_guys: guys });
    }

    // ── assign_delivery_guy ─────────────────────────────────
    if (action === "assign_delivery_guy") {
      const orderId = parseInt(input.order_id || 0, 10);
      const deliveryGuyId = parseInt(input.delivery_guy_id || 0, 10);

      if (!orderId || !deliveryGuyId) {
        return sendJson(res, {
          success: false,
          message: "Order and delivery guy are required",
        });
      }

      const [result] = await conn.query(
        "UPDATE orders SET delivery_guy_id = ? WHERE id = ?",
        [deliveryGuyId, orderId],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, {
          success: true,
          message: "Delivery guy assigned",
        });
      }
      return sendJson(res, { success: false, message: "Order not found" });
    }

    // ── update_order_status ─────────────────────────────────
    if (action === "update_order_status") {
      const orderId = parseInt(input.order_id || 0, 10);
      const status = input.status || "";

      const validStatuses = [
        "placed",
        "accepted",
        "on_route",
        "arrived",
        "completed",
        "cancelled",
      ];
      if (!validStatuses.includes(status)) {
        return sendJson(res, { success: false, message: "Invalid status" });
      }

      const [result] = await conn.query(
        "UPDATE orders SET status = ? WHERE id = ?",
        [status, orderId],
      );
      if (result.affectedRows > 0) {
        if (status === "completed") {
          await conn.query(
            "UPDATE orders SET confirmed_at = NOW() WHERE id = ?",
            [orderId],
          );
        }
        return sendJson(res, {
          success: true,
          message: "Order status updated",
        });
      }
      return sendJson(res, { success: false, message: "Order not found" });
    }

    // ── add_delivery_review ─────────────────────────────────
    if (action === "add_delivery_review") {
      const orderId = parseInt(input.order_id || 0, 10);
      const deliveryGuyId = parseInt(input.delivery_guy_id || 0, 10);
      const buyerId = parseInt(input.buyer_id || 0, 10);
      const rating = parseInt(input.rating || 5, 10);
      const comment = (input.comment || "").trim();

      if (!orderId || !deliveryGuyId || !buyerId) {
        return sendJson(res, {
          success: false,
          message: "All fields are required",
        });
      }

      const [result] = await conn.query(
        `INSERT INTO delivery_reviews (order_id, delivery_guy_id, buyer_id, rating, comment)
         VALUES (?, ?, ?, ?, ?)`,
        [orderId, deliveryGuyId, buyerId, rating, comment],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, { success: true, message: "Review added" });
      }
      return sendJson(res, { success: false, message: "Failed to add review" });
    }

    // ── get_delivery_guy_stats ──────────────────────────────
    if (action === "get_delivery_guy_stats") {
      const deliveryGuyId = parseInt(input.delivery_guy_id || 0, 10);

      const [[deliveriesRow]] = await conn.query(
        "SELECT COUNT(*) as total_deliveries FROM orders WHERE delivery_guy_id = ? AND status = 'completed'",
        [deliveryGuyId],
      );
      const [[pendingRow]] = await conn.query(
        `SELECT COUNT(*) as pending_deliveries FROM orders
         WHERE delivery_guy_id = ? AND status IN ('accepted', 'on_route', 'arrived')`,
        [deliveryGuyId],
      );
      const [[ratingRow]] = await conn.query(
        "SELECT COALESCE(AVG(rating), 0) as avg_rating FROM delivery_reviews WHERE delivery_guy_id = ?",
        [deliveryGuyId],
      );

      return sendJson(res, {
        success: true,
        stats: {
          total_deliveries: deliveriesRow.total_deliveries,
          pending_deliveries: pendingRow.pending_deliveries,
          avg_rating: Math.round(ratingRow.avg_rating * 10) / 10,
        },
      });
    }

    // ── get_delivery_guy_orders ─────────────────────────────
    if (action === "get_delivery_guy_orders") {
      const deliveryGuyId = parseInt(input.delivery_guy_id || 0, 10);
      const [orders] = await conn.query(
        `SELECT o.*, s.name as service_name, s.price as service_price,
                u.name as buyer_name, u.phone as buyer_phone, u.address as buyer_address,
                dg.name as delivery_guy_name
         FROM orders o
         JOIN services s ON o.service_id = s.id
         JOIN users u ON o.buyer_id = u.id
         LEFT JOIN users dg ON o.delivery_guy_id = dg.id
         WHERE o.delivery_guy_id = ? ORDER BY o.created_at DESC`,
        [deliveryGuyId],
      );
      return sendJson(res, { success: true, orders });
    }

    // ── create_delivery_guy ─────────────────────────────────
    if (action === "create_delivery_guy") {
      const name = (input.name || "").trim();
      const phone = (input.phone || "").trim();
      const password = input.password || "";
      const openingTime = (input.opening_time || "09:00:00").trim();
      const closingTime = (input.closing_time || "18:00:00").trim();
      const daysOpen = (input.days_open || "1,2,3,4,5,6").trim();

      if (!name || !phone || !password) {
        return sendJson(res, {
          success: false,
          message: "All fields are required",
        });
      }

      const [check] = await conn.query("SELECT id FROM users WHERE phone = ?", [
        phone,
      ]);
      if (check.length > 0) {
        return sendJson(res, {
          success: false,
          message: "Phone already registered",
        });
      }

      const hashed = await bcrypt.hash(password, 10);
      const [result] = await conn.query(
        `INSERT INTO users (name, phone, password, user_type, opening_time, closing_time, days_open)
         VALUES (?, ?, ?, 'delivery', ?, ?, ?)`,
        [name, phone, hashed, openingTime, closingTime, daysOpen],
      );
      if (result.affectedRows > 0) {
        return sendJson(res, {
          success: true,
          message: "Delivery guy created successfully",
        });
      }
      return sendJson(res, {
        success: false,
        message: "Failed to create delivery guy",
      });
    }

    // ── get_profile ─────────────────────────────────────────
    if (action === "get_profile") {
      const userId = parseInt(input.user_id || 0, 10);
      if (!userId) {
        return sendJson(res, {
          success: false,
          message: "User ID is required",
        });
      }

      const [rows] = await conn.query(
        `SELECT id, name, phone, user_type, business_name, about_us, address,
                opening_time, closing_time, days_open
         FROM users WHERE id = ?`,
        [userId],
      );
      if (rows.length === 0) {
        return sendJson(res, { success: false, message: "User not found" });
      }

      return sendJson(res, {
        success: true,
        user: calculateOpenStatus(rows[0]),
      });
    }

    // ── get_seller_profile ──────────────────────────────────
    if (action === "get_seller_profile") {
      const sellerId = parseInt(input.seller_id || 0, 10);
      if (!sellerId) {
        return sendJson(res, {
          success: false,
          message: "Seller ID is required",
        });
      }

      const [rows] = await conn.query(
        `SELECT id, name, phone, user_type, business_name, about_us, address,
                opening_time, closing_time, days_open
         FROM users WHERE id = ? AND user_type = 'seller'`,
        [sellerId],
      );
      if (rows.length === 0) {
        return sendJson(res, { success: false, message: "Seller not found" });
      }

      const seller = calculateOpenStatus(rows[0]);
      const [services] = await conn.query(
        "SELECT * FROM services WHERE seller_id = ? ORDER BY created_at DESC",
        [sellerId],
      );

      return sendJson(res, { success: true, seller, services });
    }

    // ── get_delivery_guy_reviews ────────────────────────────
    if (action === "get_delivery_guy_reviews") {
      const deliveryGuyId = parseInt(input.delivery_guy_id || 0, 10);
      const [reviews] = await conn.query(
        `SELECT dr.*, o.service_id, s.name as service_name, u.name as buyer_name
         FROM delivery_reviews dr
         JOIN orders o ON dr.order_id = o.id
         JOIN services s ON o.service_id = s.id
         JOIN users u ON dr.buyer_id = u.id
         WHERE dr.delivery_guy_id = ? ORDER BY dr.created_at DESC`,
        [deliveryGuyId],
      );
      return sendJson(res, { success: true, reviews });
    }

    // ── db_test ─────────────────────────────────────────────
    if (action === "db_test") {
      try {
        await pool.query("SELECT 1 AS connected");
        return sendJson(res, {
          success: true,
          message: "Database connected",
          host: process.env.DB_HOST || "gilgali.co.tz",
          database: process.env.DB_NAME || "nizelzxk_flexy",
        });
      } catch (err) {
        return sendJson(res, {
          success: false,
          message: "Database connection failed",
          code: err.code,
          errno: err.errno,
          sqlMessage: err.sqlMessage,
          sqlState: err.sqlState,
        });
      }
    }

    // ── unknown ─────────────────────────────────────────────
    return sendJson(res, { success: false, message: "Unknown action" });
  } catch (err) {
    console.error("API error:", err);
    return sendJson(res, {
      success: false,
      message: "Server error",
      code: err.code,
      errno: err.errno,
      sqlMessage: err.sqlMessage,
    });
  } finally {
    if (conn) conn.release();
  }
});

// ── Catch-all 404 (JSON instead of HTML "Cannot GET") ────────
app.use("*", (req, res) => {
  sendJson(res, {
    success: false,
    message: `Endpoint not found: ${req.method} ${req.originalUrl}`,
    available: ["GET/POST /api?action=health, list_all_services"],
  }, 404);
});

// ── Global error handler ─────────────────────────────────────
app.use((err, req, res, next) => {
  console.error("Unhandled error:", err);
  sendJson(res, {
    success: false,
    message: "Internal server error",
  }, 500);
});

// ── Prevent crashes from unhandled rejections ────────────────
process.on("unhandledRejection", (reason, promise) => {
  console.error("Unhandled Rejection at:", promise, "reason:", reason);
});
process.on("uncaughtException", (err) => {
  console.error("Uncaught Exception:", err);
});

app.listen(PORT, () => {
  console.log(`Flexy API running on port ${PORT}`);
});
