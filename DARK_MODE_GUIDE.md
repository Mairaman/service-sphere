# Dark Mode Integration Guide

## Features Implemented

### 1. **Theme Provider** (`lib/providers/theme_provider.dart`)
- Manages dark/light mode state
- Persists theme preference using `SharedPreferences`
- Provides methods to toggle and set theme

### 2. **App Themes** (`lib/utils/app_themes.dart`)
- Light theme with full Material Design styling
- Dark theme with optimized colors for reduced eye strain
- Includes themes for:
  - AppBar
  - Buttons (Elevated, Text, Outlined)
  - Input Fields
  - Cards
  - Text styles
  - Bottom Navigation Bar
  - Chips

### 3. **Settings Screen** (`lib/screens/settings/app_settings_screen.dart`)
- User-friendly settings interface
- Theme toggle switch
- Language selection
- App version and contact info

### 4. **Theme Settings Widget** (`lib/widgets/theme_settings_widget.dart`)
- Reusable ListTile for theme selection
- Can be added to any settings/profile screen
- Shows current theme mode with icon

## Usage

### 1. Access Settings
```dart
// Navigate to settings screen
Navigator.pushNamed(context, '/settings');
```

### 2. Use Theme in Custom Widgets
```dart
// Get current theme
final isDarkMode = context.watch<ThemeProvider>().isDarkMode;

// Use theme colors
Container(
  color: Theme.of(context).scaffoldBackgroundColor,
  child: Text(
    'Hello',
    style: Theme.of(context).textTheme.bodyMedium,
  ),
)
```

### 3. Add Theme Toggle to Any Screen
```dart
import 'package:service_sphere/widgets/theme_settings_widget.dart';

ListView(
  children: [
    ThemeSettingsWidget(),
    // Other widgets
  ],
)
```

### 4. Programmatically Toggle Theme
```dart
final themeProvider = context.read<ThemeProvider>();
themeProvider.toggleDarkMode();
// or
themeProvider.setDarkMode(true);
```

## Color Scheme

### Light Theme
- Primary: Blue (#4C8CAF)
- Background: Light Gray (#F5F5F5)
- Surface: White (#FFFFFF)
- Text: Dark (#1C1B1F)

### Dark Theme
- Primary: Dark Blue (#08477F)
- Background: Almost Black (#121212)
- Surface: Dark Gray (#2A2A2A)
- Text: White (#FFFFFF)

## Material 3 Support
- Both themes use Material 3 design system
- Modern rounded corners on buttons and inputs
- Improved color contrast for accessibility

## Persistence
- Theme preference is saved automatically
- Survives app restart
- Uses device's native SharedPreferences

## Integration Points

### Already Integrated:
✅ main.dart - Theme initialization and application
✅ Theme Provider - State management
✅ App Settings Screen - UI for toggling theme
✅ Theme Settings Widget - Reusable component

### Optional Enhancements:
- Add to user profile screen
- Add theme selection in onboarding
- System dark mode detection
- Custom theme creation

## File Structure
```
lib/
├── providers/
│   └── theme_provider.dart
├── utils/
│   └── app_themes.dart
├── widgets/
│   └── theme_settings_widget.dart
└── screens/
    └── settings/
        └── app_settings_screen.dart
```
