import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/change_password/change_password_screen.dart';
import 'package:melcombe/src/view/forgot_password/forgot_password_screen.dart';
import 'package:melcombe/src/view/home/home_screen.dart';
import 'package:melcombe/src/view/onboarding/document_download_screen.dart';
import 'package:melcombe/src/view/update_rejected_fields/update_rejected_fields_screen.dart';
import 'package:oktoast/oktoast.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loginNotifer = ref.watch(loginStateNotifierProvider);

    ref.listen(loginStateNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        final AuthState authState = ref.read(authControllerProvider);
        if (authState.loginModel?.updatedPassword == false) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder:
                  (context) => const ChangePasswordScreen(
                    isChangePasswordFromProfile: false,
                  ),
            ),
          );
        } else if (authState.loginModel?.profileStatus == "pending" &&
            authState.loginModel?.role == "guard") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const DocumentDownloadScreen(),
            ),
          );
        } else if (authState.loginModel?.profileStatus == "incomplete" &&
            authState.loginModel?.role == "guard") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const UpdateRejectedFieldsScreen(),
            ),
          );
        } else if ((authState.loginModel?.profileStatus == "reviewing" ||
                authState.loginModel?.profileStatus == null) &&
            authState.loginModel?.role == "guard") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const Home()),
          );
        } else if (authState.loginModel?.profileStatus == "confirmed" ||
            authState.loginModel?.role == "admin") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const Home()),
          );
        }
      } else if (previous?.status.isError == false && next.status.isError) {
        showToast(
          "${next.errorMessage}",
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
        );
      }
    });

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Center(
                    child: Image.asset(
                      "images/melcombe.png",
                      height: 125,
                      width: 125,
                    ),
                  ),
                ),
                SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const HeaderText('Login'),
                      const SizedBox(height: 8),
                      const BodyText('Welcome to Melcombe Security'),
                      const SizedBox(height: 40),
                      MelcombeTextField(
                        label: "Email",
                        hintText: "Enter your email",
                        keyboardType: TextInputType.emailAddress,
                        onChanged:
                            (value) => ref
                                .read(loginStateNotifierProvider.notifier)
                                .setEmail(value),
                      ),
                      const SizedBox(height: 20),
                      MelcombeTextField(
                        label: 'Password',
                        hintText: "Enter your password",
                        obscureText: !loginNotifer.passwordVisible,
                        onChanged:
                            (value) => ref
                                .read(loginStateNotifierProvider.notifier)
                                .setPassword(value),
                        suffixIcon: IconButton(
                          icon: Icon(
                            loginNotifer.passwordVisible
                                ? IconsaxPlusBold.eye
                                : IconsaxPlusBold.eye_slash,
                            size: 20,
                            color: MelColors.primaryColor,
                          ),
                          onPressed: () {
                            ref
                                .read(loginStateNotifierProvider.notifier)
                                .togglePasswordVisibility();
                          },
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => const ForgotPasswordScreen(),
                                ),
                              );
                            },
                            child: const BodyText(
                              'Forgot Password?',
                              color: Color(0xff0B8494),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      MelButton(
                        text: 'Login',
                        onTap: () {
                          if (loginNotifer.email.isEmpty ||
                              loginNotifer.password.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please fill in all fields'),
                              ),
                            );
                            return;
                          }
                          ref.read(loginStateNotifierProvider.notifier).login();
                        },
                        isLoading: loginNotifer.status.isLoading,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
