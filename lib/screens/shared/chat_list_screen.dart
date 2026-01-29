import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/providers/chat_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/models/chat_model.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/bottom_nav_bar.dart';
import 'package:service_sphere/widgets/language_selector_widget.dart';
import 'package:service_sphere/screens/ai_chatbot_screen.dart';
import 'package:service_sphere/screens/provider/provider_ai_chatbot_screen.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatefulWidget {
  final bool isProviderView;

  const ChatListScreen({
    Key? key,
    this.isProviderView = false,
  }) : super(key: key);

  @override
  _ChatListScreenState createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  @override
  void initState() {
    super.initState();
    _loadRealChats();
    print('✅ ChatListScreen initialized - isProviderView: ${widget.isProviderView}');
  }

  void _loadRealChats() {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    chatProvider.loadUserChats(isProvider: widget.isProviderView);
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = Provider.of<ChatProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('chat.title'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadRealChats,
          ),
          LanguageToggleButton(showText: true),
        ],
      ),
      body: _buildContent(chatProvider, userProvider),
      bottomNavigationBar: BottomNavBar(currentIndex: 2),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => widget.isProviderView 
                      ? const ProviderAIChatbotScreen() 
                      : const AIChatbotScreen(),
                ),
              );
            },
            backgroundColor: widget.isProviderView ? Colors.purple : AppColors.primary,
            child: Icon(Icons.smart_toy),
            heroTag: 'ai_assistant',
            tooltip: 'AI Assistant',
          ),
          SizedBox(height: 8),
          FloatingActionButton(
            onPressed: () {
              // Navigate to provider list to start new chat
            },
            backgroundColor: AppColors.primary,
            child: Icon(Icons.chat),
            heroTag: 'new_chat',
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ChatProvider chatProvider, UserProvider userProvider) {
    // If there's an error
    if (chatProvider.error != null) {
      return _buildErrorState(chatProvider.error!);
    }
    
    // If loading and no chats
    if (chatProvider.isLoading && chatProvider.chats.isEmpty) {
      return _buildLoadingState();
    }
    
    // If no chats
    if (chatProvider.chats.isEmpty) {
      return _buildEmptyState();
    }
    
    // If we have chats
    return _buildChatsList(chatProvider, userProvider);
  }

  Widget _buildLoadingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(),
        SizedBox(height: 16),
        Text('chat.loading_chats'.tr(), style: TextStyle(color: AppColors.secondary)),
        SizedBox(height: 8),
        Text('chat.loading_might_take_moment'.tr(), style: TextStyle(fontSize: 12, color: AppColors.hint)),
        SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            _loadRealChats();
          },
          child: Text('chat.retry_loading'.tr()),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.chat_bubble_outline,
          size: 64,
          color: AppColors.secondary,
        ),
        SizedBox(height: 16),
        Text(
          'chat.no_chats_yet'.tr(),
          style: TextStyle(
            fontSize: 18,
            color: AppColors.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'chat.try_add_test_chat'.tr(),
          style: TextStyle(
            color: AppColors.hint,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 24),
        ElevatedButton(
          onPressed: () {
            _addTestChat(Provider.of<ChatProvider>(context, listen: false));
          },
          child: Text('chat.add_test_chat'.tr()),
        ),
      ],
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, color: Colors.red, size: 64),
            SizedBox(height: 16),
            Text(
              'chat.error_loading_chats'.tr(),
              style: TextStyle(
                fontSize: 18,
                color: AppColors.onBackground,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              error,
              style: TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadRealChats,
              child: Text('chat.try_again'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatsList(ChatProvider chatProvider, UserProvider userProvider) {
    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: chatProvider.chats.length,
      itemBuilder: (context, index) {
        final chat = chatProvider.chats[index];
        final currentUserId = userProvider.currentUser?.id ?? 'test-user';
        
        return Card(
          margin: EdgeInsets.only(bottom: 12),
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.all(16),
            leading: Stack(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Icon(
                    Icons.person,
                    color: AppColors.primary,
                  ),
                ),
                if (chat.getOtherUserId(currentUserId) == chat.providerId 
                    ? chat.isProviderOnline 
                    : chat.isSeekerOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.background,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            title: Row(
              children: [
                Text(
                  chat.getOtherUserName(currentUserId),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onBackground,
                  ),
                ),
                SizedBox(width: 8),
                if (chat.unreadCount > 0)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      chat.unreadCount.toString(),
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 4),
                Text(
                  chat.lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.onBackground,
                  ),
                ),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _formatTime(chat.lastMessageTime),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.hint,
                  ),
                ),
                SizedBox(height: 4),
                if (chat.unreadCount > 0)
                  Icon(
                    Icons.mark_chat_unread,
                    color: AppColors.primary,
                    size: 16,
                  ),
              ],
            ),
            onTap: () {
              print('📱 Tapped chat: ${chat.id}');
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ChatDetailScreen(
                    provider: {
                      'id': widget.isProviderView ? chat.seekerId : chat.providerId,
                      'name': widget.isProviderView ? chat.seekerName : chat.providerName,
                    },
                    chatId: chat.id,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(Duration(days: 1));

    if (time.year == today.year &&
        time.month == today.month &&
        time.day == today.day) {
      return 'chat.today'.tr();
    } else if (time.year == yesterday.year &&
        time.month == yesterday.month &&
        time.day == yesterday.day) {
      return 'chat.yesterday'.tr();
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  void _addTestChat(ChatProvider chatProvider) {
    print('➕ Adding test chat...');
    
    // Create a test chat
    final testChat = ChatModel(
      id: 'test-${DateTime.now().millisecondsSinceEpoch}',
      seekerId: 'seeker-test',
      providerId: 'provider-test',
      seekerName: 'Test Seeker',
      providerName: 'Test Provider',
      lastMessage: 'This is a test message added at ${DateTime.now()}',
      lastMessageTime: DateTime.now(),
      unreadCount: 1,
      isSeekerOnline: true,
      isProviderOnline: false,
      createdAt: DateTime.now(),
    );

    // Add to provider's chats list
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('chat.added_test_chat'.tr()),
        backgroundColor: Colors.green,
      ),
    );
    
    print('✅ Added test chat: ${testChat.id}');
  }

  void _showDebugInfo(BuildContext context, ChatProvider chatProvider, UserProvider userProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Debug Information'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Chat Provider:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('• isLoading: ${chatProvider.isLoading}'),
              Text('• chats.length: ${chatProvider.chats.length}'),
              Text('• error: ${chatProvider.error ?? "None"}'),
              SizedBox(height: 16),
              Text('User Provider:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('• currentUser: ${userProvider.currentUser?.id ?? "None"}'),
              Text('• currentUser type: ${userProvider.currentUser?.userType ?? "None"}'),
              SizedBox(height: 16),
              Text('Screen Info:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('• isProviderView: ${widget.isProviderView}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _loadRealChats();
            },
            child: Text('Force Reload'),
          ),
        ],
      ),
    );
  }
}