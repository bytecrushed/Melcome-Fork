import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/utils/file_utils.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_notifier.dart';
import 'package:melcombe/src/view/widgets/file_upload_field.dart';
import 'package:oktoast/oktoast.dart';

class LicenceIdentificationView extends ConsumerStatefulWidget {
  final Function(
    String siaBadgeNumber,
    DateTime siaBadgeExpiryDate,
    File? siaLicenseFrontPhoto,
    File? idDocument,
    File? rightToWorkDocument,
    File? britishIdDocument, // Changed from List<File> to File?
    String shareCode,
  )
  onDone;

  const LicenceIdentificationView({super.key, required this.onDone});

  @override
  ConsumerState<LicenceIdentificationView> createState() =>
      _LicenceIdentificationViewState();
}

class _LicenceIdentificationViewState
    extends ConsumerState<LicenceIdentificationView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _siaBadgeController = TextEditingController();
  final TextEditingController _expiryDateController = TextEditingController();
  final TextEditingController _shareCodeController = TextEditingController();
  DateTime? _selectedExpiryDate;
  bool isBritishCitizen = true;

  // Loading states for file uploads
  bool _isLoadingSiaPhoto = false;
  bool _isLoadingIdDocument = false;
  bool _isLoadingRightToWork = false;
  bool _isLoadingBritishId = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(updateStaffInformationProvider);

    _siaBadgeController.text = state.siaBadgeNumber;
    _shareCodeController.text = state.shareCode;

    _selectedExpiryDate = state.siaBadgeExpiryDate;
    if (_selectedExpiryDate != null) {
      _expiryDateController.text = DateFormat(
        'MM/dd/yyyy',
      ).format(_selectedExpiryDate!);
    }
  }

  @override
  void dispose() {
    _siaBadgeController.dispose();
    _expiryDateController.dispose();
    _shareCodeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _selectedExpiryDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: MelColors.primaryColor,
              onPrimary: Colors.white,
              onSurface: MelColors.text1Color,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedExpiryDate) {
      setState(() {
        _selectedExpiryDate = picked;
        _expiryDateController.text = DateFormat('MM/dd/yyyy').format(picked);
      });
      ref
          .read(updateStaffInformationProvider.notifier)
          .updateSiaBadgeExpiryDate(picked);
    }
  }

  Future<void> _pickSiaLicenseFrontPhoto() async {
    setState(() {
      _isLoadingSiaPhoto = true;
    });

    try {
      final file = await FileUtils.pick(context);
      if (file != null) {
        ref
            .read(updateStaffInformationProvider.notifier)
            .updateSiaLicenseFrontPhoto(file);
      }
    } finally {
      setState(() {
        _isLoadingSiaPhoto = false;
      });
    }
  }

  Future<void> _pickIdDocument() async {
    setState(() {
      _isLoadingIdDocument = true;
    });

    try {
      final file = await FileUtils.pick(context);
      if (file != null) {
        ref
            .read(updateStaffInformationProvider.notifier)
            .updateIdDocument(file);
      }
    } finally {
      setState(() {
        _isLoadingIdDocument = false;
      });
    }
  }

  Future<void> _pickRightToWorkDocument() async {
    setState(() {
      _isLoadingRightToWork = true;
    });

    try {
      final file = await FileUtils.pick(context);
      if (file != null) {
        ref
            .read(updateStaffInformationProvider.notifier)
            .updateRightToWorkDocument(file);
      }
    } finally {
      setState(() {
        _isLoadingRightToWork = false;
      });
    }
  }

  Future<void> _pickBritishIdDocument() async {
    setState(() {
      _isLoadingBritishId = true;
    });

    try {
      final file = await FileUtils.pick(context);

      if (file != null) {
        ref
            .read(updateStaffInformationProvider.notifier)
            .updateBritishIdDocument(file);
      }
    } finally {
      setState(() {
        _isLoadingBritishId = false;
      });
    }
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
              // SIA License Question
              const Text(
                'Do you hold a license (SIA)?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
              ),
              const SizedBox(height: 10),

              RadioGroup(
                groupValue: state.hasSiaLicense,
                onChanged: (value) {
                  notifier.updateHasSiaLicense(value ?? false);
                  if (!(value ?? false)) {
                    // Clear SIA-related fields when "No" is selected
                    notifier.updateSiaBadgeNumber('');
                    notifier.updateSiaBadgeExpiryDate(null);
                    notifier.updateSiaLicenseFrontPhoto(null);
                    _siaBadgeController.clear();
                    _expiryDateController.clear();
                    _selectedExpiryDate = null;
                  }
                },
                child: Row(
                  children: [
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('Yes'),
                        value: true,

                        activeColor: MelColors.primaryColor,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('No (Steward)'),
                        value: false,

                        activeColor: MelColors.primaryColor,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Show SIA-related fields only if user has SIA license
              if (state.hasSiaLicense) ...[
                // SIA Badge Number
                MelcombeTextField(
                  label: 'SIA Badge Number (format 0000 0000 0000 0000) *',
                  prefixIcon: Icon(
                    IconsaxPlusLinear.card,
                    color: MelColors.primaryColor,
                  ),
                  borderColor: MelColors.primaryColor,
                  controller: _siaBadgeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [SiaBadgeFormatter()],
                  onChanged: (value) {
                    notifier.updateSiaBadgeNumber(value);
                  },
                  validator: (value) {
                    if (state.hasSiaLicense) {
                      if (value == null || value.isEmpty) {
                        return 'SIA Badge Number is required';
                      }
                      if (!RegExp(
                        r'^\d{4} \d{4} \d{4} \d{4}$',
                      ).hasMatch(value)) {
                        return 'Enter in format: 0000 0000 0000 0000';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // SIA Badge Expiry Date
                GestureDetector(
                  onTap: () => _selectDate(context),
                  child: AbsorbPointer(
                    child: MelcombeTextField(
                      label: 'SIA Badge Expiry Date * (MM/DD/YYYY)',
                      prefixIcon: Icon(
                        IconsaxPlusLinear.calendar,
                        color: MelColors.primaryColor,
                      ),
                      borderColor: MelColors.primaryColor,
                      controller: _expiryDateController,
                      validator: (value) {
                        if (state.hasSiaLicense) {
                          if (value == null || value.isEmpty) {
                            return 'Expiry date is required';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // SIA License Front Photo
                FileUploadField(
                  title: 'Photo of Front (SIA License)',
                  subtitle: 'Upload 1 supported file: image. Max 10 MB.',
                  onTap: _pickSiaLicenseFrontPhoto,
                  selectedFile: state.siaLicenseFrontPhoto,
                  onRemove: () => notifier.updateSiaLicenseFrontPhoto(null),
                  isLoading: _isLoadingSiaPhoto,
                  isRequired: state.hasSiaLicense,
                ),
                const SizedBox(height: 20),
              ],

              // Form of ID
              FileUploadField(
                title: 'Form of ID – Driving License or Passport',
                subtitle: 'Upload 1 supported file: image. Max 10 MB.',
                onTap: _pickIdDocument,
                selectedFile: state.idDocument,
                onRemove: () => notifier.updateIdDocument(null),
                isLoading: _isLoadingIdDocument,
                isRequired: true,
              ),
              const SizedBox(height: 20),

              // Right to Work
              FileUploadField(
                title: 'Right to Work',
                subtitle: 'Upload 1 supported file: image. Max 10 MB.',
                onTap: _pickRightToWorkDocument,
                selectedFile: state.rightToWorkDocument,
                onRemove: () => notifier.updateRightToWorkDocument(null),
                isLoading: _isLoadingRightToWork,
                isRequired: true,
              ),
              const SizedBox(height: 20),

              // British Citizen ID - Now single file
              const Text(
                'Are you a British Citizen?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
              ),

              // const SizedBox(height: 10),
              RadioGroup(
                groupValue: isBritishCitizen,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      isBritishCitizen = value;
                    });
                  }
                },
                child: Row(
                  children: [
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('Yes'),
                        value: true,

                        activeColor: MelColors.primaryColor,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    Expanded(
                      child: RadioListTile<bool>(
                        title: const Text('No'),
                        value: false,

                        activeColor: MelColors.primaryColor,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // British ID Document
              if (isBritishCitizen) ...[
                FileUploadField(
                  title: 'Please provide British ID',
                  subtitle:
                      'Upload 1 supported file (PDF, image, or ZIP for multiple documents). Max 10 MB.',
                  onTap: _pickBritishIdDocument,
                  selectedFile: state.britishIdDocument,
                  onRemove: () => notifier.updateBritishIdDocument(null),
                  isLoading: _isLoadingBritishId,
                  isRequired: false,
                ),

                // Note for multiple documents
                const Padding(
                  padding: EdgeInsets.only(top: 12.0),
                  child: Text(
                    '''Note: Please if you have multiple file document, please convert them 
to a zip file and uploadUpload 1 supported file: Pdf, image or zip for 
multiple documents Max 10mb.''',
                    style: TextStyle(
                      color: MelColors.secondaryColor,
                      fontSize: 10,
                    ),
                  ),
                ),
              ] else ...[
                // Share Code
                MelcombeTextField(
                  label:
                      // 'Please type your Share Code here (leave empty if not required)',
                      'Please type your Share Code here',
                  prefixIcon: Icon(
                    IconsaxPlusLinear.code,
                    color: MelColors.primaryColor,
                  ),
                  borderColor: MelColors.primaryColor,
                  controller: _shareCodeController,
                  onChanged: (value) {
                    notifier.updateShareCode(value);
                  },
                  validator: (value) {
                    if (!isBritishCitizen) {
                      if (value == null || value.isEmpty) {
                        return 'Share Code is required';
                      }
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 30),

              // Next Button
              MelButton(
                text: 'Next',
                onTap: () {
                  // Validate form fields first
                  bool isValidForm = _formKey.currentState!.validate();

                  if (!isValidForm) {
                    showToast(
                      'Please fill in all required fields correctly.',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 3),
                    );
                    return;
                  }

                  // If user has SIA license, validate SIA photo
                  if (state.hasSiaLicense &&
                      state.siaLicenseFrontPhoto == null) {
                    showToast(
                      'Please upload a valid front photo of your SIA License. Ensure the file is a clear image (max 10 MB).',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  // Validate ID document
                  if (state.idDocument == null) {
                    showToast(
                      'Please upload a valid ID document (PDF or Image, max 10 MB).',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  // Validate right to work document
                  if (state.rightToWorkDocument == null) {
                    showToast(
                      'Please upload a valid right to work document. Ensure the file is a clear image (max 10 MB).',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      radius: 8.0,
                      duration: const Duration(seconds: 4),
                    );
                    return;
                  }

                  // Validate British Citizen requirements
                  if (isBritishCitizen) {
                    if (state.britishIdDocument == null) {
                      showToast(
                        'Please upload your British Citizen ID document (PDF or Image, max 10 MB).',
                        position: ToastPosition.bottom,
                        backgroundColor: Colors.red,
                        radius: 8.0,
                        duration: const Duration(seconds: 4),
                      );
                      return;
                    }
                  } else {
                    if (state.shareCode.trim().isEmpty) {
                      showToast(
                        'Please enter your Share Code.',
                        position: ToastPosition.bottom,
                        backgroundColor: Colors.red,
                        radius: 8.0,
                        duration: const Duration(seconds: 4),
                      );
                      return;
                    }
                  }

                  // All individual validations passed above, proceed
                  widget.onDone(
                    state.siaBadgeNumber,
                    _selectedExpiryDate ?? DateTime.now(),
                    state.siaLicenseFrontPhoto,
                    state.idDocument,
                    state.rightToWorkDocument,
                    state.britishIdDocument,
                    state.shareCode,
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

class SiaBadgeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(
      RegExp(r'\D'),
      '',
    ); // remove non-digits

    final buffer = StringBuffer();
    for (int i = 0; i < digitsOnly.length; i++) {
      buffer.write(digitsOnly[i]);
      // Insert space after every 4 digits, except at the end
      if ((i + 1) % 4 == 0 && i + 1 != digitsOnly.length) {
        buffer.write(' ');
      }
    }

    final formatted = buffer.toString();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
