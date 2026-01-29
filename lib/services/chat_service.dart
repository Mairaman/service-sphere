import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Collection references
  CollectionReference get _chatsRef => _firestore.collection(FirestorePaths.chats);
  CollectionReference get _usersRef => _firestore.collection(FirestorePaths.users);

  // Get or create chat between two users
  Future<ChatModel> getOrCreateChat({
    required String seekerId,
    required String providerId,
    String? seekerName,
    String? providerName,
    String? bookingId,
  }) async {
    try {
      // Try to find existing chat
      QuerySnapshot chatSnapshot = await _chatsRef
          .where('seekerId', isEqualTo: seekerId)
          .where('providerId', isEqualTo: providerId)
          .limit(1)
          .get();

      if (chatSnapshot.docs.isNotEmpty) {
        // Return existing chat
        return ChatModel.fromFirestore(chatSnapshot.docs.first);
      }

      // Get user details if not provided
      if (seekerName == null || providerName == null) {
        final seekerDoc = await _usersRef.doc(seekerId).get();
        final providerDoc = await _usersRef.doc(providerId).get();

        seekerName = seekerDoc.get('fullName') ?? 'Seeker';
        providerName = providerDoc.get('fullName') ?? 'Provider';
      }

      // Create new chat
      String chatId = _chatsRef.doc().id;

      ChatModel newChat = ChatModel(
        id: chatId,
        seekerId: seekerId,
        providerId: providerId,
        seekerName: seekerName!,
        providerName: providerName!,
        lastMessage: 'Chat started',
        lastMessageTime: DateTime.now(),
        unreadCount: 0,
        isSeekerOnline: false,
        isProviderOnline: false,
        createdAt: DateTime.now(),
        bookingId: bookingId,
      );

      await _chatsRef.doc(chatId).set(newChat.toJson());

      print('✅ New chat created: $chatId');
      return newChat;

    } on FirebaseException catch (e) {
      print('❌ Firebase error creating chat: ${e.code} - ${e.message}');
      throw Exception('Failed to create chat: ${e.message}');
    }
  }

  // Get user's chats (real-time stream)
  Stream<List<ChatModel>> getUserChats(String userId) {
    return _chatsRef
        .where('seekerId', isEqualTo: userId)
        .snapshots()
        .handleError((error) {
          print('❌ Error in chats stream: $error');
          throw error;
        })
        .map((snapshot) {
          final chats = snapshot.docs
              .map((doc) => ChatModel.fromFirestore(doc))
              .toList();
          // Sort by lastMessageTime in descending order (most recent first)
          chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return chats;
        });
  }

  // Get provider's chats
  Stream<List<ChatModel>> getProviderChats(String providerId) {
    return _chatsRef
        .where('providerId', isEqualTo: providerId)
        .snapshots()
        .map((snapshot) {
          final chats = snapshot.docs
              .map((doc) => ChatModel.fromFirestore(doc))
              .toList();
          // Sort by lastMessageTime in descending order (most recent first)
          chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return chats;
        });
  }

  // Send text message
  Future<MessageModel> sendTextMessage({
    required String chatId,
    required String receiverId,
    required String content,
    String? bookingId,
  }) async {
    try {
      if (_auth.currentUser == null) {
        throw Exception('User must be logged in to send messages');
      }

      // Check network connectivity before sending
      var connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        throw Exception('No internet connection. Message will be sent when online.');
      }

      String messageId = _firestore.collection(FirestorePaths.temp).doc().id;
      String senderId = _auth.currentUser!.uid;

      // Get sender name
      DocumentSnapshot senderDoc = await _usersRef.doc(senderId).get();
      String senderName = senderDoc.get('fullName') ?? 'User';

      // Create message
      MessageModel message = MessageModel(
        id: messageId,
        chatId: chatId,
        senderId: senderId,
        receiverId: receiverId,
        senderName: senderName,
        type: MessageType.text,
        content: content,
        sentTime: DateTime.now(),
        bookingId: bookingId,
      );

      // Save message to Firestore
        await _firestore
          .collection(FirestorePaths.chats)
          .doc(chatId)
          .collection(FirestorePaths.messages)
          .doc(messageId)
          .set(message.toJson());

      // Update chat last message
      await _updateChatLastMessage(chatId, content, receiverId);

      print('✅ Message sent: $messageId');
      return message;

    } on FirebaseException catch (e) {
      print('❌ Firebase error sending message: ${e.code} - ${e.message}');
      throw Exception('Failed to send message: ${e.message}');
    }
  }

  // Send image message
  Future<MessageModel> sendImageMessage({
    required String chatId,
    required String receiverId,
    required File imageFile,
  }) async {
    try {
      if (_auth.currentUser == null) {
        throw Exception('User must be logged in to send messages');
      }

      // Upload image to Firebase Storage
      String imageName = 'chat_${chatId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference storageRef = _storage
          .ref()
          .child('chat_images')
          .child(chatId)
          .child(imageName);

      await storageRef.putFile(imageFile);
      String imageUrl = await storageRef.getDownloadURL();

      String messageId = _firestore.collection(FirestorePaths.temp).doc().id;
      String senderId = _auth.currentUser!.uid;

      // Get sender name
      DocumentSnapshot senderDoc = await _usersRef.doc(senderId).get();
      String senderName = senderDoc.get('fullName') ?? 'User';

      // Create message
      MessageModel message = MessageModel(
        id: messageId,
        chatId: chatId,
        senderId: senderId,
        receiverId: receiverId,
        senderName: senderName,
        type: MessageType.image,
        content: '📷 Image',
        imageUrl: imageUrl,
        sentTime: DateTime.now(),
      );

      // Save message to Firestore
        await _firestore
          .collection(FirestorePaths.chats)
          .doc(chatId)
          .collection(FirestorePaths.messages)
          .doc(messageId)
          .set(message.toJson());

      // Update chat last message
      await _updateChatLastMessage(chatId, '📷 Image', receiverId);

      print('✅ Image message sent: $messageId');
      return message;

    } on FirebaseException catch (e) {
      print('❌ Firebase error sending image: ${e.code} - ${e.message}');
      throw Exception('Failed to send image: ${e.message}');
    }
  }

  // Get messages for a chat (real-time stream)
  Stream<List<MessageModel>> getChatMessages(String chatId) {
    return _firestore
      .collection(FirestorePaths.chats)
      .doc(chatId)
      .collection(FirestorePaths.messages)
        .snapshots()
        .handleError((error) {
          print('❌ Error in messages stream: $error');
          throw error;
        })
        .map((snapshot) {
          final messages = snapshot.docs
              .map((doc) => MessageModel.fromFirestore(doc))
              .toList();
          // Sort by sentTime in ascending order (oldest first)
          messages.sort((a, b) => a.sentTime.compareTo(b.sentTime));
          return messages;
        });
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatId, String readerId) async {
    try {
      // Get unread messages sent to reader
        QuerySnapshot unreadMessages = await _firestore
          .collection(FirestorePaths.chats)
          .doc(chatId)
          .collection(FirestorePaths.messages)
          .where('receiverId', isEqualTo: readerId)
          .where('readTime', isNull: true)
          .get();

      // Update each message
      for (var doc in unreadMessages.docs) {
        await doc.reference.update({
          'readTime': Timestamp.now(),
        });
      }

      // Reset chat unread count to 0
      await _chatsRef.doc(chatId).update({
        'unreadCount': 0,
      });

      print('✅ Messages marked as read in chat: $chatId');

    } on FirebaseException catch (e) {
      print('❌ Firebase error marking as read: ${e.code} - ${e.message}');
      // Don't throw - this is non-critical
    }
  }

  // Mark message as delivered
  Future<void> markMessageAsDelivered(String chatId, String messageId) async {
    try {
      await _firestore
          .collection(FirestorePaths.chats)
          .doc(chatId)
          .collection(FirestorePaths.messages)
          .doc(messageId)
          .update({
            'deliveredTime': Timestamp.now(),
          });
    } catch (e) {
      print('⚠️ Error marking as delivered: $e');
    }
  }

  // Update user online status
  Future<void> updateUserOnlineStatus(String userId, bool isOnline) async {
    try {
      // Update in all chats where user is seeker
      QuerySnapshot seekerChats = await _chatsRef
          .where('seekerId', isEqualTo: userId)
          .get();

      for (var doc in seekerChats.docs) {
        await doc.reference.update({
          'isSeekerOnline': isOnline,
          'updatedAt': Timestamp.now(),
        });
      }

      // Update in all chats where user is provider
      QuerySnapshot providerChats = await _chatsRef
          .where('providerId', isEqualTo: userId)
          .get();

      for (var doc in providerChats.docs) {
        await doc.reference.update({
          'isProviderOnline': isOnline,
          'updatedAt': Timestamp.now(),
        });
      }

      // Update user document
      await _usersRef.doc(userId).update({
        'isOnline': isOnline,
        'lastSeen': Timestamp.now(),
      });

      print('✅ User online status updated: $userId = $isOnline');

    } catch (e) {
      print('⚠️ Error updating online status: $e');
    }
  }

  // Delete message
  Future<void> deleteMessage(String chatId, String messageId) async {
    try {
      await _firestore
          .collection(FirestorePaths.chats)
          .doc(chatId)
          .collection(FirestorePaths.messages)
          .doc(messageId)
          .update({
            'isDeleted': true,
            'content': 'This message was deleted',
          });
    } on FirebaseException catch (e) {
      print('❌ Firebase error deleting message: ${e.code} - ${e.message}');
      throw Exception('Failed to delete message: ${e.message}');
    }
  }

  // Edit message
  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String newContent,
  }) async {
    try {
      await _firestore
          .collection(FirestorePaths.chats)
          .doc(chatId)
          .collection(FirestorePaths.messages)
          .doc(messageId)
          .update({
            'content': newContent,
            'isEdited': true,
            'editedAt': Timestamp.now(),
          });
    } on FirebaseException catch (e) {
      print('❌ Firebase error editing message: ${e.code} - ${e.message}');
      throw Exception('Failed to edit message: ${e.message}');
    }
  }

  // Helper: Update chat last message
  Future<void> _updateChatLastMessage(
    String chatId,
    String message,
    String receiverId,
  ) async {
    try {
      final updateData = {
        'lastMessage': message,
        'lastMessageTime': Timestamp.now(),
        'updatedAt': Timestamp.now(),
        'unreadCount': FieldValue.increment(1), // Atomic increment
      };

      await _chatsRef.doc(chatId).update(updateData);

    } catch (e) {
      print('⚠️ Error updating chat last message: $e');
    }
  }

  // Get chat by ID
  Future<ChatModel> getChatById(String chatId) async {
    try {
      DocumentSnapshot doc = await _chatsRef.doc(chatId).get();

      if (!doc.exists) {
        throw Exception('Chat not found');
      }

      return ChatModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      print('❌ Firebase error getting chat: ${e.code} - ${e.message}');
      throw Exception('Failed to get chat: ${e.message}');
    }
  }

  // Search chats
  Future<List<ChatModel>> searchChats(String userId, String query) async {
    try {
      // Search in seeker chats
      QuerySnapshot seekerChats = await _chatsRef
          .where('seekerId', isEqualTo: userId)
          .where('providerName', isGreaterThanOrEqualTo: query)
          .where('providerName', isLessThan: query + 'z')
          .get();

      // Search in provider chats
      QuerySnapshot providerChats = await _chatsRef
          .where('providerId', isEqualTo: userId)
          .where('seekerName', isGreaterThanOrEqualTo: query)
          .where('seekerName', isLessThan: query + 'z')
          .get();

      List<ChatModel> results = [];

      results.addAll(seekerChats.docs.map((doc) => ChatModel.fromFirestore(doc)));
      results.addAll(providerChats.docs.map((doc) => ChatModel.fromFirestore(doc)));

      return results;

    } on FirebaseException catch (e) {
      print('❌ Firebase error searching chats: ${e.code} - ${e.message}');
      throw Exception('Search failed: ${e.message}');
    }
  }
}