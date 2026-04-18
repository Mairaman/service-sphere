import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadServiceImageFromXFile(XFile xFile) async {
    try {
      print('[Storage] Starting image upload for: ${xFile.name}');
      String fileName = 'service_${DateTime.now().millisecondsSinceEpoch}${extension(xFile.path)}';
      Reference ref = _storage.ref().child('service_images/$fileName');
      
      print('[Storage] Reading file bytes...');
      final bytes = await xFile.readAsBytes();
      print('[Storage] File size: ${bytes.length} bytes (${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB)');
      
      // Get file extension to determine content type
      String ext = extension(xFile.path).toLowerCase();
      String contentType = 'image/jpeg';
      if (ext == '.png') contentType = 'image/png';
      else if (ext == '.gif') contentType = 'image/gif';
      else if (ext == '.webp') contentType = 'image/webp';
      
      SettableMetadata metadata = SettableMetadata(contentType: contentType);
      
      print('[Storage] Uploading to Firebase Storage (${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB)...');
      
      late TaskSnapshot snapshot;
      try {
        if (kIsWeb) {
          // For web, use putData
          print('[Storage] Using putData for web upload...');
          snapshot = await ref.putData(bytes, metadata);
        } else {
          // For mobile/desktop, use putFile
          print('[Storage] Using putFile for mobile/desktop upload...');
          File file = File(xFile.path);
          snapshot = await ref.putFile(file, metadata);
        }
        
        print('[Storage] Upload task completed with state: ${snapshot.state}');
        
        if (snapshot.state != TaskState.success) {
          throw Exception('Upload failed: ${snapshot.state}');
        }
      } catch (uploadError) {
        print('[Storage] Upload error during task: $uploadError');
        rethrow;
      }
      
      print('[Storage] Getting download URL...');
      final downloadUrl = await ref.getDownloadURL();
      print('[Storage] Upload successful: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      print('[Storage] Upload error: $e');
      // Provide more specific error messages
      if (e.toString().contains('Permission denied')) {
        throw Exception('Firebase Storage permission denied. Check your Firestore rules.');
      } else if (e.toString().contains('network')) {
        throw Exception('Network error. Please check your internet connection.');
      } else if (e.toString().contains('timeout')) {
        throw Exception('Upload timeout. Please try with a smaller image.');
      }
      throw Exception('Failed to upload service image: $e');
    }
  }

  Future<String> uploadPortfolioImageFromXFile(XFile xFile, String providerId) async {
    try {
      print('[Storage] Starting portfolio image upload for provider: $providerId');
      String fileName = 'portfolio_${DateTime.now().millisecondsSinceEpoch}${extension(xFile.path)}';
      Reference ref = _storage.ref().child('portfolio_images/$providerId/$fileName');
      
      print('[Storage] Reading file bytes...');
      final bytes = await xFile.readAsBytes();
      print('[Storage] File size: ${bytes.length} bytes (${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB)');
      
      // Get file extension to determine content type
      String ext = extension(xFile.path).toLowerCase();
      String contentType = 'image/jpeg';
      if (ext == '.png') contentType = 'image/png';
      else if (ext == '.gif') contentType = 'image/gif';
      else if (ext == '.webp') contentType = 'image/webp';
      
      SettableMetadata metadata = SettableMetadata(contentType: contentType);
      
      print('[Storage] Uploading to Firebase Storage (${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB)...');
      
      late TaskSnapshot snapshot;
      try {
        if (kIsWeb) {
          // For web, use putData
          print('[Storage] Using putData for web upload...');
          snapshot = await ref.putData(bytes, metadata);
        } else {
          // For mobile/desktop, use putFile
          print('[Storage] Using putFile for mobile/desktop upload...');
          File file = File(xFile.path);
          snapshot = await ref.putFile(file, metadata);
        }
        
        print('[Storage] Upload task completed with state: ${snapshot.state}');
        
        if (snapshot.state != TaskState.success) {
          throw Exception('Upload failed: ${snapshot.state}');
        }
      } catch (uploadError) {
        print('[Storage] Upload error during task: $uploadError');
        rethrow;
      }
      
      print('[Storage] Getting download URL...');
      final downloadUrl = await ref.getDownloadURL();
      print('[Storage] Portfolio upload successful: $downloadUrl');
      return downloadUrl;
    } catch (e) {
      print('[Storage] Portfolio upload error: $e');
      // Provide more specific error messages
      if (e.toString().contains('Permission denied')) {
        throw Exception('Firebase Storage permission denied. Check your Firestore rules.');
      } else if (e.toString().contains('network')) {
        throw Exception('Network error. Please check your internet connection.');
      } else if (e.toString().contains('timeout')) {
        throw Exception('Upload timeout. Please try with a smaller image.');
      }
      throw Exception('Failed to upload portfolio image: $e');
    }
  }

  // Legacy methods for backward compatibility
  Future<String> uploadProfileImage(String filePath, String userId) async {
    try {
      File file = File(filePath);
      String fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}${extension(filePath)}';
      Reference ref = _storage.ref().child('profile_images/$userId/$fileName');
      
      String ext = extension(filePath).toLowerCase();
      String contentType = 'image/jpeg';
      if (ext == '.png') contentType = 'image/png';
      else if (ext == '.gif') contentType = 'image/gif';
      else if (ext == '.webp') contentType = 'image/webp';
      
      SettableMetadata metadata = SettableMetadata(contentType: contentType);
      await ref.putFile(file, metadata);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload profile image: $e');
    }
  }

  Future<String> uploadServiceImage(String filePath) async {
    try {
      File file = File(filePath);
      String fileName = 'service_${DateTime.now().millisecondsSinceEpoch}${extension(filePath)}';
      Reference ref = _storage.ref().child('service_images/$fileName');
      
      String ext = extension(filePath).toLowerCase();
      String contentType = 'image/jpeg';
      if (ext == '.png') contentType = 'image/png';
      else if (ext == '.gif') contentType = 'image/gif';
      else if (ext == '.webp') contentType = 'image/webp';
      
      SettableMetadata metadata = SettableMetadata(contentType: contentType);
      await ref.putFile(file, metadata);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload service image: $e');
    }
  }

  Future<String> uploadPortfolioImage(String filePath, String providerId) async {
    try {
      File file = File(filePath);
      String fileName = 'portfolio_${DateTime.now().millisecondsSinceEpoch}${extension(filePath)}';
      Reference ref = _storage.ref().child('portfolio_images/$providerId/$fileName');
      
      String ext = extension(filePath).toLowerCase();
      String contentType = 'image/jpeg';
      if (ext == '.png') contentType = 'image/png';
      else if (ext == '.gif') contentType = 'image/gif';
      else if (ext == '.webp') contentType = 'image/webp';
      
      SettableMetadata metadata = SettableMetadata(contentType: contentType);
      await ref.putFile(file, metadata);
      return await ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload portfolio image: $e');
    }
  }

  Future<void> deleteImage(String url) async {
    try {
      Reference ref = _storage.refFromURL(url);
      await ref.delete();
    } catch (e) {
      throw Exception('Failed to delete image: $e');
    }
  }
}
