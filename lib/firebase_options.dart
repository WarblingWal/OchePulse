import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAOIIRxxRnvH4vzPobjmo5YbXFyHka3oQU',
    appId: '1:110437838872:web:939686c53c0c56150e936d',
    messagingSenderId: '110437838872',
    projectId: 'ochepulse',
    authDomain: 'firebaseapp.com',
    storageBucket: 'ochepulse.firebasestorage.app',
  );

  // Android reads its keys directly from android/app/google-services.json
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAOIIRxxRnvH4vzPobjmo5YbXFyHka3oQU',
    appId: '1:110437838872:android:0000000000000000000000',
    messagingSenderId: '110437838872',
    projectId: 'ochepulse',
    storageBucket: 'ochepulse.firebasestorage.app',
  );
}
