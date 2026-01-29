import 'package:service_sphere/services/provider_service.dart';
import 'package:service_sphere/services/booking_service.dart';
import '../models/user_model.dart';
import 'dart:math';

enum BotResponseType { text, serviceList, bookingList, options }

class BotAction {
  final String label;
  final String actionCode;
  
  BotAction(this.label, this.actionCode);
}

class BotResponse {
  final String text;
  final BotResponseType type;
  final List<dynamic>? data; // List<Map<String, dynamic>> for services
  final List<BotAction> actions;

  BotResponse({
    required this.text,
    this.type = BotResponseType.text,
    this.data,
    this.actions = const [],
  });
}

class ChatbotService {
  final ProviderService _providerService = ProviderService();
  final BookingService _bookingService = BookingService();

  // Session State: userId -> Map of context data
  final Map<String, Map<String, dynamic>> _userSessions = {};

  // Keyword mapping for intents
  final Map<String, List<String>> _categoryKeywords = {
    'plumber': ['plumb', 'pipe', 'leak', 'water', 'sink', 'tap'],
    'electrician': ['electri', 'wire', 'shock', 'light', 'current', 'voltage'],
    'cleaner': ['clean', 'maid', 'dust', 'sweep', 'wash', 'house'],
    'tailor': ['tailor', 'sew', 'stitch', 'cloth', 'dress'],
    'carpenter': ['carpent', 'wood', 'furniture', 'door', 'table'],
    'painter': ['paint', 'wall', 'color'],
    'tutor': ['tutor', 'teach', 'study', 'learn', 'subject'],
  };

  /// Main entry point to process a user message
  Future<BotResponse> processMessage(String userId, String message, {UserModel? user}) async {
    final lowerMsg = message.toLowerCase().trim();

    // 0. Update/Init Session
    _initSession(userId);
    final session = _userSessions[userId]!;

    // 1. GREETINGS (Personalized)
    if (_matches(lowerMsg, ['hi', 'hello', 'hey', 'start', 'begin'])) {
      String greeting = "Hello! 👋";
      if (user != null) {
        greeting = "Hello ${user.fullName.split(' ')[0]}! 👋";
      }
      
      return BotResponse(
        text: "$greeting I'm your Service Sphere assistant.\n\nI can help you:\n• Find a service (e.g., 'Find plumbing')\n• Check booking status\n• Explain how to use the app\n\nWhat do you need today?",
        actions: [
          BotAction('Find Services', 'find_service'),
          BotAction('Check Bookings', 'check_booking'),
          BotAction('Help & FAQ', 'get_help'),
        ],
      );
    }

    // 2. SEARCH INTENT
    if (_matches(lowerMsg, ['find', 'search', 'need', 'looking for', 'want'])) {
      // Try to extract category
      String? category = _extractCategory(lowerMsg);
      
      if (category != null) {
        // Save context
        session['last_category'] = category;
        return await _searchServices(category);
      } else {
        // Did you mean? (Fuzzy Search)
        String? fuzzyCategory = _fuzzyExtractCategory(lowerMsg);
        if (fuzzyCategory != null) {
          session['last_category'] = fuzzyCategory;
          return BotResponse(
            text: "Did you mean **${fuzzyCategory.toUpperCase()}**?",
            actions: [
              BotAction("Yes, find ${fuzzyCategory}s", "find_$fuzzyCategory"),
              BotAction("No", "cancel_search")
            ]
          );
        }

        return BotResponse(
          text: "I can help you find a service provider. What kind of service do you need?",
          actions: _categoryKeywords.keys.map((c) => BotAction(c.toUpperCase(), 'find_$c')).toList(),
        );
      }
    }
    
    // Direct category mention check (e.g. user just types "plumber")
    String? directCategory = _extractCategory(lowerMsg);
    if (directCategory != null) {
      session['last_category'] = directCategory;
      return await _searchServices(directCategory);
    }
    
    // Filter / Sort Context (e.g., "cheap ones", "best ones")
    if (session['last_category'] != null) {
      if (lowerMsg.contains('cheap') || lowerMsg.contains('price') || lowerMsg.contains('low')) {
        return await _searchServices(session['last_category'], sortBy: 'price');
      }
      if (lowerMsg.contains('best') || lowerMsg.contains('rating') || lowerMsg.contains('top')) {
        return await _searchServices(session['last_category'], sortBy: 'rating');
      }
    }

    // 3. BOOKING INTENT
    if (_matches(lowerMsg, ['booking', 'appointment', 'schedule', 'status'])) {
      return BotResponse(
        text: "You can view all your bookings in the 'Bookings' tab.\n\nDo you want me to check your latest booking status right here?",
        actions: [
          BotAction('Yes, check latest', 'check_latest_booking'),
          BotAction('How to book?', 'how_to_book'),
        ],
      );
    }
    
    // 4. HELP / FAQ
    if (_matches(lowerMsg, ['help', 'faq', 'support', 'guide', 'how to'])) {
      if (lowerMsg.contains('pay')) {
        return BotResponse(text: "💰 **Payment**: We support cash on delivery. You pay the provider directly after the service is completed.");
      }
      if (lowerMsg.contains('cancel')) {
        return BotResponse(text: "🚫 **Cancellation**: You can cancel a booking from the Booking History screen if it hasn't started yet.");
      }
      
      return BotResponse(
        text: "Here are some common topics I can help with:",
        actions: [
          BotAction('How to Book', 'how_to_book'),
          BotAction('Payments', 'help_payment'),
          BotAction('Cancellations', 'help_cancel'),
          BotAction('Contact Support', 'contact_support'),
        ],
      );
    }

    // 5. SPECIFIC ACTIONS (from button clicks)
    if (lowerMsg == 'check_latest_booking') {
      return await _checkLatestBooking(userId);
    }
    if (lowerMsg == 'how_to_book') {
      return BotResponse(
        text: "📝 **How to Book:**\n1. Find a service you need.\n2. Tap 'Book Now'.\n3. Select a date and time.\n4. Describe your task.\n5. Confirm!\n\nThe provider will be notified immediately.",
      );
    }

    // FALLBACK
    return BotResponse(
      text: "I'm not sure I understood that. 🤔\n\nI can help you find services like Plumbing, Cleaning, or Electrician. Try typing 'Find a plumber'.",
      actions: [
        BotAction('Find Plumber', 'find_plumber'),
        BotAction('Find Electrician', 'find_electrician'),
        BotAction('My Bookings', 'check_booking'),
      ],
    );
  }

  /// Search logic
  Future<BotResponse> _searchServices(String category, {String? sortBy}) async {
    try {
      // Use the existing provider service to find real data
      var providers = await _providerService.getProvidersByCategory(category);
      
      if (providers.isEmpty) {
        return BotResponse(
          text: "I looked for **${category}** providers, but couldn't find any available right now.\n\nWould you like to try another category?",
          actions: [BotAction('Show All Categories', 'show_categories')],
        );
      }
      
      // Sort if requested
      String sortMsg = "";
      if (sortBy == 'price') {
        providers.sort((a, b) => (a['hourlyRate'] ?? 0).compareTo(b['hourlyRate'] ?? 0));
        sortMsg = " (sorted by price)";
      } else if (sortBy == 'rating') {
        providers.sort((a, b) => (b['rating'] ?? 0).compareTo(a['rating'] ?? 0));
        sortMsg = " (sorted by rating)";
      }

      return BotResponse(
        text: "I found ${providers.length} available **${category}** providers for you$sortMsg! 👇",
        type: BotResponseType.serviceList,
        data: providers.take(5).toList(), 
        actions: [
          BotAction('Cheapest', 'sort_price'),
          BotAction('Best Rated', 'sort_rating'),
        ],
      );
    } catch (e) {
      return BotResponse(text: "Sorry, I encountered an error while searching. Please try again.");
    }
  }

  /// Booking check logic
  Future<BotResponse> _checkLatestBooking(String userId) async {
    try {
      if (userId.isEmpty) return BotResponse(text: "Please log in to check bookings.");
      
      // Fetch bookings (we need a direct method or use the stream)
      // Since `getUserBookings` returns a Stream, we'll listen to the first element
      final bookingsStream = _bookingService.getUserBookings();
      final bookings = await bookingsStream.first;
      
      if (bookings.isEmpty) {
        return BotResponse(
          text: "You don't have any bookings yet. Ready to make your first one?",
          actions: [BotAction('Find a Service', 'find_service')],
        );
      }
      
      final latest = bookings.first;
      return BotResponse(
        text: "Your latest booking is for **${latest.serviceType}** with **${latest.providerName}**.\n\nStatus: **${latest.status.toUpperCase()}**\nDate: ${latest.formattedDate} at ${latest.timeSlot}",
        actions: [BotAction('View Details', 'view_booking_${latest.id}')],
      );
    } catch (e) {
      return BotResponse(text: "Could not retrieve bookings at this moment.");
    }
  }

  // Helpers
  void _initSession(String userId) {
    if (!_userSessions.containsKey(userId)) {
      _userSessions[userId] = {};
    }
  }

  bool _matches(String msg, List<String> keywords) {
    return keywords.any((k) => msg.contains(k));
  }

  String? _extractCategory(String msg) {
    for (var entry in _categoryKeywords.entries) {
      for (var keyword in entry.value) {
        if (msg.contains(keyword)) {
          return entry.key; // Return standard category name (e.g. 'plumber')
        }
      }
    }
    return null; // No category found
  }
  
  // Levenshtein distance for fuzzy matching
  String? _fuzzyExtractCategory(String msg) {
    final words = msg.split(' ');
    for (var word in words) {
      for (var entry in _categoryKeywords.entries) {
        // Check main category names
        if (_levenshtein(word, entry.key) <= 2) return entry.key;
        // Check keywords
        for (var keyword in entry.value) {
           if (_levenshtein(word, keyword) <= 1 && keyword.length > 3) return entry.key;
        }
      }
    }
    return null;
  }
  
  int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    List<int> v0 = List<int>.generate(t.length + 1, (i) => i);
    List<int> v1 = List<int>.filled(t.length + 1, 0);

    for (int i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < t.length; j++) {
        int cost = (s.codeUnitAt(i) == t.codeUnitAt(j)) ? 0 : 1;
        v1[j + 1] = min(v1[j] + 1, min(v0[j + 1] + 1, v0[j] + cost));
      }
      for (int j = 0; j <= t.length; j++) v0[j] = v1[j];
    }
    return v1[t.length];
  }
}
