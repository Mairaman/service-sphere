import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/user_model.dart';
import 'package:service_sphere/models/provider_model.dart';

/// Improved chatbot service with structured responses
class ImprovedChatbotService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Response types for different content
  static const String TYPE_TEXT = 'text';
  static const String TYPE_PROVIDERS = 'providers';
  static const String TYPE_BOOKING_FLOW = 'booking_flow';
  static const String TYPE_PAYMENT_INFO = 'payment_info';
  static const String TYPE_MIXED = 'mixed';

  /// Process user message and return structured response
  Future<Map<String, dynamic>> processMessage(String message, {UserModel? user}) async {
    try {
      final lowerMessage = message.toLowerCase().trim();

      // Detect user intent and return appropriate response
      
      // Intent: Finding nearby providers (plumbers, electricians, etc.)
      if (_isSearchingForProviders(lowerMessage)) {
        final category = _extractCategory(lowerMessage);
        if (category != null) {
          final providers = await _getNearbyProviders(category, user);
          return {
            'type': TYPE_PROVIDERS,
            'category': category,
            'message': 'Here are some $category available in your area:',
            'providers': providers,
          };
        }
      }

      // Intent: Asking about payment methods
      if (_isAskingAboutPayment(lowerMessage)) {
        return {
          'type': TYPE_PAYMENT_INFO,
          'message': _getPaymentInfo(),
          'paymentMethods': ['Cash on Delivery (COD)'],
          'isOnlinePaymentAvailable': false,
        };
      }

      // Intent: How to book / booking process
      if (_isAskingAboutBooking(lowerMessage)) {
        return {
          'type': TYPE_BOOKING_FLOW,
          'message': 'Here\'s how to book a service on Service Sphere:',
          'steps': _getBookingSteps(),
        };
      }

      // Intent: Services offered
      if (_isAskingAboutServices(lowerMessage)) {
        return {
          'type': TYPE_TEXT,
          'message': _getServicesInfo(),
        };
      }

      // Intent: Pricing questions
      if (_isAskingAboutPricing(lowerMessage)) {
        return {
          'type': TYPE_TEXT,
          'message': _getPricingInfo(),
        };
      }

      // Default response
      return {
        'type': TYPE_TEXT,
        'message': _getDefaultResponse(message),
      };
    } catch (e) {
      print('Error in improved chatbot: $e');
      return {
        'type': TYPE_TEXT,
        'message': 'Sorry, I encountered an error. Please try again. 😊',
      };
    }
  }

  /// Check if user is searching for providers
  bool _isSearchingForProviders(String message) {
    final keywords = [
      'find',
      'show',
      'nearby',
      'near',
      'around',
      'local',
      'available',
      'need',
      'looking for',
      'can you find',
      'do you have',
    ];
    return keywords.any((keyword) => message.contains(keyword)) &&
        _extractCategory(message) != null;
  }

  /// Extract service category from message
  String? _extractCategory(String message) {
    final categoryMap = {
      'plumb': 'Plumbing',
      'electric': 'Electrical',
      'clean': 'Cleaning',
      'tailor': 'Tailoring',
      'carpenter': 'Carpentry',
      'paint': 'Painting',
      'ac': 'AC Repair',
      'beauty': 'Beauty',
      'cook': 'Cooking',
      'tutor': 'Tutoring',
      'garden': 'Gardening',
      'hvac': 'HVAC',
      'plumber': 'Plumbing',
      'electrician': 'Electrical',
      'cleaner': 'Cleaning',
    };

    final lowerMessage = message.toLowerCase();
    for (final entry in categoryMap.entries) {
      if (lowerMessage.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  /// Get nearby providers for a category
  Future<List<Map<String, dynamic>>> _getNearbyProviders(
    String category,
    UserModel? user,
  ) async {
    try {
      print('[Provider Query] Searching for category: $category');
      
      final providers = <Map<String, dynamic>>[];
      QuerySnapshot snapshot;

      // Providers are stored in 'users' collection with userType: 'provider'
      // Try different query strategies to find providers
      
      try {
        // Strategy 1: Query users collection with userType filter
        print('[Provider Query] Attempting users collection query...');
        snapshot = await _firestore
            .collection('users')
            .where('userType', isEqualTo: 'provider')
            .limit(50)
            .get();
        print('[Provider Query] Strategy 1 (users collection): Found ${snapshot.docs.length} providers');
      } catch (e) {
        print('[Provider Query] Strategy 1 failed: $e');
        try {
          // Strategy 2: Try providers collection without filters
          print('[Provider Query] Attempting providers collection...');
          snapshot = await _firestore
              .collection('providers')
              .limit(50)
              .get();
          print('[Provider Query] Strategy 2 (providers collection): Found ${snapshot.docs.length} providers');
        } catch (e2) {
          print('[Provider Query] Strategy 2 failed: $e2');
          // Strategy 3: Try users collection without userType filter
          print('[Provider Query] Attempting users collection without filter...');
          snapshot = await _firestore
              .collection('users')
              .limit(50)
              .get();
          print('[Provider Query] Strategy 3 (all users): Found ${snapshot.docs.length} documents');
        }
      }

      // Step 2: Filter by category and availability
      print('[Provider Query] Filtering ${snapshot.docs.length} documents...');
      
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        
        // Skip non-providers
        if (data['userType'] != null && data['userType'] != 'provider') {
          continue;
        }
        
        print('[Provider Check] Provider: ${data['fullName']}, Services: ${data['services']}, isAvailable: ${data['isAvailable']}');
        
        // Check if provider offers the requested service
        final providerServices = (data['services'] as List?)?.cast<String>() ?? [];
        final serviceDesc = (data['serviceDescription'] as String?)?.toLowerCase() ?? '';
        
        bool offersService = false;
        
        // Check services list
        for (final service in providerServices) {
          final serviceLower = service.toLowerCase().trim();
          final categoryLower = category.toLowerCase().trim();
          if (serviceLower.contains(categoryLower) || categoryLower.contains(serviceLower)) {
            offersService = true;
            print('[Match] Provider ${data['fullName']} matches service: $service');
            break;
          }
        }
        
        // Check service description
        if (!offersService && serviceDesc.isNotEmpty && serviceDesc.contains(category.toLowerCase())) {
          offersService = true;
          print('[Match] Provider ${data['fullName']} matches via serviceDescription');
        }

        // Add if matches (availability check is optional - include if no data)
        if (offersService) {
          providers.add({
            'id': doc.id,
            'name': data['fullName'] ?? data['name'] ?? 'Unknown',
            'rating': (data['rating'] as num?)?.toDouble() ?? 0.0,
            'totalJobs': (data['totalJobs'] as num?)?.toInt() ?? 0,
            'profilePicture': data['profilePicture'] as String?,
            'address': data['address'] as String? ?? 'Location not available',
            'phone': data['phone'] as String? ?? '',
            'isVerified': data['isVerified'] as bool? ?? false,
            'services': providerServices,
          });
        }
      }

      print('[Provider Query] Final result: ${providers.length} providers for $category');
      if (providers.isNotEmpty) {
        providers.forEach((p) => print('[Result] ${p['name']} - ${p['services']}'));
      }
      return providers;
    } catch (e) {
      print('[Provider Query] FATAL ERROR: $e');
      return [];
    }
  }

  /// Check if asking about payment
  bool _isAskingAboutPayment(String message) {
    final keywords = [
      'payment',
      'pay',
      'online payment',
      'card',
      'credit',
      'debit',
      'upi',
      'cash',
      'how to pay',
      'payment method',
      'do you accept',
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  /// Get payment information
  String _getPaymentInfo() {
    return '''💳 **Payment Methods**

We currently accept:
• **Cash on Delivery (COD)** ✅

You can pay the service provider directly in cash when they complete your service. This is simple, secure, and gives you direct control over your payment.

**Important:**
• Online payments are NOT currently available
• No hidden charges or extra fees
• You only pay for the service you booked
• Pay directly to the provider after service completion''';
  }

  /// Check if asking about booking
  bool _isAskingAboutBooking(String message) {
    final keywords = [
      'book',
      'booking',
      'how to book',
      'how do i book',
      'step',
      'process',
      'guide',
      'what is the',
      'explain',
      'tell me how',
    ];
    return keywords.any((keyword) => message.contains(keyword)) &&
        (message.contains('book') || message.contains('service'));
  }

  /// Get booking steps
  List<Map<String, String>> _getBookingSteps() {
    return [
      {
        'step': '1️⃣ Select Category',
        'description':
            'Choose the service category you need (Plumbing, Electrical, Cleaning, etc.) from the home screen.',
      },
      {
        'step': '2️⃣ Browse Providers',
        'description':
            'View available providers in your area with their ratings and reviews.',
      },
      {
        'step': '3️⃣ Choose Provider',
        'description':
            'Select a provider based on their ratings, experience, and availability.',
      },
      {
        'step': '4️⃣ Select Date & Time',
        'description': 'Pick a convenient date and time slot for the service.',
      },
      {
        'step': '5️⃣ Confirm Booking',
        'description':
            'Review details and confirm your booking. You\'ll get a confirmation.',
      },
      {
        'step': '6️⃣ Service Provider Arrives',
        'description':
            'The provider will arrive at the scheduled time to complete the service.',
      },
      {
        'step': '7️⃣ Payment (Cash)',
        'description':
            'Pay the provider in cash directly after the service is completed.',
      },
    ];
  }

  /// Check if asking about services
  bool _isAskingAboutServices(String message) {
    final keywords = [
      'service',
      'services',
      'what do you offer',
      'what services',
      'which services',
      'available',
      'provide',
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  /// Get services information
  String _getServicesInfo() {
    return '''🛠️ **Services We Offer**

Service Sphere connects you with verified service providers in various categories:

• **Plumbing** - Leaks, pipe repairs, drainage issues
• **Electrical** - Wiring, switches, lighting, repairs
• **Cleaning** - Home cleaning, maintenance, sanitation
• **Tailoring** - Stitching, alterations, custom clothing
• **Carpentry** - Furniture, doors, cabinets, woodwork
• **Painting** - Interior & exterior painting, renovations
• **AC Repair** - Maintenance, repairs, servicing
• **Beauty** - Hair, makeup, grooming services
• **Cooking** - Meal preparation, catering services
• **Tutoring** - Academic help, skills training

All our providers are verified and rated by customers. You can browse their profiles, check ratings, and book services directly!''';
  }

  /// Check if asking about pricing
  bool _isAskingAboutPricing(String message) {
    final keywords = [
      'price',
      'pricing',
      'cost',
      'how much',
      'charges',
      'rate',
      'expensive',
      'afford',
      'budget',
    ];
    return keywords.any((keyword) => message.contains(keyword));
  }

  /// Get pricing information
  String _getPricingInfo() {
    return '''💰 **Pricing Information**

**How Pricing Works:**
• Prices vary based on the service type and provider
• Each provider sets their own rates
• You can see the estimated price before booking
• No hidden charges or surprise fees

**Price Variations:**
• Basic services: Affordable and competitive
• Complex/specialized services: Higher rates
• Emergency/urgent services: May have premium rates

**Ways to Save:**
✅ Compare different providers' prices
✅ Book during regular hours (may be cheaper than emergencies)
✅ Book in advance for better rates
✅ Check provider reviews for value

You can browse providers and see their estimated prices before making a booking decision!''';
  }

  /// Get default response
  String _getDefaultResponse(String message) {
    return '''Hi! 👋 I'm here to help you with Service Sphere.

You can ask me about:
• **Finding services** - "Find me a plumber nearby"
• **How to book** - "How do I book a service?"
• **Payment** - "What payment methods do you accept?"
• **Pricing** - "How much does a service cost?"
• **Available services** - "What services do you offer?"

What can I help you with?''';
  }
}
