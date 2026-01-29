import 'dart:async';

import 'package:flutter/material.dart';
import 'package:service_sphere/models/booking_model.dart';
import 'package:service_sphere/services/booking_service.dart';
import 'package:service_sphere/utils/firebase_helper.dart';

class BookingProvider extends ChangeNotifier {
  final BookingService _bookingService = BookingService();
  
  List<BookingModel> _bookings = [];
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic> _stats = {};
  StreamSubscription? _bookingsSubscription;

  List<BookingModel> get bookings => _bookings;
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic> get stats => _stats;

  // Load user bookings with real-time updates
  Future<void> loadUserBookings({bool isProvider = false}) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Cancel existing subscription
      await _bookingsSubscription?.cancel();

      // Get user ID
      String? userId = FirebaseHelper.currentUserId;
      if (userId == null) {
        _isLoading = false;
        _error = 'User not logged in';
        notifyListeners();
        return;
      }

      // Subscribe to real-time updates
      _bookingsSubscription = (isProvider
          ? _bookingService.getProviderBookings(userId)
          : _bookingService.getUserBookings()
      ).listen(
        (List<BookingModel> updatedBookings) {
          _bookings = updatedBookings;
          notifyListeners();
        },
        onError: (error) {
          _error = 'Failed to load bookings: $error';
          notifyListeners();
        },
      );

      // Load initial stats
      await loadStats(userId, isProvider ? 'provider' : 'seeker');

    } catch (e) {
      _error = 'Failed to load bookings: $e';
      print('❌ Error loading bookings: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _bookingsSubscription?.cancel();
    super.dispose();
  }

  // Create new booking
  Future<BookingModel> createBooking({
    required String providerId,
    required String providerName,
    required String serviceType,
    required String category,
    required String description,
    required DateTime bookingDate,
    required String timeSlot,
    required int duration,
    required double totalAmount,
    String? address,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final booking = await _bookingService.createBooking(
        providerId: providerId,
        providerName: providerName,
        serviceType: serviceType,
        category: category,
        description: description,
        bookingDate: bookingDate,
        timeSlot: timeSlot,
        duration: duration,
        totalAmount: totalAmount,
        address: address,
      );

      // Show success message
      _showSuccessMessage('Booking created successfully!');

      return booking;

    } catch (e) {
      _error = 'Failed to create booking: $e';
      print('❌ Error creating booking: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Update booking status
  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _bookingService.updateBookingStatus(bookingId, newStatus);

      // Update local state
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        _bookings[index] = _bookings[index].copyWith(status: newStatus);
      }

      _showSuccessMessage('Booking status updated to $newStatus');

    } catch (e) {
      _error = 'Failed to update booking: $e';
      print('❌ Error updating booking: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get booking stats
  Future<void> loadStats(String userId, String userType) async {
    try {
      _isLoading = true;
      notifyListeners();

      _stats = await _bookingService.getBookingStats(userId, userType);

    } catch (e) {
      _error = 'Failed to load stats: $e';
      print('❌ Error loading stats: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add review
  Future<void> addReview({
    required String bookingId,
    required double rating,
    required String review,
    required String reviewerId,
    required String reviewedId,
    required String reviewerType,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _bookingService.addReview(
        bookingId: bookingId,
        rating: rating,
        review: review,
        reviewerId: reviewerId,
        reviewedId: reviewedId,
        reviewerType: reviewerType,
      );

      // Update local state
      final index = _bookings.indexWhere((b) => b.id == bookingId);
      if (index != -1) {
        _bookings[index] = _bookings[index].copyWith(
          rating: rating,
          review: review,
        );
      }

      _showSuccessMessage('Review submitted successfully!');

    } catch (e) {
      _error = 'Failed to add review: $e';
      print('❌ Error adding review: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get booking by ID
  Future<BookingModel> getBookingById(String bookingId) async {
    try {
      return await _bookingService.getBookingById(bookingId);
    } catch (e) {
      print('❌ Error getting booking: $e');
      rethrow;
    }
  }

  // Cancel booking
  Future<void> cancelBooking(String bookingId, String reason) async {
    try {
      _isLoading = true;
      notifyListeners();

      await _bookingService.cancelBooking(bookingId, reason);

      // Update local state
      await updateBookingStatus(bookingId, 'cancelled');

      _showSuccessMessage('Booking cancelled successfully');

    } catch (e) {
      _error = 'Failed to cancel booking: $e';
      print('❌ Error cancelling booking: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Search bookings
  Future<List<BookingModel>> searchBookings({
    String? userId,
    String? userType,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    String? serviceType,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final results = await _bookingService.searchBookings(
        userId: userId,
        userType: userType,
        status: status,
        startDate: startDate,
        endDate: endDate,
        serviceType: serviceType,
      );

      return results;

    } catch (e) {
      _error = 'Search failed: $e';
      print('❌ Error searching bookings: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Helper method to show success messages
  void _showSuccessMessage(String message) {
    // This would typically use a ScaffoldMessenger, but since we're in a provider,
    // we'll just print it and the UI can listen to state changes
    print('✅ $message');
  }

}