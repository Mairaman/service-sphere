import 'package:flutter/material.dart';
import 'package:service_sphere/utils/colors.dart';

class AIChatbotScreen extends StatefulWidget {
  const AIChatbotScreen({Key? key}) : super(key: key);

  @override
  _AIChatbotScreenState createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    // Add welcome message
    _addBotMessage(
      "Hello! I'm your Service Sphere assistant. I can help you find services, book appointments, or answer any questions. How can I help you today?",
    );
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': false,
        'timestamp': DateTime.now(),
        'type': 'text',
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
        'type': 'text',
      });
    });
    _scrollToBottom();
    _handleUserMessage(text);
  }

  void _handleUserMessage(String message) {
    setState(() {
      _isTyping = true;
    });

    // Simulate AI thinking
    Future.delayed(Duration(seconds: 1), () {
      final response = _generateAIResponse(message);
      _addBotMessage(response);
      setState(() {
        _isTyping = false;
      });
    });
  }

  String _generateAIResponse(String userMessage) {
    final message = userMessage.toLowerCase();

    // Service-related queries
    if (message.contains('plumb') || message.contains('pipe') || message.contains('water')) {
      return "I can help you find plumbers! 🚰\n\nWe have experienced plumbers for:\n• Pipe repairs\n• Tap installations\n• Drain cleaning\n• Water heater repair\n\nWould you like me to show you nearby plumbers?";
    }
    
    if (message.contains('electric') || message.contains('wiring') || message.contains('light')) {
      return "Looking for electricians? 💡\n\nOur verified electricians can help with:\n• Wiring installation\n• Switch repairs\n• Panel upgrades\n• Light fixture installation\n\nI can connect you with reliable electricians in your area.";
    }
    
    if (message.contains('clean') || message.contains('maid') || message.contains('house')) {
      return "Need cleaning services? 🧹\n\nWe offer:\n• Home deep cleaning\n• Regular housekeeping\n• Office cleaning\n• Carpet cleaning\n\nWould you like to see available cleaners near you?";
    }
    
    if (message.contains('tailor') || message.contains('stitch') || message.contains('dress')) {
      return "Fashion and tailoring services! 🧵\n\nOur tailors specialize in:\n• Dress making\n• Alterations\n• Embroidery work\n• Custom stitching\n\nI can help you find the perfect tailor for your needs.";
    }

    // Booking-related queries
    if (message.contains('book') || message.contains('appointment') || message.contains('schedule')) {
      return "To book a service:\n\n1. Search for the service you need\n2. Choose a provider with good ratings\n3. Select date and time\n4. Confirm booking\n\nWould you like me to help you find a specific service?";
    }

    if (message.contains('price') || message.contains('cost') || message.contains('rate')) {
      return "Service prices vary based on:\n\n• Service type and complexity\n• Provider experience\n• Duration required\n• Your location\n\nMost providers charge hourly rates (Rs 300-1000/hour). You can see exact prices when you select a provider.";
    }

    if (message.contains('urgent') || message.contains('emergency') || message.contains('quick')) {
      return "For urgent services 🚨\n\n1. Use the 'Immediate Service' option when booking\n2. Filter providers by 'Available Now'\n3. Look for providers with quick response times\n\nMany providers offer same-day service for emergencies.";
    }

    if (message.contains('verify') || message.contains('trust') || message.contains('safe')) {
      return "Your safety is our priority! ✅\n\nAll providers are:\n• CNIC verified\n• Background checked\n• Customer rated\n• Service Sphere approved\n\nYou can see verification badges on provider profiles and read reviews from other customers.";
    }

    if (message.contains('payment') || message.contains('pay') || message.contains('cash')) {
      return "We support cash payments for your convenience! 💵\n\nPayment process:\n• Book service through app\n• Pay cash directly to provider\n• Confirm payment in app\n• Rate your experience\n\nNo online payment required - simple and secure!";
    }

    if (message.contains('cancel') || message.contains('refund')) {
      return "Cancellation policy:\n\n• Free cancellation up to 2 hours before service\n• Contact provider directly for rescheduling\n• In case of issues, contact our support team\n\nYou can manage your bookings in the 'Bookings' section.";
    }

    // General help
    if (message.contains('hello') || message.contains('hi') || message.contains('hey')) {
      return "Hello! 👋 I'm here to help you find the best local services. You can ask me about:\n\n• Service categories\n• Booking process\n• Pricing\n• Provider verification\n• Urgent services\n\nWhat would you like to know?";
    }

    if (message.contains('thank') || message.contains('thanks')) {
      return "You're welcome! 😊 I'm glad I could help. If you have any more questions about Service Sphere, just ask!";
    }

    // Default response
    return "I understand you're looking for: \"$userMessage\"\n\nI can help you with:\n• Finding specific services\n• Booking appointments\n• Understanding pricing\n• Provider information\n• Urgent service needs\n\nCould you tell me more specifically what you're looking for?";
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

  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickActionChip('Find Plumbers', Icons.plumbing),
                _buildQuickActionChip('Electricians', Icons.electrical_services),
                _buildQuickActionChip('Cleaning Services', Icons.cleaning_services),
                _buildQuickActionChip('Tailoring', Icons.style),
                _buildQuickActionChip('Booking Help', Icons.help),
                _buildQuickActionChip('Pricing Info', Icons.attach_money),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionChip(String text, IconData icon) {
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(text),
      onPressed: () {
        Navigator.pop(context);
        _addUserMessage(text);
      },
      backgroundColor: AppColors.primaryVariant,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy, size: 18, color: AppColors.onPrimary),
            ),
            SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Service Assistant',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Online • 24/7 Support',
                  style: TextStyle(fontSize: 12, color: AppColors.onPrimary.withOpacity(0.8)),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline),
            onPressed: _showQuickActions,
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat Messages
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

          // Message Input
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: InputDecoration(
                              hintText: 'Ask about services, booking, or pricing...',
                              border: InputBorder.none,
                              hintStyle: TextStyle(color: AppColors.hint),
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.quickreply, color: AppColors.primary),
                          onPressed: _showQuickActions,
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: Icon(Icons.send, color: AppColors.onPrimary),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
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
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.smart_toy, size: 16, color: AppColors.onPrimary),
            ),
            SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isUser ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: isUser ? null : Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['text'],
                    style: TextStyle(
                      color: isUser ? AppColors.onPrimary : AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    _formatTime(message['timestamp']),
                    style: TextStyle(
                      fontSize: 10,
                      color: (isUser ? AppColors.onPrimary : AppColors.secondary).withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isUser) ...[
            SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person, size: 16, color: AppColors.primary),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.smart_toy, size: 16, color: AppColors.onPrimary),
          ),
          SizedBox(width: 8),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  margin: EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  margin: EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 8,
                  height: 8,
                  margin: EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}