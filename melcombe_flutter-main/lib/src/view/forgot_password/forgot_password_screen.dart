import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/view/forgot_password/forgot_password_notifier.dart';
import 'package:oktoast/oktoast.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final forgotPasswordNotifier = ref.watch(forgotPasswordNotifierProvider);

    ref.listen(forgotPasswordNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        showToast(
          'A temporary password has been sent to your email',
          position: ToastPosition.bottom,
          backgroundColor: MelColors.primaryColor,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
        Navigator.pop(context);
      } else if (previous?.status.isError == false && next.status.isError) {
        showToast(
          next.errorMessage ?? 'An error occurred',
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
        // appBar: AppBar(
        //   title: Text(
        //     'Forgot Password',
        //     style: theme.textTheme.titleLarge?.copyWith(
        //       color: Colors.white,
        //       fontWeight: FontWeight.w600,
        //     ),
        //   ),
        //   backgroundColor: MelColors.primaryColor,
        //   foregroundColor: Colors.white,
        //   leading: IconButton(
        //     icon: AppImage(AppIcons.back),
        //     onPressed: () => Navigator.pop(context),
        //   ),
        // ),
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
                child: HeaderText("Forgot Password", fontSize: 24),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        const BodyText(
                          'Enter your email address and we will send you a temporary password to reset your account.',
                        ),

                        const SizedBox(height: 24),
                        MelcombeTextField(
                          label: 'Email Address',
                          hintText: 'Enter your email',
                          onChanged: (value) {
                            ref
                                .read(forgotPasswordNotifierProvider.notifier)
                                .setEmail(value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your email';
                            } else if (!RegExp(
                              r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                            ).hasMatch(value)) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 40),
                        MelButton(
                          text: 'Reset Password',
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            if (formKey.currentState?.validate() ?? false) {
                              ref
                                  .read(forgotPasswordNotifierProvider.notifier)
                                  .resetPassword();
                            } else {
                              showToast(
                                'Please fill in all required fields',
                                position: ToastPosition.bottom,
                                backgroundColor: Colors.red,
                                radius: 8.0,
                              );
                            }
                          },
                          isLoading: forgotPasswordNotifier.status.isLoading,
                        ),
                        const SizedBox(height: 20),
                      ],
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
