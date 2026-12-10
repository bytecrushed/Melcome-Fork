import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/incident/incident_notifier.dart';
import 'package:melcombe/src/view/widgets/custombtn.dart';
import 'package:melcombe/src/view/widgets/customtextfield.dart';
import 'package:oktoast/oktoast.dart';

class ReportIncidentScreen extends ConsumerStatefulWidget {
  const ReportIncidentScreen({super.key});

  @override
  ConsumerState<ReportIncidentScreen> createState() =>
      _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends ConsumerState<ReportIncidentScreen> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = ref.read(incidentStateNotifierProvider);

    _subjectController.text = state.subject;
    _detailsController.text = state.details;
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = File(result.files.first.path!);
      ref.read(incidentStateNotifierProvider.notifier).setIncidentFile(file);
    }
  }

  Widget _getFilePreview(File file) {
    final fileName = file.path.split('/').last;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: MelColors.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              IconsaxPlusBold.document,
              color: MelColors.primaryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap to change file',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 20),
            onPressed: () {
              ref
                  .read(incidentStateNotifierProvider.notifier)
                  .clearIncidentFile();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(incidentStateNotifierProvider.notifier);
    final state = ref.watch(incidentStateNotifierProvider);

    ref.listen(incidentStateNotifierProvider, (previous, next) {
      if (previous?.status.isLoading == true && next.status.isSuccess) {
        showToast(
          'Incident reported successfully',
          position: ToastPosition.bottom,
          backgroundColor: MelColors.primaryColor,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
        Navigator.pop(context);
      } else if (previous?.status.isLoading == true && next.status.isError) {
        showToast(
          "${next.errorMessage?.message}",
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    });

    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Report Incident',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colorScheme.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          backgroundColor: colorScheme.primary,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(IconsaxPlusLinear.arrow_left),
            onPressed: () {
              Navigator.pop(context);
            },
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              // Header Section
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: MelColors.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: MelColors.primaryColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      IconsaxPlusBold.warning_2,
                      color: MelColors.primaryColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Report an Incident',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: MelColors.primaryColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Please provide details about the incident and attach any relevant files',
                            style: TextStyle(
                              fontSize: 14,
                              color: MelColors.text2Color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // Form Fields
              const Text(
                'Incident Details',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: MelColors.text1Color,
                ),
              ),
              const SizedBox(height: 16),

              // Subject
              CustomTextField(
                label: 'Subject *',
                icon: IconsaxPlusBold.document_text,
                controller: _subjectController,
                onChanged: (value) {
                  notifier.setSubject(value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Subject is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Details
              CustomTextField(
                label: 'Details *',
                icon: IconsaxPlusBold.message_text,
                controller: _detailsController,
                onChanged: (value) {
                  notifier.setDetails(value);
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Details are required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // File Attachment Section
              const Text(
                'Attach File *',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: MelColors.text1Color,
                ),
              ),
              const SizedBox(height: 8),

              // File Picker Button
              state.incidentFile == null
                  ? GestureDetector(
                    onTap: _pickFile,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            IconsaxPlusBold.document_upload,
                            size: 36,
                            color: MelColors.primaryColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tap to select a file',
                            style: TextStyle(
                              color: MelColors.primaryColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Supported formats: PDF, JPEG, PNG, DOC',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  : GestureDetector(
                    onTap: _pickFile,
                    child: _getFilePreview(state.incidentFile!),
                  ),

              const SizedBox(height: 32),

              // Submit Button
              CustomButton(
                text: 'Submit Report',
                onTap: () {
                  // Hide keyboard
                  FocusScope.of(context).unfocus();

                  // Validate and submit
                  if (notifier.validateIncidentDetails()) {
                    notifier.reportIncident();
                  }
                },
                isLoading: state.status.isLoading,
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
