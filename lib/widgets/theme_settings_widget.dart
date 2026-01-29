import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/theme_provider.dart';

class ThemeSettingsWidget extends StatelessWidget {
  const ThemeSettingsWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return ListTile(
          leading: Icon(
            themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
          ),
          title: Text(
            themeProvider.isDarkMode ? 'Dark Mode' : 'Light Mode',
          ),
          subtitle: Text(
            themeProvider.isDarkMode
                ? 'Currently using dark theme'
                : 'Currently using light theme',
          ),
          trailing: Switch(
            value: themeProvider.isDarkMode,
            onChanged: (value) {
              themeProvider.toggleDarkMode();
            },
          ),
        );
      },
    );
  }
}
