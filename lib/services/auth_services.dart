import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Get user stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register a new user
  // Register a new user - COMPLETE UPDATED VERSION
Future<UserModel> registerUser({
  required String fullName,
  required String email,
  required String phone,
  required String password,
  required String userType, // 'seeker' or 'provider'
  String? cnic,
  String? address,
  double? latitude,
  double? longitude,
  String? profilePicture,
  List<String>? portfolioImages,
  List<String>? serviceAreas,
  Map<String, dynamic>? workingHours,
  bool locationEnabled = true,
}) async {
  try {
    print('Starting registration for $email');
    
    // 1. Create user in Firebase Authentication
    UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final userId = userCredential.user!.uid;
    
    print('Firebase Auth user created: $userId');

    // 2. Prepare user data with ALL new fields
    Map<String, dynamic> userData = {
      'id': userId,
      'fullName': fullName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'userType': userType,
      'rating': 0.0,
      'totalJobs': 0,
      'address': address?.trim() ?? '',
      // Use server timestamp for createdAt/updatedAt to rely on server time
      'createdAt': FieldValue.serverTimestamp(),
      'isVerified': false,
      'latitude': latitude,
      'longitude': longitude,
      // Determine whether location is enabled (true when we have coords or a non-empty address)
      'locationEnabled': ((latitude != null && longitude != null) || (address != null && address.isNotEmpty)),
      'profilePicture': profilePicture,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // 3. Add provider-specific fields if userType is 'provider'
    if (userType == 'provider') {
      if (cnic == null) {
        throw Exception('CNIC is required for providers');
      }
      
      userData.addAll({
        'cnic': cnic.trim(),
        'isAvailable': true,
        'totalEarnings': 0.0,
        'portfolio': portfolioImages?.map((url) => {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'providerId': userId,
          'imageUrl': url,
          'title': 'Portfolio Image',
          'description': '',
          'category': 'other',
          'date': DateTime.now().toIso8601String(),
          'beforeAfter': 'work_in_progress',
        }).toList() ?? [],
        'portfolioImages': portfolioImages ?? [],
        'serviceAreas': serviceAreas ?? [],
        'serviceDescription': '',
        'workingHours': workingHours ?? {
          'monday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'tuesday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'wednesday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'thursday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'friday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'saturday': {'start': '10:00', 'end': '14:00', 'enabled': false},
          'sunday': {'start': '10:00', 'end': '14:00', 'enabled': false},
        },
      });

      print('Saving provider data to Firestore...');
      
      // Store in providers collection
      await _firestore
        .collection(FirestorePaths.providers)
        .doc(userId)
        .set(userData);

      print('Provider data saved to providers collection');
        
    } else {
      // Add seeker-specific fields
      userData.addAll({
        'favorites': [],
      });

      print('Saving seeker data to Firestore...');
      
      // Store in seekers collection
      await _firestore
        .collection(FirestorePaths.seekers)
        .doc(userId)
        .set(userData);
        
      print('Seeker data saved to seekers collection');
    }

    // 4. Also store in main users collection (with basic info only)
    Map<String, dynamic> basicUserData = {
      'id': userId,
      'fullName': fullName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'userType': userType,
      'createdAt': FieldValue.serverTimestamp(),
      'profilePicture': profilePicture,
      'isVerified': false,
      'rating': 0.0,
      'totalJobs': 0,
    };

    // Include light-weight location info in central users doc as well
    basicUserData.addAll({
      'latitude': latitude,
      'longitude': longitude,
      'address': address?.trim() ?? '',
      'locationEnabled': ((latitude != null && longitude != null) || (address != null && address.isNotEmpty)),
    });

    await _firestore
      .collection(FirestorePaths.users)
      .doc(userId)
      .set(basicUserData);
      
    print('Basic user data saved to users collection');

    // 5. Send email verification (optional)
    await userCredential.user!.sendEmailVerification();
    print('Email verification sent');

    // 6. Return user model by fetching from Firestore
    print('Fetching created user data...');
    
    // Determine which collection to fetch from
    String collectionPath = userType == 'provider' 
        ? FirestorePaths.providers 
        : FirestorePaths.seekers;
    
    DocumentSnapshot userDoc = await _firestore
      .collection(collectionPath)
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      throw Exception('User document not found after creation');
    }

    UserModel createdUser = UserModel.fromFirestore(userDoc);
    print('User created successfully: ${createdUser.fullName}');
    
    return createdUser;
    
  } on FirebaseAuthException catch (e) {
    print('Firebase Auth Error during registration: ${e.code} - ${e.message}');
    
    String errorMessage;
    switch (e.code) {
      case 'email-already-in-use':
        errorMessage = 'This email is already registered.';
        break;
      case 'invalid-email':
        errorMessage = 'Invalid email address format.';
        break;
      case 'weak-password':
        errorMessage = 'Password is too weak. Use at least 6 characters.';
        break;
      case 'operation-not-allowed':
        errorMessage = 'Email/password accounts are not enabled.';
        break;
      default:
        errorMessage = 'Registration failed: ${e.message}';
    }
    
    throw Exception(errorMessage);
    
  } on FirebaseException catch (e) {
    print('Firestore Error during registration: ${e.code} - ${e.message}');
    throw Exception('Database error: ${e.message}');
    
  } catch (e) {
    print('Unexpected error during registration: $e');
    throw Exception('Registration failed: ${e.toString()}');
  }
}

  // Login user
  Future<UserModel> loginUser(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final userId = userCredential.user!.uid;

      // First try to determine userType from central users collection
      final userDoc = await _firestore.collection(FirestorePaths.users).doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User data not found');
      }

      final userType = userDoc.data()?['userType'] as String? ?? 'seeker';

      // Fetch full user data from role-specific collection if available
      final collectionPath = userType.toLowerCase() == 'provider'
          ? FirestorePaths.providers
          : FirestorePaths.seekers;

      final fullDoc = await _firestore.collection(collectionPath).doc(userId).get();

      if (fullDoc.exists) {
        return UserModel.fromFirestore(fullDoc);
      }

      // Fallback to central users doc if role-specific doc missing
      return UserModel.fromFirestore(userDoc);
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  // Logout user
  Future<void> logout() async {
    await _auth.signOut();
  }

  // Get current user data
  Future<UserModel> getCurrentUserData() async {
    if (_auth.currentUser == null) {
      throw Exception('No user logged in');
    }

    final userId = _auth.currentUser!.uid;

    // First, get basic user info from users collection to determine user type
    DocumentSnapshot basicUserDoc = await _firestore
      .collection(FirestorePaths.users)
      .doc(userId)
      .get();

    if (!basicUserDoc.exists) {
      throw Exception('User data not found');
    }

    // Get user type to determine which collection has full details
    String userType = basicUserDoc.get('userType') ?? 'seeker';

    // Fetch from the appropriate collection based on user type
    String collectionPath = userType == 'provider' 
        ? FirestorePaths.providers 
        : FirestorePaths.seekers;

    DocumentSnapshot userDoc = await _firestore
      .collection(collectionPath)
      .doc(userId)
      .get();

    if (!userDoc.exists) {
      throw Exception('User data not found in ${collectionPath} collection');
    }

    return UserModel.fromFirestore(userDoc);
  }

  // Update user profile
  Future<void> updateProfile(Map<String, dynamic> updates) async {
    if (_auth.currentUser == null) {
      throw Exception('No user logged in');
    }

    String userId = _auth.currentUser!.uid;
    
    // Normalize update values: convert DateTime to Timestamp and ensure numeric types
    final normalized = Map<String, dynamic>.from(updates);
    if (normalized.containsKey('latitude')) {
      final lat = normalized['latitude'];
      if (lat is num) normalized['latitude'] = lat.toDouble();
    }
    if (normalized.containsKey('longitude')) {
      final lon = normalized['longitude'];
      if (lon is num) normalized['longitude'] = lon.toDouble();
    }

    // Update in all relevant collections
    await _firestore
      .collection(FirestorePaths.users)
      .doc(userId)
      .update(normalized);

    // Also update in specific collection based on user type
    DocumentSnapshot userDoc = await _firestore
      .collection(FirestorePaths.users)
      .doc(userId)
      .get();
    
    String userType = userDoc.get('userType') ?? 'seeker';
    
    if (userType == 'provider') {
        await _firestore
          .collection(FirestorePaths.providers)
          .doc(userId)
          .update(normalized);
    } else {
        await _firestore
          .collection(FirestorePaths.seekers)
          .doc(userId)
          .update(normalized);
    }
  }

  // Upload profile picture
  Future<String> uploadProfilePicture(String filePath) async {
    if (_auth.currentUser == null) {
      throw Exception('No user logged in');
    }

    try {
      String fileName = 'profile_${_auth.currentUser!.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        Reference storageRef = _storage
          .ref()
          .child(FirestorePaths.profilePicturesFolder)
          .child(fileName);

      await storageRef.putFile(File(filePath));
      String downloadUrl = await storageRef.getDownloadURL();

      // Update user document with profile picture URL
      await updateProfile({'profilePicture': downloadUrl});

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload profile picture: $e');
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // Update user profile with UserModel
  Future<void> updateUserProfile(UserModel user) async {
    if (_auth.currentUser == null) {
      throw Exception('No user logged in');
    }

    String userId = _auth.currentUser!.uid;
    Map<String, dynamic> updates = user.toFirestore();
    
    // Update in all relevant collections
    await _firestore
      .collection(FirestorePaths.users)
      .doc(userId)
      .update(updates);

    // Also update in type-specific collection (providers or seekers)
    String typeCollection = user.isProvider ? FirestorePaths.providers : FirestorePaths.seekers;
    await _firestore
      .collection(typeCollection)
      .doc(userId)
      .update(updates);
  }
}