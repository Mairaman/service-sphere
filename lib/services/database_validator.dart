import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseValidationResult {
  final bool isValid;
  final List<String> errors;
  final List<String> warnings;
  final Map<String, int> collectionStats;

  DatabaseValidationResult({
    required this.isValid,
    required this.errors,
    required this.warnings,
    required this.collectionStats,
  });

  void printReport() {
    print('═' * 60);
    print('DATABASE VALIDATION REPORT');
    print('═' * 60);

    print('\n📊 COLLECTION STATS:');
    collectionStats.forEach((key, value) {
      print('  $key: $value documents');
    });

    if (errors.isEmpty) {
      print('\n✅ ERRORS: None');
    } else {
      print('\n❌ ERRORS (${errors.length}):');
      for (var error in errors) {
        print('  ❌ $error');
      }
    }

    if (warnings.isEmpty) {
      print('\n⚠️ WARNINGS: None');
    } else {
      print('\n⚠️ WARNINGS (${warnings.length}):');
      for (var warning in warnings) {
        print('  ⚠️ $warning');
      }
    }

    print('\n${isValid ? '✅ OVERALL: VALID' : '❌ OVERALL: INVALID'}');
    print('═' * 60);
  }
}

class DatabaseValidator {
  final FirebaseFirestore _firestore;

  DatabaseValidator(this._firestore);

  /// Main validation function - call this once during app startup
  Future<DatabaseValidationResult> validateDatabase() async {
    final errors = <String>[];
    final warnings = <String>[];
    final stats = <String, int>{};

    try {
      // Validate Users
      await _validateUsers(errors, warnings, stats);

      // Validate Categories
      await _validateCategories(errors, warnings, stats);

      // Validate Services
      await _validateServices(errors, warnings, stats);

      // Validate Bookings
      await _validateBookings(errors, warnings, stats);

      // Validate Chats
      await _validateChats(errors, warnings, stats);
    } catch (e) {
      errors.add('Critical error during validation: $e');
    }

    return DatabaseValidationResult(
      isValid: errors.isEmpty,
      errors: errors,
      warnings: warnings,
      collectionStats: stats,
    );
  }

  Future<void> _validateUsers(
    List<String> errors,
    List<String> warnings,
    Map<String, int> stats,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .limit(100)
          .get();

      stats['users'] = (await _firestore.collection('users').count().get()).count!;

      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        // Required fields
        if (data['email'] == null || (data['email'] as String).isEmpty) {
          errors.add('User ${doc.id}: Missing or empty email');
        }
        if (data['userType'] == null) {
          errors.add('User ${doc.id}: Missing userType (should be "provider" or "seeker")');
        } else if (!['provider', 'seeker'].contains(data['userType'])) {
          errors.add('User ${doc.id}: Invalid userType "${data['userType']}"');
        }
        if (data['fullName'] == null || (data['fullName'] as String).isEmpty) {
          errors.add('User ${doc.id}: Missing or empty fullName');
        }

        // Provider-specific validation
        if (data['userType'] == 'provider') {
          if (data['cnic'] == null || (data['cnic'] as String).isEmpty) {
            warnings.add('Provider ${doc.id}: Missing CNIC');
          }
          if (data['profession'] == null || (data['profession'] as String).isEmpty) {
            warnings.add('Provider ${doc.id}: Missing profession');
          }
          if (data['hourlyRate'] == null) {
            warnings.add('Provider ${doc.id}: Missing hourlyRate');
          }
        }

        // Field type validation
        if (data['latitude'] != null && data['latitude'] is! num) {
          errors.add('User ${doc.id}: latitude must be a number');
        }
        if (data['longitude'] != null && data['longitude'] is! num) {
          errors.add('User ${doc.id}: longitude must be a number');
        }
      }
    } catch (e) {
      errors.add('Error validating users: $e');
    }
  }

  Future<void> _validateCategories(
    List<String> errors,
    List<String> warnings,
    Map<String, int> stats,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('categories')
          .limit(100)
          .get();

      stats['categories'] = (await _firestore.collection('categories').count().get()).count!;

      if (querySnapshot.docs.isEmpty) {
        errors.add('Categories collection is empty - must have at least 1 category');
      }

      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        if (data['name'] == null || (data['name'] as String).isEmpty) {
          errors.add('Category ${doc.id}: Missing or empty name');
        }
      }
    } catch (e) {
      errors.add('Error validating categories: $e');
    }
  }

  Future<void> _validateServices(
    List<String> errors,
    List<String> warnings,
    Map<String, int> stats,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('services')
          .limit(100)
          .get();

      stats['services'] = (await _firestore.collection('services').count().get()).count!;

      // Get valid categories
      final categoriesSnap = await _firestore.collection('categories').get();
      final validCategories = categoriesSnap.docs
          .map((d) => d['name'] as String)
          .toSet();

      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        // Required fields
        if (data['providerId'] == null || (data['providerId'] as String).isEmpty) {
          errors.add('Service ${doc.id}: Missing or empty providerId');
        }
        if (data['title'] == null || (data['title'] as String).isEmpty) {
          errors.add('Service ${doc.id}: Missing or empty title');
        }
        if (data['category'] == null || (data['category'] as String).isEmpty) {
          errors.add('Service ${doc.id}: Missing or empty category');
        } else {
          // Check if category is valid
          final category = data['category'];
          if (category is! String) {
            errors.add(
              'Service ${doc.id}: Category must be string, got ${category.runtimeType}',
            );
          } else if (!validCategories.contains(category)) {
            errors.add(
              'Service ${doc.id}: Invalid category "$category" - must match a category in /categories',
            );
          }
        }
        if (data['description'] == null || (data['description'] as String).isEmpty) {
          warnings.add('Service ${doc.id}: Missing description');
        }
        if (data['price'] == null) {
          errors.add('Service ${doc.id}: Missing price');
        }

        // Field type validation
        if (data['price'] != null && data['price'] is! num) {
          errors.add('Service ${doc.id}: price must be a number');
        }
        if (data['isActive'] != null && data['isActive'] is! bool) {
          errors.add('Service ${doc.id}: isActive must be boolean');
        }
      }
    } catch (e) {
      errors.add('Error validating services: $e');
    }
  }

  Future<void> _validateBookings(
    List<String> errors,
    List<String> warnings,
    Map<String, int> stats,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('bookings')
          .limit(100)
          .get();

      stats['bookings'] = (await _firestore.collection('bookings').count().get()).count!;

      // Get valid services and users
      final servicesSnap = await _firestore.collection('services').get();
      final validServiceIds = servicesSnap.docs.map((d) => d.id).toSet();

      final usersSnap = await _firestore.collection('users').get();
      final validUserIds = usersSnap.docs.map((d) => d.id).toSet();

      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        // Required fields
        if (data['seekerId'] == null || (data['seekerId'] as String).isEmpty) {
          errors.add('Booking ${doc.id}: Missing or empty seekerId');
        } else if (!validUserIds.contains(data['seekerId'])) {
          warnings.add('Booking ${doc.id}: seekerId does not match any user');
        }

        if (data['providerId'] == null || (data['providerId'] as String).isEmpty) {
          errors.add('Booking ${doc.id}: Missing or empty providerId');
        } else if (!validUserIds.contains(data['providerId'])) {
          warnings.add('Booking ${doc.id}: providerId does not match any user');
        }

        if (data['serviceId'] == null || (data['serviceId'] as String).isEmpty) {
          errors.add('Booking ${doc.id}: Missing or empty serviceId');
        } else if (!validServiceIds.contains(data['serviceId'])) {
          warnings.add('Booking ${doc.id}: serviceId does not match any service');
        }

        if (data['status'] == null || (data['status'] as String).isEmpty) {
          errors.add('Booking ${doc.id}: Missing or empty status');
        }

        if (data['totalAmount'] == null) {
          errors.add('Booking ${doc.id}: Missing totalAmount');
        }

        // Field type validation
        if (data['totalAmount'] != null && data['totalAmount'] is! num) {
          errors.add('Booking ${doc.id}: totalAmount must be a number');
        }
      }
    } catch (e) {
      errors.add('Error validating bookings: $e');
    }
  }

  Future<void> _validateChats(
    List<String> errors,
    List<String> warnings,
    Map<String, int> stats,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection('chats')
          .limit(50)
          .get();

      stats['chats'] = (await _firestore.collection('chats').count().get()).count!;

      for (var doc in querySnapshot.docs) {
        final data = doc.data();

        if (data['participantIds'] == null) {
          errors.add('Chat ${doc.id}: Missing participantIds');
        } else if (data['participantIds'] is! List || (data['participantIds'] as List).length != 2) {
          errors.add('Chat ${doc.id}: participantIds must be an array of exactly 2 IDs');
        }
      }
    } catch (e) {
      errors.add('Error validating chats: $e');
    }
  }

  /// Utility: Initialize default categories if none exist
  Future<void> initializeDefaultCategories() async {
    try {
      final snapshot = await _firestore.collection('categories').get();

      if (snapshot.docs.isNotEmpty) {
        print('✅ Categories already exist (${snapshot.docs.length})');
        return;
      }

      print('📝 Initializing default categories...');

      final defaultCategories = [
        {'name': 'ac_repair', 'icon': '❄️', 'description': 'AC and cooling services'},
        {'name': 'baby_sitter', 'icon': '👶', 'description': 'Baby sitting services'},
        {'name': 'beauty', 'icon': '💄', 'description': 'Beauty and cosmetics services'},
        {'name': 'carpentary', 'icon': '🪚', 'description': 'Carpentary and woodwork'},
        {'name': 'cleaning', 'icon': '🧹', 'description': 'Cleaning and maintenance'},
        {'name': 'electrician', 'icon': '⚡', 'description': 'Electrical work and repairs'},
        {'name': 'gardening', 'icon': '🌿', 'description': 'Gardening and landscaping'},
        {'name': 'moving', 'icon': '📦', 'description': 'Moving and relocation services'},
        {'name': 'painting', 'icon': '🎨', 'description': 'Painting services'},
        {'name': 'pest_control', 'icon': '🦟', 'description': 'Pest control services'},
        {'name': 'plumbing', 'icon': '🔧', 'description': 'Plumbing services'},
        {'name': 'quran_teacher', 'icon': '📖', 'description': 'Quran teaching services'},
        {'name': 'tailoring', 'icon': '🧵', 'description': 'Tailoring services'},
        {'name': 'tutor', 'icon': '📚', 'description': 'Tutoring services'},
      ];

      for (var category in defaultCategories) {
        await _firestore.collection('categories').add({
          ...category,
          'createdAt': FieldValue.serverTimestamp(),
          'providerIds': [],
          'serviceCount': 0,
        });
      }

      print('✅ ${defaultCategories.length} categories created');
    } catch (e) {
      print('❌ Error initializing categories: $e');
    }
  }
}
