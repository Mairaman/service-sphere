import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:service_sphere/services/firestore_paths.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Users Collection Reference
    CollectionReference get usersCollection => _firestore.collection(FirestorePaths.users);

    CollectionReference get providersCollection => _firestore.collection(FirestorePaths.providers);

    CollectionReference get seekersCollection => _firestore.collection(FirestorePaths.seekers);

    CollectionReference get bookingsCollection => _firestore.collection(FirestorePaths.bookings);

    CollectionReference get servicesCollection => _firestore.collection(FirestorePaths.services);

  // Get all providers
  Stream<QuerySnapshot> getAllProviders() {
    return providersCollection.snapshots();
  }

  // Get providers by category
  Stream<QuerySnapshot> getProvidersByCategory(String category) {
    return providersCollection
        .where('category', isEqualTo: category.toLowerCase())
        .snapshots();
  }

  // Get provider by ID
  Future<DocumentSnapshot> getProviderById(String providerId) {
    return providersCollection.doc(providerId).get();
  }

  // Get user by ID
  Future<DocumentSnapshot> getUserById(String userId) {
    return usersCollection.doc(userId).get();
  }

  // Update provider availability
  Future<void> updateProviderAvailability(String providerId, bool isAvailable) {
    return providersCollection
        .doc(providerId)
        .update({'isAvailable': isAvailable});
  }

  // Get nearby providers (pseudo-implementation - will enhance with geolocation)
  Future<QuerySnapshot> getNearbyProviders(double radius) {
    return providersCollection
        .where('isAvailable', isEqualTo: true)
        .limit(20)
        .get();
  }

  // Upload file to Firebase Storage
  Future<String> uploadFile(
    String folderPath,
    String fileName,
    File file,
  ) async {
    try {
      Reference storageRef = _storage
          .ref()
          .child(folderPath)
          .child(fileName);

      await storageRef.putFile(file);
      return await storageRef.getDownloadURL();
    } catch (e) {
      throw Exception('File upload failed: $e');
    }
  }

  // Delete file from Firebase Storage
  Future<void> deleteFile(String fileUrl) async {
    try {
      Reference storageRef = _storage.refFromURL(fileUrl);
      await storageRef.delete();
    } catch (e) {
      throw Exception('File deletion failed: $e');
    }
  }

  // Batch write operations
  Future<void> batchWrite(List<WriteBatch> operations) async {
    WriteBatch batch = _firestore.batch();
    
    for (var _ in operations) {
      // Add operations to batch
      // This is a simplified version - actual implementation depends on operations
    }
    
    await batch.commit();
  }
  
}