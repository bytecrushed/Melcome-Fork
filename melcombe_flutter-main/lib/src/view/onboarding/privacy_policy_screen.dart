import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/onboarding/document_download_screen.dart';
import 'package:melcombe/src/view/onboarding/privacy_policy_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_screen.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter/services.dart';

class PrivacyPolicyScreen extends ConsumerStatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  ConsumerState<PrivacyPolicyScreen> createState() =>
      _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends ConsumerState<PrivacyPolicyScreen> {
  final List<PolicyData> policies = [
    PolicyData(
      title: 'Quality Policy',
      icon: IconsaxPlusLinear.clipboard_tick,
      pdfPath: 'assets/docs/quality.pdf',
    ),
    PolicyData(
      title: 'Data Protection Policy',
      icon: IconsaxPlusLinear.lock,
      pdfPath: 'assets/docs/data_protection.pdf',
    ),
    PolicyData(
      title: 'Complaints Policy',
      icon: IconsaxPlusLinear.message_question,
      pdfPath: 'assets/docs/complaint.pdf',
    ),
    PolicyData(
      title: 'Environmental Policy',
      icon: IconsaxPlusLinear.tree,
      pdfPath: 'assets/docs/environmental.pdf',
    ),
    PolicyData(
      title: 'Health & Safety Policy',
      icon: IconsaxPlusLinear.health,
      pdfPath: 'assets/docs/health_safety.pdf',
    ),
  ];

  @override
  void dispose() {
    super.dispose();
  }

  void _handleNext() {
    final state = ref.read(privacyPolicyProvider);
    if (state.currentPolicyIndex < 4) {
      ref.read(privacyPolicyProvider.notifier).nextPolicy();
    } else {
      _submitPolicies();
    }
  }

  void _handleBack() {
    final state = ref.read(privacyPolicyProvider);
    if (state.currentPolicyIndex > 0) {
      ref.read(privacyPolicyProvider.notifier).previousPolicy();
    } else {
      _showBackDialog();
    }
  }

  void _submitPolicies() {
    final authState = ref.read(authControllerProvider);
    if (authState.loginModel == null) {
      debugPrint('Login model is null, cannot submit policies');
      return;
    }

    final updatedAuthState = authState.copyWith(
      loginModel: authState.loginModel?.copyWith(onboardingStep: 'staff_info'),
    );
    ref
        .read(authControllerProvider.notifier)
        .login(updatedAuthState.loginModel!);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const UpdateStaffInformationScreen(),
        ),
      );
    }
  }

  void _showBackDialog() {
    showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Go Back?'),
            content: const Text(
              'Do you want to go back to the document download screen? Your progress will be lost.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _navigateBack();
                },
                child: const Text('Go Back'),
              ),
            ],
          ),
    );
  }

  void _navigateBack() {
    final authState = ref.read(authControllerProvider);
    final updatedAuthState = authState.copyWith(
      loginModel: authState.loginModel?.copyWith(
        onboardingStep: 'documents_download',
      ),
    );
    ref
        .read(authControllerProvider.notifier)
        .login(updatedAuthState.loginModel!);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const DocumentDownloadScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(privacyPolicyProvider);
    final notifier = ref.read(privacyPolicyProvider.notifier);
    final currentPolicy = policies[state.currentPolicyIndex];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        _showBackDialog();
      },
      child: Scaffold(
        backgroundColor: MelColors.primaryColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                icon: Icon(IconsaxPlusLinear.arrow_left, color: Colors.white),
                onPressed: _handleBack,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Policy ${state.currentPolicyIndex + 1} of 5',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${((state.currentPolicyIndex + 1) / 5 * 100).toInt()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (state.currentPolicyIndex + 1) / 5,
                        backgroundColor: Colors.white.withValues(alpha: 0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                        minHeight: 5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: MelColors.primaryColor.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              currentPolicy.icon,
                              size: 32,
                              color: MelColors.primaryColor,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: HeaderText(
                              currentPolicy.title,
                              fontSize: 22,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: PdfViewerWidget(
                          key: ValueKey(currentPolicy.pdfPath),
                          pdfPath: currentPolicy.pdfPath,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              state.currentPolicyAgreed
                                  ? MelColors.primaryColor.withValues(
                                    alpha: 0.05,
                                  )
                                  : Colors.grey.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                state.currentPolicyAgreed
                                    ? MelColors.primaryColor
                                    : Colors.grey.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Checkbox.adaptive(
                              value: state.currentPolicyAgreed,
                              onChanged:
                                  (value) =>
                                      notifier.toggleAgreement(value ?? false),
                              activeColor: MelColors.primaryColor,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'I agree to the ${currentPolicy.title}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          state.currentPolicyAgreed
                                              ? MelColors.primaryColor
                                              : const Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Check to confirm your agreement',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      SafeArea(
                        child: Row(
                          children: [
                            if (state.currentPolicyIndex > 0)
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _handleBack,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    side: BorderSide(
                                      color: MelColors.primaryColor,
                                      width: 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: Text(
                                    'Back',
                                    style: TextStyle(
                                      color: MelColors.primaryColor,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),

                            if (state.currentPolicyIndex > 0)
                              const SizedBox(width: 12),

                            Expanded(
                              flex: state.currentPolicyIndex == 0 ? 1 : 1,
                              child: MelButton(
                                text:
                                    state.currentPolicyIndex == 0
                                        ? 'Proceed'
                                        : state.currentPolicyIndex == 4
                                        ? 'Submit'
                                        : 'Continue',
                                isEnabled: state.currentPolicyAgreed,
                                onTap:
                                    state.currentPolicyAgreed
                                        ? _handleNext
                                        : () {},
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class PolicyData {
  final String title;
  final IconData icon;
  final String pdfPath;

  PolicyData({required this.title, required this.icon, required this.pdfPath});
}

class PdfViewerWidget extends StatefulWidget {
  final String pdfPath;

  const PdfViewerWidget({super.key, required this.pdfPath});

  @override
  State<PdfViewerWidget> createState() => _PdfViewerWidgetState();
}

class _PdfViewerWidgetState extends State<PdfViewerWidget> {
  Uint8List? _pdfData;
  bool _isLoadingPdf = false;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    setState(() {
      _isLoadingPdf = true;
      _pdfData = null;
    });

    try {
      final ByteData data = await rootBundle.load(widget.pdfPath);

      if (mounted) {
        setState(() {
          _pdfData = data.buffer.asUint8List();
          _isLoadingPdf = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading PDF from ${widget.pdfPath}: $e');
      if (mounted) {
        setState(() {
          _isLoadingPdf = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF6FCFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: MelColors.primaryColor.withValues(alpha: 0.1),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child:
            _isLoadingPdf
                ? const Center(child: CircularProgressIndicator())
                : _pdfData != null
                ? PDFView(
                  pdfData: _pdfData!,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: true,
                  pageFling: true,
                  pageSnap: false,
                  defaultPage: 0,
                  fitPolicy: FitPolicy.BOTH,
                )
                : const Center(
                  child: Text(
                    'Failed to load PDF',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
      ),
    );
  }
}
