import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String seekerId;
  final String providerId;
  final String seekerName;
  final String providerName;
  final String serviceType;
  final String category;
  final String description;
  final DateTime bookingDate;
  final String timeSlot;
  final int duration;
  final double totalAmount;
  String status;
  final DateTime createdAt;
  final String? address;
  final String? seekerPhone;
  final String? providerPhone;
  double? rating;
  String? review;
  bool isPaid;

  BookingModel({
    required this.id,
    required this.seekerId,
    required this.providerId,
    required this.seekerName,
    required this.providerName,
    required this.serviceType,
    required this.category,
    required this.description,
    required this.bookingDate,
    required this.timeSlot,
    required this.duration,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    this.address,
    this.seekerPhone,
    this.providerPhone,
    this.rating,
    this.review,
    this.isPaid = false,
  });

  String get formattedDate {
    final d = bookingDate;
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return '$day/$month/$year';
  }

  // Enhanced validation factory method
  factory BookingModel.fromFirestore(DocumentSnapshot doc, {bool validate = true}) {
    if (!doc.exists) {
      throw Exception('Document does not exist');
    }

    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    if (validate) {
      _validateBookingData(data);
    }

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

    return BookingModel(
      id: doc.id,
      seekerId: data['seekerId'] ?? '',
      providerId: data['providerId'] ?? '',
      seekerName: data['seekerName'] ?? 'Anonymous',
      providerName: data['providerName'] ?? 'Provider',
      serviceType: data['serviceType'] ?? 'General Service',
      category: data['category'] ?? 'General',
      description: data['description'] ?? '',
      bookingDate: _parseDateTime(data['bookingDate']),
      timeSlot: data['timeSlot'] ?? 'Anytime',
      duration: data['duration'] != null ? (data['duration'] as int) : 1,
      totalAmount: data['totalAmount'] != null 
          ? (data['totalAmount'] as num).toDouble()
          : 0.0,
      status: data['status'] ?? 'pending',
      createdAt: _parseDateTime(data['createdAt']),
      address: data['address'],
      seekerPhone: data['seekerPhone'],
      providerPhone: data['providerPhone'],
      rating: data['rating'] != null 
          ? (data['rating'] as num).toDouble()
          : null,
      review: data['review'],
      isPaid: data['isPaid'] ?? false,
    );
  }

  // Data validation
  static void _validateBookingData(Map<String, dynamic> data) {
    final requiredFields = ['seekerId', 'providerId', 'serviceType', 'status'];
    
    for (var field in requiredFields) {
      if (!data.containsKey(field) || data[field] == null) {
        throw Exception('Missing required field: $field');
      }
    }

    // Validate status
    final validStatuses = ['pending', 'confirmed', 'in-progress', 'completed', 'cancelled'];
    if (!validStatuses.contains(data['status'])) {
      throw Exception('Invalid status: ${data['status']}');
    }

    // Validate amounts
    if (data.containsKey('totalAmount') && (data['totalAmount'] as num) < 0) {
      throw Exception('Total amount cannot be negative');
    }
  }

  // Convert to JSON with validation
  Map<String, dynamic> toJson({bool validate = true}) {
    final json = {
      'id': id,
      'seekerId': seekerId,
      'providerId': providerId,
      'seekerName': seekerName,
      'providerName': providerName,
      'serviceType': serviceType,
      'category': category,
      'description': description,
      'bookingDate': Timestamp.fromDate(bookingDate),
      'timeSlot': timeSlot,
      'duration': duration,
      'totalAmount': totalAmount,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'address': address,
      'seekerPhone': seekerPhone,
      'providerPhone': providerPhone,
      'rating': rating,
      'review': review,
      'isPaid': isPaid,
      'updatedAt': Timestamp.now(),
    };

    if (validate) {
      _validateBookingData(json);
    }

    return json;
  }

  // Copy with method for updates
  BookingModel copyWith({
    String? id,
    String? seekerId,
    String? providerId,
    String? seekerName,
    String? providerName,
    String? serviceType,
    String? category,
    String? description,
    DateTime? bookingDate,
    String? timeSlot,
    int? duration,
    double? totalAmount,
    String? status,
    DateTime? createdAt,
    String? address,
    String? seekerPhone,
    String? providerPhone,
    double? rating,
    String? review,
    bool? isPaid,
  }) {
    return BookingModel(
      id: id ?? this.id,
      seekerId: seekerId ?? this.seekerId,
      providerId: providerId ?? this.providerId,
      seekerName: seekerName ?? this.seekerName,
      providerName: providerName ?? this.providerName,
      serviceType: serviceType ?? this.serviceType,
      category: category ?? this.category,
      description: description ?? this.description,
      bookingDate: bookingDate ?? this.bookingDate,
      timeSlot: timeSlot ?? this.timeSlot,
      duration: duration ?? this.duration,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      address: address ?? this.address,
      seekerPhone: seekerPhone ?? this.seekerPhone,
      providerPhone: providerPhone ?? this.providerPhone,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      isPaid: isPaid ?? this.isPaid,
    );
  }
}