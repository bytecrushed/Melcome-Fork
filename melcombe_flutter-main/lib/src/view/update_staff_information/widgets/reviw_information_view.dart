// update_staff_information/widgets/review_information_view.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_state.dart';
import 'package:melcombe/src/view/update_staff_information/widgets/personal_information_view.dart';

class ReviewInformationView extends ConsumerWidget {
  final VoidCallback onSubmit;

  const ReviewInformationView({super.key, required this.onSubmit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateStaffInformationProvider);

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            // Data Sections
            _buildInfoSection('Personal Information', [
              _infoRow(IconsaxPlusLinear.user, state.fullName, 'Full Name'),
              _infoRow(
                IconsaxPlusLinear.call,
                state.phoneNumber,
                'Phone Number',
              ),
              _infoRow(
                IconsaxPlusLinear.calendar,
                state.dateOfBirth != null
                    ? DateFormat('dd MMMM yyyy').format(state.dateOfBirth!)
                    : 'N/A',
                'D.O.B',
              ),
              _infoRow(IconsaxPlusLinear.location, state.address, 'Address'),
            ]),

            _buildInfoSection('Emergency Information', [
              _infoRow(
                IconsaxPlusLinear.user,
                state.emergencyContactName,
                'Name',
              ),
              _infoRow(
                IconsaxPlusLinear.call,
                state.emergencyContactNumber,
                'Phone Number',
              ),
              _infoRow(
                IconsaxPlusLinear.people,
                state.relationToEmergencyContact,
                'Relationship',
              ),
            ]),

            _buildInfoSection('National Insurance or UTR', [
              _infoRow(
                IconsaxPlusLinear.document,
                state.nationalInsuranceDoc?.path.split('/').last,
                'Uploaded File',
              ),
              if (state.utrNumber.isNotEmpty) ...[
                _infoRow(
                  IconsaxPlusLinear.document_text,
                  state.utrNumber,
                  'UTR Number',
                ),
              ] else ...[
                _infoRow(
                  IconsaxPlusLinear.document_text,
                  state.niNumber,
                  'NI Number',
                ),
              ],
            ]),

            _buildInfoSection('Licence and Registration', [
              _infoRow(
                IconsaxPlusLinear.card,
                state.hasSiaLicense ? 'Yes' : 'No',
                'Do you hold a license (SIA)?',
              ),
              if (state.hasSiaLicense) ...[
                _infoRow(
                  IconsaxPlusLinear.card,
                  state.siaBadgeNumber,
                  'SIA badge number',
                ),
                _infoRow(
                  IconsaxPlusLinear.calendar,
                  state.siaBadgeExpiryDate != null
                      ? DateFormat(
                        'dd MMMM yyyy',
                      ).format(state.siaBadgeExpiryDate!)
                      : 'N/A',
                  'SIA expiry date',
                ),
                _infoRow(
                  IconsaxPlusLinear.document,
                  state.siaLicenseFrontPhoto?.path.split('/').last,
                  'SIA license',
                ),
              ],
              _infoRow(
                IconsaxPlusLinear.document,
                state.idDocument?.path.split('/').last,
                'ID Document',
              ),
              _infoRow(
                IconsaxPlusLinear.document,
                state.rightToWorkDocument?.path.split('/').last,
                'Right to work',
              ),
              _infoRow(
                IconsaxPlusLinear.document,
                state.britishIdDocument?.path.split('/').last,
                'British ID',
              ),
              _infoRow(IconsaxPlusLinear.code, state.shareCode, 'Share code'),
            ]),

            _buildInfoSection('Work Employment and Compliance', [
              _infoRow(
                IconsaxPlusLinear.document_text,
                state.cvDocument?.path.split('/').last,
                'CV Document',
              ),
              _infoRow(
                IconsaxPlusLinear.book,
                state.canConfirmWorkHistoryImmediately ? 'Yes' : 'No',
                'Can we confirm your work/education history straight away?',
              ),
              _infoRow(
                IconsaxPlusLinear.card,
                state.agreeToPerformCreditChecks ? 'Yes' : 'No',
                'Credit Checks',
              ),
              _infoRow(
                IconsaxPlusLinear.car,
                state.driveStatus != DriveStatus.noDriving ? 'Yes' : 'No',
                'Do you drive',
              ),
              _infoRow(
                IconsaxPlusLinear.briefcase,
                state.hasAnotherJob ? 'Yes' : 'No',
                'Do you have another job',
              ),
              _infoRow(
                IconsaxPlusLinear.briefcase,
                state.employmentCircumstance.label,
                'Which statement currently describe your current circumstances',
              ),
              _infoRow(
                IconsaxPlusLinear.location,
                state.preferredWorkArea,
                'Preferred area of work',
              ),
              _infoRow(
                IconsaxPlusLinear.shield_tick,
                state.hasReadHealthSafetyPolicy ? 'Yes' : 'No',
                'Have you read the Health and Safety Policy',
              ),
              _infoRow(
                IconsaxPlusLinear.document_text,
                state.hasReadComplaintsPolicy ? 'Yes' : 'No',
                'Have you read the compliance policy',
              ),
              _infoRow(
                IconsaxPlusLinear.medal_star,
                state.hasReadQualityPolicy ? 'Yes' : 'No',
                'Have you read the quality policy',
              ),
            ]),

            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.all(20),
              child: MelButton(
                text: 'Submit',
                isLoading: state.status == AsyncStatus.loading,
                onTap: onSubmit,
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Padding buildProfileHeaderSection({
    required File? profilePicture,
    required String fullName,
    required String staffId,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 33),
      child: Row(
        spacing: 30,
        children: [
          ProfilePicturePicker(imageFile: profilePicture, onTap: () {}),
          Expanded(
            child: Column(
              spacing: 3,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                RichText(
                  text: TextSpan(
                    text: 'ID: ',
                    style: TextStyle(
                      fontSize: 10,
                      color: MelColors.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                    children: [
                      TextSpan(
                        text: staffId,
                        style: const TextStyle(
                          fontSize: 10,
                          color: MelColors.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeaderText(title, fontSize: 16),
        const SizedBox(height: 12),
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: MelColors.text1Color.withValues(alpha: 0.3),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [...children],
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String? value, String label) {
    final hasValue = value != null && value.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: MelColors.text1Color),
              const SizedBox(width: 8),
              Expanded(child: BodyText(label, maxLines: 2)),
            ],
          ),
          const SizedBox(height: 8),
          HeaderText(!hasValue ? 'N/A' : value, fontSize: 14),
        ],
      ),
    );
  }
}
