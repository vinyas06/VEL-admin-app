// File generated manually for Firebase initialization
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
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
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'REDACTED',
    appId: '1:958400204183:web:d6d3439cddc7d92c11c8d2',
    messagingSenderId: '958400204183',
    projectId: 'vel-demo-80846',
    authDomain: 'vel-demo-80846.firebaseapp.com',
    storageBucket: 'vel-demo-80846.firebasestorage.app',
    measurementId: 'G-45W1VBJNLT',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'REDACTED',
    appId: String.fromEnvironment(
      'FIREBASE_ANDROID_APP_ID',
      defaultValue: '1:958400204183:web:d6d3439cddc7d92c11c8d2',
    ),
    messagingSenderId: '958400204183',
    projectId: 'vel-demo-80846',
    storageBucket: 'vel-demo-80846.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'REDACTED',
    appId: String.fromEnvironment(
      'FIREBASE_IOS_APP_ID',
      defaultValue: '1:958400204183:web:d6d3439cddc7d92c11c8d2',
    ),
    messagingSenderId: '958400204183',
    projectId: 'vel-demo-80846',
    storageBucket: 'vel-demo-80846.firebasestorage.app',
    iosBundleId: 'com.veerashaiva.vel.admin',
  );
}
