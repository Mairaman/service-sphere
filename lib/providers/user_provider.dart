import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:service_sphere/services/auth_services.dart';
import '../models/user_model.dart';
import '../services/location_service.dart';

class UserProvider extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _userSubscription;
  StreamSubscription? _authSubscription;

  final AuthService _authService = AuthService();
  final LocationService _locationService = LocationService();

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;
  bool get isProvider => _currentUser?.isProvider ?? false;
  bool get isSeeker => _currentUser?.isSeeker ?? false;
  bool get hasLocation => _currentUser?.latitude != null && _currentUser?.longitude != null;

  UserProvider() {
    _initialize();
  }

  void _initialize() {
    // Listen to auth state changes
    _authSubscription = _authService.authStateChanges.listen((User? firebaseUser) {
      if (firebaseUser != null) {
        _loadUserData(firebaseUser.uid);
      } else {
        _currentUser = null;
        notifyListeners();
      }
    });
  }

  Future<void> _loadUserData(String userId) async {
    try {
      _isLoading = true;
      notifyListeners();

      print('🔄 Loading user data for UID: $userId');
      
      _currentUser = await _authService.getCurrentUserData();
      
      if (_currentUser == null) {
        print('❌ getCurrentUserData returned null');
        throw Exception('Failed to load user data');
      }
      
      print('✅ User loaded: ${_currentUser!.fullName}');
      print('📧 Email: ${_currentUser!.email}');
      print('📱 Phone: ${_currentUser!.phone}');
      print('🏠 Address: ${_currentUser!.address}');
      print('🌍 Location: (${_currentUser!.latitude}, ${_currentUser!.longitude})');
      
      // Load user location if not available
      if (_currentUser != null && (_currentUser!.latitude == null || _currentUser!.longitude == null)) {
        print('📍 Updating user location from device...');
        await _updateUserLocationFromDevice();
      }

      _isLoading = false;
      notifyListeners();
      print('✅ UserProvider data loading complete');
    } catch (e) {
      _error = 'Failed to load user data: $e';
      _isLoading = false;
      notifyListeners();
      print('❌ UserProvider._loadUserData error: $_error');
    }
  }

  /// Manually refresh user data from Firestore
  /// Call this after registration or profile updates
  Future<void> refreshUserData() async {
    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) {
        _currentUser = null;
        notifyListeners();
        return;
      }

      print('🔄 Refreshing user data from Firestore for UID: ${firebaseUser.uid}');
      
      _currentUser = await _authService.getCurrentUserData();
      
      if (_currentUser != null) {
        print('✅ User data refreshed: ${_currentUser!.fullName}');
        print('📧 Email: ${_currentUser!.email}');
        print('📱 Phone: ${_currentUser!.phone}');
      } else {
        print('⚠️ User data not found after refresh');
      }
      
      notifyListeners();
    } catch (e) {
      _error = 'Failed to refresh user data: $e';
      print('❌ Error refreshing user data: $_error');
      notifyListeners();
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String userType,
    String? cnic,
    String? profession,
    List<String>? skills,
    int? hourlyRate,
    String? address,
    double? latitude,
    double? longitude,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Get current location if not provided
      if (latitude == null || longitude == null) {
        final position = await _locationService.getCurrentPosition();
        if (position != null) {
          latitude = position.latitude;
          longitude = position.longitude;
          
          if (address == null) {
            address = await _locationService.getAddressFromCoordinates(latitude, longitude);
          }
        }
      }

      // Register user via AuthService
      _currentUser = await _authService.registerUser(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
        userType: userType,
        cnic: cnic,
        address: address,
        latitude: latitude,
        longitude: longitude,
      );

      print('Registered user: ${_currentUser!.fullName}');
      
      // Update location in Firestore
      if (latitude != null && longitude != null) {
        await updateUserLocation(
          latitude: latitude,
          longitude: longitude,
          address: address,
        );
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Registration failed: ${e.toString()}';
      print('Registration error: $_error');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> login(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Login via AuthService
      _currentUser = await _authService.loginUser(email, password);
      
      // Update location from device
      await _updateUserLocationFromDevice();

      print('Logged in user: ${_currentUser!.email}');
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Login failed: ${e.toString()}';
      print('Login error: $_error');
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _updateUserLocationFromDevice() async {
    if (_currentUser == null) return;
    
    try {
      final position = await _locationService.getCurrentPosition();
      if (position != null) {
        final address = await _locationService.getAddressFromCoordinates(
          position.latitude,
          position.longitude,
        );
        
        await updateUserLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          address: address,
        );
      }
    } catch (e) {
      print('Error updating location from device: $e');
    }
  }

  Future<void> updateUserLocation({
    required double latitude,
    required double longitude,
    String? address,
  }) async {
    if (_currentUser == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();

      // Update via AuthService
      await _authService.updateProfile({
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'locationEnabled': true,
      });

      // Update local model
      _currentUser = _currentUser!.copyWith(
        latitude: latitude,
        longitude: longitude,
        address: address,
        locationEnabled: true,
      );

      _isLoading = false;
      notifyListeners();
      print('User location updated');
    } catch (e) {
      _error = 'Failed to update location: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Location update error: $_error');
    }
  }

  Future<void> updateProfile({
    String? fullName,
    String? phone,
    String? address,
    String? profilePicture,
    List<String>? skills,
    int? hourlyRate,
    String? profession,
    bool? isAvailable,
    List<String>? serviceAreas,
    String? serviceDescription,
  }) async {
    if (_currentUser == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();

      Map<String, dynamic> updates = {};
      if (fullName != null) updates['fullName'] = fullName;
      if (phone != null) updates['phone'] = phone;
      if (address != null) updates['address'] = address;
      if (profilePicture != null) updates['profilePicture'] = profilePicture;
      if (skills != null) updates['skills'] = skills;
      if (hourlyRate != null) updates['hourlyRate'] = hourlyRate;
      if (profession != null) updates['profession'] = profession;
      if (isAvailable != null) updates['isAvailable'] = isAvailable;
      if (serviceAreas != null) updates['serviceAreas'] = serviceAreas;
      if (serviceDescription != null) updates['serviceDescription'] = serviceDescription;

      await _authService.updateProfile(updates);

      // Update local model
      _currentUser = _currentUser!.copyWith(
        fullName: fullName ?? _currentUser!.fullName,
        phone: phone ?? _currentUser!.phone,
        address: address ?? _currentUser!.address,
        profilePicture: profilePicture ?? _currentUser!.profilePicture,
        isAvailable: isAvailable ?? _currentUser!.isAvailable,
        serviceAreas: serviceAreas ?? _currentUser!.serviceAreas,
      );

      _isLoading = false;
      notifyListeners();
      print('Profile updated successfully');
    } catch (e) {
      _error = 'Failed to update profile: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Profile update error: $_error');
    }
  }

  Future<void> updateProfilePicture(String imageUrl) async {
    if (_currentUser == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.updateProfile({'profilePicture': imageUrl});

      _currentUser = _currentUser!.copyWith(profilePicture: imageUrl);

      _isLoading = false;
      notifyListeners();
      print('Profile picture updated');
    } catch (e) {
      _error = 'Failed to update profile picture: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Profile picture update error: $_error');
    }
  }

  Future<void> toggleLocationEnabled(bool enabled) async {
    if (_currentUser == null) return;
    
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.updateProfile({
        'locationEnabled': enabled,
      });

      _currentUser = _currentUser!.copyWith(locationEnabled: enabled);

      _isLoading = false;
      notifyListeners();
      print('Location enabled: $enabled');
    } catch (e) {
      _error = 'Failed to update location setting: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Location setting update error: $_error');
    }
  }

  Future<void> toggleAvailability(bool available) async {
    if (_currentUser == null || !_currentUser!.isProvider) return;
    
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.updateProfile({
        'isAvailable': available,
      });

      _currentUser = _currentUser!.copyWith(isAvailable: available);

      _isLoading = false;
      notifyListeners();
      print('Availability updated: $available');
    } catch (e) {
      _error = 'Failed to update availability: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Availability update error: $_error');
    }
  }

  Future<void> addToFavorites(String providerId) async {
    if (_currentUser == null || !_currentUser!.isSeeker) return;
    
    try {
      List<String> favorites = List.from(_currentUser!.favorites ?? []);
      if (!favorites.contains(providerId)) {
        favorites.add(providerId);
        
        await _authService.updateProfile({'favorites': favorites});
        
        _currentUser = _currentUser!.copyWith(favorites: favorites);
        notifyListeners();
        print('Added to favorites: $providerId');
      }
    } catch (e) {
      print('Error adding to favorites: $e');
    }
  }

  Future<void> removeFromFavorites(String providerId) async {
    if (_currentUser == null || !_currentUser!.isSeeker) return;
    
    try {
      List<String> favorites = List.from(_currentUser!.favorites ?? []);
      favorites.remove(providerId);
      
      await _authService.updateProfile({'favorites': favorites});
      
      _currentUser = _currentUser!.copyWith(favorites: favorites);
      notifyListeners();
      print('Removed from favorites: $providerId');
    } catch (e) {
      print('Error removing from favorites: $e');
    }
  }

  bool isFavorite(String providerId) {
    if (_currentUser == null || !_currentUser!.isSeeker) return false;
    return _currentUser!.favorites?.contains(providerId) ?? false;
  }

  Future<void> updateRating(double newRating) async {
    if (_currentUser == null || !_currentUser!.isProvider) return;
    
    try {
      // Calculate new average rating
      double currentRating = _currentUser!.rating;
      int totalJobs = _currentUser!.totalJobs;
      
      double newAverage = ((currentRating * totalJobs) + newRating) / (totalJobs + 1);
      
      await _authService.updateProfile({
        'rating': newAverage,
        'totalJobs': totalJobs + 1,
      });
      
      _currentUser = _currentUser!.copyWith(
        rating: newAverage,
        totalJobs: totalJobs + 1,
      );
      
      notifyListeners();
      print('Rating updated to $newAverage');
    } catch (e) {
      print('Error updating rating: $e');
    }
  }

  Future<void> updateEarnings(double amount) async {
    if (_currentUser == null || !_currentUser!.isProvider) return;
    
    try {
      double newTotalEarnings = (_currentUser!.totalEarnings ?? 0) + amount;
      
      await _authService.updateProfile({
        'totalEarnings': newTotalEarnings,
      });
      
      _currentUser = _currentUser!.copyWith(totalEarnings: newTotalEarnings);
      notifyListeners();
      print('Earnings updated: Rs $newTotalEarnings');
    } catch (e) {
      print('Error updating earnings: $e');
    }
  }

  Future<void> logout() async {
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.logout();
      _currentUser = null;
      
      _isLoading = false;
      notifyListeners();
      print('User logged out');
    } catch (e) {
      _error = 'Logout failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Logout error: $_error');
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.resetPassword(email);

      _isLoading = false;
      notifyListeners();
      print('Password reset email sent');
    } catch (e) {
      _error = 'Failed to send reset email: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      print('Reset password error: $_error');
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Helper methods for UI
  String? get formattedLocation {
    if (_currentUser?.latitude != null && _currentUser?.longitude != null) {
      return '${_currentUser!.latitude!.toStringAsFixed(6)}, ${_currentUser!.longitude!.toStringAsFixed(6)}';
    }
    return _currentUser?.address;
  }

  String get ratingFormatted {
    return _currentUser?.ratingFormatted ?? '0.0';
  }

  String get jobsCountFormatted {
    return _currentUser?.jobsCountFormatted ?? '0 jobs';
  }

  String? get hourlyRateFormatted {
    return null;
  }

  bool get hasProfilePicture {
    return _currentUser?.hasProfilePicture ?? false;
  }

  bool get isCurrentlyAvailable {
    return _currentUser?.isCurrentlyAvailable ?? false;
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  void updateUserData({required String id, required fullName, required email, required phone, required userType, required isVerified, required profession, required rating, required totalJobs}) {}

  Future<void> updateUser(UserModel user) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _authService.updateUserProfile(user);
      _currentUser = user;
      
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
}