// Decides which screen to show based on auth state.
// Shows Splash while loading, Login/Register when signed out, MainScreen when signed in.

import 'package:cinelog/constants.dart';
import 'package:cinelog/screens/login_screen.dart';
import 'package:cinelog/screens/main_screen.dart';
import 'package:cinelog/screens/splash_screen.dart';
import 'package:cinelog/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService();
  int _retryCount = 0;

  // Rebuilds the stream builders to retry loading auth/profile state.
  void _retry() {
    setState(() {
      _retryCount++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      key: ValueKey('auth-$_retryCount'),
      stream: _authService.authChanges(),
      builder: (context, snapshot) {
        // Still connecting to the auth stream.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SplashScreen(onRetry: _retry);
        }

        // If auth stream itself had an error, show splash with retry.
        if (snapshot.hasError) {
          return SplashScreen(
            errorMessage: 'Something went wrong.',
            onRetry: _retry,
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return const AuthFlow();
        }

        // User is signed in. Only go to MainScreen when the profile document exists.
        // This prevents leaving the Register screen before the profile is written.
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          key: ValueKey('profile-${user.uid}-$_retryCount'),
          stream: FirebaseFirestore.instance
              .collection(Constants.usersCollection)
              .doc(user.uid)
              .snapshots(),
          builder: (context, profileSnap) {
            if (profileSnap.connectionState == ConnectionState.waiting) {
              return SplashScreen(onRetry: _retry);
            }
            if (profileSnap.hasError) {
              // If we can't read profile, fall back to auth flow rather than crashing.
              return const AuthFlow();
            }
            final doc = profileSnap.data;
            if (doc != null && doc.exists) {
              return MainScreen(key: MainScreen.globalKey);
            }
            // No profile yet (for example registration is still writing it).
            return const AuthFlow();
          },
        );
      },
    );
  }
}

/// Simple navigator for the signed-out flow (Login -> Register).
class AuthFlow extends StatelessWidget {
  const AuthFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return Navigator(
      onGenerateRoute: (settings) {
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      },
    );
  }
}

