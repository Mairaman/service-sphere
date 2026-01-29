// lib/providers/service_provider.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import '../models/provider_model.dart';

class ServiceProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // State
  List<Map<String, dynamic>> _categories = [];
  List<ProviderModel> _providers = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters
  List<Map<String, dynamic>> get categories => _categories;
  List<ProviderModel> get providers => _providers;
  List<ProviderModel> get popularProviders => 
      _providers.where((p) => p.rating >= 4.0).take(6).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Load categories from Firestore
  Future<void> loadCategories() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
        final query = await _firestore
          .collection(FirestorePaths.serviceCategories)
          .orderBy('name')
          .get();
      
      _categories = query.docs.map((doc) {
        return {
          'id': doc.id,
          'name': doc['name'] ?? '',
          'icon': doc['icon'] ?? '🔧',
          'description': doc['description'] ?? '',
        };
      }).toList();
      
    } catch (e) {
      _error = 'Failed to load categories: $e';
      print('Error loading categories: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Load providers from Firestore
  Future<void> loadProviders() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
        final query = await _firestore
          .collection(FirestorePaths.providers)
          .where('isAvailable', isEqualTo: true)
          .limit(20)
          .get();
      
      _providers = query.docs.map((doc) {
        return ProviderModel(
          id: doc.id,
          fullName: doc['fullName'] ?? doc['name'] ?? 'Provider',
          email: doc['email'] ?? '',
          phone: doc['phone'] ?? '',
          rating: (doc['rating'] ?? 4.0).toDouble(),
          totalJobs: doc['totalJobs'] ?? 0,
          isVerified: doc['isVerified'] ?? false,
          cnic: '',
        );
      }).toList();
      
    } catch (e) {
      _error = 'Failed to load providers: $e';
      print('Error loading providers: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Search providers
  List<ProviderModel> searchProviders(String query) {
    if (query.isEmpty) return _providers;
    
    final search = query.toLowerCase();
    return _providers.where((provider) {
      return provider.fullName.toLowerCase().contains(search);
    }).toList();
  }
}