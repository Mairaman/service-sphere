import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class GeoQueryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Earth radius in kilometers
  static const double earthRadiusKm = 6371.0;

  // Convert degrees to radians
  double _toRadians(double degrees) {
    return degrees * pi / 180;
  }

  // Calculate distance between two coordinates using Haversine formula
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    double dLat = _toRadians(lat2 - lat1);
    double dLon = _toRadians(lon2 - lon1);
    
    double a = sin(dLat / 2) * sin(dLat / 2) +
               cos(_toRadians(lat1)) * cos(_toRadians(lat2)) *
               sin(dLon / 2) * sin(dLon / 2);
    
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  // Get providers within a certain radius (client-side filtering)
  Stream<List<DocumentSnapshot>> getNearbyProviders(
    double centerLat,
    double centerLng,
    double radiusKm, {
    String? profession,
    int limit = 20,
  }) {
    return _firestore
      .collection('providers')
      .where('isAvailable', isEqualTo: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) {
        List<DocumentSnapshot> nearbyProviders = [];
        
        for (var doc in snapshot.docs) {
          final data = doc.data();
          
          // Check if provider has location data
          if (data['latitude'] != null && data['longitude'] != null) {
            double providerLat = data['latitude'].toDouble();
            double providerLng = data['longitude'].toDouble();
            
            // Calculate distance
            double distance = calculateDistance(
              centerLat, centerLng, 
              providerLat, providerLng
            );
            
            // Check if within radius
            if (distance <= radiusKm) {
              // Add distance to data
              data['distance'] = distance;
              nearbyProviders.add(doc);
            }
          }
        }
        
        // Sort by distance (nearest first)
        nearbyProviders.sort((a, b) {
          double distA = (a.data() as Map<String, dynamic>)['distance'] ?? 1000;
          double distB = (b.data() as Map<String, dynamic>)['distance'] ?? 1000;
          return distA.compareTo(distB);
        });
        
        return nearbyProviders;
      });
  }

  // Store location with coordinates in Firestore
  Future<void> setUserLocation({
    required String userId,
    required String collection,
    required double latitude,
    required double longitude,
    String? address,
  }) async {
    await _firestore.collection(collection).doc(userId).update({
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'locationEnabled': true,
    });
  }

  // Get bounding box coordinates for server-side filtering
  Map<String, double> getBoundingBox(double lat, double lng, double radiusKm) {
    // Convert radius from kilometers to degrees
    // 1 degree ≈ 111 km at equator
    double radiusInDegrees = radiusKm / 111.0;
    
    double minLat = lat - radiusInDegrees;
    double maxLat = lat + radiusInDegrees;
    
    // Adjust longitude based on latitude
    double latRad = _toRadians(lat);
    double deltaLng = asin(sin(radiusInDegrees / 111.0) / cos(latRad));
    
    double minLng = lng - deltaLng;
    double maxLng = lng + deltaLng;
    
    return {
      'minLat': minLat,
      'maxLat': maxLat,
      'minLng': minLng,
      'maxLng': maxLng,
    };
  }

  // Server-side filtering using bounding box (more efficient)
  Stream<List<DocumentSnapshot>> getNearbyProvidersOptimized(
    double centerLat,
    double centerLng,
    double radiusKm, {
    String? profession,
  }) {
    final bounds = getBoundingBox(centerLat, centerLng, radiusKm);
    
    var query = _firestore
      .collection('providers')
      .where('isAvailable', isEqualTo: true)
      .where('latitude', isGreaterThanOrEqualTo: bounds['minLat'])
      .where('latitude', isLessThanOrEqualTo: bounds['maxLat']);
    
    // Note: Firestore doesn't support OR queries for longitude
    // We'll filter further client-side
    return query.snapshots().map((snapshot) {
      List<DocumentSnapshot> nearbyProviders = [];
      
      for (var doc in snapshot.docs) {
        final data = doc.data();
        
        if (data['latitude'] != null && data['longitude'] != null) {
          double providerLat = data['latitude'].toDouble();
          double providerLng = data['longitude'].toDouble();
          
          // Check longitude client-side
          if (providerLng >= bounds['minLng']! && providerLng <= bounds['maxLng']!) {
            double distance = calculateDistance(
              centerLat, centerLng, 
              providerLat, providerLng
            );
            
            if (distance <= radiusKm) {
              data['distance'] = distance;
              nearbyProviders.add(doc);
            }
          }
        }
      }
      
      // Sort by distance
      nearbyProviders.sort((a, b) {
        double distA = (a.data() as Map<String, dynamic>)['distance'] ?? 1000;
        double distB = (b.data() as Map<String, dynamic>)['distance'] ?? 1000;
        return distA.compareTo(distB);
      });
      
      return nearbyProviders;
    });
  }

  // Store location with geohash for better querying
  Future<void> setLocationWithGeohash({
    required String userId,
    required String collection,
    required double latitude,
    required double longitude,
    int geohashPrecision = 7,
  }) async {
    String geohash = _generateGeohash(latitude, longitude, geohashPrecision);
    
    await _firestore.collection(collection).doc(userId).update({
      'latitude': latitude,
      'longitude': longitude,
      'geohash': geohash,
    });
  }

  // Simple geohash implementation
  String _generateGeohash(double lat, double lng, int precision) {
    // This is a simplified version. For production, use a proper geohash library
    String latStr = lat.toStringAsFixed(6);
    String lngStr = lng.toStringAsFixed(6);
    return '${latStr.substring(0, precision)}_${lngStr.substring(0, precision)}';
  }

  // Get nearby providers using geohash prefix
  Future<List<DocumentSnapshot>> getNearbyProvidersByGeohash(
    double centerLat,
    double centerLng,
    double radiusKm,
  ) async {
    String centerGeohash = _generateGeohash(centerLat, centerLng, 3); // Low precision for area
    
    QuerySnapshot snapshot = await _firestore
      .collection('providers')
      .where('isAvailable', isEqualTo: true)
      .where('geohash', isGreaterThanOrEqualTo: centerGeohash)
      .where('geohash', isLessThanOrEqualTo: centerGeohash + 'z') // Simple range
      .get();
    
    List<DocumentSnapshot> results = [];
    
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['latitude'] != null && data['longitude'] != null) {
        double distance = calculateDistance(
          centerLat, centerLng,
          data['latitude'].toDouble(),
          data['longitude'].toDouble(),
        );
        
        if (distance <= radiusKm) {
          data['distance'] = distance;
          results.add(doc);
        }
      }
    }
    
    results.sort((a, b) {
      double distA = (a.data() as Map<String, dynamic>)['distance'] ?? 1000;
      double distB = (b.data() as Map<String, dynamic>)['distance'] ?? 1000;
      return distA.compareTo(distB);
    });
    
    return results;
  }
}