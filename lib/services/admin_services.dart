import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/user_model.dart';
import 'package:service_sphere/services/firestore_paths.dart';

class AdminServices {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== USERS MANAGEMENT ====================
  /// Get all users with optional filtering
  /// Fetches from both 'providers' and 'seekers' collections for complete data
  static Future<List<UserModel>> getAllUsers({
    String? userType, // 'seeker', 'provider', or null for all
    bool? isVerified,
  }) async {
    try {
      List<UserModel> allUsers = [];

      // If filtering by seeker or fetching all, get seekers
      if (userType == null || userType == 'seeker') {
        Query seekerQuery = _firestore.collection(FirestorePaths.seekers);
        
        if (isVerified != null) {
          seekerQuery = seekerQuery.where(FirestorePaths.isVerified, isEqualTo: isVerified);
        }

        final seekerSnapshot = await seekerQuery.get();
        allUsers.addAll(
          seekerSnapshot.docs
              .map((doc) => UserModel.fromFirestore(doc))
              .toList()
        );
      }

      // If filtering by provider or fetching all, get providers
      if (userType == null || userType == 'provider') {
        Query providerQuery = _firestore.collection(FirestorePaths.providers);
        
        if (isVerified != null) {
          providerQuery = providerQuery.where(FirestorePaths.isVerified, isEqualTo: isVerified);
        }

        final providerSnapshot = await providerQuery.get();
        allUsers.addAll(
          providerSnapshot.docs
              .map((doc) => UserModel.fromFirestore(doc))
              .toList()
        );
      }

      // Sort by creation date (newest first)
      allUsers.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      print('DEBUG: Fetched ${allUsers.length} users (userType: $userType, isVerified: $isVerified)');
      return allUsers;
    } catch (e) {
      print('Error getting users: $e');
      throw Exception('Failed to fetch users: $e');
    }
  }

  /// Get single user details
  static Future<UserModel?> getUserDetails(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting user details: $e');
      return null;
    }
  }

  /// Block/Unblock user
  static Future<void> blockUser(String userId, bool isBlocked) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isBlocked': isBlocked,
        'blockedAt': isBlocked ? DateTime.now() : null,
      });
    } catch (e) {
      print('Error blocking user: $e');
      throw Exception('Failed to block user');
    }
  }

  /// Verify/Unverify user
  static Future<void> verifyUser(String userId, bool isVerified) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isVerified': isVerified,
        'verifiedAt': isVerified ? DateTime.now() : null,
      });
    } catch (e) {
      print('Error verifying user: $e');
      throw Exception('Failed to verify user');
    }
  }

  /// Delete user
  static Future<void> deleteUser(String userId) async {
    try {
      // Delete user document
      await _firestore.collection('users').doc(userId).delete();

      // Delete user's bookings
      final bookings = await _firestore
          .collection('bookings')
          .where('userId', isEqualTo: userId)
          .get();
      for (var booking in bookings.docs) {
        await booking.reference.delete();
      }

      // Delete user's services (if provider)
      final services = await _firestore
          .collection('services')
          .where('providerId', isEqualTo: userId)
          .get();
      for (var service in services.docs) {
        await service.reference.delete();
      }
    } catch (e) {
      print('Error deleting user: $e');
      throw Exception('Failed to delete user');
    }
  }

  /// Search users by name or email
  static Future<List<UserModel>> searchUsers(String query) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('fullName', isGreaterThanOrEqualTo: query)
          .where('fullName', isLessThan: query + 'z')
          .get();
      return snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error searching users: $e');
      return [];
    }
  }

  /// Get user statistics
  static Future<Map<String, dynamic>> getUserStatistics() async {
    try {
      final allUsers = await _firestore.collection('users').get();
      final seekers = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'seeker')
          .get();
      final providers = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'provider')
          .get();
      final verified = await _firestore
          .collection('users')
          .where('isVerified', isEqualTo: true)
          .get();

      return {
        'totalUsers': allUsers.size,
        'totalSeekers': seekers.size,
        'totalProviders': providers.size,
        'verifiedProviders': verified.size,
      };
    } catch (e) {
      print('Error getting user statistics: $e');
      return {};
    }
  }

  // ==================== CATEGORIES MANAGEMENT ====================
  /// Get all categories
  static Future<List<Map<String, dynamic>>> getAllCategories() async {
    try {
      final snapshot = await _firestore.collection('categories').get();
      return snapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Error getting categories: $e');
      throw Exception('Failed to fetch categories');
    }
  }

  /// Add new category
  static Future<void> addCategory({
    required String name,
    required String description,
    String? icon,
  }) async {
    try {
      await _firestore.collection('categories').add({
        'name': name,
        'description': description,
        'icon': icon,
        'createdAt': DateTime.now(),
        'isActive': true,
      });
    } catch (e) {
      print('Error adding category: $e');
      throw Exception('Failed to add category');
    }
  }

  /// Delete category
  static Future<void> deleteCategory(String categoryId) async {
    try {
      await _firestore.collection('categories').doc(categoryId).delete();
    } catch (e) {
      print('Error deleting category: $e');
      throw Exception('Failed to delete category');
    }
  }

  /// Update category
  static Future<void> updateCategory(
    String categoryId, {
    String? name,
    String? description,
    String? icon,
    bool? isActive,
  }) async {
    try {
      final update = <String, dynamic>{};
      if (name != null) update['name'] = name;
      if (description != null) update['description'] = description;
      if (icon != null) update['icon'] = icon;
      if (isActive != null) update['isActive'] = isActive;

      await _firestore.collection('categories').doc(categoryId).update(update);
    } catch (e) {
      print('Error updating category: $e');
      throw Exception('Failed to update category');
    }
  }

  // ==================== REPORTS MANAGEMENT ====================
  /// Get all reports
  static Future<List<Map<String, dynamic>>> getAllReports({
    String? status, // 'pending', 'resolved', null for all
  }) async {
    try {
      Query query = _firestore.collection('reports');

      if (status != null) {
        query = query.where('status', isEqualTo: status);
      }

      final snapshot = await query.orderBy('createdAt', descending: true).get();
      return snapshot.docs
          .map((doc) => {...(doc.data() as Map<String, dynamic>), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Error getting reports: $e');
      throw Exception('Failed to fetch reports');
    }
  }

  /// Create new report
  static Future<void> createReport({
    required String reportedUserId,
    required String reportedByUserId,
    required String reason,
    String? description,
  }) async {
    try {
      await _firestore.collection('reports').add({
        'reportedUserId': reportedUserId,
        'reportedByUserId': reportedByUserId,
        'reason': reason,
        'description': description,
        'status': 'pending',
        'createdAt': DateTime.now(),
        'resolvedAt': null,
      });
    } catch (e) {
      print('Error creating report: $e');
      throw Exception('Failed to create report');
    }
  }

  /// Resolve report
  static Future<void> resolveReport(
    String reportId, {
    String? resolution,
    String? actionTaken,
  }) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': 'resolved',
        'resolvedAt': DateTime.now(),
        'resolution': resolution,
        'actionTaken': actionTaken,
      });
    } catch (e) {
      print('Error resolving report: $e');
      throw Exception('Failed to resolve report');
    }
  }

  // ==================== BOOKINGS MANAGEMENT ====================
  /// Get booking statistics
  static Future<Map<String, dynamic>> getBookingStatistics() async {
    try {
      final allBookings = await _firestore.collection('bookings').get();
      final completed = await _firestore
          .collection('bookings')
          .where('status', isEqualTo: 'completed')
          .get();
      final pending = await _firestore
          .collection('bookings')
          .where('status', isEqualTo: 'pending')
          .get();
      final cancelled = await _firestore
          .collection('bookings')
          .where('status', isEqualTo: 'cancelled')
          .get();

      return {
        'totalBookings': allBookings.size,
        'completedBookings': completed.size,
        'pendingBookings': pending.size,
        'cancelledBookings': cancelled.size,
      };
    } catch (e) {
      print('Error getting booking statistics: $e');
      return {};
    }
  }

  // ==================== DASHBOARD STATISTICS ====================
  /// Get overall dashboard statistics
  static Future<Map<String, dynamic>> getDashboardStatistics() async {
    try {
      final users = await getUserStatistics();
      final bookings = await getBookingStatistics();

      return {
        ...users,
        ...bookings,
        'generatedAt': DateTime.now(),
      };
    } catch (e) {
      print('Error getting dashboard statistics: $e');
      return {};
    }
  }

  // ==================== ADMIN VERIFICATION ====================
  /// Check if user is admin
  static Future<bool> isUserAdmin(String userId) async {
    try {
      // First, check if user exists in admins collection
      final adminDoc = await _firestore.collection(FirestorePaths.admins).doc(userId).get();
      if (adminDoc.exists) {
        final data = adminDoc.data() as Map<String, dynamic>;
        // Check if admin is active
        return data['isActive'] != false; // Default to true if not specified
      }
      
      // Fallback: check users collection for backward compatibility
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        return data['isAdmin'] == true;
      }
      return false;
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }

  /// Get admin user
  static Future<UserModel?> getAdminUser(String adminId) async {
    try {
      final doc = await _firestore.collection('users').doc(adminId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['isAdmin'] == true) {
          return UserModel.fromFirestore(doc);
        }
      }
      return null;
    } catch (e) {
      print('Error getting admin user: $e');
      return null;
    }
  }

  // ==================== PROVIDER VERIFICATION ====================
  /// Get unverified providers
  static Future<List<UserModel>> getUnverifiedProviders() async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'provider')
          .where('isVerified', isEqualTo: false)
          .get();
      return snapshot.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error getting unverified providers: $e');
      return [];
    }
  }

  /// Get provider services for review
  static Future<List<Map<String, dynamic>>> getProviderServices(
    String providerId,
  ) async {
    try {
      final snapshot = await _firestore
          .collection('services')
          .where('providerId', isEqualTo: providerId)
          .get();
      return snapshot.docs
          .map((doc) => {...doc.data(), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Error getting provider services: $e');
      return [];
    }
  }

  // ==================== SYSTEM LOGS ====================
  /// Log admin action
  static Future<void> logAdminAction({
    required String adminId,
    required String action,
    required String targetId,
    String? targetType, // 'user', 'category', 'report', etc.
    Map<String, dynamic>? details,
  }) async {
    try {
      await _firestore.collection('admin_logs').add({
        'adminId': adminId,
        'action': action,
        'targetId': targetId,
        'targetType': targetType,
        'details': details,
        'timestamp': DateTime.now(),
      });
    } catch (e) {
      print('Error logging admin action: $e');
    }
  }

  /// Get admin activity logs
  static Future<List<Map<String, dynamic>>> getAdminLogs({
    String? adminId,
    int limit = 100,
  }) async {
    try {
      Query query = _firestore.collection('admin_logs');

      if (adminId != null) {
        query = query.where('adminId', isEqualTo: adminId);
      }

      final snapshot =
          await query.orderBy('timestamp', descending: true).limit(limit).get();
      return snapshot.docs
          .map((doc) => {...(doc.data() as Map<String, dynamic>), 'id': doc.id})
          .toList();
    } catch (e) {
      print('Error getting admin logs: $e');
      return [];
    }
  }
}
