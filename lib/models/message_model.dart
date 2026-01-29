import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType {
  text,
  image,
  location,
  booking,
  system,
}

class MessageModel {
  String id;
  String chatId;
  String senderId;
  String receiverId;
  String senderName;
  MessageType type;
  String content;
  String? imageUrl;
  double? latitude;
  double? longitude;
  String? bookingId;
  DateTime sentTime;
  DateTime? deliveredTime;
  DateTime? readTime;
  bool isEdited;
  bool isDeleted;

  MessageModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.receiverId,
    required this.senderName,
    required this.type,
    required this.content,
    this.imageUrl,
    this.latitude,
    this.longitude,
    this.bookingId,
    required this.sentTime,
    this.deliveredTime,
    this.readTime,
    this.isEdited = false,
    this.isDeleted = false,
  });

  // Check if message is sent by current user
  bool isSentBy(String userId) => senderId == userId;

  // Get message status
  String get status {
    if (readTime != null) return 'read';
    if (deliveredTime != null) return 'delivered';
    return 'sent';
  }

  // Get formatted time
  String get formattedTime {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(Duration(days: 1));

    if (sentTime.year == today.year &&
        sentTime.month == today.month &&
        sentTime.day == today.day) {
      return 'Today, ${_formatTime(sentTime)}';
    } else if (sentTime.year == yesterday.year &&
        sentTime.month == yesterday.month &&
        sentTime.day == yesterday.day) {
      return 'Yesterday, ${_formatTime(sentTime)}';
    } else {
      return '${sentTime.day}/${sentTime.month}/${sentTime.year}, ${_formatTime(sentTime)}';
    }
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chatId': chatId,
      'senderId': senderId,
      'receiverId': receiverId,
      'senderName': senderName,
      'type': type.index,
      'content': content,
      'imageUrl': imageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'bookingId': bookingId,
      'sentTime': Timestamp.fromDate(sentTime),
      'deliveredTime': deliveredTime != null ? Timestamp.fromDate(deliveredTime!) : null,
      'readTime': readTime != null ? Timestamp.fromDate(readTime!) : null,
      'isEdited': isEdited,
      'isDeleted': isDeleted,
    };
  }

  // Create from Firestore
  factory MessageModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return MessageModel(
      id: doc.id,
      chatId: data['chatId'] ?? '',
      senderId: data['senderId'] ?? '',
      receiverId: data['receiverId'] ?? '',
      senderName: data['senderName'] ?? 'User',
      type: MessageType.values[data['type'] ?? 0],
      content: data['content'] ?? '',
      imageUrl: data['imageUrl'],
      latitude: data['latitude']?.toDouble(),
      longitude: data['longitude']?.toDouble(),
      bookingId: data['bookingId'],
      sentTime: (data['sentTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      deliveredTime: (data['deliveredTime'] as Timestamp?)?.toDate(),
      readTime: (data['readTime'] as Timestamp?)?.toDate(),
      isEdited: data['isEdited'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
    );
  }

  // Copy with for updates
  MessageModel copyWith({
    String? id,
    String? chatId,
    String? senderId,
    String? receiverId,
    String? senderName,
    MessageType? type,
    String? content,
    String? imageUrl,
    double? latitude,
    double? longitude,
    String? bookingId,
    DateTime? sentTime,
    DateTime? deliveredTime,
    DateTime? readTime,
    bool? isEdited,
    bool? isDeleted,
  }) {
    return MessageModel(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      senderName: senderName ?? this.senderName,
      type: type ?? this.type,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      bookingId: bookingId ?? this.bookingId,
      sentTime: sentTime ?? this.sentTime,
      deliveredTime: deliveredTime ?? this.deliveredTime,
      readTime: readTime ?? this.readTime,
      isEdited: isEdited ?? this.isEdited,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }
}