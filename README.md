# vel_admin_app

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Firebase configuration

Copy firebase_keys.example.dart to lib/firebase_keys.local.dart and supply the Firebase client keys for the platforms you build. For Android, download the matching google-services.json from the vel-demo-80846 Firebase console into android/app and use its current_key for androidApiKey. Keep both local files out of Git. Register the SHA fingerprints of your signing certificate with Firebase before testing Google sign-in. Never put a service account key in this client.

Supply VEL_MAPS_KEY in android/maps.local.properties for Android maps. Use a package and certificate restricted Android key.
