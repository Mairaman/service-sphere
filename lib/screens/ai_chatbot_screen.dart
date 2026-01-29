import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../providers/user_provider.dart';
import '../utils/colors.dart';
import '../../services/improved_chatbot_service.dart';
import '../../widgets/language_selector_widget.dart';

class AIChatbotScreen extends StatefulWidget {
  const AIChatbotScreen({Key? key}) : super(key: key);

  @override
  _AIChatbotScreenState createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late ImprovedChatbotService _chatbotService;
  bool _isTyping = false;
  List<String> _quickReplies = [];
  late String _userId;

  @override
  void initState() {
    super.initState();
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = userProvider.currentUser;
    _userId = user?.id ?? 'anonymous_${DateTime.now().millisecondsSinceEpoch}';
    
    _chatbotService = ImprovedChatbotService();
    
    // Add welcome message
    _addBotMessage(
      'ai_assistant.welcome_message'.tr(),
    );
    _loadInitialQuickReplies();
  }

  Future<void> _loadInitialQuickReplies() async {
    setState(() {
      _quickReplies = [
        'ai_assistant.find_plumbers_nearby'.tr(),
        'ai_assistant.how_to_book'.tr(),
        'ai_assistant.payment_methods'.tr(),
        'ai_assistant.available_services'.tr(),
      ];
    });
  }

  void _addBotMessage(String text, {bool isStreaming = false, Map<String, dynamic>? data}) {
    setState(() {
      _messages.add({
        'text': text,
        'isUser': false,
        'timestamp': DateTime.now(),
        'type': 'text',
        'isStreaming': isStreaming,
        'data': data,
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

  Future<void> _handleUserMessage(String message) async {
    setState(() {
      _isTyping = true;
    });

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final user = userProvider.currentUser;

      print('[AI Chat] Processing message: $message');
      
      // Get structured response
      final response = await _chatbotService.processMessage(
        message,
        user: user,
      );

      print('[AI Chat] Response type: ${response['type']}, Providers count: ${(response['providers'] as List?)?.length ?? 0}');

      if (mounted) {
        _handleStructuredResponse(response);
        setState(() {
          _isTyping = false;
          _updateQuickReplies();
        });
        _scrollToBottom();
      }
    } catch (e) {
      print('Error handling user message: $e');
      if (mounted) {
        setState(() {
          _isTyping = false;
        });
      }
      _addBotMessage('ai_assistant.error_try_again'.tr());
    }
  }

  /// Handle structured response based on type
  void _handleStructuredResponse(Map<String, dynamic> response) {
    final type = response['type'];
    final message = response['message'] as String? ?? '';

    switch (type) {
      case 'providers':
        _addProviderResponse(message, response);
        break;
      case 'booking_flow':
        _addBookingFlowResponse(message, response);
        break;
      case 'payment_info':
        _addPaymentInfoResponse(message, response);
        break;
      default:
        _addBotMessage(message, data: response);
    }
  }

  /// Add provider cards response
  void _addProviderResponse(String message, Map<String, dynamic> response) {
    final providers = response['providers'] as List? ?? [];
    final category = response['category'] as String? ?? 'service';
    
    print('[Provider Response] Category: $category, Found ${providers.length} providers');
    
    setState(() {
      _messages.add({
        'text': providers.isEmpty 
            ? 'Sorry, I couldn\'t find any $category providers available right now. Please try again later or search for a different service.'
            : message,
        'isUser': false,
        'timestamp': DateTime.now(),
        'type': 'providers',
        'category': category,
        'providers': providers,
      });
    });
  }

  /// Add booking flow response
  void _addBookingFlowResponse(String message, Map<String, dynamic> response) {
    setState(() {
      _messages.add({
        'text': message,
        'isUser': false,
        'timestamp': DateTime.now(),
        'type': 'booking_flow',
        'steps': response['steps'] ?? [],
      });
    });
  }

  /// Add payment info response
  void _addPaymentInfoResponse(String message, Map<String, dynamic> response) {
    setState(() {
      _messages.add({
        'text': message,
        'isUser': false,
        'timestamp': DateTime.now(),
        'type': 'payment_info',
        'paymentMethods': response['paymentMethods'] ?? [],
        'isOnlinePaymentAvailable': response['isOnlinePaymentAvailable'] ?? false,
      });
    });
  }

  void _updateQuickReplies() {
    _quickReplies = [
      'ai_assistant.find_plumbers_nearby'.tr(),
      'ai_assistant.how_to_book'.tr(),
      'ai_assistant.payment_methods'.tr(),
      'ai_assistant.available_services'.tr(),
    ];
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
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ai_assistant.popular_questions'.tr(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickActionChip('ai_assistant.find_plumbers_nearby'.tr(), 'ai_assistant.find_plumbers_nearby'.tr()),
                _buildQuickActionChip('ai_assistant.show_electricians'.tr(), 'ai_assistant.show_electricians'.tr()),
                _buildQuickActionChip('ai_assistant.find_cleaning'.tr(), 'ai_assistant.find_cleaning'.tr()),
                _buildQuickActionChip('ai_assistant.find_tailors_nearby'.tr(), 'ai_assistant.find_tailors_nearby'.tr()),
                _buildQuickActionChip('ai_assistant.how_book_service'.tr(), 'ai_assistant.how_book_service'.tr()),
                _buildQuickActionChip('ai_assistant.typical_prices'.tr(), 'ai_assistant.typical_prices'.tr()),
                _buildQuickActionChip('ai_assistant.what_payment_methods'.tr(), 'ai_assistant.what_payment_methods'.tr()),
                _buildQuickActionChip('ai_assistant.what_services_offer'.tr(), 'ai_assistant.what_services_offer'.tr()),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionChip(String label, String action) {
    return ActionChip(
      label: Text(label, style: const TextStyle(color: Colors.white)),
      onPressed: () {
        Navigator.pop(context);
        _addUserMessage(action);
      },
      backgroundColor: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.3),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Icon(
                Icons.smart_toy,
                size: 24,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ai_assistant.title'.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'ai_assistant.online_ready'.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onPrimary.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          LanguageToggleButton(showText: true),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () => _showQuickActions(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Chat Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),

          // Quick Replies
          if (_quickReplies.isNotEmpty && !_isTyping)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.surface,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _quickReplies
                      .map((reply) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ElevatedButton(
                              onPressed: () => _addUserMessage(reply),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                              ),
                              child: Text(
                                reply,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ),
            ),

          // Message Input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border),
              ),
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
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: InputDecoration(
                              hintText: 'ai_assistant.ask_anything'.tr(),
                              border: InputBorder.none,
                              hintStyle: TextStyle(color: AppColors.hint),
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.help_outline, color: AppColors.primary),
                          onPressed: _showQuickActions,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: Icon(
                      _isTyping ? Icons.hourglass_empty : Icons.send,
                      color: AppColors.onPrimary,
                    ),
                    onPressed: _isTyping ? null : _sendMessage,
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
    final messageType = message['type'] as String?;

    if (isUser) {
      return _buildUserMessageBubble(message);
    }

    // Bot messages - different types
    switch (messageType) {
      case 'providers':
        return _buildProviderCardsMessage(message);
      case 'booking_flow':
        return _buildBookingFlowMessage(message);
      case 'payment_info':
        return _buildPaymentInfoMessage(message);
      default:
        return _buildTextMessageBubble(message);
    }
  }

  Widget _buildUserMessageBubble(Map<String, dynamic> message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['text'] ?? '',
                    style: TextStyle(
                      color: AppColors.onPrimary,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _formatTime(message['timestamp']),
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.onPrimary.withOpacity(0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(
              Icons.person,
              size: 20,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextMessageBubble(Map<String, dynamic> message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Icon(
              Icons.smart_toy,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['text'] ?? '',
                    style: TextStyle(
                      color: AppColors.onBackground,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _formatTime(message['timestamp']),
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.secondary.withOpacity(0.7),
                      ),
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

  /// Build provider cards message
  Widget _buildProviderCardsMessage(Map<String, dynamic> message) {
    final providers = (message['providers'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bot header + message
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.smart_toy, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    message['text'] ?? '',
                    style: TextStyle(
                      color: AppColors.onBackground,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Provider cards
          if (providers.isNotEmpty)
            Container(
              height: 240,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: providers.length,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, index) {
                  return _buildProviderCard(providers[index]);
                },
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'ai_assistant.no_providers_found'.tr(),
                style: TextStyle(color: AppColors.secondary),
              ),
            ),
        ],
      ),
    );
  }

  /// Build individual provider card
  Widget _buildProviderCard(Map<String, dynamic> provider) {
    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Profile picture
          Container(
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(11),
                topRight: Radius.circular(11),
              ),
            ),
            child: provider['profilePicture'] != null && provider['profilePicture'].toString().isNotEmpty
                ? Image.network(
                    provider['profilePicture'],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.person,
                      size: 50,
                      color: AppColors.primary,
                    ),
                  )
                : Icon(Icons.person, size: 50, color: AppColors.primary),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Name
                  Text(
                    provider['name'] ?? 'Unknown',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Rating
                  Row(
                    children: [
                      Icon(Icons.star, size: 14, color: Colors.amber),
                      const SizedBox(width: 4),
                      Text(
                        '${provider['rating']?.toStringAsFixed(1) ?? '0.0'}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${provider['totalJobs'] ?? 0})',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Address
                  Text(
                    provider['address'] ?? 'Location',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  // View button
                  SizedBox(
                    width: double.infinity,
                    height: 32,
                    child: ElevatedButton(
                      onPressed: () {
                        // TODO: Navigate to provider profile
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                      ),
                      child: Text(
                        'provider.view_profile'.tr(),
                        style: const TextStyle(fontSize: 12, color: Colors.white),
                      ),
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

  /// Build booking flow message
  Widget _buildBookingFlowMessage(Map<String, dynamic> message) {
    final steps = (message['steps'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bot header + message
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.smart_toy, size: 20, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    message['text'] ?? '',
                    style: TextStyle(
                      color: AppColors.onBackground,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Steps
          ...steps.asMap().entries.map((entry) {
            final step = entry.value;
            return Padding(
              padding: const EdgeInsets.only(left: 44, bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border.withOpacity(0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step['step'] ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step['description'] ?? '',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  /// Build payment info message
  Widget _buildPaymentInfoMessage(Map<String, dynamic> message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.smart_toy, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message['text'] ?? '',
                    style: TextStyle(
                      color: AppColors.onBackground,
                      fontSize: 13,
                      height: 1.5,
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

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
