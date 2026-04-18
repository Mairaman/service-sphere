import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  String id;
  String fullName;
  String email;
  String phone;
  String userType; // 'seeker' or 'provider'
  String? cnic; // Only for providers
  double rating;
  int totalJobs;
  String? address;
  DateTime createdAt;
  bool isVerified;
  
  // NEW FIELDS ADDED:
  String? profilePicture;
  double? latitude;
  double? longitude;
  DateTime? lastLocationUpdate;
  bool locationEnabled;
  List<String>? favorites; // For seekers
  List<Map<String, dynamic>>? portfolio; // For providers (structured: id, imageUrl, title, description, etc.)
  List<String>? serviceAreas; // For providers
  List<String>? services; // For providers (service categories)
  double? totalEarnings; // For providers
  bool? isAvailable; // For providers
  Map<String, dynamic>? workingHours; // For providers

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.userType,
    this.cnic,
    this.rating = 0.0,
    this.totalJobs = 0,
    this.address,
    required this.createdAt,
    this.isVerified = false,
    
    // New fields with defaults
    this.profilePicture,
    this.latitude,
    this.longitude,
    this.lastLocationUpdate,
    this.locationEnabled = true,
    this.favorites,
    this.portfolio,
    this.serviceAreas,
    this.services,
    this.totalEarnings = 0.0,
    this.isAvailable = true,
    this.workingHours,
  });

  // Convert model to JSON for Firestore
  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{
      'id': id,
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'userType': userType,
      'rating': rating,
      'totalJobs': totalJobs,
      'createdAt': Timestamp.fromDate(createdAt),
      'isVerified': isVerified,
      'locationEnabled': locationEnabled,
      'favorites': favorites ?? [],
      'portfolio': portfolio ?? [],
      'serviceAreas': serviceAreas ?? [],
      'services': services ?? [],
      'totalEarnings': totalEarnings ?? 0.0,
      'isAvailable': isAvailable ?? true,
      'workingHours': workingHours ?? {
        'monday': {'start': '09:00', 'end': '17:00', 'enabled': true},
        'tuesday': {'start': '09:00', 'end': '17:00', 'enabled': true},
        'wednesday': {'start': '09:00', 'end': '17:00', 'enabled': true},
        'thursday': {'start': '09:00', 'end': '17:00', 'enabled': true},
        'friday': {'start': '09:00', 'end': '17:00', 'enabled': true},
        'saturday': {'start': '10:00', 'end': '14:00', 'enabled': false},
        'sunday': {'start': '10:00', 'end': '14:00', 'enabled': false},
      },
    };
    
    // Only include non-null optional fields
    if (cnic != null) data['cnic'] = cnic;
    if (address != null) data['address'] = address;
    if (profilePicture != null) data['profilePicture'] = profilePicture;
    if (latitude != null) data['latitude'] = latitude;
    if (longitude != null) data['longitude'] = longitude;
    if (lastLocationUpdate != null) {
      data['lastLocationUpdate'] = Timestamp.fromDate(lastLocationUpdate!);
    }
    
    return data;
  }

  // Helper function to parse DateTime from various formats
  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        print('Error parsing date string: $value, error: $e');
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  // Create model from Firestore document - UPDATED
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Extract fullName with better defaults
    String fullName = data['fullName']?.toString() ?? '';
    if (fullName.isEmpty) {
      // Try to get name from alternative fields
      fullName = data['name']?.toString() ?? data['email']?.toString() ?? 'Unknown User';
    }
    
    return UserModel(
      id: doc.id,
      fullName: fullName,
      email: data['email']?.toString() ?? '',
      phone: data['phone']?.toString() ?? '',
      userType: data['userType']?.toString() ?? 'seeker',
      cnic: data['cnic']?.toString(),
      rating: (data['rating'] ?? 0).toDouble(),
      totalJobs: data['totalJobs'] ?? 0,
      address: data['address']?.toString(),
      // createdAt can be either Timestamp or String (ISO 8601)
      createdAt: _parseDateTime(data['createdAt']),
      isVerified: data['isVerified'] ?? false,
      
      // New fields
      profilePicture: data['profilePicture']?.toString(),
      latitude: data['latitude']?.toDouble(),
      longitude: data['longitude']?.toDouble(),
      lastLocationUpdate: _parseDateTime(data['lastLocationUpdate']),
      locationEnabled: data['locationEnabled'] ?? true,
      favorites: List<String>.from(data['favorites'] ?? []),
      portfolio: (data['portfolio'] as List<dynamic>?)
          ?.map((item) => Map<String, dynamic>.from(item))
          .toList() ?? [],
      serviceAreas: List<String>.from(data['serviceAreas'] ?? []),
      services: List<String>.from(data['services'] ?? []),
      totalEarnings: (data['totalEarnings'] ?? 0).toDouble(),
      isAvailable: data['isAvailable'] ?? true,
      workingHours: Map<String, dynamic>.from(data['workingHours'] ?? {}),
    );
  }

  // Create model from JSON (Map)
  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Extract fullName with better defaults
    String fullName = json['fullName']?.toString() ?? '';
    if (fullName.isEmpty) {
      // Try to get name from alternative fields
      fullName = json['name']?.toString() ?? json['email']?.toString() ?? 'Unknown User';
    }
    
    return UserModel(
      id: json['id']?.toString() ?? '',
      fullName: fullName,
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      userType: json['userType']?.toString() ?? 'seeker',
      cnic: json['cnic']?.toString(),
      rating: (json['rating'] ?? 0).toDouble(),
      totalJobs: json['totalJobs'] ?? 0,
      address: json['address']?.toString(),
      createdAt: _parseDateTime(json['createdAt']),
      isVerified: json['isVerified'] ?? false,
      
      // New fields
      profilePicture: json['profilePicture']?.toString(),
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      lastLocationUpdate: _parseDateTime(json['lastLocationUpdate']),
      locationEnabled: json['locationEnabled'] ?? true,
      favorites: List<String>.from(json['favorites'] ?? []),
      portfolio: (json['portfolio'] as List<dynamic>?)
          ?.map((item) => Map<String, dynamic>.from(item))
          .toList() ?? [],
      serviceAreas: List<String>.from(json['serviceAreas'] ?? []),
      services: List<String>.from(json['services'] ?? []),
      totalEarnings: (json['totalEarnings'] ?? 0).toDouble(),
      isAvailable: json['isAvailable'] ?? true,
      workingHours: Map<String, dynamic>.from(json['workingHours'] ?? {}),
    );
  }

  // Helper methods
  bool get isProvider => userType.toLowerCase() == 'provider';
  
  bool get isSeeker => userType.toLowerCase() == 'seeker';
  
  String? get formattedLocation {
    if (latitude != null && longitude != null) {
      return '${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}';
    }
    return address ?? 'Location not set';
  }
  
  double? get distance {
    // This would be calculated dynamically when comparing with other users
    return null;
  }
  
  String get ratingFormatted => rating.toStringAsFixed(1);
  
  String get jobsCountFormatted => '$totalJobs ${totalJobs == 1 ? 'job' : 'jobs'}';
  
  bool get hasProfilePicture => profilePicture != null && profilePicture!.isNotEmpty;
  
  // Check if user is currently available (for providers)
  bool get isCurrentlyAvailable {
    if (!isProvider) return false;
    if (!(isAvailable ?? false)) return false;
    if (!locationEnabled) return false;
    
    // Check working hours if available
    if (workingHours != null) {
      final now = DateTime.now();
      final today = now.weekday; // 1=Monday, 7=Sunday
      
      final dayMap = {
        1: 'monday',
        2: 'tuesday',
        3: 'wednesday',
        4: 'thursday',
        5: 'friday',
        6: 'saturday',
        7: 'sunday',
      };
      
      final todayKey = dayMap[today];
      if (todayKey != null && workingHours!.containsKey(todayKey)) {
        final daySchedule = workingHours![todayKey] as Map<String, dynamic>;
        if (!(daySchedule['enabled'] ?? false)) {
          return false;
        }
      }
    }
    
    return true;
  }

  // Convert model to Firestore format
  Map<String, dynamic> toFirestore() {
    return toJson();
  }
}

// ======================= ADD THIS EXTENSION METHOD =======================
extension UserModelCopyWith on UserModel {
  UserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? phone,
    String? userType,
    String? cnic,
    double? rating,
    int? totalJobs,
    String? address,
    DateTime? createdAt,
    bool? isVerified,
    String? profilePicture,
    double? latitude,
    double? longitude,
    DateTime? lastLocationUpdate,
    bool? locationEnabled,
    List<String>? favorites,
    List<Map<String, dynamic>>? portfolio,
    List<String>? serviceAreas,
    List<String>? services,
    double? totalEarnings,
    bool? isAvailable,
    Map<String, dynamic>? workingHours,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      userType: userType ?? this.userType,
      cnic: cnic ?? this.cnic,
      rating: rating ?? this.rating,
      totalJobs: totalJobs ?? this.totalJobs,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      isVerified: isVerified ?? this.isVerified,
      profilePicture: profilePicture ?? this.profilePicture,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      lastLocationUpdate: lastLocationUpdate ?? this.lastLocationUpdate,
      locationEnabled: locationEnabled ?? this.locationEnabled,
      favorites: favorites ?? this.favorites,
      portfolio: portfolio ?? this.portfolio,
      serviceAreas: serviceAreas ?? this.serviceAreas,
      services: services ?? this.services,
      totalEarnings: totalEarnings ?? this.totalEarnings,
      isAvailable: isAvailable ?? this.isAvailable,
      workingHours: workingHours ?? this.workingHours,
    );
  }
}
