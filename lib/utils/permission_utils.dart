import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  static Future<bool> checkLocationPermission() async {
    final status = await Permission.location.status;
    return status.isGranted || status.isLimited;
  }

  static Future<bool> requestLocationPermission() async {
    final status = await Permission.location.request();
    
    if (status.isDenied) {
      // Show explanation dialog
      return false;
    }
    
    if (status.isPermanentlyDenied) {
      // Open app settings
      await openAppSettings();
      return false;
    }
    
    return status.isGranted || status.isLimited;
  }

  static Future<bool> checkAllPermissions() async {
    final locationStatus = await Permission.location.status;
    final storageStatus = await Permission.storage.status;
    final cameraStatus = await Permission.camera.status;
    
    return locationStatus.isGranted &&
           storageStatus.isGranted &&
           cameraStatus.isGranted;
  }
}