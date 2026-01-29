import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/services/provider_chatbot_service.dart';
import '../../utils/colors.dart';
import '../../models/booking_model.dart';
// Note: You might need to import provider booking details screen if you want deep linking

class ProviderAIChatbotScreen extends StatefulWidget {
  const ProviderAIChatbotScreen({Key? key}) : super(key: key);

  @override
  _ProviderAIChatbotScreenState createState() => _ProviderAIChatbotScreenState();
}

class _ProviderAIChatbotScreenState extends State<ProviderAIChatbotScreen> {
  final List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  
  final ProviderChatbotService _chatbotService = ProviderChatbotService();

  @override
  void initState() {
    super.initState();
    // Welcome message
    _addBotMessage(
      "Hello Partner! 👋 I'm here to help manage your business. Check your earnings, jobs, or get tips.",
       actions: [
          ProviderBotAction('My Earnings', 'check_earnings'),
          ProviderBotAction('Upcoming Jobs', 'check_jobs'),
        ],
    );
  }

  void _addBotMessage(String text, {ProviderBotResponseType type = ProviderBotResponseType.text, List<dynamic>? data, List<ProviderBotAction> actions = const []}) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': false,
        'timestamp': DateTime.now(),
        'type': type,
        'data': data,
        'actions': actions,
      });
    });
    _scrollToBottom();
  }

  void _addUserMessage(String text) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': true,
        'timestamp': DateTime.now(),
        'type': ProviderBotResponseType.text,
      });
    });
    _scrollToBottom();
    _handleUserMessage(text);
  }

  void _handleUserMessage(String message) {
    setState(() {
      _isTyping = true;
    });

    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final userId = userProvider.currentUser?.id ?? '';

    Future.delayed(Duration(seconds: 1), () async {
      try {
        final response = await _chatbotService.processMessage(userId, message);
        
        setState(() {
          _isTyping = false;
        });
        
        _addBotMessage(
          response.text,
          type: response.type,
          data: response.data,
          actions: response.actions,
        );
      } catch (e) {
        setState(() {
          _isTyping = false;
        });
        _addBotMessage("Sorry, I'm having trouble connecting to the business server.");
      }
    });
  }

  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    _addUserMessage(message);
    _messageController.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
              child: Icon(Icons.business_center, size: 18),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Business Assistant', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Provider Support', style: TextStyle(fontSize: 10, color: Colors.white70)),
              ],
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < _messages.length) {
                  return _buildMessageBubble(_messages[index]);
                } else {
                  return _buildTypingIndicator();
                }
              },
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: 'Ask about earnings, jobs...',
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          SizedBox(width: 8),
          CircleAvatar(
            backgroundColor: AppColors.primary,
            child: IconButton(
              icon: Icon(Icons.send, color: Colors.white, size: 18),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['isUser'] as bool;
    
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.secondary,
              child: Icon(Icons.smart_toy, size: 14, color: Colors.white),
            ),
            SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: isUser ? null : Border.all(color: AppColors.border),
                    boxShadow: [
                      if (!isUser) BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 2, offset: Offset(0, 1))
                    ],
                  ),
                  child: Text(
                    message['text'],
                    style: TextStyle(
                      color: isUser ? AppColors.onPrimary : AppColors.onBackground,
                    ),
                  ),
                ),
                
                // Job List Rendering
                if (!isUser && message['type'] == ProviderBotResponseType.jobList && message['data'] != null)
                  _buildJobList(message['data']),

                // Action Chips
                if (!isUser && message['actions'] != null && (message['actions'] as List).isNotEmpty)
                  _buildActionChips(message['actions']),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJobList(List<dynamic> jobs) {
    return Container(
      margin: EdgeInsets.only(top: 8),
      // Simple vertical list for jobs inside chat
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: jobs.map((job) {
          final booking = job as BookingModel;
          return Container(
            width: 220,
            margin: EdgeInsets.only(bottom: 8),
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.serviceType,
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 2),
                Text("Seeker: ${booking.seekerName}", style: TextStyle(fontSize: 12)),
                Text("${booking.formattedDate} @ ${booking.timeSlot}", style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildActionChips(List<dynamic> actions) {
    return Padding(
      padding: const EdgeInsets.only(top: 6.0),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: actions.map((action) {
          final botAction = action as ProviderBotAction;
          return ActionChip(
            label: Text(botAction.label, style: TextStyle(fontSize: 11)),
            onPressed: () => _handleUserActionClick(botAction),
            backgroundColor: Colors.white,
            side: BorderSide(color: AppColors.primary.withOpacity(0.5)),
          );
        }).toList(),
      ),
    );
  }

  void _handleUserActionClick(ProviderBotAction action) {
    setState(() {
      _messages.add({
        'text': action.label,
        'isUser': true,
        'timestamp': DateTime.now(),
        'type': ProviderBotResponseType.text,
      });
    });
    _handleUserMessage(action.actionCode);
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 40),
      child: Text('Typing...', style: TextStyle(fontSize: 10, color: Colors.grey)),
    );
  }
}
