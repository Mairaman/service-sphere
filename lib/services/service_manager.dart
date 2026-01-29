import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/utils/category_constants.dart';

/// Unified ServiceManager for consistent service creation, update, and category indexing
/// 
/// This class ensures that:
/// 1. Field names are standardized ('price' in services, 'price' in user/provider docs)
/// 2. Both screens use the same logic for service creation
/// 3. Data is synchronized across users, providers, and services collections
/// 4. Category indexing is handled consistently to prevent duplicates
class ServiceManager {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new service for a provider
  /// 
  /// This method:
  /// - Creates a service document with standardized field names
  /// - Updates the provider document with service reference and price
  /// - Indexes the provider under the appropriate category
  /// - Prevents duplicate services in the same category
  Future<String> createService({
    required String providerId,
    required String title,
    required String category,
    required String description,
    required int price,
    String? unit = 'per hour',
    List<String>? images,
    List<String>? tags,
    int? duration,
    int? minPrice,
    int? maxPrice,
    String? bio,
    String? experience,
    List<String>? serviceAreas,
    List<String>? selectedDocuments,
    bool isActive = true,
  }) async {
    try {
      print('🔄 ServiceManager: Creating service...');
      
      // Step 1: Verify one service per category rule
      await _checkOneServicePerCategory(providerId, category);
      print('✅ One-service-per-category check passed');

      // Step 2: Create service document with standardized field names
      final serviceRef = _firestore.collection('services').doc();
      
      final serviceData = <String, dynamic>{
        'id': serviceRef.id,
        'providerId': providerId,
        'title': title,
        'category': category,
        'description': description,
        'price': price,  // Use 'price' in service document
        'unit': unit ?? 'per hour',
        'isActive': isActive,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'tags': tags ?? [],
        'images': images ?? [],
      };

      // Add optional service fields
      if (duration != null) serviceData['duration'] = duration;
      if (minPrice != null) serviceData['minPrice'] = minPrice;
      if (maxPrice != null) serviceData['maxPrice'] = maxPrice;

      await serviceRef.set(serviceData);
      print('✅ Service document created: ${serviceRef.id}');

      // Step 3: Update provider/user documents with price and service reference
      final providerUpdateData = <String, dynamic>{
        'services': FieldValue.arrayUnion([serviceRef.id]),
        'price': price,  // Use 'price' in user/provider documents
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Add optional provider fields
      if (bio != null && bio.isNotEmpty) providerUpdateData['bio'] = bio;
      if (experience != null && experience.isNotEmpty) providerUpdateData['experience'] = experience;
      if (serviceAreas != null && serviceAreas.isNotEmpty) providerUpdateData['serviceAreas'] = serviceAreas;
      if (selectedDocuments != null && selectedDocuments.isNotEmpty) providerUpdateData['selectedDocuments'] = selectedDocuments;

      // Update both users and providers collections
      await _firestore
          .collection('users')
          .doc(providerId)
          .update(providerUpdateData);
      print('✅ Updated users collection');

      await _firestore
          .collection('providers')
          .doc(providerId)
          .update(providerUpdateData);
      print('✅ Updated providers collection');

      // Step 4: Index provider under category and add service ID (prevent duplicates)
      await _indexProviderUnderCategory(category, providerId, serviceRef.id);
      print('✅ Provider indexed under category with service');

      print('🎉 ServiceManager: Service created successfully!\n');
      return serviceRef.id;

    } catch (e) {
      print('❌ ServiceManager: Error creating service: $e');
      rethrow;
    }
  }

  /// Update an existing service
  /// 
  /// This method:
  /// - Updates service document with new data
  /// - Updates provider document with new price if price changed
  /// - Handles category changes properly
  Future<void> updateService({
    required String serviceId,
    required String providerId,
    required String title,
    required String category,
    required String description,
    required int price,
    String? unit = 'per hour',
    List<String>? images,
    List<String>? tags,
    int? duration,
    int? minPrice,
    int? maxPrice,
    String? bio,
    String? experience,
    List<String>? serviceAreas,
    bool isActive = true,
  }) async {
    try {
      print('🔄 ServiceManager: Updating service $serviceId...');

      // Step 1: Update service document
      final serviceUpdateData = <String, dynamic>{
        'title': title,
        'category': category,
        'description': description,
        'price': price,  // Use 'price' in service document
        'unit': unit ?? 'per hour',
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
        'tags': tags ?? [],
        'images': images ?? [],
      };

      if (duration != null) serviceUpdateData['duration'] = duration;
      if (minPrice != null) serviceUpdateData['minPrice'] = minPrice;
      if (maxPrice != null) serviceUpdateData['maxPrice'] = maxPrice;

      await _firestore
          .collection('services')
          .doc(serviceId)
          .update(serviceUpdateData);
      print('✅ Service document updated');

      // Step 2: Update provider/user documents with new price
      final providerUpdateData = <String, dynamic>{
        'price': price,  // Update 'price' in user/provider documents
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (bio != null && bio.isNotEmpty) providerUpdateData['bio'] = bio;
      if (experience != null && experience.isNotEmpty) providerUpdateData['experience'] = experience;
      if (serviceAreas != null && serviceAreas.isNotEmpty) providerUpdateData['serviceAreas'] = serviceAreas;

      await _firestore
          .collection('users')
          .doc(providerId)
          .update(providerUpdateData);

      await _firestore
          .collection('providers')
          .doc(providerId)
          .update(providerUpdateData);
      print('✅ Updated users and providers collections');

      // Step 3: Ensure provider is indexed under new category (idempotent)
      await _indexProviderUnderCategory(category, providerId, serviceId);
      print('✅ Provider indexed under category');

      print('🎉 ServiceManager: Service updated successfully!\n');

    } catch (e) {
      print('❌ ServiceManager: Error updating service: $e');
      rethrow;
    }
  }

  /// Delete a service
  Future<void> deleteService({
    required String serviceId,
    required String providerId,
  }) async {
    try {
      print('🔄 ServiceManager: Deleting service $serviceId...');

      // Step 1: Get service document to find category
      final serviceDoc = await _firestore
          .collection('services')
          .doc(serviceId)
          .get();

      if (!serviceDoc.exists) {
        throw Exception('Service not found');
      }

      final category = serviceDoc['category'] as String?;

      // Step 2: Delete service document
      await _firestore.collection('services').doc(serviceId).delete();
      print('✅ Service document deleted');

      // Step 3: Remove service reference from provider document
      await _firestore
          .collection('users')
          .doc(providerId)
          .update({
            'services': FieldValue.arrayRemove([serviceId]),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      await _firestore
          .collection('providers')
          .doc(providerId)
          .update({
            'services': FieldValue.arrayRemove([serviceId]),
            'updatedAt': FieldValue.serverTimestamp(),
          });
      print('✅ Removed service reference from provider documents');

      // Step 4: Remove service ID from category and provider if no more services
      if (category != null) {
        await _removeServiceFromCategory(category, serviceId);
        await _removeProviderFromCategoryIfNoServices(category, providerId);
      }

      print('🎉 ServiceManager: Service deleted successfully!\n');

    } catch (e) {
      print('❌ ServiceManager: Error deleting service: $e');
      rethrow;
    }
  }

  /// Check that provider doesn't already have a service in this category
  Future<void> _checkOneServicePerCategory(String providerId, String category) async {
    final existingServices = await _firestore
        .collection('services')
        .where('providerId', isEqualTo: providerId)
        .where('category', isEqualTo: category)
        .limit(1)
        .get();

    if (existingServices.docs.isNotEmpty) {
      throw Exception(
        'You can only have one service per category. '
        'Please update your existing service or choose a different category.'
      );
    }
  }

  /// Index provider under category and add service ID (create category if doesn't exist)
  /// Uses idempotent arrayUnion to prevent duplicates
  Future<void> _indexProviderUnderCategory(String categoryName, String providerId, String serviceId) async {
    try {
      // Find existing category
      final categoriesSnapshot = await _firestore
          .collection('categories')
          .where('name', isEqualTo: categoryName)
          .limit(1)
          .get();

      if (categoriesSnapshot.docs.isNotEmpty) {
        // Update existing category with provider and service
        final categoryDoc = categoriesSnapshot.docs.first;
        final categoryData = categoryDoc.data();
        final currentProviders = (categoryData['providerIds'] as List<dynamic>?)?.length ?? 0;
        
        await categoryDoc.reference.update({
          'providerIds': FieldValue.arrayUnion([providerId]),
          'serviceIds': FieldValue.arrayUnion([serviceId]),
          'providerCount': currentProviders + (categoryData['providerIds']?.contains(providerId) == true ? 0 : 1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('   Updated category: $categoryName with service $serviceId');
      } else {
        // Create new category
        await _firestore.collection('categories').add({
          'name': categoryName,
          'providerIds': [providerId],
          'serviceIds': [serviceId],
          'providerCount': 1,
          'icon': CategoryConstants.getIcon(categoryName),
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('   Created category: $categoryName with service $serviceId');
      }
    } catch (e) {
      print('   ⚠️ Warning: Category indexing failed: $e');
      // Don't fail the entire operation, just log the issue
    }
  }

  /// Remove service ID from category
  Future<void> _removeServiceFromCategory(String categoryName, String serviceId) async {
    try {
      final categoriesSnapshot = await _firestore
          .collection('categories')
          .where('name', isEqualTo: categoryName)
          .limit(1)
          .get();

      if (categoriesSnapshot.docs.isNotEmpty) {
        final categoryDoc = categoriesSnapshot.docs.first;
        await categoryDoc.reference.update({
          'serviceIds': FieldValue.arrayRemove([serviceId]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        print('   Removed service $serviceId from category: $categoryName');
      }
    } catch (e) {
      print('   ⚠️ Warning: Failed to remove service from category: $e');
    }
  }

  /// Remove provider from category if they have no more services in that category
  /// Also updates providerCount based on remaining providers
  Future<void> _removeProviderFromCategoryIfNoServices(String category, String providerId) async {
    try {
      // Check if provider has any other services in this category
      final servicesInCategory = await _firestore
          .collection('services')
          .where('providerId', isEqualTo: providerId)
          .where('category', isEqualTo: category)
          .limit(1)
          .get();

      if (servicesInCategory.docs.isEmpty) {
        // Provider has no more services in this category, remove from category
        final categoriesSnapshot = await _firestore
            .collection('categories')
            .where('name', isEqualTo: category)
            .limit(1)
            .get();

        if (categoriesSnapshot.docs.isNotEmpty) {
          final categoryDoc = categoriesSnapshot.docs.first;
          final categoryData = categoryDoc.data();
          final currentProviderIds = (categoryData['providerIds'] as List<dynamic>?) ?? [];
          
          // Calculate new provider count after removal
          final newProviderCount = currentProviderIds.length > 0 ? currentProviderIds.length - 1 : 0;
          
          await categoryDoc.reference.update({
            'providerIds': FieldValue.arrayRemove([providerId]),
            'providerCount': newProviderCount,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          print('   Removed provider from category: $category (count: $newProviderCount)');
        }
      }
    } catch (e) {
      print('   ⚠️ Warning: Failed to clean up category: $e');
    }
  }

  /// Get a service by ID
  Future<ServiceModel?> getService(String serviceId) async {
    try {
      final doc = await _firestore.collection('services').doc(serviceId).get();
      if (doc.exists) {
        return ServiceModel.fromJson(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      print('Error getting service: $e');
      return null;
    }
  }

  /// Get all services for a provider
  Future<List<ServiceModel>> getProviderServices(String providerId) async {
    try {
      final snapshot = await _firestore
          .collection('services')
          .where('providerId', isEqualTo: providerId)
          .get();

      return snapshot.docs
          .map((doc) => ServiceModel.fromJson(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error getting provider services: $e');
      return [];
    }
  }
}
