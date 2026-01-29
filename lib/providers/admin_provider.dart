// lib/providers/admin_provider.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/admin_model.dart';
import '../models/user_model.dart';
import '../models/service_model.dart';
import '../models/booking_model.dart';
import '../services/firestore_paths.dart';

class AdminProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  AdminModel? _currentAdmin;
  Map<String, dynamic> _dashboardStats = {};
  List<Map<String, dynamic>> _recentActivity = [];
  List<UserModel> _users = [];
  List<UserModel> _providers = [];
  List<ServiceModel> _services = [];
  List<BookingModel> _bookings = [];
  List<Map<String, dynamic>> _complaints = [];
  List<Map<String, dynamic>> _reports = [];
  bool _isLoading = false;
  String? _error;

  AdminModel? get currentAdmin => _currentAdmin;
  Map<String, dynamic> get dashboardStats => _dashboardStats;
  List<Map<String, dynamic>> get recentActivity => _recentActivity;
  List<UserModel> get users => _users;
  List<UserModel> get providers => _providers;
  List<ServiceModel> get services => _services;
  List<BookingModel> get bookings => _bookings;
  List<Map<String, dynamic>> get complaints => _complaints;
  List<Map<String, dynamic>> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get error => _error;
  double get totalRevenue => _calculateTotalRevenue();
  int get totalBookings => _bookings.length;

  // Admin authentication
  Future<bool> isAdminLoggedIn() async {
    try {
      if (_auth.currentUser == null) return false;
      
      // Check if user is still an active admin
      final adminDoc = await _firestore.collection('admins').doc(_auth.currentUser!.uid).get();
      return adminDoc.exists && (adminDoc.data()?['isActive'] ?? false);
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>> loginAdmin(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // First check if it's an admin email
      final adminQuery = await _firestore
          .collection('admins')
          .where('email', isEqualTo: email)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (adminQuery.docs.isEmpty) {
        throw Exception('Admin account not found or inactive');
      }

      // Sign in with Firebase Auth
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Get admin data
      final adminDoc = adminQuery.docs.first;
      _currentAdmin = AdminModel.fromFirestore(adminDoc);

      // Update last login
      await _firestore.collection('admins').doc(_currentAdmin!.id).update({
        'lastLogin': FieldValue.serverTimestamp(),
      });

      // Load initial data
      await loadDashboardStats();

      _isLoading = false;
      notifyListeners();

      return {'success': true, 'message': 'Login successful'};
    } on FirebaseAuthException catch (e) {
      _error = _getAuthErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': _error};
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return {'success': false, 'message': _error};
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    _currentAdmin = null;
    _clearAllData();
    notifyListeners();
  }

  Future<void> loadDashboardStats() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Load all statistics in parallel with error handling
      await Future.wait([
        _loadUsers().catchError((e) {
          print('Error loading users: $e');
          _users = [];
        }),
        _loadProviders().catchError((e) {
          print('Error loading providers: $e');
          _providers = [];
        }),
        _loadBookings().catchError((e) {
          print('Error loading bookings: $e');
          _bookings = [];
        }),
        _loadServices().catchError((e) {
          print('Error loading services: $e');
          _services = [];
        }),
        _loadComplaints().catchError((e) {
          print('Error loading complaints: $e');
          _complaints = [];
        }),
        _loadReports().catchError((e) {
          print('Error loading reports: $e');
          _reports = [];
        }),
        _loadActivity().catchError((e) {
          print('Error loading activity: $e');
          _recentActivity = [];
        }),
      ]);

      // Calculate stats
      final now = DateTime.now();
      final weekStart = now.subtract(const Duration(days: 7));

      _dashboardStats = {
        'totalUsers': _users.length,
        'totalProviders': _providers.length,
        'totalServices': _services.length,
        'activeBookings': _bookings.where((b) => b.status == 'confirmed').length,
        'pendingBookings': _bookings.where((b) => b.status == 'pending').length,
        'pendingVerifications': _providers.where((p) => !p.isVerified).length,
        'pendingComplaints': _complaints.where((c) => c['status'] == 'pending').length,
        'pendingReports': _reports.where((r) => r['status'] == 'pending').length,
        'totalRevenue': _calculateTotalRevenue(),
        'monthlyRevenue': _calculateMonthlyRevenue(),
        'weeklyRevenue': _calculateRevenueSince(weekStart),
        'todayRevenue': _calculateRevenueSince(DateTime(now.year, now.month, now.day)),
        'activeUsers': _users.length,
        'inactiveUsers': 0,
      };

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadUsers() async {
    print('AdminProvider: Starting _loadUsers()');
    try {
      final snapshot = await _firestore.collection(FirestorePaths.users).get();
      print('AdminProvider: Fetched ${snapshot.docs.length} users from Firestore');
      _users = snapshot.docs.map((doc) {
        print('AdminProvider: Processing user ${doc.id}');
        return UserModel.fromFirestore(doc);
      }).toList();
      print('AdminProvider: Successfully loaded ${_users.length} users');
    } catch (e, stackTrace) {
      print('AdminProvider ERROR in _loadUsers: $e');
      print('StackTrace: $stackTrace');
      rethrow;
    }
  }

  Future<void> _loadProviders() async {
    final snapshot = await _firestore
        .collection(FirestorePaths.users)
        .where('userType', isEqualTo: 'provider')
        .get();
    _providers = snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  Future<void> _loadServices() async {
    final snapshot = await _firestore.collection(FirestorePaths.services).get();
    _services = snapshot.docs.map((doc) {
      final data = doc.data();
      return ServiceModel.fromJson({...data, 'id': doc.id});
    }).toList();
  }

  Future<void> _loadBookings() async {
    final snapshot = await _firestore.collection(FirestorePaths.bookings).get();
    _bookings = snapshot.docs.map((doc) => BookingModel.fromFirestore(doc)).toList();
  }

  Future<void> _loadComplaints() async {
    final snapshot = await _firestore.collection('complaints').get();
    _complaints = snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
        'createdAt': doc.data()['createdAt']?.toDate(),
        'updatedAt': doc.data()['updatedAt']?.toDate(),
      };
    }).toList();
  }

  Future<void> _loadReports() async {
    final snapshot = await _firestore.collection('reports').get();
    _reports = snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
        'createdAt': doc.data()['createdAt']?.toDate(),
      };
    }).toList();
  }

  Future<void> _loadActivity() async {
    final snapshot = await _firestore
        .collection('admin_activity')
        .orderBy('timestamp', descending: true)
        .limit(50)
        .get();
    
    _recentActivity = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        ...data,
        'time': _formatTime(data['timestamp']),
      };
    }).toList();
  }

  double _calculateTotalRevenue() {
    return _bookings
        .where((b) => b.status == 'completed' && b.isPaid)
        .map((b) => b.totalAmount)
        .fold(0.0, (sum, amount) => sum + amount);
  }

  double _calculateMonthlyRevenue() {
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    
    return _bookings
        .where((b) => b.status == 'completed' && b.isPaid && b.createdAt.isAfter(monthStart))
        .map((b) => b.totalAmount)
        .fold(0.0, (sum, amount) => sum + amount);
  }

  double _calculateRevenueSince(DateTime date) {
    return _bookings
        .where((b) => b.status == 'completed' && b.isPaid && b.createdAt.isAfter(date))
        .map((b) => b.totalAmount)
        .fold(0.0, (sum, amount) => sum + amount);
  }

  String _formatTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Admin account not found';
      case 'wrong-password':
        return 'Incorrect password';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      case 'user-disabled':
        return 'Account is disabled';
      default:
        return 'Login failed. Please try again';
    }
  }

  // User Management Methods
  Future<void> updateUserStatus(String userId, bool isActive, [String? reason]) async {
    try {
      await _firestore.collection(FirestorePaths.users).doc(userId).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Log activity
      await _logActivity(
        'user_${isActive ? 'activated' : 'deactivated'}',
        'User ${isActive ? 'activated' : 'deactivated'}${reason != null ? ': $reason' : ''}',
        userId: userId,
      );

      // Update local state
      await _loadUsers();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  Future<void> deleteUser(String userId, String reason) async {
    try {
      // Mark as deleted instead of actually deleting
      await _firestore.collection(FirestorePaths.users).doc(userId).update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'deleteReason': reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _logActivity(
        'user_deleted',
        'User marked as deleted: $reason',
        userId: userId,
      );

      await _loadUsers();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  // Provider Verification Methods
  Future<void> verifyProvider(String providerId, bool verified, [String? notes]) async {
    try {
      await _firestore.collection(FirestorePaths.users).doc(providerId).update({
        'isVerified': verified,
        'verifiedAt': verified ? FieldValue.serverTimestamp() : null,
        'verificationNotes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _logActivity(
        'provider_${verified ? 'verified' : 'unverified'}',
        'Provider ${verified ? 'verified' : 'verification removed'}${notes != null ? ': $notes' : ''}',
        userId: providerId,
      );

      await _loadProviders();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  // Booking Management
  Future<void> updateBookingStatus(String bookingId, String status, [String? notes]) async {
    try {
      await _firestore.collection(FirestorePaths.bookings).doc(bookingId).update({
        'status': status,
        'adminNotes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _logActivity(
        'booking_updated',
        'Booking status updated to $status${notes != null ? ': $notes' : ''}',
        bookingId: bookingId,
      );

      await _loadBookings();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  // Service Management
  Future<void> toggleServiceStatus(String serviceId, bool isActive, [String? reason]) async {
    try {
      await _firestore.collection(FirestorePaths.services).doc(serviceId).update({
        'isActive': isActive,
        'adminNotes': reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _logActivity(
        'service_${isActive ? 'activated' : 'deactivated'}',
        'Service ${isActive ? 'activated' : 'deactivated'}${reason != null ? ': $reason' : ''}',
        serviceId: serviceId,
      );

      await _loadServices();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  // Complaint Management
  Future<void> updateComplaintStatus(String complaintId, String status, [String? resolution]) async {
    try {
      await _firestore.collection('complaints').doc(complaintId).update({
        'status': status,
        'resolution': resolution,
        'resolvedAt': FieldValue.serverTimestamp(),
        'resolvedBy': _currentAdmin?.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _logActivity(
        'complaint_${status}',
        'Complaint $status${resolution != null ? ': $resolution' : ''}',
        complaintId: complaintId,
      );

      await _loadComplaints();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  // Report Management
  Future<void> updateReportStatus(String reportId, String status, [String? action]) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': status,
        'actionTaken': action,
        'handledAt': FieldValue.serverTimestamp(),
        'handledBy': _currentAdmin?.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _logActivity(
        'report_${status}',
        'Report $status${action != null ? ': $action' : ''}',
        reportId: reportId,
      );

      await _loadReports();
      notifyListeners();
    } catch (e) {
      throw e.toString();
    }
  }

  // Activity Logging
  Future<void> _logActivity(
    String type,
    String description, {
    String? userId,
    String? bookingId,
    String? serviceId,
    String? complaintId,
    String? reportId,
  }) async {
    try {
      await _firestore.collection('admin_activity').add({
        'type': type,
        'description': description,
        'adminId': _currentAdmin?.id,
        'adminEmail': _currentAdmin?.email,
        'userId': userId,
        'bookingId': bookingId,
        'serviceId': serviceId,
        'complaintId': complaintId,
        'reportId': reportId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error logging activity: $e');
    }
  }

  // Search functionality
  List<UserModel> searchUsers(String query) {
    if (query.isEmpty) return _users;
    
    final lowercaseQuery = query.toLowerCase();
    
    return _users.where((user) {
      return user.fullName.toLowerCase().contains(lowercaseQuery) ||
             user.email.toLowerCase().contains(lowercaseQuery) ||
             user.phone.contains(query);
    }).toList();
  }

  List<ServiceModel> searchServices(String query) {
    if (query.isEmpty) return _services;
    
    final lowercaseQuery = query.toLowerCase();
    
    return _services.where((service) {
      return service.title.toLowerCase().contains(lowercaseQuery) ||
             service.category.toLowerCase().contains(lowercaseQuery) ||
             service.description.toLowerCase().contains(lowercaseQuery) ||
             (service.tags?.any((tag) => tag.toLowerCase().contains(lowercaseQuery)) ?? false);
    }).toList();
  }

  List<BookingModel> searchBookings(String query) {
    if (query.isEmpty) return _bookings;
    
    final lowercaseQuery = query.toLowerCase();
    
    return _bookings.where((booking) {
      return booking.seekerName.toLowerCase().contains(lowercaseQuery) ||
             booking.providerName.toLowerCase().contains(lowercaseQuery) ||
             booking.serviceType.toLowerCase().contains(lowercaseQuery) ||
             booking.status.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  // Analytics data
  Map<String, dynamic> getWeeklyAnalytics() {
    final now = DateTime.now();
    final weekStart = now.subtract(const Duration(days: 7));
    
    final weeklyBookings = _bookings.where((b) => b.createdAt.isAfter(weekStart)).toList();
    final weeklyRevenue = weeklyBookings
        .where((b) => b.status == 'completed' && b.isPaid)
        .map((b) => b.totalAmount)
        .fold(0.0, (sum, amount) => sum + amount);
    
    return {
      'bookings': weeklyBookings.length,
      'revenue': weeklyRevenue,
      'newUsers': _users.where((u) => u.createdAt.isAfter(weekStart)).length,
      'newProviders': _providers.where((p) => p.createdAt.isAfter(weekStart)).length,
    };
  }

  // Clear all data
  void _clearAllData() {
    _users.clear();
    _providers.clear();
    _services.clear();
    _bookings.clear();
    _complaints.clear();
    _reports.clear();
    _recentActivity.clear();
    _dashboardStats.clear();
    _error = null;
  }

  // Check admin permissions
  bool hasPermission(String permission) {
    return _currentAdmin?.hasPermission(permission) ?? false;
  }
}