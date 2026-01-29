import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/services/firestore_paths.dart';

/// Utility class for migrating and syncing provider data across collections
class ProviderDataMigration {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Backfills provider collection with data from users and services collections
  /// This ensures all providers have proper category and service arrays
  static Future<void> backfillProviderData() async {
    try {
      print('🔄 Starting provider data migration...');
      int migratedCount = 0;
      int skippedCount = 0;

      // Get all users who are providers
      final usersSnapshot = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'provider')
          .get();

      print('📊 Found ${usersSnapshot.docs.length} provider users');

      for (final userDoc in usersSnapshot.docs) {
        try {
          final userId = userDoc.id;
          final userData = userDoc.data();

          // Collect categories from user's services array
          final userServices = (userData['services'] as List<dynamic>?)?.cast<String>() ?? [];
          final userCategories = (userData['categories'] as List<dynamic>?)?.cast<String>() ?? [];

          // If user has no categories, try to collect from services collection
          Set<String> allCategories = userCategories.toSet();

          if (allCategories.isEmpty && userServices.isNotEmpty) {
            print('  📋 User $userId has services but no categories array, fetching from services...');
            final servicesSnapshot = await _firestore
                .collection('services')
                .where('providerId', isEqualTo: userId)
                .get();

            for (final serviceDoc in servicesSnapshot.docs) {
              final serviceData = serviceDoc.data();
              final category = serviceData['category'] as String?;
              if (category != null && category.isNotEmpty) {
                allCategories.add(category);
              }
            }
          }

          // Build provider document with all data synced from user
          final providerData = {
            'fullName': userData['fullName'] ?? userData['name'] ?? 'Provider',
            'name': userData['fullName'] ?? userData['name'] ?? 'Provider',
            'category': userData['category'] ?? userData['profession'] ?? 'Service Provider',
            'rating': userData['rating'] ?? 0.0,
            'totalJobs': userData['totalJobs'] ?? 0,
            'isVerified': userData['isVerified'] ?? false,
            'isAvailable': userData['isAvailable'] ?? true,
            'skills': userData['skills'] ?? [],
            'hourlyRate': userData['hourlyRate'] ?? 500,
            'profilePicture': userData['profilePicture'],
            'latitude': userData['latitude'],
            'longitude': userData['longitude'],
            'phone': userData['phone'],
            'email': userData['email'],
            'cnic': userData['cnic'],
            'address': userData['address'],
            'categories': allCategories.toList(),
            'services': userServices,
            'updatedAt': FieldValue.serverTimestamp(),
            'syncedAt': Timestamp.now(),
          };

          // Update or create provider document
          await _firestore
              .collection(FirestorePaths.providers)
              .doc(userId)
              .set(providerData, SetOptions(merge: true));

          migratedCount++;
          print('  ✅ Provider $userId synced (Categories: ${allCategories.join(", ")})');
        } catch (e) {
          print('  ⚠️ Error processing user ${userDoc.id}: $e');
          skippedCount++;
        }
      }

      print('\n🔄 Migration complete!');
      print('📊 Migrated: $migratedCount');
      print('📊 Skipped: $skippedCount');
    } catch (e) {
      print('❌ Fatal error during migration: $e');
      rethrow;
    }
  }

  /// Ensures a specific provider's data is synced across collections
  static Future<void> syncProviderData(String providerId) async {
    try {
      print('🔄 Syncing provider data for: $providerId');

      // Get user document
      final userDoc = await _firestore.collection('users').doc(providerId).get();
      if (!userDoc.exists) {
        print('⚠️ User document not found: $providerId');
        return;
      }

      final userData = userDoc.data() as Map<String, dynamic>;

      // Collect all categories
      Set<String> allCategories = {};
      
      // Add categories from user document if present
      final userCategories = (userData['categories'] as List<dynamic>?)?.cast<String>() ?? [];
      allCategories.addAll(userCategories);

      // Add categories from services collection
      final servicesSnapshot = await _firestore
          .collection('services')
          .where('providerId', isEqualTo: providerId)
          .get();

      for (final serviceDoc in servicesSnapshot.docs) {
        final serviceData = serviceDoc.data();
        final category = serviceData['category'] as String?;
        if (category != null && category.isNotEmpty) {
          allCategories.add(category);
        }
      }

      print('📊 Found ${allCategories.length} unique categories for provider');

      // Update provider document with synced data
      final providerData = {
        'fullName': userData['fullName'] ?? userData['name'] ?? 'Provider',
        'name': userData['fullName'] ?? userData['name'] ?? 'Provider',
        'profession': userData['profession'] ?? 'Service Provider',
        'rating': userData['rating'] ?? 0.0,
        'totalJobs': userData['totalJobs'] ?? 0,
        'isVerified': userData['isVerified'] ?? false,
        'isAvailable': userData['isAvailable'] ?? true,
        'skills': userData['skills'] ?? [],
        'hourlyRate': userData['hourlyRate'] ?? 500,
        'profilePicture': userData['profilePicture'],
        'latitude': userData['latitude'],
        'longitude': userData['longitude'],
        'categories': allCategories.toList(),
        'services': (userData['services'] as List<dynamic>?)?.cast<String>() ?? [],
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection(FirestorePaths.providers)
          .doc(providerId)
          .set(providerData, SetOptions(merge: true));

      print('✅ Provider $providerId synced successfully');
      print('📊 Categories: ${allCategories.join(", ")}');
    } catch (e) {
      print('❌ Error syncing provider data: $e');
      rethrow;
    }
  }

  /// Validates that all providers have proper category data
  static Future<Map<String, dynamic>> validateProviderData() async {
    try {
      print('🔍 Validating provider data structure...');

      int totalProviders = 0;
      int providersWithCategories = 0;
      int providersWithoutCategories = 0;
      final issuesFound = <String, dynamic>{};

      final providersSnapshot = await _firestore
          .collection(FirestorePaths.providers)
          .get();

      for (final doc in providersSnapshot.docs) {
        totalProviders++;
        final data = doc.data();
        final categories = (data['categories'] as List<dynamic>?)?.cast<String>() ?? [];

        if (categories.isEmpty) {
          providersWithoutCategories++;
          issuesFound[doc.id] = {
            'name': data['fullName'] ?? data['name'],
            'issue': 'No categories found',
            'services': data['services'] ?? [],
          };
        } else {
          providersWithCategories++;
        }
      }

      print('\n📊 Validation Results:');
      print('Total providers: $totalProviders');
      print('With categories: $providersWithCategories');
      print('Without categories: $providersWithoutCategories');

      if (providersWithoutCategories > 0) {
        print('\n⚠️ Issues found:');
        issuesFound.forEach((id, issue) {
          print('  - ${issue['name']}: ${issue['issue']}');
        });
      }

      return {
        'totalProviders': totalProviders,
        'withCategories': providersWithCategories,
        'withoutCategories': providersWithoutCategories,
        'issues': issuesFound,
      };
    } catch (e) {
      print('❌ Error validating provider data: $e');
      rethrow;
    }
  }
}
