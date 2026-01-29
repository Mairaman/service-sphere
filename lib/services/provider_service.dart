import 'package:cloud_firestore/cloud_firestore.dart';

class ProviderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Fetches providers for a specific category
  /// PRIMARY METHOD: Query services by category → extract provider IDs → fetch provider details
  /// FALLBACK: Query categories collection for providerIds array
  Future<List<Map<String, dynamic>>> getProvidersByCategory(String categoryName) async {
    try {
      print('🔍 QUERY START: Fetching providers for category: "$categoryName"');
      
      final results = <Map<String, dynamic>>[];
      final providerIds = <String>{};

      // STEP 1: Query services collection (source of truth) - exact match first
      print('📊 STEP 1: Querying services collection for category: "$categoryName"');
      try {
        var servicesSnapshot = await _firestore
            .collection('services')
            .where('category', isEqualTo: categoryName)
            .where('isActive', isEqualTo: true)
            .get();

        print('📊 Found ${servicesSnapshot.docs.length} active services');

        // Extract unique provider IDs from services
        for (final doc in servicesSnapshot.docs) {
          final serviceData = doc.data();
          final providerId = serviceData['providerId'] as String?;
          if (providerId != null && providerId.isNotEmpty) {
            providerIds.add(providerId);
          }
        }

        print('📊 Extracted ${providerIds.length} unique providers from services');
      } catch (e) {
        print('⚠️ STEP 1 Error: $e');
      }

      // If no exact match, try case-insensitive matching
      if (providerIds.isEmpty) {
        print('📊 No exact matches. Trying case-insensitive matching...');
        try {
          final allServices = await _firestore.collection('services').get();
          final normalizedCategory = categoryName.trim().toLowerCase();
          
          for (final doc in allServices.docs) {
            final data = doc.data();
            final cat = (data['category'] as String?)?.toLowerCase() ?? '';
            final isActive = data['isActive'] ?? true;
            
            if (cat == normalizedCategory && isActive) {
              final providerId = data['providerId'] as String?;
              if (providerId != null && providerId.isNotEmpty) {
                providerIds.add(providerId);
              }
            }
          }
          print('📊 Case-insensitive search found ${providerIds.length} providers');
        } catch (e) {
          print('⚠️ Case-insensitive search error: $e');
        }
      }

      // FALLBACK: Query categories collection for providerIds array
      if (providerIds.isEmpty) {
        print('📊 FALLBACK: Querying categories collection for providerIds...');
        try {
          final categoriesSnapshot = await _firestore
              .collection('categories')
              .where('name', isEqualTo: categoryName)
              .limit(1)
              .get();

          if (categoriesSnapshot.docs.isNotEmpty) {
            final categoryData = categoriesSnapshot.docs.first.data();
            final categoryProviderIds = categoryData['providerIds'] as List<dynamic>?;
            if (categoryProviderIds != null) {
              for (final id in categoryProviderIds) {
                providerIds.add(id.toString());
              }
              print('✅ Found ${providerIds.length} providers from categories collection');
            }
          }
        } catch (e) {
          print('⚠️ Categories fallback error: $e');
        }
      }

      // STEP 2: Fetch provider details from users collection (primary collection)
      print('📊 STEP 2: Fetching provider details for ${providerIds.length} providers...');
      for (final providerId in providerIds) {
        try {
          // Fetch from users collection (primary source)
          final userDoc = await _firestore
              .collection('users')
              .doc(providerId)
              .get();

          if (userDoc.exists) {
            final userData = userDoc.data() as Map<String, dynamic>;
            final isAvailable = userData['isAvailable'] ?? true;

            if (isAvailable) {
              print('✅ Found provider: ${userData['fullName'] ?? userData['name']}');
              results.add(_convertDocToProviderFromSnapshot(userDoc));
            }
          }
        } catch (e) {
          print('⚠️ Error fetching provider $providerId: $e');
        }
      }

      print('🔍 QUERY END: Total providers returned: ${results.length}\n');
      return results;
    } catch (e) {
      print('❌ Fatal error in getProvidersByCategory: $e');
      return [];
    }
  }

  /// Converts a DocumentSnapshot (from direct get) to provider map
  Map<String, dynamic> _convertDocToProviderFromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return {
      'id': doc.id,
      'name': data['fullName'] ?? data['name'] ?? 'Provider',
      'fullName': data['fullName'] ?? data['name'] ?? 'Provider',
      'category': data['category'] ?? data['profession'] ?? 'Service Provider',
      'rating': (data['rating'] ?? 0).toDouble(),
      'totalJobs': data['totalJobs'] ?? 0,
      'isVerified': data['isVerified'] ?? false,
      'skills': (data['skills'] as List<dynamic>?)?.cast<String>() ?? [],
      'hourlyRate': data['hourlyRate'] ?? 500,
      'profilePicture': data['profilePicture'],
      'latitude': data['latitude'],
      'longitude': data['longitude'],
      'isAvailable': data['isAvailable'] ?? true,
      'serviceDescription': data['serviceDescription'],
      'serviceAreas': data['serviceAreas'] ?? [],
      'portfolio': data['portfolio'] ?? [],
      'portfolioImages': data['portfolioImages'] ?? [],
      'categories': (data['categories'] as List<dynamic>?)?.cast<String>() ?? [],
      'services': (data['services'] as List<dynamic>?)?.cast<String>() ?? [],
      'distance': data['distance'] ?? 0,
    };
  }
}
