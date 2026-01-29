// Placeholder file for Firebase options.
//
// The FlutterFire CLI generates a `firebase_options.dart` file tailored to
// your Firebase project. To create a proper file, run locally:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --project YOUR_FIREBASE_PROJECT_ID
//
// After running the command above, overwrite this file with the generated
// `firebase_options.dart`.

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

// Generated from existing Android/iOS config files present in the repo.
// These values are best-effort and permit initializing Firebase on Android
// and iOS. For web, a proper web app configuration (created in the Firebase
// console) is still recommended; the web options below reuse available
// keys but you should run `flutterfire configure` to generate an authoritative
// `firebase_options.dart` file for all platforms.

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return ios;
      default:
        return android;
    }
  }

  // Values taken from android/app/google-services.json
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCLaw4oM6L1mVoXzywog6OrDnsuc69wBeU',
    appId: '1:325813644595:android:a77dc40440e50cf720e246',
    messagingSenderId: '325813644595',
    projectId: 'service-sphere-2025',
    storageBucket: 'service-sphere-2025.firebasestorage.app',
  );

  // Values taken from ios/Runner/GoogleService-Info.plist
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyC9FVCmF2D4F53jsBykTBFeKBGoTNDVZAo',
    appId: '1:325813644595:ios:e14b2d9dc225714d20e246',
    messagingSenderId: '325813644595',
    projectId: 'service-sphere-2025',
    storageBucket: 'service-sphere-2025.firebasestorage.app',
  );

  // Best-effort web options. These may not match a web app's full config.
  // If you hit runtime errors on web, run `flutterfire configure` to
  // generate platform-correct values.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCLaw4oM6L1mVoXzywog6OrDnsuc69wBeU',
    appId: '1:325813644595:web:replace_with_real_id',
    messagingSenderId: '325813644595',
    projectId: 'service-sphere-2025',
    storageBucket: 'service-sphere-2025.firebasestorage.app',
  );
}

