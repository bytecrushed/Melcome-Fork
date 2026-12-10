import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/utils/file_utils.dart';
import 'package:melcombe/src/utils/rejected_fields_util.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/home/home_screen.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:melcombe/src/view/update_rejected_fields/update_rejected_fields_notifier.dart';
import 'package:melcombe/src/view/update_rejected_fields/update_rejected_fields_state.dart';
import 'package:melcombe/src/view/widgets/file_upload_field.dart';
import 'package:oktoast/oktoast.dart';

class UpdateRejectedFieldsScreen extends ConsumerStatefulWidget {
  const UpdateRejectedFieldsScreen({super.key});

  @override
  ConsumerState<UpdateRejectedFieldsScreen> createState() =>
      _UpdateRejectedFieldsScreenState();
}

class _UpdateRejectedFieldsScreenState
    extends ConsumerState<UpdateRejectedFieldsScreen> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    // Initialize with user data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeWithUserData();
    });
  }

  void _initializeWithUserData() {
    final authState = ref.read(authControllerProvider);
    final userId = authState.loginModel?.userId;

    if (userId != null) {
      ref.read(updateRejectedFieldsProvider.notifier).fetchUserProfile(userId);
    }
  }

  @override
  void dispose() {
    // Dispose all controllers
    _controllers.forEach((key, controller) {
      controller.dispose();
    });
    super.dispose();
  }

  TextEditingController _getController(String fieldName, String initialValue) {
    if (!_controllers.containsKey(fieldName)) {
      _controllers[fieldName] = TextEditingController(text: initialValue);
    }
    return _controllers[fieldName]!;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(updateRejectedFieldsProvider);
    final notifier = ref.read(updateRejectedFieldsProvider.notifier);

    // Listen for state changes
    ref.listen(updateRejectedFieldsProvider, (previous, current) {
      // Handle submission success
      if (previous?.submitStatus != current.submitStatus &&
          current.submitStatus == AsyncStatus.success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Home()),
        );
        return;
      }

      // Handle submission error
      if (previous?.submitStatus != current.submitStatus &&
          current.submitStatus == AsyncStatus.error &&
          current.failure != null) {
        showToast(
          current.failure!.message,
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
        );
        return;
      }

      // Handle profile loading success
      if (previous?.status != current.status) {
        if (current.status == AsyncStatus.success &&
            current.rejectedFields.isNotEmpty) {
          // Successfully loaded profile with rejected fields
          showToast(
            'Found ${current.rejectedFields.length} field(s) that need updating',
            position: ToastPosition.bottom,
            backgroundColor: Colors.orange,
            radius: 8.0,
          );
        } else if (current.status == AsyncStatus.success &&
            current.rejectedFields.isEmpty) {
          // Successfully loaded profile but no rejected fields
          showToast(
            'All fields are approved!',
            position: ToastPosition.bottom,
            backgroundColor: Colors.green,
            radius: 8.0,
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

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            IconButton(
              icon: Icon(IconsaxPlusLinear.arrow_left),
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: HeaderText("Update Rejected Information", fontSize: 24),
            ),
            Expanded(child: _buildBody(state, notifier)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    if (state.status.isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading your profile...'),
          ],
        ),
      );
    }

    if (state.status.isError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            SizedBox(height: 16),
            Text(
              'Error Loading Profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32.0),
              child: Text(
                state.failure?.message ?? 'Unknown error occurred',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _initializeWithUserData(),
              child: Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (state.rejectedFields.isEmpty) {
      return _buildNoRejectedFields();
    }

    return _buildRejectedFieldsForm(state, notifier);
  }

  Widget _buildNoRejectedFields() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 64, color: Colors.green),
          SizedBox(height: 16),
          Text(
            'No Rejected Fields',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'All your information has been approved.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedFieldsForm(
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    final visibleFields = [
      ...state.rejectedFields,
      if (state.selectedLicenseType == 'sia')
        ...[
          'badge',
          'badgeExp',
          'badgePic',
        ].where((field) => !state.rejectedFields.contains(field)),
    ];
    final requiresLicenseReview = state.rejectedFields.contains('licenseType');

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Card(
            color: Colors.orange[50],
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange[800]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Action Required',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange[800],
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Please update the following fields that were rejected during review:',
                          style: TextStyle(fontSize: 12),
                        ),
                        if (requiresLicenseReview) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Review your licence type selection. Switching to SIA will require badge details and a badge photo before resubmission.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          '${visibleFields.length} field(s) need attention',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange[800],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Rejected fields list
          Expanded(
            child: ListView(
              children: [
                ...visibleFields.map((field) {
                  return _buildFieldInput(field, state, notifier);
                }),
                const SizedBox(height: 20),

                // Submit button
                MelButton(
                  text: 'Submit for Review',
                  onTap:
                      notifier.areAllRequiredFieldsFilled &&
                              !state.status.isLoading
                          ? () => notifier.submitRejectedFields()
                          : () {},
                  isLoading: state.submitStatus.isLoading,
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldInput(
    String fieldName,
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    final displayName = RejectedFieldsUtil.getFieldDisplayName(fieldName);
    final isDocument = RejectedFieldsUtil.isDocumentField(fieldName);
    final isBoolean = RejectedFieldsUtil.isBooleanField(fieldName);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: MelColors.text1Color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BodyText(displayName),
          const SizedBox(height: 8),
          if (fieldName == 'licenseType')
            _buildLicenseTypeField(state, notifier)
          else if (isDocument)
            _buildDocumentField(fieldName, state, notifier)
          else if (isBoolean)
            _buildBooleanField(fieldName, state, notifier)
          else
            _buildTextField(fieldName, state, notifier),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String fieldName,
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    final currentValue = state.fieldValues[fieldName]?.toString() ?? '';

    // Special handling for date fields
    if (fieldName == 'dob' || fieldName == 'badgeExp') {
      return GestureDetector(
        onTap: () => _selectDate(context, fieldName, notifier),
        child: AbsorbPointer(
          child: MelcombeTextField(
            label: "",
            hintText: 'Select Date',
            prefixIcon: Icon(
              IconsaxPlusBold.calendar,
              color: MelColors.text1Color,
              size: 20,
            ),
            controller: _getController(fieldName, currentValue),
            onChanged: (value) {
              // Date selection handled by date picker
            },
          ),
        ),
      );
    }

    return MelcombeTextField(
      label: "",
      hintText: 'Enter ${RejectedFieldsUtil.getFieldDisplayName(fieldName)}',
      prefixIcon: Icon(
        _getFieldIcon(fieldName),
        color: MelColors.text1Color,
        size: 20,
      ),
      // controller: TextEditingController(text: currentValue),
      controller: _getController(fieldName, currentValue),
      onChanged: (value) {
        notifier.updateFieldValue(fieldName, value);
      },
    );
  }

  Widget _buildLicenseTypeField(
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    return RadioGroup<String>(
      groupValue: state.selectedLicenseType,
      onChanged: (value) {
        if (value != null) {
          notifier.updateLicenseType(value);
        }
      },
      child: Row(
        children: [
          Expanded(
            child: RadioListTile<String>(
              title: const Text('SIA'),
              value: 'sia',
              activeColor: MelColors.primaryColor,
              contentPadding: EdgeInsets.zero,
            ),
          ),
          Expanded(
            child: RadioListTile<String>(
              title: const Text('Steward'),
              value: 'steward',
              activeColor: MelColors.primaryColor,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBooleanField(
    String fieldName,
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    final currentValue = state.fieldValues[fieldName] as bool? ?? false;

    return RadioGroup<bool>(
      groupValue: currentValue,
      onChanged: (value) => notifier.updateFieldValue(fieldName, value),
      child: Row(
        children: [
          Radio<bool>(value: true),
          const Text('Yes'),
          const SizedBox(width: 20),
          Radio<bool>(value: false),
          const Text('No'),
        ],
      ),
    );
  }

  Widget _buildDocumentField(
    String fieldName,
    UpdateRejectedFieldsState state,
    UpdateRejectedFieldsNotifier notifier,
  ) {
    final selectedFile = state.documentFiles[fieldName];

    return FileUploadField(
      title: '',
      subtitle: '',
      selectedFile: selectedFile,
      onTap: () => _pickDocument(fieldName, notifier),
      onRemove: () => notifier.updateDocumentFile(fieldName, null),
      isLoading: state.loadingFileFields.contains(fieldName),
    );
  }

  Future<void> _pickDocument(
    String fieldName,
    UpdateRejectedFieldsNotifier notifier,
  ) async {
    ref
        .read(updateRejectedFieldsProvider.notifier)
        .setFileLoadingState(fieldName, true);

    final file = await FileUtils.pick(context, maxSizeInMB: 10);

    if (file != null) {
      notifier.updateDocumentFile(fieldName, file);
    }

    ref
        .read(updateRejectedFieldsProvider.notifier)
        .setFileLoadingState(fieldName, false);
  }

  Future<void> _selectDate(
    BuildContext context,
    String fieldName,
    UpdateRejectedFieldsNotifier notifier,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: fieldName == 'dob' ? DateTime(1900) : DateTime.now(),
      lastDate: fieldName == 'dob' ? DateTime.now() : DateTime(2100),
    );

    if (picked != null) {
      final formattedDate = DateFormat('yyyy-MM-dd').format(picked);
      _getController(fieldName, '').text = formattedDate;
      notifier.updateFieldValue(fieldName, formattedDate);
    }
  }

  IconData _getFieldIcon(String fieldName) {
    switch (fieldName) {
      case 'fullName':
      case 'preferedName':
        return IconsaxPlusBold.user;
      case 'phone':
      case 'emergencyNumber':
        return IconsaxPlusBold.call;
      case 'address':
        return IconsaxPlusBold.location;
      case 'ni':
      case 'utr':
      case 'badge':
        return IconsaxPlusBold.card;
      case 'shareCode':
        return IconsaxPlusBold.code;
      default:
        return IconsaxPlusBold.edit;
    }
  }
}
