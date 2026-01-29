import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/user_model.dart';

class AdvancedChatbotService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Conversation context
  final Map<String, List<Map<String, dynamic>>> _conversationHistory = {};
  final Map<String, Map<String, dynamic>> _userContext = {};

  // Service keywords with variations
  static const Map<String, List<String>> serviceKeywords = {
    'plumbing': [
      'plumber',
      'plumbing',
      'leak',
      'pipe',
      'drainage',
      'water',
      'tap',
      'faucet',
      'bathroom',
      'sink'
    ],
    'electrical': [
      'electrician',
      'electrical',
      'wiring',
      'light',
      'bulb',
      'switch',
      'power',
      'wire',
      'electro',
      'circuit'
    ],
    'cleaning': [
      'cleaner',
      'cleaning',
      'clean',
      'dust',
      'sweep',
      'mop',
      'carpet',
      'window',
      'housekeeping',
      'sanitation'
    ],
    'tailoring': [
      'tailor',
      'tailoring',
      'stitch',
      'sewing',
      'fabric',
      'cloth',
      'alter',
      'sew',
      'dress',
      'apparel'
    ],
    'carpentry': [
      'carpenter',
      'carpentry',
      'wood',
      'furniture',
      'door',
      'cabinet',
      'wooden',
      'build',
      'construction'
    ],
    'painting': [
      'painter',
      'painting',
      'paint',
      'wall',
      'color',
      'brush',
      'interior',
      'exterior',
      'renovation'
    ],
    'tutoring': [
      'tutor',
      'tutoring',
      'teach',
      'class',
      'lesson',
      'subject',
      'math',
      'english',
      'science',
      'education'
    ],
    'ac repair': [
      'ac',
      'cooling',
      'air conditioner',
      'ac repair',
      'compressor',
      'refrigerant',
      'freeze',
      'temperature'
    ],
  };

  static const Map<String, String> serviceEmojis = {
    'plumbing': '🔧',
    'electrical': '⚡',
    'cleaning': '🧹',
    'tailoring': '✂️',
    'carpentry': '🪚',
    'painting': '🎨',
    'tutoring': '📚',
    'ac repair': '❄️',
  };

  /// Initialize conversation context for a user
  void initializeUserContext(String userId, UserModel? user) {
    _userContext[userId] = {
      'user': user,
      'lastService': null,
      'lastQuery': null,
      'conversationTopic': null,
      'bookingIntent': false,
    };
    _conversationHistory[userId] ??= [];
  }

  /// Main method to process user message
  Future<String> processMessage(
    String userId,
    String userMessage, {
    UserModel? user,
  }) async {
    try {
      // Initialize context if needed
      if (!_userContext.containsKey(userId)) {
        initializeUserContext(userId, user);
      }

      // Add to conversation history
      _conversationHistory[userId]?.add({
        'role': 'user',
        'message': userMessage,
        'timestamp': DateTime.now(),
      });

      String lowerMessage = userMessage.toLowerCase().trim();

      // Update context
      _userContext[userId]!['lastQuery'] = lowerMessage;

      // Detect intent and get response
      String response = await _getIntelligentResponse(
        userId,
        lowerMessage,
        user,
      );

      // Add bot response to history
      _conversationHistory[userId]?.add({
        'role': 'bot',
        'message': response,
        'timestamp': DateTime.now(),
      });

      // Keep history limited (last 50 messages)
      if (_conversationHistory[userId]!.length > 50) {
        _conversationHistory[userId] = _conversationHistory[userId]!
            .sublist(_conversationHistory[userId]!.length - 50);
      }

      return response;
    } catch (e) {
      print('Error in advanced chatbot: $e');
      return 'Sorry, I encountered an error. Please try again. 😊';
    }
  }

  /// Get intelligent response based on context
  Future<String> _getIntelligentResponse(
    String userId,
    String message,
    UserModel? user,
  ) async {
    // Check conversation context
    final context = _userContext[userId];

    // Greetings
    if (_isGreeting(message)) {
      return _getContextualGreeting(user);
    }

    // Asking about previous service
    if (_isPreviousServiceQuery(message) && context?['lastService'] != null) {
      return _respondAboutPreviousService(context!['lastService']);
    }

    // Service inquiry with context
    String? service = _fuzzyDetectService(message);
    if (service != null) {
      context?['lastService'] = service;
      context?['conversationTopic'] = 'service_details';

      // Try to get real providers from Firebase
      final response = await _getAdvancedServiceDetails(service, message, user);
      return response;
    }

    // Booking related queries
    if (_isBookingIntent(message)) {
      context?['bookingIntent'] = true;
      context?['conversationTopic'] = 'booking';
      return _getDetailedBookingInfo(message, user);
    }

    // Multi-step conversation - follow-up questions
    if (context?['conversationTopic'] == 'service_details' &&
        context?['lastService'] != null) {
      return _handleServiceFollowUp(message, context!['lastService']);
    }

    if (context?['conversationTopic'] == 'booking') {
      return _handleBookingFollowUp(message);
    }

    // Pricing with context
    if (_isAskingAboutPricing(message) && context?['lastService'] != null) {
      return _getServiceSpecificPricing(context!['lastService']);
    }

    // Default response with suggestions
    return _getContextualDefaultResponse(context);
  }

  /// Fuzzy string matching for service detection
  String? _fuzzyDetectService(String message) {
    // First try exact match
    for (var entry in serviceKeywords.entries) {
      for (var keyword in entry.value) {
        if (message.contains(keyword)) {
          return entry.key;
        }
      }
    }

    // Fuzzy matching - check for similar words
    for (var entry in serviceKeywords.entries) {
      for (var keyword in entry.value) {
        if (_levenshteinSimilarity(message, keyword) > 0.75) {
          return entry.key;
        }
      }
    }

    return null;
  }

  /// Levenshtein distance for typo tolerance
  double _levenshteinSimilarity(String s1, String s2) {
    final distance = _levenshteinDistance(s1, s2);
    final maxLen = s1.length > s2.length ? s1.length : s2.length;
    if (maxLen == 0) return 1.0;
    return 1.0 - (distance / maxLen);
  }

  int _levenshteinDistance(String s1, String s2) {
    final len1 = s1.length;
    final len2 = s2.length;
    final d = List<List<int>>.generate(len1 + 1, (_) => List<int>.filled(len2 + 1, 0));

    for (int i = 0; i <= len1; i++) {
      d[i][0] = i;
    }
    for (int j = 0; j <= len2; j++) {
      d[0][j] = j;
    }

    for (int i = 1; i <= len1; i++) {
      for (int j = 1; j <= len2; j++) {
        final cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        d[i][j] = [d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost]
            .reduce((a, b) => a < b ? a : b);
      }
    }

    return d[len1][len2];
  }

  /// Get real providers from Firebase
  Future<String> _getAdvancedServiceDetails(
    String service,
    String message,
    UserModel? user,
  ) async {
    try {
      // Query Firestore for available providers
      final providersSnap = await _firestore
          .collection('users')
          .where('userType', isEqualTo: 'provider')
          .where('services', arrayContains: service)
          .where('isVerified', isEqualTo: true)
          .limit(5)
          .get();

      if (providersSnap.docs.isEmpty) {
        return _getServiceDetailsWithoutProviders(service, message);
      }

      // Build response with real provider data
      List<UserModel> providers = providersSnap.docs
          .map((doc) => UserModel.fromFirestore(doc))
          .toList();

      return _formatProviderResponse(service, providers);
    } catch (e) {
      print('Error fetching providers: $e');
      return _getServiceDetailsWithoutProviders(service, message);
    }
  }

  /// Format response with real provider info
  String _formatProviderResponse(String service, List<UserModel> providers) {
    String emoji = serviceEmojis[service] ?? '🔧';
    String serviceName = service[0].toUpperCase() + service.substring(1);

    StringBuffer response = StringBuffer(
      '$emoji **$serviceName Professionals Available**\n\n',
    );

    response.write('📋 **Top Professionals:**\n');

    for (int i = 0; i < providers.length && i < 3; i++) {
      final provider = providers[i];
      response.write(
        '\n${i + 1}. **${provider.fullName}**\n'
        '   ⭐ Rating: ${provider.rating.toStringAsFixed(1)}/5.0\n'
        '   👔 Jobs Completed: ${provider.totalJobs}\n'
        '   ✅ Verified: ${provider.isVerified ? "Yes" : "No"}\n'
        '   📍 Address: ${provider.address ?? "Not specified"}\n',
      );
    }

    response.write(
      '\n💡 **Ready to book?**\n'
      'Tell me:\n'
      '• What exactly do you need?\n'
      '• When would you like the service?\n'
      '• What\'s your exact location?\n\n'
      'Or use the app to browse and compare all professionals! 📱',
    );

    return response.toString();
  }

  /// Handle service-related follow-up questions
  String _handleServiceFollowUp(String message, String lastService) {
    if (_isAskingAboutExperience(message)) {
      return '👨‍💼 Our $lastService professionals are highly experienced with:\n'
          '✅ 5+ years average experience\n'
          '✅ Verified background checks\n'
          '✅ Customer ratings and reviews\n'
          '✅ Certified and trained\n\n'
          'Would you like to book one? 🔧';
    }

    if (_isAskingAboutAvailability(message)) {
      return '📅 **Availability**\n'
          '✅ Same-day booking available\n'
          '✅ Flexible time slots\n'
          '✅ Weekend service available\n'
          '✅ Emergency services 24/7\n\n'
          'What time works best for you? ⏰';
    }

    if (_isAskingAboutQuality(message)) {
      return '✨ **Quality Assurance**\n'
          '✅ All work guaranteed\n'
          '✅ Customer satisfaction focused\n'
          '✅ Free follow-up support\n'
          '✅ Dispute resolution available\n\n'
          'Ready to get started? 🎯';
    }

    return 'Tell me more about your $lastService needs! What specific issue or task do you have? 🤔';
  }

  /// Handle booking follow-up questions
  String _handleBookingFollowUp(String message) {
    if (_isAskingAboutPayment(message)) {
      return '💳 **Payment Options**\n'
          '✅ Cash on delivery\n'
          '✅ Card payment\n'
          '✅ Digital wallets\n'
          '✅ No prepayment needed\n\n'
          'Pay only after service completion! 💰';
    }

    if (_isAskingAboutSafety(message)) {
      return '🛡️ **Safety & Verification**\n'
          '✅ All providers CNIC verified\n'
          '✅ Background checks completed\n'
          '✅ ID verification required\n'
          '✅ Customer ratings visible\n'
          '✅ Secure transaction system\n\n'
          'Your safety is our priority! 🔒';
    }

    return 'To book a service:\n'
        '1️⃣ Select a professional\n'
        '2️⃣ Choose date & time\n'
        '3️⃣ Describe your needs\n'
        '4️⃣ Confirm booking\n'
        '5️⃣ Complete service\n\n'
        'Any specific questions? 📞';
  }

  /// Get service-specific pricing from Firebase
  Future<String> _getServiceSpecificPricing(String service) async {
    try {
      // Query average pricing for this service
      final servicesSnap = await _firestore
          .collection('services')
          .where('category', isEqualTo: service)
          .limit(5)
          .get();

      if (servicesSnap.docs.isNotEmpty) {
        double avgPrice = 0;
        for (var doc in servicesSnap.docs) {
          avgPrice += (doc['price'] as num).toDouble();
        }
        avgPrice /= servicesSnap.docs.length;

        return '💰 **$service Pricing**\n\n'
            '💵 Average Rate: Rs ${avgPrice.toStringAsFixed(0)}/hour\n'
            '📊 Based on ${servicesSnap.docs.length} providers\n\n'
            '✅ Price varies by complexity\n'
            '✅ Emergency services +20-30%\n'
            '✅ Get exact quote from provider\n\n'
            'Ready to book? 🎯';
      }
    } catch (e) {
      print('Error fetching pricing: $e');
    }

    return _getGenericServicePricing(service);
  }

  /// Get generic pricing if Firebase fails
  String _getGenericServicePricing(String service) {
    final pricingMap = {
      'plumbing': 'Rs 400-800/hour',
      'electrical': 'Rs 500-1000/hour',
      'cleaning': 'Rs 300-600/hour',
      'tailoring': 'Rs 300-700/hour',
      'carpentry': 'Rs 400-900/hour',
      'painting': 'Rs 400-800/hour',
      'tutoring': 'Rs 500-1500/hour',
      'ac repair': 'Rs 600-1000/hour',
    };

    return '💰 **$service Pricing**\n\n'
        'Typical Rate: ${pricingMap[service] ?? "Varies"}\n\n'
        '✅ Price varies by task complexity\n'
        '✅ No hidden charges\n'
        '✅ Quote provided before work\n'
        '✅ Pay after completion\n\n'
        'Want to book? 📱';
  }

  /// Get contextual default response
  String _getContextualDefaultResponse(Map<String, dynamic>? context) {
    if (context?['lastService'] != null) {
      return 'Is there anything else about ${context!['lastService']}? 🤔\n\n'
          'Or would you like to know about other services?';
    }

    return 'I can help you with:\n'
        '✅ Finding services (plumbing, electrical, etc.)\n'
        '✅ Booking information\n'
        '✅ Pricing details\n'
        '✅ Provider information\n'
        '✅ How to use Service Sphere\n\n'
        'What would you like to know? 😊';
  }

  // Detection helper methods
  bool _isGreeting(String message) {
    final greetings = [
      'hello',
      'hi',
      'hey',
      'good morning',
      'good afternoon',
      'good evening',
      'assalam',
      'salam',
      'greetings'
    ];
    return greetings.any((greeting) => message.contains(greeting));
  }

  bool _isPreviousServiceQuery(String message) {
    return message.contains('same') ||
        message.contains('again') ||
        message.contains('like before');
  }

  bool _isBookingIntent(String message) {
    final keywords = [
      'book',
      'booking',
      'schedule',
      'appointment',
      'reserve',
      'when',
      'time',
      'date'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutPricing(String message) {
    final keywords = ['price', 'cost', 'rate', 'how much', 'charges', 'expensive'];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutExperience(String message) {
    final keywords = ['experience', 'qualified', 'expert', 'skilled', 'trained'];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutAvailability(String message) {
    final keywords = ['available', 'when', 'time', 'schedule', 'today', 'tomorrow'];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutQuality(String message) {
    final keywords = [
      'quality',
      'guarantee',
      'warranty',
      'satisfaction',
      'good work'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutPayment(String message) {
    final keywords = ['payment', 'pay', 'card', 'cash', 'method', 'price'];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutSafety(String message) {
    final keywords = [
      'safe',
      'security',
      'verification',
      'trust',
      'verified',
      'check'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  String _getContextualGreeting(UserModel? user) {
    String name = user?.fullName ?? 'there';
    final responses = [
      "Hey $name! 👋 Welcome back to Service Sphere! How can I help you today?",
      "Hi $name! 😊 What service are you looking for?",
      "Hello $name! 🎯 Ready to find the perfect professional?",
    ];
    return responses[(DateTime.now().millisecond % responses.length)];
  }

  String _getDetailedBookingInfo(String message, UserModel? user) {
    return '📱 **Let\'s Book a Service!**\n\n'
        '🔍 What do you need?\n'
        '📅 When do you need it?\n'
        '📍 Where (exact location)?\n\n'
        'Tell me these details and I\'ll find the perfect professional! ✨';
  }

  String _respondAboutPreviousService(String? lastService) {
    if (lastService == null) {
      return 'I can help you find a professional! What service do you need? 🔧';
    }
    return 'Looking for another $lastService professional? 🤔\n\n'
        'Or would you like help with something else? 😊';
  }

  String _getServiceDetailsWithoutProviders(String service, String message) {
    String emoji = serviceEmojis[service] ?? '🔧';
    String serviceName = service[0].toUpperCase() + service.substring(1);

    return '$emoji **$serviceName Services**\n\n'
        '📋 We offer professional $serviceName services including:\n'
        '✅ All types of $serviceName work\n'
        '✅ Experienced professionals\n'
        '✅ Verified and trusted\n'
        '✅ Competitive pricing\n\n'
        '💡 Ready to book? Tell me:\n'
        '• What exactly do you need?\n'
        '• When do you need the service?\n'
        '• What\'s your location?\n\n'
        'Browse professionals in our app for more details! 📱';
  }

  /// Get conversation history
  List<Map<String, dynamic>> getConversationHistory(String userId) {
    return _conversationHistory[userId] ?? [];
  }

  /// Clear conversation history
  void clearConversation(String userId) {
    _conversationHistory.remove(userId);
    _userContext.remove(userId);
  }
}
