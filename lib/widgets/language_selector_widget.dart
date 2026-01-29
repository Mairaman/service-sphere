import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/providers/language_provider.dart';
import 'package:service_sphere/utils/colors.dart';

class LanguageSelectorWidget extends StatelessWidget {
  final bool isCompact;

  const LanguageSelectorWidget({
    Key? key,
    this.isCompact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, _) {
        if (isCompact) {
          // Compact dropdown version
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButton<String>(
              value: languageProvider.currentLanguage,
              underline: SizedBox(),
              items: LanguageProvider.supportedLanguages.map((lang) {
                return DropdownMenuItem(
                  value: lang,
                  child: Text(
                    LanguageProvider.languageNames[lang] ?? lang,
                    style: const TextStyle(fontSize: 14),
                  ),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  languageProvider.changeLanguage(context, newValue);
                }
              },
            ),
          );
        }

        // Full card version
        return Card(
          margin: const EdgeInsets.all(16),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'language'.tr(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: LanguageProvider.supportedLanguages.map((lang) {
                    final isSelected = languageProvider.currentLanguage == lang;
                    return ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isSelected
                            ? AppColors.primary
                            : AppColors.primary.withOpacity(0.2),
                        foregroundColor: isSelected
                            ? Colors.white
                            : AppColors.primary,
                      ),
                      onPressed: () {
                        languageProvider.changeLanguage(context, lang);
                      },
                      child: Text(
                        LanguageProvider.languageNames[lang] ?? lang,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Simple language toggle button
class LanguageToggleButton extends StatelessWidget {
  final bool showText;

  const LanguageToggleButton({
    Key? key,
    this.showText = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, _) {
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              // Toggle between English and Urdu
              final newLang =
                  languageProvider.currentLanguage == 'en' ? 'ur' : 'en';
              languageProvider.changeLanguage(context, newLang);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, size: 20),
                  if (showText) ...[
                    const SizedBox(width: 8),
                    Text(
                      LanguageProvider.languageNames[
                              languageProvider.currentLanguage] ??
                          'EN',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
