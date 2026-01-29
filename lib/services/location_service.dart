import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'geo_query_service.dart';

class LocationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GeoQueryService _geoQuery = GeoQueryService();
  
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  // Request location permission
  Future<bool> requestPermission() async {
    final status = await Permission.location.request();
    return status.isGranted || status.isLimited;
  }

  /// Request location permission and optionally show a dialog to explain
  /// why the permission is needed. This method requires a [BuildContext]
  /// to show UI; call this from a widget when you want to prompt the user.
  Future<bool> requestPermissionWithDialog(BuildContext context) async {
    PermissionStatus status = await Permission.location.status;

    if (status.isGranted || status.isLimited) return true;

    status = await Permission.location.request();

    if (status.isDenied) {
      final shouldRequest = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Location Permission Needed'),
          content: Text('This app needs location to find nearby providers.'),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text('Cancel')),
            TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text('Grant')),
          ],
        ),
      );

      if (shouldRequest == true) {
        final newStatus = await Permission.location.request();
        return newStatus.isGranted || newStatus.isLimited;
      }
    }

    if (status.isPermanentlyDenied) {
      // Open app settings so the user can enable permission
      await openAppSettings();
      return false;
    }

    return status.isGranted || status.isLimited;
  }

  // Get current position
  Future<Position?> getCurrentPosition() async {
    try {
      bool hasPermission = await requestPermission();
      if (!hasPermission) return null;

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );
      return position;
    } catch (e) {
      print('Error getting location: $e');
      return null;
    }
  }

  // Get address from coordinates
  Future<String?> getAddressFromCoordinates(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        return '${place.street}, ${place.locality}, ${place.country}';
      }
      return null;
    } catch (e) {
      print('Error getting address: $e');
      return null;
    }
  }

  // Update user location in Firestore
  Future<void> updateUserLocation({
    required double latitude,
    required double longitude,
    String? address,
    bool isProvider = false,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    final collection = isProvider ? 'providers' : 'seekers';
    
    await _geoQuery.setUserLocation(
      userId: userId,
      collection: collection,
      latitude: latitude,
      longitude: longitude,
      address: address,
    );
    
    // Also update lightweight location info in users collection (without timestamp)
    await _firestore.collection('users').doc(userId).update({
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'locationEnabled': true,
    });
  }

  // Get nearby providers
  Stream<List<DocumentSnapshot>> getNearbyProviders(
    double userLat,
    double userLng,
    double radiusKm, {
    String? profession,
  }) {
    return _geoQuery.getNearbyProvidersOptimized(
      userLat,
      userLng,
      radiusKm,
      profession: profession,
    );
  }

  // Calculate distance between two coordinates
  static double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    return GeoQueryService().calculateDistance(lat1, lon1, lat2, lon2);
  }

  // Check if location is enabled
  Future<bool> isLocationEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Get last known position
  Future<Position?> getLastKnownPosition() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (e) {
      return null;
    }
  }

  // Get continuous location updates - FIXED VERSION
  Stream<Position> getPositionStream() {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10, // meters
      ),
    );
  }

  // Alternative: Get position stream with more options
  Stream<Position> getPositionStreamWithOptions({
    LocationAccuracy accuracy = LocationAccuracy.high,
    int distanceFilter = 10,
    bool forceAndroidLocationManager = false,
    Duration? timeLimit,
  }) {
    LocationSettings locationSettings = LocationSettings(
      accuracy: accuracy,
      distanceFilter: distanceFilter,
    );

    // For Android specific settings
    if (forceAndroidLocationManager) {
      locationSettings = AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        forceLocationManager: true,
        intervalDuration: const Duration(seconds: 10),
      );
    }

    return Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).timeout(
      timeLimit ?? const Duration(minutes: 5),
      onTimeout: (sink) {
        sink.close();
        print('Location stream timed out');
      },
    );
  }

  // Check location permission status
  Future<LocationPermission> checkPermission() async {
    return await Geolocator.checkPermission();
  }

  // Open app settings - FIXED (using permission_handler)
  Future<void> openAppSettingsForPermission() async {
    try {
      // This is from permission_handler package
      await openAppSettings();
    } catch (e) {
      print('Error opening app settings: $e');
    }
  }

  // Get detailed address
  Future<Map<String, dynamic>?> getDetailedAddress(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        return {
          'street': place.street ?? '',
          'locality': place.locality ?? '',
          'subLocality': place.subLocality ?? '',
          'administrativeArea': place.administrativeArea ?? '',
          'postalCode': place.postalCode ?? '',
          'country': place.country ?? '',
          'isoCountryCode': place.isoCountryCode ?? '',
          'fullAddress': _buildFullAddress(place),
        };
      }
      return null;
    } catch (e) {
      print('Error getting detailed address: $e');
      return null;
    }
  }

  String _buildFullAddress(Placemark place) {
    List<String> addressParts = [];
    if (place.street != null && place.street!.isNotEmpty) addressParts.add(place.street!);
    if (place.locality != null && place.locality!.isNotEmpty) addressParts.add(place.locality!);
    if (place.country != null && place.country!.isNotEmpty) addressParts.add(place.country!);
    return addressParts.join(', ');
  }

  // Calculate bearing between two points
  double calculateBearing(double startLat, double startLng, double endLat, double endLng) {
    double lat1 = _toRadians(startLat);
    double lat2 = _toRadians(endLat);
    double deltaLng = _toRadians(endLng - startLng);
    
    double y = sin(deltaLng) * cos(lat2);
    double x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(deltaLng);
    
    double bearing = atan2(y, x);
    return (_toDegrees(bearing) + 360) % 360;
  }

  double _toRadians(double degrees) => degrees * pi / 180;
  double _toDegrees(double radians) => radians * 180 / pi;

  // Get all providers within radius
  Future<List<Map<String, dynamic>>> getNearbyProvidersList(
    double userLat,
    double userLng,
    double radiusKm, {
    String? profession,
    int limit = 50,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
        .collection('providers')
        .where('isAvailable', isEqualTo: true)
        .limit(limit)
        .get();

      List<Map<String, dynamic>> nearbyProviders = [];
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        if (data['latitude'] != null && data['longitude'] != null) {
          double providerLat = data['latitude'].toDouble();
          double providerLng = data['longitude'].toDouble();
          
          double distance = calculateDistance(userLat, userLng, providerLat, providerLng);
          
          if (distance <= radiusKm) {
            // Filter by profession if specified
            if (profession == null || 
                (data['profession']?.toString().toLowerCase().contains(profession.toLowerCase()) ?? false)) {
              
              nearbyProviders.add({
                'id': doc.id,
                'fullName': data['fullName'] ?? 'Provider',
                'profession': data['profession'] ?? 'Service',
                'rating': (data['rating'] ?? 0).toDouble(),
                'totalJobs': data['totalJobs'] ?? 0,
                'hourlyRate': data['hourlyRate'] ?? 500,
                'distance': distance,
                'distanceFormatted': '${distance.toStringAsFixed(1)} km',
                'latitude': providerLat,
                'longitude': providerLng,
                'isAvailable': data['isAvailable'] ?? true,
                'isVerified': data['isVerified'] ?? false,
                'profilePicture': data['profilePicture'],
                'skills': List<String>.from(data['skills'] ?? []),
              });
            }
          }
        }
      }
      
      // Sort by distance
      nearbyProviders.sort((a, b) {
        double distA = a['distance'] ?? 1000;
        double distB = b['distance'] ?? 1000;
        return distA.compareTo(distB);
      });
      
      return nearbyProviders;
    } catch (e) {
      print('Error getting nearby providers list: $e');
      return [];
    }
  }

  // Check if location services are enabled
  Future<bool> checkLocationService() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Request permission with explanation
  Future<bool> requestPermissionWithExplanation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      
      if (permission == LocationPermission.denied) {
        // Show explanation dialog
        return false;
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      // Show dialog to open app settings
      return false;
    }
    
    return permission == LocationPermission.whileInUse || 
           permission == LocationPermission.always;
  }

  // Get current location with retry
  Future<Position?> getCurrentPositionWithRetry({int maxRetries = 3}) async {
    for (int i = 0; i < maxRetries; i++) {
      try {
        Position? position = await getCurrentPosition();
        if (position != null) return position;
        
        await Future.delayed(Duration(seconds: 1));
      } catch (e) {
        print('Attempt ${i + 1} failed: $e');
        if (i == maxRetries - 1) rethrow;
      }
    }
    return null;
  }
}