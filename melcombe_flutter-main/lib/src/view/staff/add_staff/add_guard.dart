import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/signup/signup_notifier.dart';
import 'package:oktoast/oktoast.dart';

class AddGuardScreen extends ConsumerStatefulWidget {
  final int? shiftId;
  const AddGuardScreen({super.key, this.shiftId});

  @override
  ConsumerState<AddGuardScreen> createState() => AddGuardScreenState();
}

class AddGuardScreenState extends ConsumerState<AddGuardScreen> {
  final formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final signupNotifier = ref.watch(signupNotifierProvider);

    ref.listen(signupNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        showToast(
          "Staff created successfully",
          position: ToastPosition.bottom,
          backgroundColor: MelColors.primaryColor,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
        Navigator.pop(context);
        if (widget.shiftId != null) {
          ref
              .read(shiftNotifierProvider.notifier)
              .staffsToAssign(shiftId: widget.shiftId ?? 0);
        }
      } else if (previous?.status.isError == false && next.status.isError) {
        showToast(
          "${next.errorMessage?.message}",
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
                child: HeaderText("Create Staff", fontSize: 24),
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
                          'Enter the email address of the staff member you want to add to the system.',
                        ),
                        const SizedBox(height: 24),
                        MelcombeTextField(
                          label: 'Staff Email',
                          hintText: 'Enter staff email',
                          prefixIcon: Icon(
                            IconsaxPlusLinear.sms,
                            color: MelColors.text1Color,
                            size: 20,
                          ),
                          onChanged: (value) {
                            ref
                                .read(signupNotifierProvider.notifier)
                                .setEmail(value);
                          },
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter staff email';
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
                          text: 'Create Staff',
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            if (formKey.currentState?.validate() ?? false) {
                              ref
                                  .read(signupNotifierProvider.notifier)
                                  .signup();
                            } else {
                              showToast(
                                'Please enter a valid email address',
                                position: ToastPosition.bottom,
                                backgroundColor: Colors.red,
                                radius: 8.0,
                              );
                            }
                          },
                          isLoading: signupNotifier.status.isLoading,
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
