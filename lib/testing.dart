import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/firebase_options.dart';
import 'package:service_sphere/providers/provider_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/providers/booking_provider.dart';
import 'package:service_sphere/providers/chat_provider.dart';
import 'package:service_sphere/screens/Admin/admin_login.dart';
import 'package:service_sphere/screens/auth/welcome_screen.dart';
import 'package:service_sphere/screens/auth/login_screen.dart';
import 'package:service_sphere/screens/seeker/service_seeker_home.dart';
import 'package:service_sphere/screens/seeker/temp_initialize_categories_screen.dart';
import 'package:service_sphere/utils/colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
   runApp(
    MultiProvider(
      providers: [
    ChangeNotifierProvider(create: (_) => UserProvider()),
    ChangeNotifierProvider(create: (_) => BookingProvider()),
    ChangeNotifierProvider(create: (_) => ProviderProvider()),
    ChangeNotifierProvider(create: (_) => ChatProvider()), // Add this
  ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Service Sphere',
      theme: ThemeData(
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
        ),
      ),
      home: AdminLoginScreen(),
      routes: {
        '/seeker-home': (context) => ServiceSeekerHome(),
        '/login': (context) => LoginScreen(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}