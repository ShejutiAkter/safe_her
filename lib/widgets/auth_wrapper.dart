import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../screens/bottom_nav_menu.dart';
import '../screens/auth/complete_profile_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/verification_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GetBuilder<AuthController>(
      init: Get.find<AuthController>(),
      builder: (controller) {
        if (controller.isLoading.value) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = controller.user.value;
        if (user == null) {
          return const LoginScreen();
        }

        // Check if user is blocked
        if (user.isBlocked) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.block, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      'Account Blocked',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your account has been blocked. Please contact support for assistance.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => controller.signOut(),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Check if profile is complete
        if (!user.isProfileComplete) {
          return CompleteProfileScreen(user: user);
        }

        // Check if user is verified
        if (!user.isVerified) {
          return VerificationScreen(user: user);
        }

        // If all checks pass, show the main app
        return const BottomNavMenu();
      },
    );
  }
}
