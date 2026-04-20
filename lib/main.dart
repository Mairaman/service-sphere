import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/firebase_options.dart';
import 'package:service_sphere/providers/provider_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/providers/booking_provider.dart';
import 'package:service_sphere/providers/chat_provider.dart';
import 'package:service_sphere/providers/admin_provider.dart';
import 'package:service_sphere/providers/language_provider.dart';
import 'package:service_sphere/providers/language_provider.dart' show navigatorKey;
import 'package:service_sphere/providers/theme_provider.dart';
import 'package:service_sphere/utils/app_themes.dart';
import 'package:service_sphere/screens/auth/welcome_screen.dart';
import 'package:service_sphere/screens/auth/login_screen.dart';
import 'package:service_sphere/screens/seeker/service_seeker_home.dart';
import 'package:service_sphere/screens/admin/admin_login.dart';
import 'package:service_sphere/screens/admin/admin_dashboard.dart';
import 'package:service_sphere/screens/admin/users/users_list_screen.dart';
import 'package:service_sphere/screens/admin/users/user_detail_screen.dart';
import 'package:service_sphere/screens/admin/categories/categories_list_screen.dart';
import 'package:service_sphere/screens/admin/categories/add_category_screen.dart';
import 'package:service_sphere/screens/admin/reports/reports_screen.dart';
import 'package:service_sphere/screens/admin/provider_verification_screen.dart';
import 'package:service_sphere/screens/admin/activity_logs_screen.dart';
import 'package:service_sphere/screens/settings/app_settings_screen.dart';
import 'package:service_sphere/utils/colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize easy_localization
  await EasyLocalization.ensureInitialized();
  
  // Load environment variables (.env file)
  await dotenv.load(fileName: ".env");
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize LanguageProvider
  final languageProvider = LanguageProvider();
  await languageProvider.initialize();

  // Initialize ThemeProvider
  final themeProvider = ThemeProvider();
  await themeProvider.initialize();

  runApp( 
    EasyLocalization(
      supportedLocales: LanguageProvider.supportedLocales,
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: languageProvider.currentLocale,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => UserProvider()),
          ChangeNotifierProvider(create: (_) => BookingProvider()),
          ChangeNotifierProvider(create: (_) => ProviderProvider()),
          ChangeNotifierProvider(create: (_) => ChatProvider()),
          ChangeNotifierProvider(create: (_) => AdminProvider()),
          ChangeNotifierProvider(create: (_) => languageProvider),
          ChangeNotifierProvider(create: (_) => themeProvider),
        ],
        child: MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'app_name'.tr(),
      theme: AppThemes.lightTheme,
      darkTheme: AppThemes.darkTheme,
      themeMode: context.watch<ThemeProvider>().isDarkMode
          ? ThemeMode.dark
          : ThemeMode.light,
      home: WelcomeScreen(),
      routes: {
        '/welcome': (context) => WelcomeScreen(),
        '/seeker-home': (context) => ServiceSeekerHome(),
        '/login': (context) => LoginScreen(),
        '/settings': (context) => AppSettingsScreen(),
        // Admin Routes
        '/admin-login': (context) => AdminLoginScreen(),
        '/admin-dashboard': (context) => AdminDashboard(),
        '/admin-users': (context) => UsersListScreen(),
        '/admin-categories': (context) => CategoriesListScreen(),
        '/admin-add-category': (context) => AddCategoryScreen(),
        '/admin-reports': (context) => ReportsScreen(),
        '/admin-verification': (context) => ProviderVerificationScreen(),
        '/admin-logs': (context) => ActivityLogsScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name?.startsWith('/admin-user-detail/') ?? false) {
          final userId = settings.name!.split('/').last;
          return MaterialPageRoute(
            builder: (context) => UserDetailScreen(userId: userId),
          );
        }
        return null;
      },
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}