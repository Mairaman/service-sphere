import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/user_model.dart';

class AIChatbotService {
  late GenerativeModel _model;
  late ChatSession _chatSession;
  final List<Content> _conversationHistory = [];
  
  // Service Sphere Context
  final String _systemContext = '''
You are an expert customer support assistant for Service Sphere - a service booking and provider marketplace application. 

Your personality:
- Friendly, helpful, and professional
- Quick to understand what users need
- Proactive in offering solutions
- Patient and empathetic

Your responsibilities:
1. Help users find services (plumbing, electrical, cleaning, tailoring, carpentry, painting, tutoring, etc.)
2. Explain the booking process and how Service Sphere works
3. Answer questions about pricing, payment methods, and cancellation policies
4. Provide information about provider verification and safety measures
5. Help with account issues and booking management
6. Recommend services based on user needs and location
7. Clarify policies about urgent/emergency services

Service Information:
- Service Categories: Plumbing, Electrical Work, Cleaning, Tailoring, Carpentry, Painting, Tutoring, and more
- Payment: Cash on delivery - users pay providers directly
- Verification: All providers are CNIC verified, background checked, and customer-rated
- Pricing: Hourly rates typically range from Rs 300-1000/hour depending on service type
- Cancellation: Free cancellation up to 2 hours before service
- Urgent Services: Available same-day for emergencies

Always:
- Keep responses concise but helpful
- Ask clarifying questions if needed
- Suggest relevant services or actions
- Use emojis appropriately to make responses friendly
- If user asks about something outside Service Sphere scope, gently redirect them

Never:
- Make up fake information about services or pricing
- Promise anything you can't deliver
- Share sensitive user data
- Process payments (direct users to the app)
- Schedule appointments directly (guide them to use the app)
''';

  AIChatbotService() {
    _initializeModel();
  }

  void _initializeModel() {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
      if (apiKey.isEmpty) {
        throw Exception('GEMINI_API_KEY not found in .env file');
      }
      
      _model = GenerativeModel(
        model: 'gemini-2.0-flash',
        apiKey: apiKey,
        systemInstruction: Content.system(_systemContext),
      );
      
      _chatSession = _model.startChat();
    } catch (e) {
      print('Error initializing AI Chatbot: $e');
    }
  }

  /// Process user message and get AI response with streaming support
  Future<Stream<String>> processMessageStream(
    String userMessage, {
    UserModel? user,
  }) async {
    try {
      // Add context about the user if available
      String messageWithContext = userMessage;
      if (user != null) {
        messageWithContext = '''[User Context: Name: ${user.fullName}, Role: ]
User Message: $userMessage''';
      }

      // Send message and get streaming response
      final response = _chatSession.sendMessageStream(
        Content.text(messageWithContext),
      );

      return response.map((chunk) => chunk.text ?? '');
    } catch (e) {
      throw Exception('Failed to process message: $e');
    }
  }

  /// Process user message and get complete AI response
  Future<String> processMessage(
    String userMessage, {
    UserModel? user,
  }) async {
    try {
      // Add context about the user if available
      String messageWithContext = userMessage;
      if (user != null) {
        messageWithContext = '''[User Context: Name: ${user.fullName}, Role: , Location: ]
User Message: $userMessage''';
      }

      final response = await _chatSession.sendMessage(
        Content.text(messageWithContext),
      );

      final responseText = response.text ?? 'Sorry, I could not generate a response.';
      
      // Store in conversation history
      _conversationHistory.add(Content.text(userMessage));
      _conversationHistory.add(Content.text(responseText));

      return responseText;
    } catch (e) {
      print('Error in processMessage: $e');
      return 'Sorry, I encountered an error. Please try again.';
    }
  }

  /// Get conversation history
  List<Content> getConversationHistory() {
    return List.unmodifiable(_conversationHistory);
  }

  /// Clear conversation history
  void clearHistory() {
    _conversationHistory.clear();
    _chatSession = _model.startChat();
  }

  /// Analyze user intent and extract action
  Future<ChatIntent> analyzeUserIntent(String message) async {
    try {
      final intentPrompt = '''
Analyze this user message and identify their intent. Respond ONLY with a JSON object:
{
  "intent": "one of: find_service, booking_help, payment_info, cancellation, verification, pricing, emergency, account_help, general_question",
  "service_category": "null or the service type if mentioned (plumber, electrician, cleaner, tailor, carpenter, painter, tutor)",
  "confidence": 0.0-1.0
}

Message: "$message"

Respond only with the JSON object, no other text.''';

      final response = await _chatSession.sendMessage(
        Content.text(intentPrompt),
      );

      try {
        // Parse the response - it should be JSON
        final text = response.text ?? '{}';
        // Remove markdown code blocks if present
        var cleanText = text.replaceAll('```json', '').replaceAll('```', '').trim();
        
        // Try to extract JSON from the text
        final jsonStart = cleanText.indexOf('{');
        final jsonEnd = cleanText.lastIndexOf('}');
        
        if (jsonStart != -1 && jsonEnd != -1) {
          cleanText = cleanText.substring(jsonStart, jsonEnd + 1);
        }

        // For now, return a default intent since we'd need json parsing
        return ChatIntent(
          intent: 'general_question',
          serviceCategory: _extractServiceCategory(message),
          confidence: 0.8,
        );
      } catch (e) {
        return ChatIntent(
          intent: 'general_question',
          serviceCategory: _extractServiceCategory(message),
          confidence: 0.5,
        );
      }
    } catch (e) {
      return ChatIntent(
        intent: 'general_question',
        serviceCategory: null,
        confidence: 0.0,
      );
    }
  }

  /// Extract service category from message using keywords
  String? _extractServiceCategory(String message) {
    final lowerMsg = message.toLowerCase();
    
    const categoryKeywords = {
      'plumber': ['plumb', 'pipe', 'leak', 'water', 'sink', 'tap', 'drain'],
      'electrician': ['electri', 'wire', 'light', 'circuit', 'power', 'socket'],
      'cleaner': ['clean', 'maid', 'dust', 'sweep', 'wash', 'house', 'office'],
      'tailor': ['tailor', 'sew', 'stitch', 'cloth', 'dress', 'alteration'],
      'carpenter': ['carpent', 'wood', 'furniture', 'door', 'cabinet', 'shelf'],
      'painter': ['paint', 'wall', 'color', 'interior', 'exterior'],
      'tutor': ['tutor', 'teach', 'study', 'learn', 'subject', 'lesson'],
    };

    for (var entry in categoryKeywords.entries) {
      for (var keyword in entry.value) {
        if (lowerMsg.contains(keyword)) {
          return entry.key;
        }
      }
    }
    
    return null;
  }

  /// Generate quick replies based on context
  Future<List<String>> getQuickReplies(String lastMessage) async {
    try {
      final intent = await analyzeUserIntent(lastMessage);
      
      switch (intent.intent) {
        case 'find_service':
          return [
            'Show me ratings',
            'Filter by price',
            'Check availability',
          ];
        case 'booking_help':
          return [
            'How to book?',
            'Modify booking',
            'Cancel booking',
          ];
        case 'pricing':
          return [
            'Compare prices',
            'Hourly rates',
            'Payment methods',
          ];
        case 'emergency':
          return [
            'Urgent services',
            'Same-day booking',
            'Call support',
          ];
        default:
          return [
            'Find a service',
            'Check my bookings',
            'Need help?',
          ];
      }
    } catch (e) {
      return ['Find a service', 'Check my bookings', 'Need help?'];
    }
  }
}

/// Model to represent user intent
class ChatIntent {
  final String intent;
  final String? serviceCategory;
  final double confidence;

  ChatIntent({
    required this.intent,
    this.serviceCategory,
    required this.confidence,
  });
}
