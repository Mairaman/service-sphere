import 'package:service_sphere/services/booking_service.dart';
import 'package:service_sphere/models/booking_model.dart';

enum ProviderBotResponseType { text, jobList, options }

class ProviderBotAction {
  final String label;
  final String actionCode;
  
  ProviderBotAction(this.label, this.actionCode);
}

class ProviderBotResponse {
  final String text;
  final ProviderBotResponseType type;
  final List<dynamic>? data; // List<BookingModel> for jobs
  final List<ProviderBotAction> actions;

  ProviderBotResponse({
    required this.text,
    this.type = ProviderBotResponseType.text,
    this.data,
    this.actions = const [],
  });
}

class ProviderChatbotService {
  final BookingService _bookingService = BookingService();

  /// Main entry point to process a provider message
  Future<ProviderBotResponse> processMessage(String providerId, String message) async {
    final lowerMsg = message.toLowerCase().trim();

    // 1. GREETINGS
    if (_matches(lowerMsg, ['hi', 'hello', 'hey', 'start', 'begin'])) {
      return ProviderBotResponse(
        text: "Hello Partner! 👋 I'm your Provider Assistant.\n\nI can help you analyze your earnings, check your schedule, or give tips on getting more jobs.\n\nWhat can I do for you?",
        actions: [
          ProviderBotAction('My Earnings', 'check_earnings'),
          ProviderBotAction('Upcoming Jobs', 'check_jobs'),
          ProviderBotAction('Profile Tips', 'get_tips'),
        ],
      );
    }

    // 2. EARNINGS INTENT
    if (_matches(lowerMsg, ['earn', 'money', 'income', 'payment', 'made'])) {
      return await _checkEarnings(providerId);
    }

    // 3. JOBS / SCHEDULE INTENT
    if (_matches(lowerMsg, ['job', 'schedule', 'booking', 'work', 'appointment'])) {
      if (lowerMsg.contains('history') || lowerMsg.contains('completed')) {
        return await _checkJobs(providerId, status: 'completed');
      }
      return await _checkJobs(providerId, status: 'pending'); // Default to upcoming
    }
    
    // 4. TIPS / HELP
    if (_matches(lowerMsg, ['tip', 'help', 'improve', 'more job'])) {
      return ProviderBotResponse(
        text: "🚀 **How to get more jobs:**\n\n1. **Complete Profile**: Add a professional photo and detailed description.\n2. **Response Time**: Reply to bookings quickly.\n3. **Quality**: Ask satisfied customers for 5-star reviews.\n4. **Availability**: Keep your status 'Available' when you are ready to work.",
        actions: [
          ProviderBotAction('Update Profile', 'navigate_profile'),
          ProviderBotAction('Check Earnings', 'check_earnings'),
        ],
      );
    }
    
    // 5. SPECIFIC ACTIONS
    if (lowerMsg == 'check_earnings') return await _checkEarnings(providerId);
    if (lowerMsg == 'check_jobs') return await _checkJobs(providerId, status: 'pending');
    if (lowerMsg == 'get_tips') return processMessage(providerId, 'help');


    // FALLBACK
    return ProviderBotResponse(
      text: "I'm not sure about that. I'm trained to help with your business metrics.\n\nTry asking:",
      actions: [
        ProviderBotAction('My Earnings', 'check_earnings'),
        ProviderBotAction('My Schedule', 'check_jobs'),
        ProviderBotAction('Support', 'get_tips'),
      ],
    );
  }

  /// Earnings Logic
  Future<ProviderBotResponse> _checkEarnings(String providerId) async {
    try {
      final stats = await _bookingService.getBookingStats(providerId, 'provider');
      final earnings = stats['totalEarnings'] ?? 0.0;
      final completed = stats['completed'] ?? 0;
      
      return ProviderBotResponse(
        text: "💰 **Earnings Report**\n\nTotal Earnings: **Rs ${earnings.toStringAsFixed(0)}**\nCompleted Jobs: **$completed**\n\nKeep up the great work!",
        actions: [
          ProviderBotAction('View History', 'navigate_history'),
        ],
      );
    } catch (e) {
      return ProviderBotResponse(text: "I couldn't fetch your earnings right now. Please try again later.");
    }
  }

  /// Jobs Logic
  Future<ProviderBotResponse> _checkJobs(String providerId, {String status = 'pending'}) async {
    try {
      // Get all bookings and filter
      final bookingsStream = _bookingService.getProviderBookings(providerId);
      final bookings = await bookingsStream.first; // Take snapshot
      
      final filtered = bookings.where((b) {
        if (status == 'pending') return b.status == 'pending' || b.status == 'confirmed';
        return b.status == status;
      }).toList();
      
      if (filtered.isEmpty) {
        return ProviderBotResponse(
          text: status == 'pending' 
              ? "You have no upcoming jobs scheduled. 📅\nMake sure your status is 'Online' to receive new requests."
              : "No completed jobs found yet.",
          actions: [ProviderBotAction('Get More Jobs', 'get_tips')],
        );
      }
      
      final count = filtered.length;
      final listText = filtered.take(3).map((b) => "• ${b.serviceType} for ${b.seekerName} (${b.formattedDate})").join("\n");
      
      return ProviderBotResponse(
        text: "You have **$count ${status == 'pending' ? 'upcoming' : 'completed'}** jobs:\n\n$listText${count > 3 ? '\n...and more.' : ''}",
        type: ProviderBotResponseType.jobList,
        data: filtered.take(5).toList(),
        actions: [ProviderBotAction('Full Schedule', 'navigate_schedule')],
      );
    } catch (e) {
      return ProviderBotResponse(text: "Could not load your schedule.");
    }
  }

  bool _matches(String msg, List<String> keywords) {
    return keywords.any((k) => msg.contains(k));
  }
}
