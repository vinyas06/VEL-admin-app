import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../services/api_client.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  bool _googleInitialized = false;
  String _errorMessage = '';

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _finishFirebaseLogin(User firebaseUser) async {
    if (!firebaseUser.emailVerified) {
      await firebaseUser.sendEmailVerification();
      await FirebaseAuth.instance.signOut();
      throw Exception(
        'Verify your email first. A new verification email was sent.',
      );
    }

    final idToken = await firebaseUser.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Firebase did not return a valid sign-in token.');
    }

    final user = await ApiClient.instance.firebaseLogin(idToken: idToken);
    final role = user['role']?.toString();
    if (role != 'admin' &&
        role != 'main_admin' &&
        role != 'staff' &&
        role != 'operations') {
      await _clearAuthentication();
      throw Exception('Access denied. An approved portal role is required.');
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
    }
  }

  Future<void> _googleLogin() async {
    if (Firebase.apps.isEmpty) {
      setState(() => _errorMessage = 'Google sign-in is unavailable. Ask VEL for a build configured for this device.');
      return;
    }
    await _runLogin(() async {
      UserCredential credential;
      if (kIsWeb) {
        credential = await FirebaseAuth.instance.signInWithPopup(
          GoogleAuthProvider()
            ..setCustomParameters({'prompt': 'select_account'}),
        );
      } else {
        if (!_googleInitialized) {
          const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID', defaultValue: '958400204183-h2q32strn9dl4ie02nd0nke0gqardb3o.apps.googleusercontent.com');
          await GoogleSignIn.instance.initialize(
            serverClientId: serverClientId.isEmpty ? null : serverClientId,
          );
          _googleInitialized = true;
        }
        final googleUser = await GoogleSignIn.instance.authenticate();
        final googleIdToken = googleUser.authentication.idToken;
        if (googleIdToken == null || googleIdToken.isEmpty) {
          throw Exception('Google did not return a valid identity token.');
        }
        credential = await FirebaseAuth.instance.signInWithCredential(
          GoogleAuthProvider.credential(idToken: googleIdToken),
        );
      }

      final user = credential.user;
      if (user == null) {
        throw Exception('Google sign-in did not return a user.');
      }
      await _finishFirebaseLogin(user);
    });
  }

  Future<void> _runLogin(Future<void> Function() action) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      await action();
    } catch (error) {
      await _clearAuthentication();
      if (mounted) setState(() => _errorMessage = _messageFor(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _clearAuthentication() async {
    await ApiClient.instance.logout();
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb && _googleInitialized) {
      await GoogleSignIn.instance.signOut().catchError((_) {});
    }
  }

  String _messageFor(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        case 'network-request-failed':
          return 'Network error. Check your connection and try again.';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/app_icon.png',
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'VEL-Admin app',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use your approved Google account',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  if (_errorMessage.isNotEmpty)
                    _messageBox(_errorMessage, Colors.red),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _googleLogin,
                      icon: const Text(
                        'G',
                        style: TextStyle(
                          color: Color(0xFF4285F4),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      label: const Text('Continue with Google'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const SelectableText('For adult staff. For privacy or deletion requests, email vinyassharana06@gmail.com.'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _messageBox(String message, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(message, style: TextStyle(color: color)),
    );
  }
}
