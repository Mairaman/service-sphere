// lib/models/admin_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminModel {
  String id;
  String email;
  String name;
  String role; // 'super_admin', 'moderator', 'support'
  DateTime createdAt;
  DateTime? lastLogin;
  List<String> permissions;
  bool isActive;

  AdminModel({
    required this.id,
    required this.email,
    required this.name,
    this.role = 'moderator',
    required this.createdAt,
    this.lastLogin,
    this.permissions = const [
      'view_users',
      'view_providers',
      'view_bookings'
    ],
    this.isActive = true,
  });

  factory AdminModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Helper to parse DateTime safely
    DateTime _parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is Timestamp) return value.toDate();
      if (value is String) {
        try {
          return DateTime.parse(value);
        } catch (e) {
          return DateTime.now();
        }
      }
      return DateTime.now();
    }
    
    return AdminModel(
      id: doc.id,
      email: data['email'] ?? '',
      name: data['name'] ?? 'Admin',
      role: data['role'] ?? 'moderator',
      createdAt: _parseDateTime(data['createdAt']),
      lastLogin: _parseDateTime(data['lastLogin']),
      permissions: List<String>.from(data['permissions'] ?? []),
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastLogin': lastLogin != null ? Timestamp.fromDate(lastLogin!) : null,
      'permissions': permissions,
      'isActive': isActive,
    };
  }

  bool hasPermission(String permission) {
    return permissions.contains(permission) || 
           permissions.contains('all') || 
           role == 'super_admin';
  }

  bool get canManageUsers => hasPermission('manage_users');
  bool get canManageProviders => hasPermission('manage_providers');
  bool get canManageBookings => hasPermission('manage_bookings');
  bool get canManageServices => hasPermission('manage_services');
  bool get canManageContent => hasPermission('manage_content');
  bool get canViewAnalytics => hasPermission('view_analytics');
}