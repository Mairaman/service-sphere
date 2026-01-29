import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/models/user_model.dart';
import 'package:service_sphere/services/service_manager.dart';
import 'package:service_sphere/utils/category_constants.dart';

class ProviderProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<ServiceModel> _services = [];
  List<ServiceModel> get services => _services;
  
  List<UserModel>? _serviceRequests; // Customers who requested services
  List<UserModel>? get serviceRequests => _serviceRequests;
  
  Map<String, dynamic> _providerStats = {};
  Map<String, dynamic> get providerStats => _providerStats;
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  
  String? _error;
  String? get error => _error;
  
  // Debug information
  Map<String, dynamic> _debugInfo = {};
  Map<String, dynamic> get debugInfo => _debugInfo;

  // Load provider services from Firestore
  Future<void> loadServices(String providerId) async {
    print('DEBUG ProviderProvider: Loading services for provider: $providerId');
    
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      // First, check if provider exists
      final providerDoc = await _firestore
          .collection('users')
          .doc(providerId)
          .get();
      
      if (!providerDoc.exists) {
        _error = 'Provider not found in database';
        print('DEBUG: Provider document does not exist');
        return;
      }
      
      print('DEBUG: Provider document found: ${providerDoc.data()}');
      
      // Load services from services collection
       // Load services from services collection
       // Note: We only filter by providerId to avoid requiring a composite index
       // isActive and ordering are handled in memory
       final servicesSnapshot = await _firestore
         .collection('services')
         .where('providerId', isEqualTo: providerId)
         .get();
      
      print('DEBUG: Found ${servicesSnapshot.docs.length} services');
      
      _services = servicesSnapshot.docs.map((doc) {
        final data = doc.data();
        print('DEBUG: Service data: $data');
        return ServiceModel.fromJson({...data, 'id': doc.id});
      }).toList();
     
         // Filter active services and sort by createdAt in memory
         _services = _services
           .where((s) => s.isActive)
           .toList()
           ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
     
         print('DEBUG: After filtering active services: ${_services.length}');
      
      // If no services found, try loading from user document
      if (_services.isEmpty) {
        print('DEBUG: No services in services collection, checking user document');
        final userData = providerDoc.data() as Map<String, dynamic>;
        
        // Check if services are stored in user document
        if (userData['services'] != null && userData['services'] is List) {
          final serviceTitles = List<String>.from(userData['services']);
          
          _services = serviceTitles.map((title) {
            return ServiceModel(
              id: 'temp_${title.hashCode}',
              providerId: providerId,
              title: title,
              category: userData['profession']?.toString() ?? 'General',
              description: userData['bio']?.toString() ?? 'No description',
              price: userData['hourlyRate'] ?? 500,
              unit: 'per hour',
              isActive: true,
              createdAt: DateTime.now(),
            );
          }).toList();
          
          print('DEBUG: Created ${_services.length} services from user document');
        }
      }
      
      // Update debug info
      _debugInfo = {
        'providerId': providerId,
        'servicesCount': _services.length,
        'firestoreServices': servicesSnapshot.docs.length,
        'timestamp': DateTime.now().toString(),
      };
      
    } catch (e) {
      _error = 'Failed to load services: $e';
      print('DEBUG ProviderProvider ERROR: $e');
      print('DEBUG Stack trace: ${e.toString()}');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add a new service using ServiceManager
  Future<bool> addService(ServiceModel service) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('✅ Adding service via ServiceManager: ${service.title}');
      
      final serviceManager = ServiceManager();
      
      // Use ServiceManager to create the service
      final serviceId = await serviceManager.createService(
        providerId: service.providerId,
        title: service.title,
        category: service.category,
        description: service.description,
        price: service.price,
        unit: service.unit ?? 'per hour',
        images: service.images,
        tags: service.tags,
        duration: service.duration,
        minPrice: service.minPrice,
        maxPrice: service.maxPrice,
        isActive: service.isActive,
      );
      
      print('✅ Service created successfully via ServiceManager: $serviceId');
      
      // Add service to local list
      final now = DateTime.now();
      final newService = ServiceModel(
        id: serviceId,
        providerId: service.providerId,
        title: service.title,
        category: service.category,
        description: service.description,
        price: service.price,
        unit: service.unit ?? 'per hour',
        images: service.images,
        isActive: service.isActive,
        createdAt: now,
        updatedAt: now,
        tags: service.tags,
        duration: service.duration,
        minPrice: service.minPrice,
        maxPrice: service.maxPrice,
      );
      
      _services.insert(0, newService);
      _error = null;
      
      print('✅ Service added to local list');
      print('🎉 Service flow complete via ServiceManager\n');
      return true;
    } catch (e) {
      _error = 'Failed to add service: $e';
      print('❌ AddService ERROR: $e');
      print('📍 Stack trace: ${StackTrace.current}');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update existing service
  Future<bool> updateService(ServiceModel service) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('DEBUG: Updating service: ${service.id}');
      
      await _firestore
          .collection('services')
          .doc(service.id)
          .update(service.toJson());
      
      // Update category if service category changed
      try {
        final categorySnapshot = await _firestore
            .collection('categories')
            .where('name', isEqualTo: service.category)
            .limit(1)
            .get();

        if (categorySnapshot.docs.isNotEmpty) {
          final categoryDoc = categorySnapshot.docs.first;
          await categoryDoc.reference.update({
            'providerIds': FieldValue.arrayUnion([service.providerId]),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          print('✅ Category "${service.category}" updated during service update');
        } else {
          // Category not found, create it
          await _firestore.collection('categories').add({
            'name': service.category,
            'providerIds': [service.providerId],
            'icon': _getCategoryIcon(service.category),
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          print('✅ New category "${service.category}" created during service update');
        }
      } catch (categoryError) {
        print('⚠️ Warning: Could not update category during service update: $categoryError');
      }
      
      // Update local list
      final index = _services.indexWhere((s) => s.id == service.id);
      if (index != -1) {
        _services[index] = service;
      }
      
      return true;
    } catch (e) {
      _error = 'Failed to update service: $e';
      print('DEBUG UpdateService ERROR: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Delete service
  Future<bool> deleteService(String serviceId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('DEBUG: Deleting service: $serviceId');
      
      // Get service to find provider ID and title
      final service = _services.firstWhere((s) => s.id == serviceId);
      
      // Delete from services collection
      await _firestore.collection('services').doc(serviceId).delete();
      
      // Remove service reference from user document
      await _firestore.collection('users').doc(service.providerId).update({
        'services': FieldValue.arrayRemove([service.title]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Remove from local list
      _services.removeWhere((s) => s.id == serviceId);
      
      return true;
    } catch (e) {
      _error = 'Failed to delete service: $e';
      print('DEBUG DeleteService ERROR: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Toggle service active status
  Future<void> toggleServiceStatus(String serviceId, bool isActive) async {
    try {
      final service = _services.firstWhere((s) => s.id == serviceId);
      service.isActive = isActive;
      service.updatedAt = DateTime.now();
      
      await updateService(service);
    } catch (e) {
      _error = 'Failed to toggle service status: $e';
      notifyListeners();
    }
  }

  // Load provider statistics
  Future<void> loadProviderStats(String providerId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('DEBUG: Loading stats for provider: $providerId');
      
      // Get bookings for this provider
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('providerId', isEqualTo: providerId)
          .get();
      
      // Calculate stats
      int pending = 0;
      int confirmed = 0;
      int completed = 0;
      double totalEarnings = 0;
      double monthlyEarnings = 0;
      
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      
      for (var doc in bookingsSnapshot.docs) {
        final booking = doc.data();
        final status = booking['status'] ?? 'pending';
        final amount = (booking['totalAmount'] ?? 0).toDouble();
        final timestamp = (booking['createdAt'] as Timestamp).toDate();
        
        if (status == 'pending') pending++;
        if (status == 'confirmed' || status == 'accepted') confirmed++;
        if (status == 'completed') {
          completed++;
          totalEarnings += amount;
          if (timestamp.isAfter(startOfMonth)) {
            monthlyEarnings += amount;
          }
        }
      }
      
      // Get average rating
      final reviewsSnapshot = await _firestore
          .collection('reviews')
          .where('providerId', isEqualTo: providerId)
          .get();
      
      double avgRating = 0.0;
      if (reviewsSnapshot.docs.isNotEmpty) {
        double total = 0;
        for (var doc in reviewsSnapshot.docs) {
          final review = doc.data();
          total += (review['rating'] ?? 0).toDouble();
        }
        avgRating = total / reviewsSnapshot.docs.length;
      }
      
      _providerStats = {
        'pendingBookings': pending,
        'confirmedBookings': confirmed,
        'completedBookings': completed,
        'totalEarnings': totalEarnings,
        'monthlyEarnings': monthlyEarnings,
        'avgRating': avgRating,
        'totalReviews': reviewsSnapshot.docs.length,
        'totalBookings': bookingsSnapshot.docs.length,
      };
      
      print('DEBUG: Provider stats loaded: $_providerStats');
      
    } catch (e) {
      _error = 'Failed to load provider stats: $e';
      print('DEBUG LoadStats ERROR: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Load service requests (customers who want to book)
  Future<void> loadServiceRequests(String providerId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('DEBUG: Loading service requests for provider: $providerId');
      
      // Get pending bookings
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('providerId', isEqualTo: providerId)
          .where('status', isEqualTo: 'pending')
          .get();
      
      final seekerIds = bookingsSnapshot.docs
          .map((doc) => doc.data()['seekerId'] as String)
          .toSet()
          .toList();
      
      if (seekerIds.isEmpty) {
        _serviceRequests = [];
        return;
      }
      
      // Get seeker details
      final seekers = <UserModel>[];
      for (var seekerId in seekerIds) {
        final seekerDoc = await _firestore
            .collection('users')
            .doc(seekerId)
            .get();
        
        if (seekerDoc.exists) {
          final data = seekerDoc.data() as Map<String, dynamic>;
          seekers.add(UserModel.fromJson({...data, 'id': seekerDoc.id}));
        }
      }
      
      _serviceRequests = seekers;
      print('DEBUG: Loaded ${seekers.length} service requests');
      
    } catch (e) {
      _error = 'Failed to load service requests: $e';
      print('DEBUG LoadServiceRequests ERROR: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update provider profile
  Future<bool> updateProviderProfile(UserModel provider) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('DEBUG: Updating provider profile: ${provider.id}');
      
      await _firestore
          .collection('users')
          .doc(provider.id)
          .update({
            'fullName': provider.fullName,
            'phone': provider.phone,
            'cnic': provider.cnic,
            'serviceAreas': provider.serviceAreas,
            'profilePicture': provider.profilePicture,
            'isAvailable': provider.isAvailable,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      
      return true;
    } catch (e) {
      _error = 'Failed to update provider profile: $e';
      print('DEBUG UpdateProviderProfile ERROR: $e');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get service by ID
  ServiceModel? getServiceById(String serviceId) {
    try {
      return _services.firstWhere((service) => service.id == serviceId);
    } catch (e) {
      return null;
    }
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Clear all data (for logout)
  void clearAll() {
    _services.clear();
    _serviceRequests = null;
    _providerStats.clear();
    _debugInfo.clear();
    _error = null;
    notifyListeners();
  }

  // Debug method to print current state
  void printDebugInfo() {
    print('=== ProviderProvider Debug Info ===');
    print('isLoading: $_isLoading');
    print('error: $_error');
    print('services count: ${_services.length}');
    print('serviceRequests count: ${_serviceRequests?.length ?? 0}');
    print('providerStats: $_providerStats');
    print('services:');
    for (var service in _services) {
      print('  - ${service.title} (${service.id}) - Active: ${service.isActive}');
    }
    print('===================================');
  }

  // Helper method to get icon for category
  String _getCategoryIcon(String categoryName) {
    return CategoryConstants.getIcon(categoryName);
  }
}
