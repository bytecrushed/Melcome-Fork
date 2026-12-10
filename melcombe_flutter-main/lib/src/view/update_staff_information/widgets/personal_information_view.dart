import 'dart:io';

import 'package:flutter/material.dart';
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

class PersonalInformationView extends ConsumerStatefulWidget {
  final Function(
    String fullName,
    String preferredName,
    DateTime dateOfBirth,
    String address,
    String phoneNumber,
    String emergencyContactName,
    String emergencyContactNumber,
    String relationToEmergencyContact,
    File? nationalInsuranceDoc,
    String utrNumber,
    File? profilePicture,
  )
  onDone;

  const PersonalInformationView({super.key, required this.onDone});

  @override
  ConsumerState<PersonalInformationView> createState() =>
      _PersonalInformationViewState();
}

class _PersonalInformationViewState
    extends ConsumerState<PersonalInformationView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _preferredNameController =
      TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emergencyNameController =
      TextEditingController();
  final TextEditingController _emergencyNumberController =
      TextEditingController();
  final TextEditingController _relationController = TextEditingController();
  final TextEditingController _utrController = TextEditingController();
  DateTime? _selectedDate;

  // Loading states for file uploads
  // bool _isLoadingProfilePicture = false;
  bool _isLoadingNationalInsurance = false;

  bool isNISelected = true;

  @override
  void initState() {
    super.initState();
    final state = ref.read(updateStaffInformationProvider);

    _fullNameController.text = state.fullName;
    _preferredNameController.text = state.preferredName;
    _addressController.text = state.address;
    _phoneController.text = state.phoneNumber;
    _emergencyNameController.text = state.emergencyContactName;
    _emergencyNumberController.text = state.emergencyContactNumber;
    _relationController.text = state.relationToEmergencyContact;
    _utrController.text = state.utrNumber;

    _selectedDate = state.dateOfBirth;
    if (_selectedDate != null) {
      _dateController.text = DateFormat('yyyy/MM/dd').format(_selectedDate!);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _preferredNameController.dispose();
    _dateController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emergencyNameController.dispose();
    _emergencyNumberController.dispose();
    _relationController.dispose();
    _utrController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          _selectedDate ??
          DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1940),
      lastDate: DateTime.now().subtract(
        const Duration(days: 365 * 16),
      ), // Must be at least 16 years old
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

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy/MM/dd').format(picked);
      });
      ref
          .read(updateStaffInformationProvider.notifier)
          .updateDateOfBirth(picked);
    }
  }

  Future<void> _pickNationalInsuranceDoc() async {
    setState(() {
      _isLoadingNationalInsurance = true;
    });

    try {
      final file = await FileUtils.pick(context);

      if (file != null) {
        ref
            .read(updateStaffInformationProvider.notifier)
            .updateNationalInsuranceDoc(file);
      }
    } finally {
      setState(() {
        _isLoadingNationalInsurance = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifier = ref.read(updateStaffInformationProvider.notifier);
    final state = ref.watch(updateStaffInformationProvider);

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),

            // Full Name
            MelcombeTextField(
              label: 'Full name',
              hintText: 'Enter your full name',
              prefixIcon: Icon(
                IconsaxPlusLinear.user,
                size: 18,
                color: MelColors.text1Color,
              ),

              controller: _fullNameController,
              onChanged: (value) {
                notifier.updateFullName(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Full name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // Preferred Name
            MelcombeTextField(
              label: "Nickname",
              hintText: 'What name you prefer to be called?',
              prefixIcon: Icon(
                IconsaxPlusLinear.user,
                size: 18,
                color: MelColors.text1Color,
              ),
              controller: _preferredNameController,
              onChanged: (value) {
                notifier.updatePreferredName(value);
              },
            ),
            const SizedBox(height: 15),

            // Date of Birth
            GestureDetector(
              onTap: () => _selectDate(context),
              child: AbsorbPointer(
                child: MelcombeTextField(
                  label: 'Date of Birth',
                  hintText: "dd/mm/yyyy",
                  prefixIcon: Icon(
                    IconsaxPlusLinear.calendar,
                    size: 18,
                    color: MelColors.text1Color,
                  ),
                  controller: _dateController,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Date of birth is required';
                    }
                    return null;
                  },
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Address
            MelcombeTextField(
              label: 'Address',
              hintText: 'Full address including postcode',
              prefixIcon: Icon(
                IconsaxPlusLinear.location,
                size: 18,
                color: MelColors.text1Color,
              ),
              controller: _addressController,
              onChanged: (value) {
                notifier.updateAddress(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Address is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // Phone Number
            MelcombeTextField(
              label: 'Phone number',
              hintText: 'Enter your phone number',
              prefixIcon: Icon(
                IconsaxPlusLinear.call,
                size: 18,
                color: MelColors.text1Color,
              ),
              keyboardType: TextInputType.phone,
              controller: _phoneController,
              onChanged: (value) {
                notifier.updatePhoneNumber(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Phone number is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // Emergency Contact Name
            MelcombeTextField(
              label: 'Emergency contact name',
              prefixIcon: Icon(
                IconsaxPlusLinear.user,
                size: 18,
                color: MelColors.text1Color,
              ),
              controller: _emergencyNameController,
              onChanged: (value) {
                notifier.updateEmergencyContactName(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Emergency contact name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // Emergency Contact Number
            MelcombeTextField(
              label: 'Emergency Contact Number',
              prefixIcon: Icon(
                IconsaxPlusLinear.call,
                size: 18,
                color: MelColors.text1Color,
              ),
              keyboardType: TextInputType.phone,
              controller: _emergencyNumberController,
              onChanged: (value) {
                notifier.updateEmergencyContactNumber(value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Emergency contact number is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 15),

            // Relation to Emergency Contact
            MelcombeTextField(
              label: 'Relationship to emergency contact',
              prefixIcon: Icon(
                IconsaxPlusLinear.user,
                size: 18,
                color: MelColors.text1Color,
              ),
              controller: _relationController,
              onChanged: (value) {
                notifier.updateRelationToEmergencyContact(value);
              },
            ),
            const SizedBox(height: 20),

            const Text(
              'Do you have a National Insurance number or UTR number?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
            ),

            // const SizedBox(height: 10),
            RadioGroup(
              groupValue: isNISelected,
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    isNISelected = value;
                  });
                }
              },
              child: Row(
                children: [
                  Expanded(
                    child: RadioListTile<bool>(
                      title: const Text('NI'),
                      value: true,
                      activeColor: MelColors.primaryColor,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<bool>(
                      title: const Text('UTR'),
                      value: false,

                      activeColor: MelColors.primaryColor,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),

            if (isNISelected) ...[
              FileUploadField(
                title: 'National Insurance (upload file)',
                subtitle: 'Upload 1 supported file: PDF or image. Max 10 MB.',
                placeholderText: 'Upload HRMC evidence containing NI',
                onTap: _pickNationalInsuranceDoc,
                selectedFile: state.nationalInsuranceDoc,
                onRemove: () => notifier.updateNationalInsuranceDoc(null),
                isLoading: _isLoadingNationalInsurance,
                isRequired: true,
              ),
              const SizedBox(height: 15),

              // UTR Number
              MelcombeTextField(
                label: 'Enter National Insurance Number',
                prefixIcon: Icon(
                  IconsaxPlusLinear.document_text,
                  size: 18,
                  color: MelColors.text1Color,
                ),
                controller: _utrController,
                onChanged: (value) {
                  notifier.updateNINumber(value);
                },
              ),
            ] else ...[
              FileUploadField(
                title: 'UTR (upload file)',
                subtitle: 'Upload 1 supported file: PDF or image. Max 10 MB.',
                placeholderText: 'Upload HRMC evidence containing UTR',
                onTap: _pickNationalInsuranceDoc,
                selectedFile: state.nationalInsuranceDoc,
                onRemove: () => notifier.updateNationalInsuranceDoc(null),
                isLoading: _isLoadingNationalInsurance,
                isRequired: true,
              ),
              const SizedBox(height: 15),

              // UTR Number
              MelcombeTextField(
                label: 'Enter UTR Number',
                prefixIcon: Icon(
                  IconsaxPlusLinear.document_text,
                  size: 18,
                  color: MelColors.text1Color,
                ),
                controller: _utrController,
                onChanged: (value) {
                  notifier.updateUtrNumber(value);
                },
              ),
            ],
           
            const SizedBox(height: 30),

            // Next Button
            MelButton(
              text: 'Next',
              onTap: () {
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

                if (state.nationalInsuranceDoc == null) {
                  showToast(
                    'Please upload your National Insurance/UTR document. Ensure the file is valid (PDF or Image, max 10 MB).',
                    position: ToastPosition.bottom,
                    backgroundColor: Colors.red,
                    radius: 8.0,
                    duration: const Duration(seconds: 4),
                  );
                  return;
                }

                // All validations passed, proceed
                widget.onDone(
                  state.fullName,
                  state.preferredName,
                  _selectedDate!,
                  state.address,
                  state.phoneNumber,
                  state.emergencyContactName,
                  state.emergencyContactNumber,
                  state.relationToEmergencyContact,
                  state.nationalInsuranceDoc,
                  state.utrNumber,
                  state.profilePicture,
                );
              },
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class ProfilePicturePicker extends StatelessWidget {
  final File? imageFile;
  final String? fullName;
  final bool isLoading;
  final VoidCallback onTap;
  final double size;

  const ProfilePicturePicker({
    super.key,
    required this.imageFile,
    this.fullName,
    this.isLoading = false,
    required this.onTap,
    this.size = 120,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          shape: BoxShape.circle,
          border: Border.all(width: 4),
          image:
              imageFile != null && !isLoading
                  ? DecorationImage(
                    image: FileImage(imageFile!),
                    fit: BoxFit.cover,
                  )
                  : null,
        ),
        child:
            isLoading
                ? const Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      MelColors.primaryColor,
                    ),
                  ),
                )
                : imageFile == null && fullName?.isNotEmpty == true
                ? Center(
                  child: Text(
                    fullName![0].toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                )
                // ? Center(
                //   child: Column(
                //     mainAxisAlignment: MainAxisAlignment.center,
                //     children: [
                //       AppImage(AppIcons.slrCamera),
                //       const SizedBox(height: 8),
                //       const Text(
                //         'Add Photo',
                //         style: TextStyle(
                //           fontSize: 14,
                //
                //           fontWeight: FontWeight.w500,
                //         ),
                //       ),
                //     ],
                //   ),
                // )
                : null,
      ),
    );
  }
}
