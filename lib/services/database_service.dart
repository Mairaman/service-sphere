import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/models/user_model.dart';

class DatabaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // User Management
  Future<void> saveUser(UserModel user) async {
    await _firestore.collection('users').doc(user.id).set(user.toJson());
  }

  Future<UserModel?> getUser(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    if (doc.exists) {
      return UserModel.fromJson(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  // Service Management
  Future<String> addService(ServiceModel service) async {
    final docRef = await _firestore.collection('services').add(service.toJson());
    return docRef.id;
  }

  Future<void> updateService(ServiceModel service) async {
    await _firestore.collection('services').doc(service.id).update(service.toJson());
  }

  Future<void> deleteService(String serviceId) async {
    await _firestore.collection('services').doc(serviceId).delete();
  }

  Future<List<ServiceModel>> getProviderServices(String providerId) async {
    final snapshot = await _firestore
        .collection('services')
        .where('providerId', isEqualTo: providerId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return ServiceModel.fromJson({...data, 'id': doc.id});
    }).toList();
  }

  // Dashboard Stats
  Future<Map<String, dynamic>> getProviderStats(String providerId) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    
    // Get total bookings
    final bookingsSnapshot = await _firestore
        .collection('bookings')
        .where('providerId', isEqualTo: providerId)
        .get();

    int pending = 0;
    int confirmed = 0;
    int completed = 0;
    double totalEarnings = 0;
    double monthlyEarnings = 0;

    for (var doc in bookingsSnapshot.docs) {
      final booking = doc.data();
      final status = booking['status'] ?? 'pending';
      final amount = (booking['amount'] ?? 0).toDouble();
      final timestamp = (booking['createdAt'] as Timestamp).toDate();

      if (status == 'pending') pending++;
      if (status == 'confirmed' || status == 'in-progress') confirmed++;
      if (status == 'completed') {
        completed++;
        totalEarnings += amount;
        if (timestamp.isAfter(startOfMonth)) {
          monthlyEarnings += amount;
        }
      }
    }

    return {
      'pending': pending,
      'confirmed': confirmed,
      'completed': completed,
      'totalEarnings': totalEarnings,
      'monthlyEarnings': monthlyEarnings,
      'total': bookingsSnapshot.docs.length,
    };
  }
}
