/// App-wide category constants
/// This is the single source of truth for all categories in the app
class CategoryConstants {
  // List of all available categories
  static const List<String> allCategories = [
    'ac_repair',
    'baby_sitter',
    'beauty',
    'carpentary',
    'cleaning',
    'electrician',
    'gardening',
    'moving',
    'painting',
    'pest_control',
    'plumbing',
    'quran_teacher',
    'tailoring',
    'tutor',
  ];

  // Category display names (for UI)
  static const Map<String, String> categoryDisplayNames = {
    'ac_repair': 'AC Repair',
    'baby_sitter': 'Baby Sitter',
    'beauty': 'Beauty',
    'carpentary': 'Carpentary',
    'cleaning': 'Cleaning',
    'electrician': 'Electrician',
    'gardening': 'Gardening',
    'moving': 'Moving',
    'painting': 'Painting',
    'pest_control': 'Pest Control',
    'plumbing': 'Plumbing',
    'quran_teacher': 'Quran Teacher',
    'tailoring': 'Tailoring',
    'tutor': 'Tutor',
  };

  // Category icons
  static const Map<String, String> categoryIcons = {
    'ac_repair': '❄️',
    'baby_sitter': '👶',
    'beauty': '💄',
    'carpentary': '🪚',
    'cleaning': '🧹',
    'electrician': '⚡',
    'gardening': '🌿',
    'moving': '📦',
    'painting': '🎨',
    'pest_control': '🦟',
    'plumbing': '🔧',
    'quran_teacher': '📖',
    'tailoring': '🧵',
    'tutor': '📚',
  };

  // Get display name for a category
  static String getDisplayName(String category) {
    return categoryDisplayNames[category] ?? category;
  }

  // Get icon for a category
  static String getIcon(String category) {
    return categoryIcons[category] ?? '💼';
  }

  // Check if category is valid
  static bool isValidCategory(String category) {
    return allCategories.contains(category.toLowerCase());
  }

  // Convert display name to category key
  static String? getCategoryKey(String displayName) {
    for (var entry in categoryDisplayNames.entries) {
      if (entry.value.toLowerCase() == displayName.toLowerCase()) {
        return entry.key;
      }
    }
    return null;
  }
}
