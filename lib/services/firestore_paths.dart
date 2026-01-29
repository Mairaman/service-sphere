// lib/utils/firestore_paths.dart
// Centralized Firestore collection & field names for easy schema mapping

class FirestorePaths {
  // ========== COLLECTIONS ==========
  static const String users = 'users';
  static const String providers = 'providers';
  static const String seekers = 'seekers';
  static const String admins = 'admins';
  static const String categories = 'categories';
  static const String bookings = 'bookings';
  static const String serviceCategories = 'service_categories';
  static const String temp = 'temp';
  static const String chats = 'chats';
  static const String messages = 'messages';
  static const String reviews = 'reviews';
  static const String notifications = 'notifications';
  static const String services = 'services';

  // ========== COMMON FIELDS ==========
  static const String id = 'id';
  static const String favorites = 'favorites';
  static const String name = 'name';
  static const String fullName = 'fullName';
  static const String email = 'email';
  static const String phone = 'phone';
  static const String userType = 'userType';
  static const String profession = 'profession';
  static const String rating = 'rating';
  static const String totalJobs = 'totalJobs';
  static const String hourlyRate = 'hourlyRate';
  static const String isVerified = 'isVerified';
  static const String isAvailable = 'isAvailable';
  static const String skills = 'skills';
  static const String description = 'description';
  static const String icon = 'icon';
  static const String profilePicture = 'profilePicture';
  static const String createdAt = 'createdAt';
  static const String updatedAt = 'updatedAt';
  static const String isActive = 'isActive';
  static const String distance = 'distance';
  
  // ========== BOOKING FIELDS ==========
  static const String seekerId = 'seekerId';
  static const String providerId = 'providerId';
  static const String seekerName = 'seekerName';
  static const String providerName = 'providerName';
  static const String serviceType = 'serviceType';
  static const String bookingDate = 'bookingDate';
  static const String timeSlot = 'timeSlot';
  static const String duration = 'duration';
  static const String totalAmount = 'totalAmount';
  static const String status = 'status';
  static const String address = 'address';
  static const String seekerPhone = 'seekerPhone';
  static const String providerPhone = 'providerPhone';
  static const String review = 'review';
  static const String isPaid = 'isPaid';
  static const String cancelReason = 'cancelReason';
  
  // ========== CHAT FIELDS ==========
  static const String chatId = 'chatId';
  static const String senderId = 'senderId';
  static const String receiverId = 'receiverId';
  static const String senderName = 'senderName';
  static const String content = 'content';
  static const String type = 'type';
  static const String imageUrl = 'imageUrl';
  static const String latitude = 'latitude';
  static const String longitude = 'longitude';
  static const String bookingId = 'bookingId';
  static const String sentTime = 'sentTime';
  static const String readTime = 'readTime';
  static const String deliveredTime = 'deliveredTime';
  static const String isEdited = 'isEdited';
  static const String isDeleted = 'isDeleted';
  static const String lastMessage = 'lastMessage';
  static const String lastMessageTime = 'lastMessageTime';
  static const String unreadCount = 'unreadCount';
  static const String isSeekerOnline = 'isSeekerOnline';
  static const String isProviderOnline = 'isProviderOnline';
  static const String seekerProfileImage = 'seekerProfileImage';
  static const String providerProfileImage = 'providerProfileImage';
  
  // ========== REVIEW FIELDS ==========
  static const String reviewerId = 'reviewerId';
  static const String reviewedId = 'reviewedId';
  static const String reviewerName = 'reviewerName';
  static const String comment = 'comment';
  static const String reviewDate = 'reviewDate';
  static const String reviewerType = 'reviewerType';
  
  // ========== NOTIFICATION FIELDS ==========
  static const String userId = 'userId';
  static const String title = 'title';
  static const String message = 'message';
  static const String notificationType = 'type';
  static const String isRead = 'isRead';
  static const String data = 'data';
  
  // ========== PROVIDER SPECIFIC FIELDS ==========
  static const String cnic = 'cnic';
  static const String serviceDescription = 'serviceDescription';
  static const String portfolioImages = 'portfolioImages';
  static const String availability = 'availability';
  static const String serviceAreas = 'serviceAreas';
  static const String totalEarnings = 'totalEarnings';
  static const String averageResponseTime = 'averageResponseTime';
  static const String acceptanceRate = 'acceptanceRate';
  
  // ========== SERVICE FIELDS ==========
  static const String category = 'category';
  static const String averageRating = 'averageRating';
  static const String totalProviders = 'totalProviders';
  static const String commonSkills = 'commonSkills';
  static const String startingPrice = 'startingPrice';
  
  // ========== CATEGORY FIELDS ==========
  static const String sortOrder = 'sortOrder';
  
  // ========== STORAGE FOLDERS ==========
  static const String profilePicturesFolder = 'profile_pictures';
  static const String portfolioImagesFolder = 'portfolio_images';
  static const String cnicDocumentsFolder = 'cnic_documents';
  static const String chatImagesFolder = 'chat_images';
  static const String serviceImagesFolder = 'service_images';

  // ========== HELPER METHODS ==========
  static List<String> get allCollections => [
    users, providers, seekers, admins, categories, bookings,
    serviceCategories, chats, messages, reviews, notifications, services
  ];

  static bool isValidCollection(String collectionName) {
    return allCollections.contains(collectionName);
  }

  static String getUserCollection(String userType) {
    switch (userType.toLowerCase()) {
      case 'provider':
        return providers;
      case 'seeker':
        return seekers;
      case 'admin':
        return admins;
      default:
        return users;
    }
  }

  // Get common fields for a collection type
  static List<String> getCommonUserFields() {
    return [
      id, fullName, email, phone, userType, profilePicture,
      rating, totalJobs, isVerified, createdAt, updatedAt
    ];
  }

  static List<String> getProviderFields() {
    return [
      ...getCommonUserFields(),
      profession, hourlyRate, skills, isAvailable,
      cnic, serviceDescription, availability, serviceAreas,
      totalEarnings, distance
    ];
  }

  static List<String> getBookingFields() {
    return [
      id, seekerId, providerId, seekerName, providerName,
      serviceType, description, bookingDate, timeSlot,
      duration, totalAmount, status, address, createdAt,
      seekerPhone, providerPhone, review, isPaid
    ];
  }

  static List<String> getChatFields() {
    return [
      id, chatId, senderId, receiverId, senderName,
      content, type, sentTime, readTime, deliveredTime,
      isEdited, isDeleted, imageUrl, bookingId
    ];
  }

  // Field validation
  static bool isRequiredField(String collection, String field) {
    final requiredFields = {
      users: [fullName, email, userType],
      providers: [fullName, email, profession, userType],
      seekers: [fullName, email, userType],
      bookings: [seekerId, providerId, serviceType, status],
      categories: [name, icon],
    };

    return requiredFields[collection]?.contains(field) ?? false;
  }
}
