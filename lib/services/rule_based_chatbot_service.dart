import 'package:service_sphere/models/user_model.dart';

class RuleBasedChatbotService {
  // Service categories for Service Sphere
  static const List<String> serviceCategories = [
    'plumbing',
    'electrical',
    'cleaning',
    'tailoring',
    'carpentry',
    'painting',
    'tutoring',
    'ac repair',
    'plumber',
    'electrician',
    'cleaner',
    'tailor',
    'carpenter',
    'painter',
    'tutor'
  ];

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

  static const Map<String, List<String>> serviceDescriptions = {
    'plumbing': [
      'Leak repairs',
      'Pipe installation',
      'Drainage solutions',
      'Water tank cleaning',
      'Bathroom fixtures'
    ],
    'electrical': [
      'Wiring repairs',
      'Light installation',
      'Fan setup',
      'Switch replacement',
      'Power backup solutions'
    ],
    'cleaning': [
      'Home cleaning',
      'Office cleaning',
      'Deep cleaning',
      'Carpet cleaning',
      'Window cleaning'
    ],
    'tailoring': [
      'Clothing alterations',
      'Fabric cutting',
      'Custom stitching',
      'Embroidery',
      'Repair work'
    ],
    'carpentry': [
      'Furniture repair',
      'Door/window fitting',
      'Cabinet making',
      'Wooden installations',
      'Custom designs'
    ],
    'painting': [
      'Interior painting',
      'Exterior painting',
      'Wall finishing',
      'Color consultation',
      'Texture painting'
    ],
    'tutoring': [
      'Math tutoring',
      'English tutoring',
      'Science tutoring',
      'Online classes',
      'Test preparation'
    ],
    'ac repair': [
      'AC maintenance',
      'Refrigerant refill',
      'Filter cleaning',
      'Compressor repair',
      'Installation services'
    ]
  };

  /// Main method to process user message and return response
  Future<String> processMessage(String userMessage,
      {UserModel? user}) async {
    // Add slight delay to simulate thinking
    await Future.delayed(Duration(milliseconds: 300));

    String lowerMessage = userMessage.toLowerCase().trim();

    // Greetings
    if (_isGreeting(lowerMessage)) {
      return _getGreetingResponse(user);
    }

    // Service inquiries
    if (_isAskingForServices(lowerMessage)) {
      return _getServicesResponse();
    }

    // Specific service inquiry
    String? service = _detectService(lowerMessage);
    if (service != null) {
      return _getServiceDetails(service, lowerMessage);
    }

    // Booking inquiries
    if (_isAskingAboutBooking(lowerMessage)) {
      return _getBookingResponse();
    }

    // Pricing inquiries
    if (_isAskingAboutPricing(lowerMessage)) {
      return _getPricingResponse();
    }

    // Payment inquiries
    if (_isAskingAboutPayment(lowerMessage)) {
      return _getPaymentResponse();
    }

    // Cancellation inquiries
    if (_isAskingAboutCancellation(lowerMessage)) {
      return _getCancellationResponse();
    }

    // Provider verification
    if (_isAskingAboutProviders(lowerMessage)) {
      return _getProviderVerificationResponse();
    }

    // Emergency/Urgent services
    if (_isAskingAboutUrgent(lowerMessage)) {
      return _getUrgentServiceResponse();
    }

    // How to book
    if (_isAskingHowToBook(lowerMessage)) {
      return _getHowToBookResponse();
    }

    // App issues
    if (_isAskingAboutAppIssue(lowerMessage)) {
      return _getAppIssueResponse();
    }

    // Location services
    if (_isAskingAboutLocation(lowerMessage)) {
      return _getLocationResponse();
    }

    // Thank you
    if (_isThankYou(lowerMessage)) {
      return "You're welcome! 😊 Feel free to ask me anything else about Service Sphere. How can I help you further?";
    }

    // Default response - offer help
    return _getDefaultResponse();
  }

  // Detection methods
  bool _isGreeting(String message) {
    final greetings = [
      'hello',
      'hi',
      'hey',
      'good morning',
      'good afternoon',
      'good evening',
      'assalam',
      'salam'
    ];
    return greetings.any((greeting) => message.contains(greeting));
  }

  bool _isAskingForServices(String message) {
    final keywords = [
      'what services',
      'what do you offer',
      'available services',
      'service categories',
      'what can you do',
      'which services',
      'types of services'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  String? _detectService(String message) {
    // Convert service categories to keywords
    for (var category in serviceCategories) {
      if (message.contains(category)) {
        // Normalize to main service name
        if (category == 'plumber') return 'plumbing';
        if (category == 'electrician') return 'electrical';
        if (category == 'cleaner') return 'cleaning';
        if (category == 'tailor') return 'tailoring';
        if (category == 'carpenter') return 'carpentry';
        if (category == 'painter') return 'painting';
        if (category == 'tutor') return 'tutoring';
        return category;
      }
    }
    return null;
  }

  bool _isAskingAboutBooking(String message) {
    final keywords = [
      'how to book',
      'booking process',
      'how do i book',
      'book a service',
      'schedule',
      'appointment'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutPricing(String message) {
    final keywords = [
      'price',
      'cost',
      'rate',
      'how much',
      'charges',
      'expensive',
      'affordable',
      'budget'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutPayment(String message) {
    final keywords = ['payment', 'pay', 'cash', 'card', 'method', 'receipt'];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutCancellation(String message) {
    final keywords = [
      'cancel',
      'refund',
      'change booking',
      'reschedule',
      'postpone'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutProviders(String message) {
    final keywords = [
      'provider',
      'worker',
      'professional',
      'verification',
      'background check',
      'trusted',
      'safe'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutUrgent(String message) {
    final keywords = [
      'urgent',
      'emergency',
      'same day',
      'today',
      'quickly',
      'asap',
      'fast'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingHowToBook(String message) {
    final keywords = ['step', 'guide', 'how to', 'process', 'instructions'];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutAppIssue(String message) {
    final keywords = [
      'not working',
      'bug',
      'error',
      'issue',
      'problem',
      'help',
      'support',
      'crash'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isAskingAboutLocation(String message) {
    final keywords = [
      'location',
      'area',
      'city',
      'service area',
      'where',
      'available in'
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  bool _isThankYou(String message) {
    final thanks = ['thank', 'thanks', 'thankyou', 'appreciate'];
    return thanks.any((t) => message.contains(t));
  }

  // Response methods
  String _getGreetingResponse(UserModel? user) {
    String name = user?.fullName ?? 'there';
    final responses = [
      "Hey $name! 👋 Welcome to Service Sphere! How can I help you find the perfect service today?",
      "Hi $name! 😊 What service are you looking for? I can help you find a trusted professional.",
      "Hello $name! 🎯 Need help with something? Just tell me what service you need!",
    ];
    return responses[(DateTime.now().millisecond % responses.length)];
  }

  String _getServicesResponse() {
    return '''🎯 **Service Sphere Offers:**

${serviceEmojis['plumbing']} **Plumbing** - Leaks, pipes, drainage, water tanks
⚡ **Electrical** - Wiring, lights, fans, switches, power solutions
🧹 **Cleaning** - Home, office, deep cleaning, carpets
✂️ **Tailoring** - Alterations, stitching, embroidery, repairs
🪚 **Carpentry** - Furniture, doors, windows, custom designs
🎨 **Painting** - Interior, exterior, walls, textures
📚 **Tutoring** - Math, English, Science, online classes
❄️ **AC Repair** - Maintenance, repairs, installation

Just tell me which service you need! For example:
• "Find me a plumber"
• "I need electrical work"
• "Book a cleaner"

What can I help you with? 😊''';
  }

  String _getServiceDetails(String service, String message) {
    String emoji = serviceEmojis[service] ?? '🔧';
    String serviceName =
        service[0].toUpperCase() + service.substring(1).toLowerCase();
    List<String> details = serviceDescriptions[service] ?? [];

    String response = '''$emoji **$serviceName Services**

We offer the following services:
${details.map((d) => '• $d').join('\n')}

**Pricing:** Typically Rs 300-1000/hour (varies by task complexity)
**Providers:** All CNIC verified & background checked ✅
**Quality:** Customer-rated & trusted professionals

Ready to book? Just tell me more details:
• What exactly do you need?
• When do you need the service?
• What's your location?

Or I can help you through the app! 📱''';

    return response;
  }

  String _getBookingResponse() {
    return '''📱 **How to Book a Service:**

1️⃣ **Browse Services** - See available professionals in your area
2️⃣ **Select Provider** - Check ratings and experience
3️⃣ **Choose Date/Time** - Pick what works for you
4️⃣ **Confirm Booking** - Review details and confirm
5️⃣ **Pay on Completion** - Direct payment to provider (Cash/Card)

**Tips for smooth booking:**
✅ Provide accurate location
✅ Be clear about your needs
✅ Keep contact details updated
✅ Confirm 1 hour before service

Need help with a specific service? Just tell me which one! 😊''';
  }

  String _getPricingResponse() {
    return '''💰 **Service Sphere Pricing**

**Typical Hourly Rates (varies by service):**
🔧 Plumbing: Rs 400-800/hour
⚡ Electrical: Rs 500-1000/hour
🧹 Cleaning: Rs 300-600/hour
✂️ Tailoring: Rs 300-700/hour
🪚 Carpentry: Rs 400-900/hour
🎨 Painting: Rs 400-800/hour
📚 Tutoring: Rs 500-1500/hour
❄️ AC Repair: Rs 600-1000/hour

**No Hidden Charges!**
✅ Price discussed upfront
✅ No cancellation fee (up to 2 hours before)
✅ Pay only after service completion
✅ GST applicable (included in quote)

Want to book? Tell me which service! 💳''';
  }

  String _getPaymentResponse() {
    return '''💳 **Payment Methods**

**How Payment Works:**
✅ **Cash on Delivery** - Pay the provider directly
✅ **Card/Digital** - If provider accepts
✅ **No Prepayment** - Pay only after service completion

**Payment Process:**
1. Service gets completed ✓
2. Provider bills you 💵
3. You verify quality ✅
4. Make payment 💳

**Safety:**
✅ Receipt provided
✅ Transaction tracked in app
✅ Dispute resolution available
✅ Secure payment gateway

Any payment concerns? Let me know! 🤝''';
  }

  String _getCancellationResponse() {
    return '''❌ **Cancellation & Refund Policy**

**Free Cancellation:**
✅ Up to 2 hours before service = **Free** (100% refund)
✅ 1-2 hours before = 50% refund
❌ Less than 1 hour = No refund

**How to Cancel:**
1. Open your booking
2. Tap "Cancel Booking"
3. Refund credited within 24 hours

**Reschedule Option:**
Instead of canceling, you can reschedule to another time at no extra cost! 🔄

**Emergency Scenarios:**
• Provider cancels = Full refund
• Weather issues = Reschedule free
• Unforeseeable circumstances = Discussed case-by-case

Questions about your booking? 📞''';
  }

  String _getProviderVerificationResponse() {
    return '''✅ **Provider Verification & Safety**

**All Providers Are Verified:**
🆔 CNIC verification completed
🔍 Background check done
⭐ Customer ratings & reviews
📱 Contact information verified
🏆 Experience & certifications confirmed

**Why Trust Service Sphere?**
✅ Only verified professionals
✅ Real customer reviews
✅ Safe transactions
✅ Dispute resolution support
✅ Privacy protection

**Before Booking:**
📋 Check provider's reviews
⭐ See their rating
👀 View their portfolio
💬 Read customer feedback
📞 Direct contact info available

Feel safe booking with us! 🛡️ Any concerns about a provider?''';
  }

  String _getUrgentServiceResponse() {
    return '''🚨 **Urgent & Emergency Services**

**Same-Day Service Available!**
⚡ Emergency plumbing - Yes
🔥 Electrical emergencies - Yes
❄️ AC breakdown - Yes
🧯 Other services - Call for availability

**How to Request Urgent Service:**
1. Open Service Sphere app
2. Select "Emergency/Urgent"
3. Describe your issue
4. Choose earliest available slot
5. Confirm booking

**Urgent Service Charges:**
• Service rate + 20-30% urgency fee
• Minimum booking time: 1 hour
• Available 24/7

**For Immediate Help:**
📞 Call emergency support (in-app)
💬 Chat with us
📱 Get instant provider assignment

What's your emergency? I can help! 🆘''';
  }

  String _getHowToBookResponse() {
    return '''📝 **Step-by-Step Booking Guide**

**Step 1: Open Service Sphere**
Launch the app and login to your account

**Step 2: Select Service**
Choose from categories: Plumbing, Electrical, Cleaning, etc.

**Step 3: Enter Details**
• What do you need? (describe the issue)
• When? (date & time)
• Where? (your address/location)

**Step 4: Browse Providers**
• See available professionals
• Check ratings & reviews
• View their portfolio

**Step 5: Select Provider**
Click on your preferred professional

**Step 6: Confirm Booking**
Review all details and tap "Confirm"

**Step 7: Service Completion**
Provide feedback after service is done

**Pro Tips:**
💡 Book in advance for better availability
💡 Provide clear issue description
💡 Confirm your location accuracy
💡 Be home before the service time

Need more help? 😊''';
  }

  String _getAppIssueResponse() {
    return '''🔧 **Technical Support**

**Common Issues & Solutions:**

❌ **App not opening?**
✅ Restart your phone
✅ Clear app cache
✅ Update app from Play Store

❌ **Can't find providers?**
✅ Check your location is ON
✅ Verify your service category
✅ Try searching again

❌ **Booking not confirming?**
✅ Check internet connection
✅ Try again in a few seconds
✅ Clear app cache & restart

❌ **Payment issues?**
✅ Verify payment method
✅ Check internet connection
✅ Try alternative payment method

**Need Help?**
📧 Email: support@servicesphere.com
💬 In-app chat support
📞 Call support team
🐛 Report bugs in Settings → Help

What's the issue you're facing? 🤔''';
  }

  String _getLocationResponse() {
    return '''📍 **Service Coverage**

**Service Sphere is available in:**
🌍 Major Cities
🏙️ Urban Areas
🏘️ Suburban Regions

**Our Coverage Includes:**
• Karachi, Lahore, Islamabad
• And expanding to more cities!

**How to Check Service Availability:**
1. Open Service Sphere app
2. Enter your address
3. Check available professionals

**Expand Service Area:**
Not in your area yet? 
📧 Request service: support@servicesphere.com
📝 Fill service request form in app

**Location Features:**
📍 Real-time provider location
🗺️ Map view of professionals
🚗 Travel time estimates
📌 Saved addresses

What's your location? 🗺️''';
  }

  String _getDefaultResponse() {
    final responses = [
      '''I'm here to help! 😊 

I can assist you with:
• Finding services (plumbing, electrical, cleaning, etc.)
• Booking information
• Pricing & payment details
• Cancellation policies
• Provider verification
• Urgent services
• App support

What would you like to know? 🤔''',
      '''Great question! I can help with:
✅ Service details & pricing
✅ How to book
✅ Payment methods
✅ Cancellation policies
✅ Provider information
✅ Urgent requests

What's on your mind? 💭''',
      '''Not quite sure what you mean, but I'm ready to help! 

Ask me about:
• "What services do you offer?"
• "How do I book?"
• "What's the pricing?"
• "Can I cancel?"
• "How do you verify providers?"

Let me know! 😊'''
    ];
    return responses[(DateTime.now().millisecond % responses.length)];
  }
}
