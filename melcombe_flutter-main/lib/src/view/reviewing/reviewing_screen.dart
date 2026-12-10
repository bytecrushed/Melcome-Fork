import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:melcombe/src/view/widgets/custombtn.dart';

class ReviewingScreen extends ConsumerWidget {
  const ReviewingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor:
          Theme.of(context).colorScheme.surface, // Dark professional background
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset("images/melcombe.png"),
              const SizedBox(height: 20),
              const Text(
                'Your profile is under review. Please wait for approval.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.black87),
              ),
              const SizedBox(height: 20),
              CustomButton(
                text: 'Go back to Login',
                onTap: () {
                  ref.read(authControllerProvider.notifier).logout();
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
