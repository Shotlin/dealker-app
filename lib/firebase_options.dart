import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        throw UnsupportedError(
          'DefaultFirebaseOptions are only configured for Android and iOS.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA95kU2Yc8kEkwNKBNNY2DLqXqz1-Aze3M',
    appId: '1:558136740376:android:1e8c5f61adbc33643c516d',
    messagingSenderId: '558136740376',
    projectId: 'dealkr-app',
    storageBucket: 'dealkr-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBJJqvLI-10Smy4kp3OwPX0Ooi46PFhOR8',
    appId: '1:802646854363:ios:e903b3cfb80476f6665afe',
    messagingSenderId: '802646854363',
    projectId: 'dealker',
    storageBucket: 'dealker.firebasestorage.app',
    iosBundleId: 'com.dealkr.app',
  );
}
