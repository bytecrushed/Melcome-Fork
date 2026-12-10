import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:melcombe/src/view/onboarding/document_download_notifier.dart';
import 'package:melcombe/src/view/onboarding/privacy_policy_screen.dart';
import 'package:oktoast/oktoast.dart';

class DocumentDownloadScreen extends ConsumerWidget {
  const DocumentDownloadScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(documentDownloadProvider);
    final notifier = ref.read(documentDownloadProvider.notifier);

    // Show error toast if any
    if (state.error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showToast(
          state.error!,
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
        );
        notifier.clearError();
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        final shouldExit = await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text('Exit Onboarding?'),
                content: const Text(
                  'You need to download and review the documents to proceed with registration. Are you sure you want to exit?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text(
                      'Exit',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
        );

        if (shouldExit == true && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        // appBar: AppBar(
        //   backgroundColor: MelColors.primaryColor,
        //   elevation: 0,
        //   title: const Text(
        //     'Required Documents',
        //     style: TextStyle(
        //       color: Colors.white,
        //       fontSize: 20,
        //       fontWeight: FontWeight.bold,
        //     ),
        //   ),
        //   centerTitle: true,
        //   automaticallyImplyLeading: false,
        // ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                      (route) => false,
                    );
                  },
                  icon: Icon(IconsaxPlusLinear.arrow_left),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: HeaderText("Required Documents", fontSize: 24),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: MelColors.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: MelColors.primaryColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          IconsaxPlusBold.document_download,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HeaderText('Important Documents', fontSize: 18),
                            SizedBox(height: 4),
                            BodyText(
                              'Please download, sign, and prepare to upload these documents, Ignore if you have it ready',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Document Cards
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: MelColors.text1Color.withValues(
                                alpha: 0.4,
                              ),
                            ),
                          ),
                          child: Column(
                            children: [
                              _buildDocumentCard(
                                context: context,
                                title:
                                    'Staff Declaration of Confidentiality Form',
                                subtitle: 'Download and sign this document',
                                icon: IconsaxPlusBold.security_user,
                                isLoading: state.isLoadingConfidentiality,
                                isViewed: state.hasViewedConfidentiality,
                                onTap:
                                    () =>
                                        notifier
                                            .downloadAndOpenConfidentiality(),
                              ),
                              const SizedBox(height: 24),
                              _buildDocumentCard(
                                context: context,
                                title: 'MS Pre-employment Health Questionnaire',
                                subtitle: 'Download and complete this form',
                                icon: IconsaxPlusBold.health,
                                isLoading: state.isLoadingHealthQuestionnaire,
                                isViewed: state.hasViewedHealthQuestionnaire,
                                onTap:
                                    () =>
                                        notifier
                                            .downloadAndOpenHealthQuestionnaire(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Continue Button
                MelButton(
                  text: 'Continue',
                  onTap: () async {
                    // Update onboarding step
                    final authState = ref.read(authControllerProvider);
                    final updatedAuthState = authState.copyWith(
                      loginModel: authState.loginModel?.copyWith(
                        onboardingStep: 'privacy_policy',
                      ),
                    );
                    ref
                        .read(authControllerProvider.notifier)
                        .login(updatedAuthState.loginModel!);

                    if (context.mounted) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const PrivacyPolicyScreen(),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isLoading,
    required bool isViewed,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color:
                    isViewed
                        ? Colors.green.withValues(alpha: 0.1)
                        : MelColors.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: isViewed ? Colors.green : MelColors.primaryColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeaderText(title, fontSize: 14),
                  const SizedBox(height: 4),
                  BodyText(subtitle, fontSize: 12),
                ],
              ),
            ),
            if (isLoading)
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else if (isViewed)
              const Icon(Icons.check_circle, color: Colors.green, size: 28)
            else
              Icon(
                IconsaxPlusLinear.document_download,
                color: MelColors.primaryColor,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
}
