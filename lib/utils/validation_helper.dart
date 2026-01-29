class ValidationHelper {
  // Email validation
  static bool isValidEmail(String email) {
    // Simple, permissive email validation
    final regex = RegExp(r"^[^\s@]+@[^\s@]+\.[^\s@]+$");
    return regex.hasMatch(email);
  }

  // Phone number validation (Pakistan-friendly)
  static bool isValidPhone(String phone) {
    // Allow digits, spaces, +, -, parentheses; require at least 10 digits
    final digitsOnly = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 10) return false;
    final regex = RegExp(r'^\+?[0-9\s\-\(\)]+$');
    return regex.hasMatch(phone);
  }

  // CNIC validation (Pakistan format)
  static bool isValidCNIC(String cnic) {
    // Pakistani CNIC format: 12345-1234567-1 or 1234512345671
    final regex = RegExp(r'^\d{5}-\d{7}-\d{1}$');
    return regex.hasMatch(cnic);
  }

  // CNIC without dashes
  static bool isValidCNICSimple(String cnic) {
    final cleaned = cnic.replaceAll(RegExp(r'[^0-9]'), '');
    return cleaned.length == 13;
  }

  // Required field validation
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  // Password validation
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Password is required';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  // Email validation with error message
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return 'Email is required';
    }
    if (!isValidEmail(email)) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  // Phone validation with error message
  static String? validatePhone(String? phone) {
    if (phone == null || phone.isEmpty) {
      return 'Phone number is required';
    }
    if (!isValidPhone(phone)) {
      return 'Please enter a valid phone number (at least 10 digits)';
    }
    return null;
  }

  // Name validation
  static String? validateName(String? name) {
    if (name == null || name.isEmpty) {
      return 'Name is required';
    }
    if (name.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (RegExp(r'[0-9]').hasMatch(name)) {
      return 'Name should not contain numbers';
    }
    return null;
  }

  // Password confirmation
  static String? validatePasswordConfirmation(String? password, String? confirmPassword) {
    if (confirmPassword == null || confirmPassword.isEmpty) {
      return 'Please confirm your password';
    }
    if (password != confirmPassword) {
      return 'Passwords do not match';
    }
    return null;
  }

  // Address validation
  static String? validateAddress(String? address) {
    if (address == null || address.isEmpty) {
      return 'Address is required';
    }
    if (address.length < 10) {
      return 'Please enter a complete address';
    }
    return null;
  }

  // Numeric validation
  static String? validateNumeric(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    if (double.tryParse(value) == null) {
      return '$fieldName must be a number';
    }
    return null;
  }

  // URL validation
  static bool isValidUrl(String url) {
    final regex = RegExp(
      r'^https?://' // http:// or https://
      r'(?:(?:[A-Z0-9](?:[A-Z0-9-]{0,61}[A-Z0-9])?\.)+[A-Z]{2,6}\.?|' // domain
      r'localhost|' // localhost
      r'\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})' // IP
      r'(?::\d+)?' // port
      r'(?:/?|[/?]\S+)$',
      caseSensitive: false,
    );
    return regex.hasMatch(url);
  }

  // Age validation (must be at least 18)
  static String? validateAge(String? birthDate) {
    if (birthDate == null || birthDate.isEmpty) {
      return 'Date of birth is required';
    }
    
    try {
      final date = DateTime.parse(birthDate);
      final now = DateTime.now();
      final age = now.year - date.year - (now.month > date.month || (now.month == date.month && now.day >= date.day) ? 0 : 1);
      
      if (age < 18) {
        return 'You must be at least 18 years old';
      }
      if (age > 100) {
        return 'Please enter a valid date of birth';
      }
    } catch (e) {
      return 'Invalid date format';
    }
    
    return null;
  }

  // OTP validation
  static String? validateOTP(String? otp) {
    if (otp == null || otp.isEmpty) {
      return 'OTP is required';
    }
    if (otp.length != 6) {
      return 'OTP must be 6 digits';
    }
    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      return 'OTP must contain only numbers';
    }
    return null;
  }

  // Price validation
  static String? validatePrice(String? price) {
    if (price == null || price.isEmpty) {
      return 'Price is required';
    }
    final numericPrice = double.tryParse(price);
    if (numericPrice == null) {
      return 'Price must be a number';
    }
    if (numericPrice <= 0) {
      return 'Price must be greater than 0';
    }
    if (numericPrice > 1000000) {
      return 'Price is too high';
    }
    return null;
  }

  // Rating validation (1-5)
  static String? validateRating(String? rating) {
    if (rating == null || rating.isEmpty) {
      return 'Rating is required';
    }
    final numericRating = double.tryParse(rating);
    if (numericRating == null) {
      return 'Rating must be a number';
    }
    if (numericRating < 1 || numericRating > 5) {
      return 'Rating must be between 1 and 5';
    }
    return null;
  }

  // Service description validation
  static String? validateDescription(String? description) {
    if (description == null || description.isEmpty) {
      return 'Description is required';
    }
    if (description.length < 20) {
      return 'Description must be at least 20 characters';
    }
    if (description.length > 1000) {
      return 'Description must be less than 1000 characters';
    }
    return null;
  }

  // Card number validation
  static bool isValidCardNumber(String cardNumber) {
    final cleaned = cardNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length < 13 || cleaned.length > 19) return false;
    
    // Luhn algorithm check
    int sum = 0;
    bool alternate = false;
    for (int i = cleaned.length - 1; i >= 0; i--) {
      int digit = int.parse(cleaned[i]);
      if (alternate) {
        digit *= 2;
        if (digit > 9) {
          digit = (digit % 10) + 1;
        }
      }
      sum += digit;
      alternate = !alternate;
    }
    return (sum % 10 == 0);
  }

  // Card expiry date validation
  static bool isValidExpiryDate(String expiryDate) {
    final regex = RegExp(r'^(0[1-9]|1[0-2])\/([0-9]{2})$');
    if (!regex.hasMatch(expiryDate)) return false;
    
    final parts = expiryDate.split('/');
    final month = int.parse(parts[0]);
    final year = int.parse('20${parts[1]}'); // Assuming 2000s
    
    final now = DateTime.now();
    final expiry = DateTime(year, month + 1, 0); // Last day of expiry month
    
    return expiry.isAfter(now);
  }

  // CVV validation
  static bool isValidCVV(String cvv) {
    return RegExp(r'^[0-9]{3,4}$').hasMatch(cvv);
  }

  // Validate all fields in a registration form
  static Map<String, String?> validateRegistration({
    String? name,
    String? email,
    String? phone,
    String? password,
    String? confirmPassword,
    String? cnic,
  }) {
    return {
      'name': validateName(name),
      'email': validateEmail(email),
      'phone': validatePhone(phone),
      'password': validatePassword(password),
      'confirmPassword': validatePasswordConfirmation(password, confirmPassword),
      'cnic': cnic != null && cnic.isNotEmpty ? 
              (isValidCNIC(cnic) ? null : 'Invalid CNIC format') : null,
    };
  }

  // Validate provider registration
  static Map<String, String?> validateProviderRegistration({
    String? name,
    String? email,
    String? phone,
    String? password,
    String? confirmPassword,
    String? profession,
    String? hourlyRate,
    String? address,
    String? description,
  }) {
    final errors = validateRegistration(
      name: name,
      email: email,
      phone: phone,
      password: password,
      confirmPassword: confirmPassword,
    );
    
    errors.addAll({
      'profession': validateRequired(profession, 'Profession'),
      'hourlyRate': validatePrice(hourlyRate),
      'address': validateAddress(address),
      'description': validateDescription(description),
    });
    
    return errors;
  }

  // Check if form has any errors
  static bool hasErrors(Map<String, String?> errors) {
    return errors.values.any((error) => error != null);
  }

  // Get first error message
  static String? getFirstError(Map<String, String?> errors) {
    return errors.values.firstWhere(
      (error) => error != null,
      orElse: () => null,
    );
  }

  // Clear all validation errors
  static Map<String, String?> clearErrors() {
    return {};
  }
}