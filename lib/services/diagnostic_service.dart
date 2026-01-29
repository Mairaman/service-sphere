import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/services/firestore_paths.dart';

class DiagnosticService {
  static Future<void> checkUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      print('❌ No user logged in');
      return;
    }
    
    print('\n🔍 DIAGNOSTIC CHECK FOR UID: ${user.uid}');
    print('=' * 60);
    
    final firestore = FirebaseFirestore.instance;
    
    // Check users collection
    print('\n📋 Checking users collection...');
    final userDoc = await firestore.collection(FirestorePaths.users).doc(user.uid).get();
    print('   Status: ${userDoc.exists ? '✅ EXISTS' : '❌ NOT FOUND'}');
    if (userDoc.exists) {
      final data = userDoc.data()!;
      print('   Fields: ${data.keys.toList()}');
      print('   Data: $data');
    }
    
    // Check seekers collection
    print('\n📋 Checking seekers collection...');
    final seekerDoc = await firestore.collection(FirestorePaths.seekers).doc(user.uid).get();
    print('   Status: ${seekerDoc.exists ? '✅ EXISTS' : '❌ NOT FOUND'}');
    if (seekerDoc.exists) {
      final data = seekerDoc.data()!;
      print('   Fields: ${data.keys.toList()}');
      print('   Data: $data');
    }
    
    // Check providers collection
    print('\n📋 Checking providers collection...');
    final providerDoc = await firestore.collection(FirestorePaths.providers).doc(user.uid).get();
    print('   Status: ${providerDoc.exists ? '✅ EXISTS' : '❌ NOT FOUND'}');
    if (providerDoc.exists) {
      final data = providerDoc.data()!;
      print('   Fields: ${data.keys.toList()}');
      print('   Data: $data');
    }
    
    // Check field name inconsistencies
    print('\n🔍 Checking field name inconsistencies...');
    if (userDoc.exists) {
      final data = userDoc.data()!;
      print('   Has "fullName": ${data.containsKey('fullName')} ${data['fullName'] != null ? '(${data['fullName']})' : ''}');
      print('   Has "name": ${data.containsKey('name')} ${data['name'] != null ? '(${data['name']})' : ''}');
      print('   Has "email": ${data.containsKey('email')} ${data['email'] != null ? '(${data['email']})' : ''}');
      print('   Has "phone": ${data.containsKey('phone')} ${data['phone'] != null ? '(${data['phone']})' : ''}');
      print('   Has "address": ${data.containsKey('address')} ${data['address'] != null ? '(${data['address']})' : ''}');
      print('   Has "userType": ${data.containsKey('userType')} ${data['userType'] != null ? '(${data['userType']})' : ''}');
      print('   Has "role": ${data.containsKey('role')} ${data['role'] != null ? '(${data['role']})' : ''}');
    }
    
    // Check Firebase Auth user
    print('\n🔐 Firebase Auth Status:');
    print('   UID: ${user.uid}');
    print('   Email: ${user.email}');
    print('   Email Verified: ${user.emailVerified}');
    
    print('\n' + '=' * 60 + '\n');
  }
  
  static Future<void> checkSpecificUser(String uid) async {
    print('\n🔍 DIAGNOSTIC CHECK FOR SPECIFIC UID: $uid');
    print('=' * 60);
    
    final firestore = FirebaseFirestore.instance;
    
    // Check users collection
    print('\n📋 Checking users collection...');
    final userDoc = await firestore.collection(FirestorePaths.users).doc(uid).get();
    print('   Status: ${userDoc.exists ? '✅ EXISTS' : '❌ NOT FOUND'}');
    if (userDoc.exists) {
      final data = userDoc.data()!;
      print('   Fields: ${data.keys.toList()}');
      print('   Full Name: ${data['fullName'] ?? data['name'] ?? 'NOT FOUND'}');
      print('   Email: ${data['email'] ?? 'NOT FOUND'}');
      print('   Phone: ${data['phone'] ?? 'NOT FOUND'}');
      print('   Address: ${data['address'] ?? 'NOT FOUND'}');
      print('   User Type: ${data['userType'] ?? 'NOT FOUND'}');
    }
    
    print('\n' + '=' * 60 + '\n');
  }
  
  static Future<void> fixNameField(String uid) async {
    print('\n🔧 FIXING NAME FIELD FOR UID: $uid');
    print('=' * 60);
    
    final firestore = FirebaseFirestore.instance;
    
    final userDoc = await firestore.collection(FirestorePaths.users).doc(uid).get();
    if (!userDoc.exists) {
      print('❌ User document not found');
      return;
    }
    
    final data = userDoc.data()!;
    
    // If 'name' exists but 'fullName' doesn't, fix it
    if (data.containsKey('name') && !data.containsKey('fullName')) {
      print('🔄 Found "name" field, creating "fullName" field...');
      
      await firestore.collection(FirestorePaths.users).doc(uid).update({
        'fullName': data['name'],
      });
      
      print('✅ Updated users collection');
      
      // Also update in role-specific collections
      final userType = data['userType'] ?? 'seeker';
      String collectionPath = userType == 'provider' ? FirestorePaths.providers : FirestorePaths.seekers;
      
      final roleDoc = await firestore.collection(collectionPath).doc(uid).get();
      if (roleDoc.exists) {
        await firestore.collection(collectionPath).doc(uid).update({
          'fullName': data['name'],
        });
        print('✅ Updated $collectionPath collection');
      }
    } else if (data.containsKey('fullName')) {
      print('✅ "fullName" field already exists');
    } else {
      print('❌ Neither "name" nor "fullName" found');
    }
    
    print('🔧 Name field fix complete\n');
  }
}
