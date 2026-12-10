import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/utils/file_utils.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_state.dart';
import 'package:melcombe/src/view/widgets/file_upload_field.dart';
import 'package:oktoast/oktoast.dart';

class WorkEmploymentComplianceView extends ConsumerStatefulWidget {
  final Function(
    File? cvDocument,
    bool canConfirmWorkHistoryImmediately,
    bool agreeToPerformCreditChecks,
    DriveStatus driveStatus,
    bool hasAnotherJob,
    bool receivesPaymentsFromPension,
    EmploymentCircumstance employmentCircumstance,
    String preferredWorkArea,
    bool hasReadHealthSafetyPolicy,
    bool hasReadComplaintsPolicy,
    bool hasReadQualityPolicy,
    File? declarationDocument,
    File? healthQuestionnaireDocument,
  )
  onDone;

  const WorkEmploymentComplianceView({super.key, required this.onDone});

  @override
  ConsumerState<WorkEmploymentComplianceView> createState() =>
      _WorkEmploymentComplianceViewState();
}

class _WorkEmploymentComplianceViewState
    extends ConsumerState<WorkEmploymentComplianceView> {
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
  }

  Future<void> _pickCvDocument() async {
    final file = await FileUtils.pick(
      context,
      maxSizeInMB: 1024, // 1GB
    );

    if (file != null) {
      ref.read(updateStaffInformationProvider.notifier).updateCvDocument(file);
    }
  }

  Future<void> _pickDeclarationDocument() async {
    final file = await FileUtils.pick(
      context,
      maxSizeInMB: 1024, // 1GB
    );

    if (file != null) {
      ref
          .read(updateStaffInformationProvider.notifier)
          .updateDeclarationDocument(file);
    }
  }

  Future<void> _pickHealthQuestionnaireDocument() async {
    final file = await FileUtils.pick(
      context,
      maxSizeInMB: 1024, // 1GB
    );

    if (file != null) {
      ref
          .read(updateStaffInformationProvider.notifier)
          .updateHealthQuestionnaireDocument(file);
    }
  }

  Widget _buildYesNoRadioGroup({
    required String title,
    required bool value,
    required Function(bool) onChanged,
    bool isRequired = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldHearderText(title: title, isRequired: isRequired),
        const SizedBox(height: 10),
        RadioGroup<bool>(
          groupValue: value,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
          child: Row(
            children: [
              Radio<bool>(value: true, activeColor: MelColors.primaryColor),
              const Text('Yes'),
              const SizedBox(width: 40),
              Radio<bool>(value: false, activeColor: MelColors.primaryColor),
              const Text('No'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDriveStatusRadioGroup({
    required DriveStatus value,
    required Function(DriveStatus) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldHearderText(title: 'Do you drive?'),
        const SizedBox(height: 10),
        RadioGroup<DriveStatus>(
          groupValue: value,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
          child: Column(
            children: [
              RadioListTile<DriveStatus>(
                title: const Text('Yes, with access to vehicle'),
                value: DriveStatus.drivesWithVehicle,

                activeColor: MelColors.primaryColor,
                contentPadding: EdgeInsets.zero,
              ),
              RadioListTile<DriveStatus>(
                title: const Text('Yes, but no access to vehicle'),
                value: DriveStatus.drivesWithoutVehicle,

                activeColor: MelColors.primaryColor,
                contentPadding: EdgeInsets.zero,
              ),
              RadioListTile<DriveStatus>(
                title: const Text('No'),
                value: DriveStatus.noDriving,

                activeColor: MelColors.primaryColor,
                contentPadding: EdgeInsets.zero,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmploymentCircumstanceRadioGroup({
    required EmploymentCircumstance value,
    required Function(EmploymentCircumstance) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldHearderText(
          title:
              'Which statement correctly indicates your current circumstances?',
        ),
        const SizedBox(height: 10),
        RadioGroup<EmploymentCircumstance>(
          groupValue: value,
          onChanged: (val) {
            if (val != null) onChanged(val);
          },
          child: Column(
            children:
                EmploymentCircumstance.values.map<Widget>((e) {
                  return RadioListTile<EmploymentCircumstance>(
                    title: Text(e.label),
                    value: e,
                    activeColor: MelColors.primaryColor,
                    contentPadding: EdgeInsets.zero,
                  );
                }).toList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(updateStaffInformationProvider.notifier);
    final state = ref.watch(updateStaffInformationProvider);

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // CV Document
              FileUploadField(
                title:
                    'CV – This must include references, last 5 years of work/education history ',
                subtitle: 'Upload 1 supported file. Max 1 GB.',
                isRequired: true,
                placeholderText: 'Upload CV document',
                selectedFile: state.cvDocument,
                onTap: _pickCvDocument,
                onRemove: () => notifier.updateCvDocument(null),
              ),
              const SizedBox(height: 20),

              // Declaration of Confidentiality
              FileUploadField(
                title: 'Declaration of Confidentiality',
                subtitle:
                    'Upload the signed Staff Declaration of Confidentiality Form (PDF only, max 1 GB).',
                isRequired: true,
                placeholderText: 'Upload signed declaration',
                selectedFile: state.declarationDocument,
                onTap: _pickDeclarationDocument,
                onRemove: () => notifier.updateDeclarationDocument(null),
              ),
              const SizedBox(height: 20),

              // Health Questionnaire
              FileUploadField(
                title: 'Health Questionnaire',
                subtitle:
                    'Upload the completed MS Pre-employment Health Questionnaire (PDF only, max 1 GB).',
                isRequired: true,
                placeholderText: 'Upload health questionnaire',
                selectedFile: state.healthQuestionnaireDocument,
                onTap: _pickHealthQuestionnaireDocument,
                onRemove:
                    () => notifier.updateHealthQuestionnaireDocument(null),
              ),
              const SizedBox(height: 20),

              // Confirm Work History
              _buildYesNoRadioGroup(
                title:
                    'Can we confirm your work/education history straight away?',
                value: state.canConfirmWorkHistoryImmediately,
                onChanged: notifier.updateCanConfirmWorkHistory,
              ),
              const SizedBox(height: 20),

              // Credit Checks
              _buildYesNoRadioGroup(
                title:
                    'As per British Standards, we are required to perform credit checks. Are you happy to proceed?',
                value: state.agreeToPerformCreditChecks,
                onChanged: notifier.updateAgreeToPerformCreditChecks,
              ),
              const SizedBox(height: 20),

              // Drive Status
              _buildDriveStatusRadioGroup(
                value: state.driveStatus,
                onChanged: notifier.updateDriveStatus,
              ),
              const SizedBox(height: 20),

              // Another Job
              _buildYesNoRadioGroup(
                title: 'Do you have another job?',
                value: state.hasAnotherJob,
                isRequired: false,
                onChanged: notifier.updateHasAnotherJob,
              ),
              const SizedBox(height: 20),

              // Payments from Pension
              _buildYesNoRadioGroup(
                title:
                    'Do you receive payments from State, workplace or private pension?',
                value: state.receivesPaymentsFromPension,
                onChanged: notifier.updateReceivesPaymentsFromPension,
              ),
              const SizedBox(height: 20),

              // Employment Circumstances
              _buildEmploymentCircumstanceRadioGroup(
                value: state.employmentCircumstance,
                onChanged: notifier.updateEmploymentCircumstance,
              ),
              const SizedBox(height: 20),

              // Preferred Work Area
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FieldHearderText(
                    title: 'Preferred area of work',
                    isRequired: true,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue:
                        state.preferredWorkArea.isEmpty
                            ? null
                            : state.preferredWorkArea,
                    decoration: InputDecoration(
                      prefixIcon: Icon(
                        IconsaxPlusLinear.location,
                        color: MelColors.primaryColor,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: MelColors.primaryColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: MelColors.primaryColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: MelColors.primaryColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                    hint: const Text('Select preferred area'),
                    items: const [
                      DropdownMenuItem(value: 'London', child: Text('London')),
                      DropdownMenuItem(
                        value: 'Nottingham',
                        child: Text('Nottingham'),
                      ),
                      DropdownMenuItem(value: 'Derby', child: Text('Derby')),
                      DropdownMenuItem(
                        value: 'Sheffield',
                        child: Text('Sheffield'),
                      ),
                      DropdownMenuItem(
                        value: 'Mansfield',
                        child: Text('Mansfield'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        notifier.updatePreferredWorkArea(value);
                      }
                    },
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Preferred area of work is required';
                      }
                      return null;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Health & Safety Policy
              _buildYesNoRadioGroup(
                title: 'Have you read the Health & Safety Policy',
                value: state.hasReadHealthSafetyPolicy,
                onChanged: notifier.updateHasReadHealthSafetyPolicy,
              ),
              const SizedBox(height: 20),

              // Complaints Policy
              _buildYesNoRadioGroup(
                title: 'Have you read the Complaints Policy',
                value: state.hasReadComplaintsPolicy,
                onChanged: notifier.updateHasReadComplaintsPolicy,
              ),
              const SizedBox(height: 20),

              // Quality Policy
              _buildYesNoRadioGroup(
                title: 'Have you read the Quality Policy',
                value: state.hasReadQualityPolicy,
                onChanged: notifier.updateHasReadQualityPolicy,
              ),
              const SizedBox(height: 30),

              // Policy notice
              if (!state.hasReadHealthSafetyPolicy ||
                  !state.hasReadComplaintsPolicy ||
                  !state.hasReadQualityPolicy)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3CD),
                    border: Border.all(color: const Color(0xFFFFD966)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFB8860B),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'All policies must be read and accepted before you can proceed.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF7A5C00),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Submit Button
              MelButton(
                text: 'Next',
                isLoading: state.status.isLoading,
                onTap: () {
                  // Validate work/education history confirmation
                  if (!state.canConfirmWorkHistoryImmediately) {
                    showToast(
                      'We must be able to confirm your work/education history straight away to proceed.',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 3),
                    );
                    return;
                  }

                  // Validate credit checks agreement
                  if (!state.agreeToPerformCreditChecks) {
                    showToast(
                      'As per British Standards, you must agree to credit checks to proceed.',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 3),
                    );
                    return;
                  }

                  // Validate policies
                  if (!state.hasReadHealthSafetyPolicy ||
                      !state.hasReadComplaintsPolicy ||
                      !state.hasReadQualityPolicy) {
                    showToast(
                      'All policies must be read and accepted before you can proceed.',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.orange.shade800,
                      radius: 8.0,
                      duration: const Duration(seconds: 3),
                    );
                    return;
                  }

                  // Validate form fields first
                  if (!_formKey.currentState!.validate()) {
                    showToast(
                      'Please fill in all required fields correctly.',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 3),
                    );
                    return;
                  }

                  // Validate CV document
                  if (state.cvDocument == null) {
                    showToast(
                      'Please upload a valid CV document. Ensure the file includes references and last 5 years of work/education history (PDF or Image, max 1 GB).',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  // Validate Declaration document
                  if (state.declarationDocument == null) {
                    showToast(
                      'Please upload the signed Staff Declaration of Confidentiality Form (PDF, max 1 GB).',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  // Validate Health Questionnaire document
                  if (state.healthQuestionnaireDocument == null) {
                    showToast(
                      'Please upload the completed MS Pre-employment Health Questionnaire (PDF, max 1 GB).',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  // All validations passed, proceed
                  FocusScope.of(context).unfocus();
                  widget.onDone(
                    state.cvDocument,
                    state.canConfirmWorkHistoryImmediately,
                    state.agreeToPerformCreditChecks,
                    state.driveStatus,
                    state.hasAnotherJob,
                    state.receivesPaymentsFromPension,
                    state.employmentCircumstance,
                    state.preferredWorkArea,
                    state.hasReadHealthSafetyPolicy,
                    state.hasReadComplaintsPolicy,
                    state.hasReadQualityPolicy,
                    state.declarationDocument,
                    state.healthQuestionnaireDocument,
                  );
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
