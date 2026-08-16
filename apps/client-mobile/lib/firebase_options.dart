import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Configuration pour le Web (Google Chrome)
  static const FirebaseOptions web = FirebaseOptions(
        apiKey: "AIzaSyC1Jm6ZhqUlbdys1TJpiN6pd15nJnRrJ9k",
        authDomain: "maplenou.firebaseapp.com",
        projectId: "makplenou",
        storageBucket: "maplenou.firebasestorage.app",
        messagingSenderId: "916987921592",
        appId: "1:916987921592:web:dab52785aa1e20fc0da04d",
        measurementId: "G-0945S696JT"
  );

  // Configuration pour Android
  // Ces valeurs se trouvent dans votre fichier google-services.json
  static const FirebaseOptions android = FirebaseOptions(
      apiKey: "AIzaSyC1Jm6ZhqUlbdys1TJpiN6pd15nJnRrJ9k",
      authDomain: "maplenou.firebaseapp.com",
      projectId: "makplenou",
      storageBucket: "maplenou.firebasestorage.app",
      messagingSenderId: "916987921592",
      appId: "1:916987921592:web:dab52785aa1e20fc0da04d",
      measurementId: "G-0945S696JT"
  );
}