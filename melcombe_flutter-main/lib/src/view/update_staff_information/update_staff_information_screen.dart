import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/home/home_screen.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/splash/splash_screen.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/widgets/licence_identification_view.dart';
import 'package:melcombe/src/view/update_staff_information/widgets/personal_information_view.dart';
import 'package:melcombe/src/view/update_staff_information/widgets/reviw_information_view.dart';
import 'package:melcombe/src/view/update_staff_information/widgets/work_employment_compliance_view.dart';
import 'package:oktoast/oktoast.dart';

class UpdateStaffInformationScreen extends ConsumerStatefulWidget {
  const UpdateStaffInformationScreen({super.key});

  @override
  ConsumerState<UpdateStaffInformationScreen> createState() =>
      _UpdateStaffInformationScreenState();
}

class _UpdateStaffInformationScreenState
    extends ConsumerState<UpdateStaffInformationScreen> {
  final ValueNotifier<int> _currentPageNotifier = ValueNotifier(0);

  late final List<Widget> _pages = [
    PersonalInformationView(
      onDone: (
        fullName,
        preferredName,
        dateOfBirth,
        address,
        phoneNumber,
        emergencyContactName,
        emergencyContactNumber,
        relationToEmergencyContact,
        nationalInsuranceDoc,
        utrNumber,
        profilePicture,
      ) {
        // Just advance to next page, state is already updated
        goToNextPage();
      },
    ),
    LicenceIdentificationView(
      onDone: (
        siaBadgeNumber,
        siaBadgeExpiryDate,
        siaLicenseFrontPhoto,
        idDocument,
        rightToWorkDocument,
        britishIdDocument, // CHANGED: Single file instead of List<File>
        shareCode,
      ) {
        // Just advance to next page, state is already updated
        goToNextPage();
      },
    ),
    WorkEmploymentComplianceView(
      onDone: (
        cvDocument,
        canConfirmWorkHistoryImmediately,
        agreeToPerformCreditChecks,
        driveStatus,
        hasAnotherJob,
        receivesPaymentsFromPension,
        employmentCircumstance,
        preferredWorkArea,
        hasReadHealthSafetyPolicy,
        hasReadComplaintsPolicy,
        hasReadQualityPolicy,
        declarationDocument,
        healthQuestionnaireDocument,
      ) {
        goToNextPage();
      },
    ),
    ReviewInformationView(onSubmit: () => _submitForm()),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(updateStaffInformationProvider.notifier).resetState();
    });
  }

  @override
  void dispose() {
    _currentPageNotifier.dispose();
    super.dispose();
  }

  void goToNextPage() {
    if (_currentPageNotifier.value < _pages.length - 1) {
      _currentPageNotifier.value++;
    }
  }

  void goToPreviousPage() {
    if (_currentPageNotifier.value > 0) {
      _currentPageNotifier.value--;
    }
  }

  Future<void> _submitForm() async {
    await ref
        .read(updateStaffInformationProvider.notifier)
        .submitStaffInformation();
  }

  @override
  Widget build(BuildContext context) {
    // Listen for state changes
    ref.listen(updateStaffInformationProvider, (previous, current) {
      if (previous?.status != current.status) {
        if (current.status == AsyncStatus.success) {
          ref.invalidate(updateStaffInformationProvider);
          // Clear onboarding step
          final authState = ref.read(authControllerProvider);
          final updatedAuthState = authState.copyWith(
            loginModel: authState.loginModel?.copyWith(onboardingStep: null),
          );
          ref
              .read(authControllerProvider.notifier)
              .login(updatedAuthState.loginModel!);

          showToast(
            'Staff information updated successfully!',
            position: ToastPosition.bottom,
            backgroundColor: Colors.green,
            radius: 8.0,
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const Home()),
          );
        } else if (current.status == AsyncStatus.error &&
            current.failure != null) {
          showToast(
            current.failure!.message,
            position: ToastPosition.bottom,
            backgroundColor: Colors.red,
            radius: 8.0,
          );
        }
      }
    });

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: ValueListenableBuilder(
        valueListenable: _currentPageNotifier,
        builder: (context, currentPageIndex, _) {
          return PopScope(
            canPop: false,
            onPopInvoked: (didPop) {
              if (_currentPageNotifier.value > 0) {
                goToPreviousPage();
              } else {
                onWillPop(context);
              }
            },
            child: Scaffold(
              resizeToAvoidBottomInset: true,

              body: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    IconButton(
                      icon: Icon(IconsaxPlusLinear.arrow_left),
                      onPressed: () {
                        if (_currentPageNotifier.value > 0) {
                          goToPreviousPage();
                        } else {
                          onWillPop(context);
                        }
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: HeaderText(switch (currentPageIndex) {
                        0 => 'Personal Information',
                        1 => 'Licence & Identification',
                        2 => 'Work Employment & Compliance',
                        _ => ref.read(updateStaffInformationProvider).fullName,
                      }, fontSize: 24),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          FocusManager.instance.primaryFocus?.unfocus();
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 20,
                            horizontal:
                                _currentPageNotifier.value == 3 ? 0 : 20,
                          ),
                          child: IndexedStack(
                            index: currentPageIndex,
                            children: _pages,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

Future<bool> onWillPop(BuildContext context) async {
  bool? exitResult;
  exitResult = await showDialog<bool?>(
    context: context,
    builder: (context) => const CloseAppConfirmDialog(),
  );
  return exitResult ?? false;
}

class CloseAppConfirmDialog extends StatelessWidget {
  const CloseAppConfirmDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Please confirm',
        style: TextStyle(
          color: MelColors.primaryColor,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      content: const Text('Do you want to exit Melombe?'),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            Navigator.of(context).pop(false);
          },
          child: const Text('No', style: TextStyle(color: MelColors.tabColor)),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop(true);

            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const SplashScreen()),
              (route) => false,
            );
          },
          child: const Text(
            'Yes',
            style: TextStyle(color: MelColors.primaryColor),
          ),
        ),
      ],
    );
  }
}
