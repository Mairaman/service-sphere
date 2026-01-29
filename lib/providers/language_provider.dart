import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _languageKey = 'selected_language';
  static const String _defaultLanguage = 'en';
  
  late SharedPreferences _prefs;
  String _currentLanguage = _defaultLanguage;
  
  String get currentLanguage => _currentLanguage;
  
  // Available languages
  static const List<String> supportedLanguages = ['en', 'ur'];
  static const Map<String, String> languageNames = {
    'en': 'English',
    'ur': 'اردو',
  };
  
  /// Initialize the language provider
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _currentLanguage = _prefs.getString(_languageKey) ?? _defaultLanguage;
    notifyListeners();
  }
  
  /// Change language
  Future<void> changeLanguage(BuildContext context, String languageCode) async {
    if (!supportedLanguages.contains(languageCode)) {
      print('Unsupported language: $languageCode');
      return;
    }
    
    _currentLanguage = languageCode;
    
    // Change locale in easy_localization using context
    await context.setLocale(Locale(languageCode));
    
    // Save preference
    await _prefs.setString(_languageKey, languageCode);
    
    notifyListeners();
  }
  
  /// Get current locale
  Locale get currentLocale => Locale(_currentLanguage);
  
  /// Get all supported locales
  static List<Locale> get supportedLocales {
    return supportedLanguages.map((lang) => Locale(lang)).toList();
  }
}

// Global navigator key for changing locale
final navigatorKey = GlobalKey<NavigatorState>();
