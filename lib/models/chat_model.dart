import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  String id;
  String seekerId;
  String providerId;
  String seekerName;
  String providerName;
  String? seekerProfileImage;
  String? providerProfileImage;
  String lastMessage;
  DateTime lastMessageTime;
  int unreadCount;
  bool isSeekerOnline;
  bool isProviderOnline;
  DateTime createdAt;
  String? bookingId; // Associated booking

  ChatModel({
    required this.id,
    required this.seekerId,
    required this.providerId,
    required this.seekerName,
    required this.providerName,
    this.seekerProfileImage,
    this.providerProfileImage,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    this.isSeekerOnline = false,
    this.isProviderOnline = false,
    required this.createdAt,
    this.bookingId,
  });

  // Get chat title based on user type
  String getChatTitle(String currentUserId) {
    if (currentUserId == seekerId) {
      return providerName;
    } else {
      return seekerName;
    }
  }

  // Get other user's ID
  String getOtherUserId(String currentUserId) {
    if (currentUserId == seekerId) {
      return providerId;
    } else {
      return seekerId;
    }
  }

  // Get other user's name
  String getOtherUserName(String currentUserId) {
    if (currentUserId == seekerId) {
      return providerName;
    } else {
      return seekerName;
    }
  }

  // Get other user's profile image
  String? getOtherUserProfileImage(String currentUserId) {
    if (currentUserId == seekerId) {
      return providerProfileImage;
    } else {
      return seekerProfileImage;
    }
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'seekerId': seekerId,
      'providerId': providerId,
      'seekerName': seekerName,
      'providerName': providerName,
      'seekerProfileImage': seekerProfileImage,
      'providerProfileImage': providerProfileImage,
      'lastMessage': lastMessage,
      'lastMessageTime': Timestamp.fromDate(lastMessageTime),
      'unreadCount': unreadCount,
      'isSeekerOnline': isSeekerOnline,
      'isProviderOnline': isProviderOnline,
      'createdAt': Timestamp.fromDate(createdAt),
      'bookingId': bookingId,
      'updatedAt': Timestamp.now(),
    };
  }

  // Create from Firestore
  factory ChatModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return ChatModel(
      id: doc.id,
      seekerId: data['seekerId'] ?? '',
      providerId: data['providerId'] ?? '',
      seekerName: data['seekerName'] ?? 'Seeker',
      providerName: data['providerName'] ?? 'Provider',
      seekerProfileImage: data['seekerProfileImage'],
      providerProfileImage: data['providerProfileImage'],
      lastMessage: data['lastMessage'] ?? '',
      lastMessageTime: (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      unreadCount: data['unreadCount'] ?? 0,
      isSeekerOnline: data['isSeekerOnline'] ?? false,
      isProviderOnline: data['isProviderOnline'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      bookingId: data['bookingId'],
    );
  }
}