import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return ios;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are not configured for this platform.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDUcLGL8D4CMNYqgK9wbjwSXU1ENtTAAMQ',
    appId: '1:750742890448:web:16e8bb5a384f3c3337fbd5',
    messagingSenderId: '750742890448',
    projectId: 'newsflow-907ce',
    authDomain: 'newsflow-907ce.firebaseapp.com',
    storageBucket: 'newsflow-907ce.firebasestorage.app',
    measurementId: 'G-EE0EQ8WJTN',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAIJ1idA8twNde4Ix5lpGb_8Cn8KRIq3e4',
    appId: '1:750742890448:android:9e7aea96a76e077537fbd5',
    messagingSenderId: '750742890448',
    projectId: 'newsflow-907ce',
    storageBucket: 'newsflow-907ce.firebasestorage.app',
  );

  // TODO: Run `flutterfire configure` after adding an iOS app in Firebase Console
  // to generate the correct iOS client ID and app ID.
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDUcLGL8D4CMNYqgK9wbjwSXU1ENtTAAMQ',
    appId: '1:750742890448:web:16e8bb5a384f3c3337fbd5',
    messagingSenderId: '750742890448',
    projectId: 'newsflow-907ce',
    storageBucket: 'newsflow-907ce.firebasestorage.app',
    iosClientId: '750742890448-undefined.apps.googleusercontent.com',
    iosBundleId: 'com.newsflow.newsflow',
  );
}
