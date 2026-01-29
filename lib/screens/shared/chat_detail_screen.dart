import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/chat_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/models/chat_model.dart';
import 'package:service_sphere/models/message_model.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/bottom_nav_bar.dart';
import 'package:intl/intl.dart';

class ChatDetailScreen extends StatefulWidget {
  final Map<String, dynamic> provider;
  final String? chatId;

  const ChatDetailScreen({
    Key? key,
    required this.provider,
    this.chatId,
  }) : super(key: key);

  @override
  _ChatDetailScreenState createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  late TextEditingController _messageController;
  late ScrollController _scrollController;
  ChatModel? _currentChat;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _scrollController = ScrollController();
    _initializeChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    if (_currentChat != null) {
      Provider.of<ChatProvider>(context, listen: false)
          .stopListeningToChat(_currentChat!.id);
    }
    super.dispose();
  }

  Future<void> _initializeChat() async {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    try {
      // If chatId is provided, use the existing chat
      if (widget.chatId != null && widget.chatId!.isNotEmpty) {
        print('📌 Loading existing chat with ID: ${widget.chatId}');
        
        // Find the chat in the provider's chat list
        final existingChat = chatProvider.chats.firstWhere(
          (chat) => chat.id == widget.chatId,
          orElse: () => ChatModel(
            id: widget.chatId!,
            seekerId: '',
            providerId: '',
            seekerName: '',
            providerName: '',
            lastMessage: '',
            lastMessageTime: DateTime.now(),
            unreadCount: 0,
            isSeekerOnline: false,
            isProviderOnline: false,
            createdAt: DateTime.now(),
          ),
        );
        
        _currentChat = existingChat;
        
        // Listen to messages for this existing chat
        // IMPORTANT: Do this BEFORE marking as read to ensure messages are loaded
        chatProvider.listenToChatMessages(widget.chatId!);
        
        // Add a small delay to ensure subscription is active
        await Future.delayed(Duration(milliseconds: 100));
      } else {
        // Create a new chat if no chatId provided
        print('✨ Creating new chat with provider: ${widget.provider['name']}');
        
        _currentChat = await chatProvider.getOrCreateChat(
          providerId: widget.provider['id'] ?? 'provider-id',
          providerName: widget.provider['name'] ?? 'Provider',
          bookingId: widget.provider['bookingId'],
        );
      }

      // Mark messages as read
      if (_currentChat != null) {
        print('📖 Marking messages as read for chat: ${_currentChat!.id}');
        await chatProvider.markMessagesAsRead(_currentChat!.id);
      }

      // Scroll to bottom after messages load
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToBottom();
      });

    } catch (e) {
      print('❌ Error initializing chat: $e');
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || _currentChat == null) return;

    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    try {
      await chatProvider.sendTextMessage(
        chatId: _currentChat!.id,
        receiverId: _currentChat!.getOtherUserId(userProvider.currentUser?.id ?? ''),
        content: _messageController.text.trim(),
      );

      _messageController.clear();
      _scrollToBottom();

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to send message: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildMessageBubble(MessageModel message, bool isCurrentUser) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        mainAxisAlignment: isCurrentUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (!isCurrentUser)
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primaryVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.person, color: AppColors.primary, size: 18),
            ),
          Flexible(
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
              child: Column(
                crossAxisAlignment: isCurrentUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (!isCurrentUser)
                    Padding(
                      padding: EdgeInsets.only(left: 12, bottom: 4),
                      child: Text(
                        message.senderName,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: isCurrentUser
                          ? AppColors.primary
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: isCurrentUser
                          ? null
                          : Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.type == MessageType.image && message.imageUrl != null)
                          Column(
                            children: [
                              Container(
                                width: 200,
                                height: 150,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: DecorationImage(
                                    image: NetworkImage(message.imageUrl!),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              SizedBox(height: 8),
                            ],
                          ),
                        Text(
                          message.content,
                          style: TextStyle(
                            color: isCurrentUser
                                ? AppColors.onPrimary
                                : AppColors.onBackground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 4),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: isCurrentUser
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('HH:mm').format(message.sentTime),
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.secondary,
                          ),
                        ),
                        if (isCurrentUser) ...[
                          SizedBox(width: 4),
                          _buildMessageStatusIcon(message),
                        ],
                        if (message.isEdited) ...[
                          SizedBox(width: 4),
                          Text(
                            '(edited)',
                            style: TextStyle(
                              fontSize: 9,
                              color: AppColors.secondary,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageStatusIcon(MessageModel message) {
    if (message.readTime != null) {
      return Tooltip(
        message: 'Read at ${DateFormat('HH:mm').format(message.readTime!)}',
        child: Icon(Icons.done_all, size: 14, color: AppColors.primary),
      );
    } else if (message.deliveredTime != null) {
      return Tooltip(
        message: 'Delivered at ${DateFormat('HH:mm').format(message.deliveredTime!)}',
        child: Icon(Icons.done_all, size: 14, color: AppColors.secondary),
      );
    } else {
      return Tooltip(
        message: 'Sent',
        child: Icon(Icons.done, size: 14, color: AppColors.secondary),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final provider = widget.provider;

    final chatId = _currentChat?.id;
    final messages = chatId != null ? chatProvider.getMessages(chatId) : [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryVariant,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.person, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(provider['name'], style: TextStyle(fontSize: 16)),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: (_currentChat?.isProviderOnline ?? false) 
                            ? Colors.green 
                            : Colors.grey,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      (_currentChat?.isProviderOnline ?? false) 
                          ? 'Online' 
                          : 'Offline',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.call),
            onPressed: () {
              // Implement call functionality
            },
          ),
          IconButton(
            icon: Icon(Icons.more_vert),
            onPressed: () {
              _showChatOptions(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: chatProvider.isLoading && messages.isEmpty
                ? Center(child: CircularProgressIndicator())
                : messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 64,
                              color: AppColors.secondary,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No messages yet',
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              'Start the conversation!',
                              style: TextStyle(
                                color: AppColors.hint,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: EdgeInsets.all(8),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final isCurrentUser = message.senderId ==
                              (userProvider.currentUser?.id ?? '');
                          
                          return _buildMessageBubble(message, isCurrentUser);
                        },
                      ),
          ),

          // Message Input
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.add_circle_outline, color: AppColors.primary),
                  onPressed: () {
                    _showAttachmentOptions(context);
                  },
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: AppColors.hint),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.send, color: AppColors.primary),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 2),
    );
  }

  void _showAttachmentOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo, color: AppColors.primary),
              title: Text('Photo & Video Library'),
              onTap: () {
                Navigator.pop(context);
                // Implement image picker
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt, color: AppColors.primary),
              title: Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                // Implement camera
              },
            ),
            ListTile(
              leading: Icon(Icons.location_on, color: AppColors.primary),
              title: Text('Share Location'),
              onTap: () {
                Navigator.pop(context);
                // Implement location sharing
              },
            ),
            ListTile(
              leading: Icon(Icons.description, color: AppColors.primary),
              title: Text('Document'),
              onTap: () {
                Navigator.pop(context);
                // Implement document picker
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showChatOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.person, color: AppColors.primary),
              title: Text('View Profile'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to provider profile
              },
            ),
            ListTile(
              leading: Icon(Icons.block, color: Colors.red),
              title: Text('Block User'),
              onTap: () {
                Navigator.pop(context);
                _showBlockConfirmation(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.report, color: Colors.orange),
              title: Text('Report User'),
              onTap: () {
                Navigator.pop(context);
                // Implement report functionality
              },
            ),
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title: Text('Clear Chat'),
              onTap: () {
                Navigator.pop(context);
                _showClearChatConfirmation(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showBlockConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Block User'),
        content: Text('Are you sure you want to block this user?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement block functionality
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Block'),
          ),
        ],
      ),
    );
  }

  void _showClearChatConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Clear Chat'),
        content: Text('Are you sure you want to clear all messages?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement clear chat functionality
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Clear'),
          ),
        ],
      ),
    );
  }
}