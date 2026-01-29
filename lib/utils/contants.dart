class FirebaseConstants {
  // Firestore Collections
  static const String usersCollection = 'users';
  static const String providersCollection = 'providers';
  static const String seekersCollection = 'seekers';
  static const String servicesCollection = 'services';
  static const String bookingsCollection = 'bookings';
  static const String chatsCollection = 'chats';
  static const String messagesCollection = 'messages';
  static const String reviewsCollection = 'reviews';
  static const String notificationsCollection = 'notifications';

  // Storage Folders
  static const String profilePicturesFolder = 'profile_pictures';
  static const String portfolioImagesFolder = 'portfolio_images';
  static const String cnicDocumentsFolder = 'cnic_documents';
}

class AppConstants {
  // App Constants
  static const String appName = 'Service Sphere';
  static const String currencySymbol = 'Rs';
  static const double defaultServiceRadius = 10.0; // 10km radius

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double borderRadius = 12.0;
  static const double buttonHeight = 50.0;

  // Validation Regex
  static final RegExp emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp phoneRegex = RegExp(r'^03[0-9]{9}$'); // Pakistani number
  static final RegExp cnicRegex = RegExp(r'^[0-9]{13}$');
}