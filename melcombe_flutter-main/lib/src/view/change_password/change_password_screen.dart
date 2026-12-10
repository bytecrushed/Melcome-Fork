import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/view/change_password/change_password_notifier.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:oktoast/oktoast.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  final bool isChangePasswordFromProfile;
  const ChangePasswordScreen({
    super.key,
    required this.isChangePasswordFromProfile,
  });

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final changePasswordNotifer = ref.watch(changePasswordNotifierProvider);

    ref.listen(changePasswordNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        if (widget.isChangePasswordFromProfile) {
          showToast(
            'Password changed successfully',
            position: ToastPosition.bottom,
            backgroundColor: MelColors.primaryColor,
            radius: 8.0,
            textStyle: const TextStyle(color: Colors.white),
          );
          Navigator.pop(context);
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        }
      } else if (previous?.status.isError == false && next.status.isError) {
        showToast(
          next.failure?.message ?? 'An error occurred',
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
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              IconButton(
                icon: Icon(IconsaxPlusLinear.arrow_left),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              Padding(
                padding: const EdgeInsets.only(left: 16),
                child: HeaderText("Change Password", fontSize: 24),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),
                          const BodyText(
                            'Please enter your new password and confirm it to update your account.',
                          ),
                          const SizedBox(height: 24),
                          MelcombeTextField(
                            label: 'New Password',
                            hintText: 'Enter your new password',
                            obscureText: !changePasswordNotifer.passwordVisible,
                            onChanged: (value) {
                              ref
                                  .read(changePasswordNotifierProvider.notifier)
                                  .setPassword(value);
                            },
                            suffixIcon: IconButton(
                              icon: Icon(
                                changePasswordNotifer.passwordVisible
                                    ? IconsaxPlusBold.eye
                                    : IconsaxPlusBold.eye_slash,
                                size: 20,
                                color: MelColors.primaryColor,
                              ),
                              onPressed: () {
                                ref
                                    .read(
                                      changePasswordNotifierProvider.notifier,
                                    )
                                    .togglePasswordVisibility();
                              },
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              } else if (value.length < 6) {
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          MelcombeTextField(
                            label: 'Re-enter Password',
                            hintText: 'Confirm your new password',
                            obscureText:
                                !changePasswordNotifer.confirmPasswordVisible,
                            onChanged: (value) {
                              ref
                                  .read(changePasswordNotifierProvider.notifier)
                                  .setConfirmPassword(value);
                            },
                            suffixIcon: IconButton(
                              icon: Icon(
                                changePasswordNotifer.confirmPasswordVisible
                                    ? IconsaxPlusBold.eye
                                    : IconsaxPlusBold.eye_slash,
                                size: 20,
                                color: MelColors.primaryColor,
                              ),
                              onPressed: () {
                                ref
                                    .read(
                                      changePasswordNotifierProvider.notifier,
                                    )
                                    .toggleConfirmPasswordVisibility();
                              },
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please confirm your password';
                              } else if (value !=
                                  changePasswordNotifer.password) {
                                return 'Passwords do not match';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 40),
                          MelButton(
                            text: 'Change Password',
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              if (formKey.currentState?.validate() ?? false) {
                                ref
                                    .read(
                                      changePasswordNotifierProvider.notifier,
                                    )
                                    .changePassword();
                              } else {
                                showToast(
                                  'Please fill in all fields correctly',
                                  position: ToastPosition.bottom,
                                  backgroundColor: Colors.red,
                                  radius: 8.0,
                                );
                              }
                            },
                            isLoading: changePasswordNotifer.status.isLoading,
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
