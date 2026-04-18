import 'package:cloud_firestore/cloud_firestore.dart';

class ServiceModel {
  String id;
  String providerId;
  String title;
  String category;
  String description;
  int price;
  String? unit; // per hour, per job, per item
  List<String>? images;
  bool isActive;
  DateTime createdAt;
  DateTime? updatedAt;
  List<String>? tags;
  int? duration; // in minutes
  int? minPrice;
  int? maxPrice;
  

  ServiceModel({
    required this.id,
    required this.providerId,
    required this.title,
    required this.category,
    required this.description,
    required this.price,
    this.unit = 'per hour',
    this.images,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
    this.tags,
    this.duration,
    this.minPrice,
    this.maxPrice,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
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
    
    return ServiceModel(
      id: json['id'] ?? '',
      providerId: json['providerId'] ?? '',
      title: json['title'] ?? '',
      category: json['category'] ?? '',
      description: json['description'] ?? '',
      price: json['price'] ?? 0,
      unit: json['unit'] ?? 'per hour',
      images: List<String>.from(json['images'] ?? []),
      isActive: json['isActive'] ?? true,
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: json['updatedAt'] != null 
          ? _parseDateTime(json['updatedAt']) 
          : null,
      tags: List<String>.from(json['tags'] ?? []),
      duration: json['duration'],
      minPrice: json['minPrice'],
      maxPrice: json['maxPrice'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'providerId': providerId,
      'title': title,
      'category': category,
      'description': description,
      'price': price,
      'unit': unit,
      'images': images ?? [],
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'tags': tags ?? [],
      'duration': duration,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
    };
  }

  String get formattedPrice => 'Rs $price${unit != null ? ' / $unit' : ''}';

  get ratingFormatted => null;
}