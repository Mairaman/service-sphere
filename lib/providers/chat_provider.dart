import 'dart:async';

import 'package:flutter/material.dart';
import 'package:service_sphere/models/chat_model.dart';
import 'package:service_sphere/models/message_model.dart';
import 'package:service_sphere/services/chat_service.dart';
import 'package:service_sphere/utils/firebase_helper.dart';

class ChatProvider extends ChangeNotifier {
  final ChatService _chatService = ChatService();
  
  List<ChatModel> _chats = [];
  Map<String, List<MessageModel>> _messages = {}; // chatId -> messages
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _chatsSubscription;
  Map<String, StreamSubscription> _messageSubscriptions = {};

  List<ChatModel> get chats => _chats;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Get messages for a specific chat
  List<MessageModel> getMessages(String chatId) {
    return _messages[chatId] ?? [];
  }

  // Load user's chats with real-time updates
  Future<void> loadUserChats({bool isProvider = false}) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Get current user ID
      String? userId = FirebaseHelper.currentUserId;
      if (userId == null) {
        throw Exception('User not logged in');
      }

      // Cancel existing subscription
      await _chatsSubscription?.cancel();

      // Subscribe to real-time chat updates
      _chatsSubscription = (isProvider
          ? _chatService.getProviderChats(userId)
          : _chatService.getUserChats(userId)
      ).listen(
        (List<ChatModel> updatedChats) {
          _chats = updatedChats;
          notifyListeners();
        },
        onError: (error) {
          _error = 'Failed to load chats: $error';
          notifyListeners();
        },
      );

      // Update user online status
      await _chatService.updateUserOnlineStatus(userId, true);

    } catch (e) {
      _error = 'Failed to load chats: $e';
      print('❌ Error loading chats: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get or create chat
  Future<ChatModel> getOrCreateChat({
    required String providerId,
    String? providerName,
    String? seekerId,
    String? seekerName,
    String? bookingId,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Get current user
      String? currentUserId = FirebaseHelper.currentUserId;
      if (currentUserId == null) {
        throw Exception('User not logged in');
      }

      // Create chat as seeker (current user is seeker)
      final chat = await _chatService.getOrCreateChat(
        seekerId: currentUserId,
        providerId: providerId,
        seekerName: null,
        providerName: providerName,
        bookingId: bookingId,
      );

      // Listen to messages for this chat
      _listenToChatMessages(chat.id);

      return chat;

    } catch (e) {
      _error = 'Failed to create chat: $e';
      print('❌ Error creating chat: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Send text message
  Future<MessageModel> sendTextMessage({
    required String chatId,
    required String receiverId,
    required String content,
    String? bookingId,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final message = await _chatService.sendTextMessage(
        chatId: chatId,
        receiverId: receiverId,
        content: content,
        bookingId: bookingId,
      );

      // Add message to local state
      if (!_messages.containsKey(chatId)) {
        _messages[chatId] = [];
      }
      _messages[chatId]!.add(message);
      
      notifyListeners();

      return message;

    } catch (e) {
      _error = 'Failed to send message: $e';
      print('❌ Error sending message: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Send image message
  Future<MessageModel> sendImageMessage({
    required String chatId,
    required String receiverId,
    required String imagePath,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      // You'll need to convert imagePath to File
      // For now, we'll send as text
      return await sendTextMessage(
        chatId: chatId,
        receiverId: receiverId,
        content: '📷 [Image]',
      );

    } catch (e) {
      _error = 'Failed to send image: $e';
      print('❌ Error sending image: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String chatId) async {
    try {
      String? userId = FirebaseHelper.currentUserId;
      if (userId == null) return;

      await _chatService.markMessagesAsRead(chatId, userId);

      // Update local chat unread count
      final chatIndex = _chats.indexWhere((c) => c.id == chatId);
      if (chatIndex != -1) {
        _chats[chatIndex].unreadCount = 0;
        notifyListeners();
      }

    } catch (e) {
      print('⚠️ Error marking messages as read: $e');
    }
  }

  // Delete message
  Future<void> deleteMessage(String chatId, String messageId) async {
    try {
      await _chatService.deleteMessage(chatId, messageId);

      // Update local state
      if (_messages.containsKey(chatId)) {
        final messageIndex = _messages[chatId]!.indexWhere((m) => m.id == messageId);
        if (messageIndex != -1) {
          _messages[chatId]![messageIndex] = _messages[chatId]![messageIndex].copyWith(
            isDeleted: true,
            content: 'This message was deleted',
          );
          notifyListeners();
        }
      }

    } catch (e) {
      _error = 'Failed to delete message: $e';
      print('❌ Error deleting message: $e');
      rethrow;
    }
  }

  // Edit message
  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String newContent,
  }) async {
    try {
      await _chatService.editMessage(
        chatId: chatId,
        messageId: messageId,
        newContent: newContent,
      );

      // Update local state
      if (_messages.containsKey(chatId)) {
        final messageIndex = _messages[chatId]!.indexWhere((m) => m.id == messageId);
        if (messageIndex != -1) {
          _messages[chatId]![messageIndex] = _messages[chatId]![messageIndex].copyWith(
            content: newContent,
            isEdited: true,
          );
          notifyListeners();
        }
      }

    } catch (e) {
      _error = 'Failed to edit message: $e';
      print('❌ Error editing message: $e');
      rethrow;
    }
  }

  // Listen to messages for a specific chat
  void _listenToChatMessages(String chatId) {
    // Cancel existing subscription for this chat
    _messageSubscriptions[chatId]?.cancel();

    print('🔔 Starting to listen for messages in chat: $chatId');
    
    // Create new subscription
    _messageSubscriptions[chatId] = _chatService
        .getChatMessages(chatId)
        .listen(
          (List<MessageModel> updatedMessages) {
            print('📨 Received ${updatedMessages.length} messages for chat $chatId');
            _messages[chatId] = updatedMessages;
            notifyListeners();
          },
          onError: (error) {
            print('❌ Error in messages stream for chat $chatId: $error');
          },
        );
  }

  // Public method to listen to chat messages
  void listenToChatMessages(String chatId) {
    _listenToChatMessages(chatId);
  }

  // Stop listening to chat messages
  void stopListeningToChat(String chatId) {
    _messageSubscriptions[chatId]?.cancel();
    _messageSubscriptions.remove(chatId);
  }

  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Update user online status when app closes
  Future<void> updateOfflineStatus() async {
    try {
      String? userId = FirebaseHelper.currentUserId;
      if (userId != null) {
        await _chatService.updateUserOnlineStatus(userId, false);
      }
    } catch (e) {
      print('⚠️ Error updating offline status: $e');
    }
  }

  // Dispose method
  @override
  void dispose() {
    _chatsSubscription?.cancel();
    _messageSubscriptions.values.forEach((sub) => sub.cancel());
    updateOfflineStatus();
    super.dispose();
  }
}