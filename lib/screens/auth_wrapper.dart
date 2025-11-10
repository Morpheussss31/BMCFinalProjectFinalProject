import 'package:ecommerce_app/screens/home_screen.dart';
import 'package:ecommerce_app/screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

// This widget decides whether to show HomeScreen or LoginScreen
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Listens for changes in Firebase authentication
    return StreamBuilder<User?>(
      // Stream that updates whenever the user's login state changes
      stream: FirebaseAuth.instance.authStateChanges(),

      // Runs every time the auth state updates
      builder: (context, snapshot) {

        // Shows a loading indicator while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If a user is found, it means someone is logged in
        if (snapshot.hasData) {
          return const HomeScreen(); // Go to home screen
        }

        // If no user is found, it means nobody is logged in
        return const LoginScreen(); // Go to login screen
      },
    );
  }
}
