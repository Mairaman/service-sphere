import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import '../models/booking_model.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Create a new booking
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
    String? providerPhone,
    String? seekerName,
    String? seekerPhone,
  }) async {
    try {
      // Validate all required fields are not empty
      if (providerId.isEmpty || providerId == 'null') {
        throw Exception('❌ VALIDATION ERROR: Provider ID is empty or "null" string. Value: "$providerId"');
      }
      if (providerName.isEmpty || providerName == 'null') {
        throw Exception('❌ VALIDATION ERROR: Provider name is empty or "null" string. Value: "$providerName"');
      }
      if (serviceType.isEmpty || serviceType == 'null') {
        throw Exception('❌ VALIDATION ERROR: Service type is empty or "null" string. Value: "$serviceType"');
      }
      if (category.isEmpty || category == 'null') {
        throw Exception('❌ VALIDATION ERROR: Category is empty or "null" string. Value: "$category"');
      }
      if (description.isEmpty || description == 'null') {
        throw Exception('❌ VALIDATION ERROR: Description is empty or "null" string. Value: "$description"');
      }
      if (timeSlot.isEmpty || timeSlot == 'null') {
        throw Exception('❌ VALIDATION ERROR: Time slot is empty or "null" string. Value: "$timeSlot"');
      }

      if (_auth.currentUser == null) {
        throw Exception('User must be logged in to create a booking');
      }

      String bookingId = _firestore.collection(FirestorePaths.bookings).doc().id;
      
      // Use provided seeker info or fall back to Firebase Auth
      final finalSeekerName = seekerName?.isNotEmpty == true 
          ? seekerName 
          : (_auth.currentUser!.displayName?.isNotEmpty == true 
              ? _auth.currentUser!.displayName 
              : 'Anonymous Seeker');
      
      final finalSeekerPhone = seekerPhone?.isNotEmpty == true 
          ? seekerPhone 
          : (_auth.currentUser!.phoneNumber?.isNotEmpty == true 
              ? _auth.currentUser!.phoneNumber 
              : null);
      
      print('✅ All validations passed!');
      print('📝 Creating booking: providerId=$providerId, providerName=$providerName, serviceType=$serviceType, category=$category');
      print('📝 Seeker info: name=$finalSeekerName, phone=$finalSeekerPhone');
      
      BookingModel newBooking = BookingModel(
        id: bookingId,
        seekerId: _auth.currentUser!.uid,
        providerId: providerId,
        seekerName: finalSeekerName ?? 'Anonymous Seeker',
        providerName: providerName,
        serviceType: serviceType,
        category: category,
        description: description,
        bookingDate: bookingDate,
        timeSlot: timeSlot,
        duration: duration,
        totalAmount: totalAmount,
        status: 'pending',
        createdAt: DateTime.now(),
        address: address,
        seekerPhone: finalSeekerPhone,
        providerPhone: providerPhone,
      );

      // Save to Firestore
      final jsonData = newBooking.toJson();
      print('💾 SAVING TO FIRESTORE:');
      print('💾 Collection: ${FirestorePaths.bookings}');
      print('💾 Document ID: $bookingId');
      print('💾 Data being saved: $jsonData');
      
      await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .set(jsonData);
      
      print('✅ BOOKING SAVED SUCCESSFULLY!');
      print('✅ Booking should now be queryable with seekerId: ${newBooking.seekerId}');

      return newBooking;
    } catch (e) {
      throw Exception('Failed to create booking: $e');
    }
  }

  // Get bookings for current user (seeker)
  Stream<List<BookingModel>> getUserBookings() {
    if (_auth.currentUser == null) {
      return Stream.value([]);
    }

    return _firestore
      .collection(FirestorePaths.bookings)
        .where('seekerId', isEqualTo: _auth.currentUser!.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BookingModel.fromFirestore(doc))
          .toList();
    });
  }

  // Get bookings for provider
  Stream<List<BookingModel>> getProviderBookings(String providerId) {
    return _firestore
      .collection(FirestorePaths.bookings)
        .where('providerId', isEqualTo: providerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BookingModel.fromFirestore(doc))
          .toList();
    });
  }

  // Update booking status
  Future<void> updateBookingStatus(String bookingId, String newStatus) async {
    try {
      await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .update({
            'status': newStatus,
            'updatedAt': Timestamp.now(),
          });
    } catch (e) {
      throw Exception('Failed to update booking status: $e');
    }
  }

  // Add rating and review
  Future<void> addReview({
    required String bookingId,
    required double rating,
    required String review,
    String? reviewerId,
    String? reviewedId,
    String? reviewerType,
  }) async {
    try {
      final updateData = {
        'rating': rating,
        'review': review,
        'reviewedAt': Timestamp.now(),
      };

      if (reviewerId != null) updateData['reviewerId'] = reviewerId;
      if (reviewedId != null) updateData['reviewedId'] = reviewedId;
      if (reviewerType != null) updateData['reviewerType'] = reviewerType;

        await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .update(updateData);

      // Also update provider's average rating (simplified version)
      // In production, you'd recalculate the average
    } catch (e) {
      throw Exception('Failed to add review: $e');
    }
  }

  // Get booking by ID
  Future<BookingModel> getBookingById(String bookingId) async {
    try {
        DocumentSnapshot doc = await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .get();

      if (!doc.exists) {
        throw Exception('Booking not found');
      }

      return BookingModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get booking: $e');
    }
  }

  // Cancel booking
  Future<void> cancelBooking(String bookingId, [String? reason]) async {
    try {
      final updateData = {
        'status': 'cancelled',
        'updatedAt': Timestamp.now(),
      };
      if (reason != null) updateData['cancelReason'] = reason;

        await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .update(updateData);
    } catch (e) {
      throw Exception('Failed to cancel booking: $e');
    }
  }

  // Search bookings with optional filters
  Future<List<BookingModel>> searchBookings({
    String? userId,
    String? userType,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    String? serviceType,
  }) async {
    try {
      Query query = _firestore.collection(FirestorePaths.bookings);

      if (userId != null && userType == 'seeker') {
        query = query.where('seekerId', isEqualTo: userId);
      } else if (userId != null && userType == 'provider') {
        query = query.where('providerId', isEqualTo: userId);
      }

      if (status != null) query = query.where('status', isEqualTo: status);
      if (serviceType != null) query = query.where('serviceType', isEqualTo: serviceType);
      if (startDate != null) query = query.where('bookingDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      if (endDate != null) query = query.where('bookingDate', isLessThanOrEqualTo: Timestamp.fromDate(endDate));

      final snapshot = await query.orderBy('createdAt', descending: true).get();

      return snapshot.docs.map((d) => BookingModel.fromFirestore(d)).toList();
    } catch (e) {
      throw Exception('Search bookings failed: $e');
    }
  }

  // Complete booking
  Future<void> completeBooking(String bookingId) async {
    return updateBookingStatus(bookingId, 'completed');
  }

  // Get statistics for dashboard
  Future<Map<String, dynamic>> getBookingStats(String userId, String userType) async {
    try {
      QuerySnapshot snapshot;
      
      if (userType == 'seeker') {
        snapshot = await _firestore
        .collection(FirestorePaths.bookings)
        .where('seekerId', isEqualTo: userId)
        .get();
      } else {
        snapshot = await _firestore
        .collection(FirestorePaths.bookings)
        .where('providerId', isEqualTo: userId)
        .get();
      }

      int total = snapshot.docs.length;
      int pending = snapshot.docs.where((doc) => doc['status'] == 'pending').length;
      int confirmed = snapshot.docs.where((doc) => doc['status'] == 'confirmed').length;
      int completed = snapshot.docs.where((doc) => doc['status'] == 'completed').length;
      double totalEarnings = 0;

      if (userType == 'provider') {
        totalEarnings = snapshot.docs.fold(0, (sum, doc) {
          if (doc['status'] == 'completed' && doc['isPaid'] == true) {
            return sum + (doc['totalAmount'] ?? 0).toDouble();
          }
          return sum;
        });
      }

      return {
        'total': total,
        'pending': pending,
        'confirmed': confirmed,
        'completed': completed,
        'totalEarnings': totalEarnings,
      };
    } catch (e) {
      throw Exception('Failed to get stats: $e');
    }
  }
}