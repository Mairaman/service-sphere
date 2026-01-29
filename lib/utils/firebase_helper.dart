import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseHelper {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get current user ID
  static String? get currentUserId => _auth.currentUser?.uid;

  // Get current user email
  static String? get currentUserEmail => _auth.currentUser?.email;

  // Check if user is logged in
  static bool get isUserLoggedIn => _auth.currentUser != null;

  // Get Firestore instance
  static FirebaseFirestore get firestore => _firestore;

  // Get Auth instance
  static FirebaseAuth get auth => _auth;

  // Timestamp converters
  static Timestamp dateToTimestamp(DateTime date) {
    return Timestamp.fromDate(date);
  }

  static DateTime timestampToDate(Timestamp timestamp) {
    return timestamp.toDate();
  }

  // Safe document reference
  static DocumentReference safeDocRef(String collection, String? docId) {
    if (docId == null || docId.isEmpty) {
      return _firestore.collection(collection).doc();
    }
    return _firestore.collection(collection).doc(docId);
  }

  // Generate unique ID
  static String generateId() {
    return _firestore.collection('temp').doc().id;
  }

  // Validate Firestore document
  static bool isValidDocument(DocumentSnapshot doc) {
    return doc.exists && doc.data() != null;
  }

  // Safe data extraction with defaults
  static dynamic safeGet(Map<String, dynamic> data, String key, dynamic defaultValue) {
    return data.containsKey(key) ? data[key] : defaultValue;
  }

  // Convert list to Firestore array
  static List<dynamic> toFirestoreArray(List<dynamic> list) {
    return list.map((item) {
      if (item is DateTime) {
        return dateToTimestamp(item);
      }
      return item;
    }).toList();
  }
}