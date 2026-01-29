// lib/utils/routes.dart
import 'package:flutter/material.dart';
import 'package:service_sphere/models/booking_model.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/registration_screen.dart';
import '../screens/seeker/service_seeker_home.dart';
import '../screens/seeker/service_categories_screen.dart';
import '../screens/seeker/provider_detail_screen.dart';
import '../screens/seeker/booking/booking_confirmation_screen.dart';
import '../screens/seeker/booking/booking_history_screen.dart';
import '../screens/provider/provider_dashboard.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/shared/chat_detail_screen.dart';

class RouteNames {
  static const String login = '/login';
  static const String register = '/register';
  static const String seekerHome = '/seekerHome';
  static const String providerHome = '/providerHome';
  static const String adminHome = '/adminHome';
  static const String serviceCategories = '/serviceCategories';
  static const String providerDetail = '/providerDetail';
  static const String bookingConfirmation = '/bookingConfirmation';
  static const String bookingHistory = '/bookingHistory';
  static const String favorites = '/favorites';
  static const String chatDetail = '/chatDetail';
}

class AppRoutes {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.login:
        return MaterialPageRoute(builder: (_) => LoginScreen());
      case RouteNames.register:
        return MaterialPageRoute(builder: (_) => RegistrationScreen());
      case RouteNames.seekerHome:
        return MaterialPageRoute(builder: (_) => ServiceSeekerHome());
      case RouteNames.providerHome:
        return MaterialPageRoute(builder: (_) => ProviderDashboard());
      case RouteNames.adminHome:
        return MaterialPageRoute(builder: (_) => AdminDashboard());
      case RouteNames.serviceCategories:
        return MaterialPageRoute(builder: (_) => ServiceCategoriesScreen());
      case RouteNames.providerDetail:
        // Expect a full provider Map to be passed in arguments under key 'provider'
        final args = settings.arguments as Map<String, dynamic>?;
        final provider = args != null ? args['provider'] as Map<String, dynamic>? : null;
        return MaterialPageRoute(
          builder: (_) => ProviderDetailScreen(
            provider: provider ?? {},
          ),
        );
      case RouteNames.bookingConfirmation:
        // Only need provider data for BookingConfirmationScreen
        final args = settings.arguments as Map<String, dynamic>?;
        final provider = args != null ? args['provider'] as Map<String, dynamic>? : null;
        // Optional: If there's a pre-existing booking to edit
        final booking = args != null ? args['booking'] as BookingModel? : null;
        
        return MaterialPageRoute(
          builder: (_) => BookingConfirmationScreen(
            provider: provider ?? {},
            booking: booking,
          ),
        );
      case RouteNames.bookingHistory:
        return MaterialPageRoute(builder: (_) => BookingHistoryScreen());
      case RouteNames.chatDetail:
        final args = settings.arguments as Map<String, dynamic>? ?? {};
        return MaterialPageRoute(
          builder: (_) => ChatDetailScreen(
            provider: args['provider'] ?? {},
            chatId: args['chatId'],
          ),
        );
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}