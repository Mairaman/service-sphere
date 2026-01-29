class Validators {
  // Email validation
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    
    final emailRegex = RegExp(
      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
      caseSensitive: false,
    );
    
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email address';
    }
    
    return null;
  }

  // Password validation
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    
    return null;
  }

  // Phone number validation (Pakistan format)
  static String? validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Phone number is required';
    }
    
    // Remove spaces, dashes, and plus sign for validation
    final cleaned = value.replaceAll(RegExp(r'[\s\-+()]'), '');
    
    // Check if it's a valid number
    if (!RegExp(r'^\d+$').hasMatch(cleaned)) {
      return 'Please enter a valid phone number';
    }
    
    // Check length (Pakistan numbers are usually 10-12 digits)
    if (cleaned.length < 10 || cleaned.length > 12) {
      return 'Phone number should be 10-12 digits';
    }
    
    return null;
  }

  // CNIC validation (Pakistan format)
  static String? validateCNIC(String? value) {
    if (value == null || value.isEmpty) {
      return 'CNIC is required';
    }
    
    // Format: XXXXX-XXXXXXX-X
    final cnicRegex = RegExp(r'^\d{5}-\d{7}-\d{1}$');
    
    if (!cnicRegex.hasMatch(value)) {
      return 'Please enter CNIC in format: 12345-1234567-1';
    }
    
    return null;
  }

  // Name validation
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }
    
    if (value.length < 2) {
      return 'Name must be at least 2 characters';
    }
    
    // Check for valid characters (allow spaces, apostrophes, hyphens)
    if (!RegExp(r"^[a-zA-ZÀ-ÿ\s'-]+$").hasMatch(value)) {
      return 'Name contains invalid characters';
    }
    
    return null;
  }

  // Required field validation
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  // Hourly rate validation
  static String? validateHourlyRate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Hourly rate is required';
    }
    
    final rate = int.tryParse(value);
    if (rate == null) {
      return 'Please enter a valid number';
    }
    
    if (rate < 100) {
      return 'Rate must be at least Rs 100';
    }
    
    if (rate > 10000) {
      return 'Rate cannot exceed Rs 10,000';
    }
    
    return null;
  }

  // Description validation
  static String? validateDescription(String? value, {int minLength = 10, int maxLength = 500}) {
    if (value == null || value.isEmpty) {
      return 'Description is required';
    }
    
    if (value.length < minLength) {
      return 'Description must be at least $minLength characters';
    }
    
    if (value.length > maxLength) {
      return 'Description cannot exceed $maxLength characters';
    }
    
    return null;
  }

  // Address validation
  static String? validateAddress(String? value) {
    if (value == null || value.isEmpty) {
      return 'Address is required';
    }
    
    if (value.length < 10) {
      return 'Please enter a complete address';
    }
    
    return null;
  }

  // Service area validation
  static String? validateServiceArea(String? value) {
    if (value == null || value.isEmpty) {
      return 'Service area is required';
    }
    
    // Check if it's a list of areas
    final areas = value.split(',').map((area) => area.trim()).toList();
    if (areas.isEmpty) {
      return 'Please enter at least one service area';
    }
    
    return null;
  }

  // Booking description validation
  static String? validateBookingDescription(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please describe what service you need';
    }
    
    if (value.trim().length < 10) {
      return 'Please provide more details (at least 10 characters)';
    }
    
    return null;
  }

  // Date validation (future date)
  static String? validateFutureDate(DateTime? date) {
    if (date == null) {
      return 'Please select a date';
    }
    
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDate = DateTime(date.year, date.month, date.day);
    
    if (selectedDate.isBefore(today)) {
      return 'Date cannot be in the past';
    }
    
    return null;
  }

  // Time slot validation
  static String? validateTimeSlot(String? value, List<String> availableSlots) {
    if (value == null || value.isEmpty) {
      return 'Please select a time slot';
    }
    
    if (!availableSlots.contains(value)) {
      return 'Selected time slot is not available';
    }
    
    return null;
  }

  // Duration validation
  static String? validateDuration(int? value, {int min = 1, int max = 8}) {
    if (value == null) {
      return 'Please select duration';
    }
    
    if (value < min) {
      return 'Duration must be at least $min hour';
    }
    
    if (value > max) {
      return 'Duration cannot exceed $max hours';
    }
    
    return null;
  }

  // Rating validation (1-5)
  static String? validateRating(double? value) {
    if (value == null) {
      return 'Please provide a rating';
    }
    
    if (value < 1 || value > 5) {
      return 'Rating must be between 1 and 5';
    }
    
    return null;
  }

  // Review text validation
  static String? validateReview(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please write a review';
    }
    
    if (value.trim().length < 10) {
      return 'Review must be at least 10 characters';
    }
    
    if (value.trim().length > 500) {
      return 'Review cannot exceed 500 characters';
    }
    
    return null;
  }

  // Helper: Combine multiple validators
  static String? combineValidators(List<String? Function()> validators) {
    for (final validator in validators) {
      final error = validator();
      if (error != null) return error;
    }
    return null;
  }

  // Helper: Validate form field
  static String? validateField({
    required String? value,
    required String fieldName,
    bool isRequired = true,
    int? minLength,
    int? maxLength,
    RegExp? pattern,
    String? customMessage,
  }) {
    if (isRequired && (value == null || value.trim().isEmpty)) {
      return customMessage ?? '$fieldName is required';
    }
    
    if (value == null) return null;
    
    if (minLength != null && value.length < minLength) {
      return customMessage ?? '$fieldName must be at least $minLength characters';
    }
    
    if (maxLength != null && value.length > maxLength) {
      return customMessage ?? '$fieldName cannot exceed $maxLength characters';
    }
    
    if (pattern != null && !pattern.hasMatch(value)) {
      return customMessage ?? 'Invalid $fieldName format';
    }
    
    return null;
  }
}