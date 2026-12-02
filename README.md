# Flutter + MySQL Login/Register Setup

## 1. Install Flutter dependencies
flutter pub get

## 2. Set up MySQL database
Run `backend/schema.sql` in MySQL to create the `flexy_db` database and `users` table.

## 3. Run the PHP backend
Place `backend/api.php` on a web server (XAMPP, WAMP, or PHP built-in server):
```
php -S localhost:8000 -t backend
```

## 4. Configure API base URL
In `lib/services/api_service.dart`, update `baseUrl`:
- Android emulator: `http://10.0.2.2:8000`
- iOS simulator: `http://localhost:8000`
- Physical device: use your computer's LAN IP, e.g. `http://192.168.1.XX:8000`

## 5. Run the app
flutter run

## Important
Mobile apps should not connect directly to MySQL. A backend API (PHP/Node.js) sits between the app and the database so credentials are never exposed in the app.
