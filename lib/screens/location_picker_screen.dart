import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import '../models/user_session.dart';
import '../theme.dart';

class LocationPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  const LocationPickerScreen({super.key, this.initialLat, this.initialLng});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  double _lat = 0;
  double _lng = 0;
  String _address = 'Fetching address…';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadInitialLocation();
  }

  Future<void> _loadInitialLocation() async {
    double lat = widget.initialLat ?? -6.7924;
    double lng = widget.initialLng ?? 39.2083;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high,
          );
          lat = position.latitude;
          lng = position.longitude;
        }
      }
    } catch (_) {}

    setState(() {
      _lat = lat;
      _lng = lng;
    });
    await _fetchAddress(lat, lng);
    setState(() => _loading = false);
  }

  Future<void> _fetchAddress(double lat, double lng) async {
    try {
      final url =
          'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng';
      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'FlexyApp/1.0'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final displayName = data['display_name'] ?? '';
        if (mounted) setState(() => _address = displayName);
      }
    } catch (_) {}
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _loading = true);
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _lat = position.latitude;
        _lng = position.longitude;
      });
      await _fetchAddress(position.latitude, position.longitude);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not get current location')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveLocation() async {
    final userId = int.tryParse(UserSession.user?['id']?.toString() ?? '0') ?? 0;
    if (userId == 0) return;

    setState(() => _saving = true);
    try {
      final result = await ApiService.updateProfile(
        userId: userId,
        name: UserSession.user?['name'] ?? '',
        phone: UserSession.user?['phone'] ?? '',
        address: _address,
        aboutUs: UserSession.user?['about_us'] ?? '',
        openingTime: UserSession.user?['opening_time'] ?? '',
        closingTime: UserSession.user?['closing_time'] ?? '',
        daysOpen: UserSession.user?['days_open'] ?? '',
        latitude: _lat,
        longitude: _lng,
      );
      if (result['success'] == true) {
        UserSession.setLocation(_lat, _lng);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location saved')),
          );
          Navigator.pop(context, {'lat': _lat, 'lng': _lng});
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Save failed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Set Your Location'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.yellow,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _saveLocation,
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: AppColors.yellow,
                    size: 80,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _lat.toStringAsFixed(6),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _lng.toStringAsFixed(6),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.grey,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.inputFill,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Address',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _address,
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.black,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: BrandButton(
                            label: 'Use Current Location',
                            icon: Icons.my_location_rounded,
                            onPressed: _useCurrentLocation,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: BrandButton(
                      label: _saving ? 'Saving…' : 'Save Location',
                      loading: _saving,
                      icon: Icons.save_rounded,
                      onPressed: _saveLocation,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
