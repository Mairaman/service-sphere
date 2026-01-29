import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/providers/theme_provider.dart';
import 'package:service_sphere/providers/language_provider.dart';
import 'package:service_sphere/widgets/theme_settings_widget.dart';

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Theme Settings Section
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Appearance',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          ThemeSettingsWidget(),
          Divider(height: 32),

          // Language Settings Section
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Language',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          Consumer<LanguageProvider>(
            builder: (context, languageProvider, _) {
              return ListTile(
                leading: Icon(Icons.language),
                title: Text('App Language'),
                subtitle: Text(
                  languageProvider.currentLocale.languageCode == 'en'
                      ? 'English'
                      : 'اردو',
                ),
                trailing: PopupMenuButton(
                  onSelected: (Locale locale) {
                    languageProvider.changeLanguage(context, locale.languageCode);
                  },
                  itemBuilder: (BuildContext context) => [
                    PopupMenuItem(
                      value: Locale('en'),
                      child: Text('English'),
                    ),
                    PopupMenuItem(
                      value: Locale('ur'),
                      child: Text('اردو'),
                    ),
                  ],
                ),
              );
            },
          ),
          Divider(height: 32),

          // App Info Section
          Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'About',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.info),
            title: Text('App Version'),
            subtitle: Text('1.0.0'),
          ),
          ListTile(
            leading: Icon(Icons.email),
            title: Text('Contact Support'),
            subtitle: Text('support@servicesphere.com'),
            onTap: () {
              // Add email support functionality
            },
          ),
        ],
      ),
    );
  }
}
