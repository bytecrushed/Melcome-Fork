import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_profile/profile_util.dart';
import 'info_section.dart';
import 'verification_field copy.dart';

class AdminProfileSections extends StatefulWidget {
  final UserProfile staff;
  final int staffId;
  final Map<String, bool?> verificationState;
  final bool isAdmin;

  const AdminProfileSections({
    super.key,
    required this.staff,
    required this.staffId,
    required this.verificationState,
    required this.isAdmin,
  });

  @override
  State<AdminProfileSections> createState() => _AdminProfileSectionsState();
}

class _AdminProfileSectionsState extends State<AdminProfileSections> {
  late Map<String, bool?> _initialVerificationState;

  @override
  void initState() {
    super.initState();
    // Capture the initial verification state for filtering
    _initialVerificationState = Map<String, bool?>.from(
      widget.verificationState,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          const SizedBox(height: 16),
          _buildPersonalDetails(),
          _buildEmergencyContact(),
          _buildPolicyCompliance(),
          _buildLicenseIdentification(),
          _buildWorkDetails(),

          // _buildStatusInformation(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPersonalDetails() {
    final List<Widget> children = [];

    if (widget.staff.user?.fullName != null &&
        widget.staff.user!.fullName!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'fullName',
          displayName: 'Full Name',
          icon: IconsaxPlusLinear.user,
          value: widget.staff.user!.fullName!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.phone != null &&
        widget.staff.user!.phone!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'phone',
          displayName: 'Phone',
          icon: IconsaxPlusLinear.call,
          value: widget.staff.user!.phone!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.address != null &&
        widget.staff.user!.address!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'address',
          displayName: 'Address',
          icon: IconsaxPlusLinear.location,
          value: widget.staff.user!.address!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.preferedName != null &&
        widget.staff.user!.preferedName!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'preferedName',
          displayName: 'Preferred Name',
          icon: IconsaxPlusLinear.user,
          value: widget.staff.user!.preferedName!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.dob != null && widget.staff.user!.dob!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'dob',
          displayName: 'Date of Birth',
          icon: IconsaxPlusLinear.calendar,
          value: widget.staff.user!.dob!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.profilePic != null &&
        widget.staff.user!.profilePic!.isNotEmpty) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'profilePic',
          displayName: 'Profile Picture',
          icon: IconsaxPlusBold.user_square,
          documentUrl: widget.staff.user!.profilePic!,
        ),
      );
    }

    // Filter out empty widgets and hide section if all fields are verified
    final nonEmptyChildren =
        children.where((child) => child is! SizedBox).toList();
    if (nonEmptyChildren.isEmpty) return SizedBox.shrink();

    return InfoSection(
      title: 'Personal Information',
      children: nonEmptyChildren,
    );
  }

  String _getLicenseTypeDisplay() {
    final user = widget.staff.user;
    final actualLicenseType = user?.getActualLicenseType();
    return actualLicenseType?.toUpperCase() ?? 'STEWARD';
  }

  Widget _buildLicenseIdentification() {
    final List<Widget> children = [];

    children.add(
      _buildFieldWidget(
        fieldName: 'licenseType',
        displayName: 'License Type',
        icon: IconsaxPlusLinear.card,
        value: _getLicenseTypeDisplay(),
        hasValue: true,
      ),
    );

    if (widget.staff.user?.badge != null &&
        widget.staff.user!.badge!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'badge',
          displayName: 'SIA Badge Number',
          icon: IconsaxPlusLinear.card,
          value: widget.staff.user!.badge!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.badgeExp != null &&
        widget.staff.user!.badgeExp!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'badgeExp',
          displayName: 'Badge Expiry Date',
          icon: IconsaxPlusLinear.calendar,
          value: widget.staff.user!.badgeExp!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.badgePic != null &&
        widget.staff.user!.badgePic!.isNotEmpty) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'badgePic',
          displayName: 'SIA Badge Photo',
          icon: IconsaxPlusBold.security_card,
          documentUrl: widget.staff.user!.badgePic!,
          isRequired: widget.staff.user?.licenseType == 'sia',
        ),
      );
    }

    if (widget.staff.user?.identity != null &&
        widget.staff.user!.identity!.isNotEmpty) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'identity',
          displayName: 'ID Document (Driving License/Passport)',
          icon: IconsaxPlusBold.driver,
          documentUrl: widget.staff.user!.identity!,
          isRequired: true,
        ),
      );
    }

    children.add(
      _buildDocumentWidget(
        fieldName: 'rightToWrk',
        displayName: 'Right to Work Document',
        icon: IconsaxPlusBold.document_text,
        documentUrl: widget.staff.user?.rightToWrk ?? '',
        isRequired: true,
      ),
    );

    if (widget.staff.user?.shareCode != null &&
        widget.staff.user!.shareCode!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'shareCode',
          displayName: 'Share Code',
          icon: IconsaxPlusLinear.code,
          value: widget.staff.user!.shareCode!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.britShareId != null &&
        widget.staff.user!.britShareId!.isNotEmpty) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'britShareId',
          displayName: 'British ID Document',
          icon: IconsaxPlusBold.flag,
          documentUrl: widget.staff.user!.britShareId!,
        ),
      );
    }

    // Filter out empty widgets and hide section if all fields are verified
    final nonEmptyChildren =
        children.where((child) => child is! SizedBox).toList();
    if (nonEmptyChildren.isEmpty) return SizedBox.shrink();

    return InfoSection(
      title: 'License & Identification',
      children: nonEmptyChildren,
    );
  }

  Widget _buildWorkDetails() {
    final List<Widget> children = [];

    if (widget.staff.user?.ni != null && widget.staff.user!.ni!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'ni',
          displayName: 'National Insurance',
          icon: IconsaxPlusLinear.document_text,
          value: widget.staff.user!.ni!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.utr != null && widget.staff.user!.utr!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'utr',
          displayName: 'UTR Number',
          icon: IconsaxPlusLinear.document_text,
          value: widget.staff.user!.utr!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.niUtr != null &&
        widget.staff.user!.niUtr!.isNotEmpty) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'niUtr',
          displayName: 'NI/UTR Document',
          icon: IconsaxPlusBold.document_text,
          documentUrl: widget.staff.user!.niUtr!,
          isRequired: true,
        ),
      );
    }

    if (widget.staff.user?.drivingStatus != null &&
        widget.staff.user!.drivingStatus!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'drivingStatus',
          displayName: 'Driving Status',
          icon: IconsaxPlusLinear.car,
          value: widget.staff.user!.drivingStatus!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.workPreference != null &&
        widget.staff.user!.workPreference!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'workPreference',
          displayName: 'Work Preference',
          icon: IconsaxPlusLinear.location,
          value: widget.staff.user!.workPreference!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.cv != null && widget.staff.user!.cv!.isNotEmpty) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'cv',
          displayName: 'CV Document',
          icon: IconsaxPlusBold.document_text,
          documentUrl: widget.staff.user!.cv!,
          isRequired: true,
        ),
      );
    }

    if (widget.staff.user?.jobCircumstance != null &&
        widget.staff.user!.jobCircumstance!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'jobCircumstance',
          displayName: 'Job Circumstance',
          icon: IconsaxPlusLinear.briefcase,
          value: ProfileUtils.formatJobCircumstance(
            widget.staff.user!.jobCircumstance!,
          ),
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.hasOtherJob != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'hasOtherJob',
          displayName: 'Has Other Job',
          icon: IconsaxPlusLinear.briefcase,
          value: widget.staff.user!.hasOtherJob! ? 'Yes' : 'No',
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.pensionPayments != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'pensionPayment',
          displayName: 'Receives Pension Payments',
          icon: IconsaxPlusLinear.card,
          value: widget.staff.user!.pensionPayments! ? 'Yes' : 'No',
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.historyConfirmed != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'historyConfirmed',
          displayName: 'Work History Confirmed',
          icon: IconsaxPlusLinear.book,
          value: widget.staff.user!.historyConfirmed! ? 'Yes' : 'No',
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.creditCheckConsent != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'creditCheck',
          displayName: 'Credit Check Consent',
          icon: IconsaxPlusLinear.card,
          value: widget.staff.user!.creditCheckConsent! ? 'Yes' : 'No',
          hasValue: true,
        ),
      );
    }

    // Filter out empty widgets and hide section if all fields are verified
    final nonEmptyChildren =
        children.where((child) => child is! SizedBox).toList();
    if (nonEmptyChildren.isEmpty) return SizedBox.shrink();

    return InfoSection(title: 'Work Details', children: nonEmptyChildren);
  }

  Widget _buildEmergencyContact() {
    final List<Widget> children = [];

    if (widget.staff.user?.emergencyCntatName != null &&
        widget.staff.user!.emergencyCntatName!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'emergencyContact',
          displayName: 'Name',
          icon: IconsaxPlusLinear.user,
          value: widget.staff.user!.emergencyCntatName!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.emergencyCntactNum != null &&
        widget.staff.user!.emergencyCntactNum!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'emergencyNumber',
          displayName: 'Phone',
          icon: IconsaxPlusLinear.call,
          value: widget.staff.user!.emergencyCntactNum!,
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.relationshipWitCntat != null &&
        widget.staff.user!.relationshipWitCntat!.isNotEmpty) {
      children.add(
        _buildFieldWidget(
          fieldName: 'relationshipWitCntat',
          displayName: 'Relationship',
          icon: IconsaxPlusLinear.people,
          value: widget.staff.user!.relationshipWitCntat!,
          hasValue: true,
        ),
      );
    }

    // Filter out empty widgets and hide section if all fields are verified
    final nonEmptyChildren =
        children.where((child) => child is! SizedBox).toList();
    if (nonEmptyChildren.isEmpty) return SizedBox.shrink();

    return InfoSection(title: 'Emergency Contact', children: nonEmptyChildren);
  }

  Widget _buildPolicyCompliance() {
    final List<Widget> children = [];

    if (widget.staff.user?.hSPolicy != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'hSPolicy',
          displayName: 'Health & Safety Policy',
          icon: IconsaxPlusLinear.shield_tick,
          value: widget.staff.user!.hSPolicy! ? 'Accepted' : 'Not Accepted',
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.complaintsPolicy != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'complaintsPolicy',
          displayName: 'Complaints Policy',
          icon: IconsaxPlusLinear.document_text,
          value:
              widget.staff.user!.complaintsPolicy!
                  ? 'Accepted'
                  : 'Not Accepted',
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.qualityPolicy != null) {
      children.add(
        _buildFieldWidget(
          fieldName: 'qualityPolicy',
          displayName: 'Quality Policy',
          icon: IconsaxPlusLinear.medal_star,
          value:
              widget.staff.user!.qualityPolicy! ? 'Accepted' : 'Not Accepted',
          hasValue: true,
        ),
      );
    }

    if (widget.staff.user?.declaration != null) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'declaration',
          displayName: 'Declaration of Confidentiality',
          icon: IconsaxPlusLinear.shield,
          documentUrl: widget.staff.user!.declaration!,
          isRequired: true,
        ),
      );
    }

    if (widget.staff.user?.healthQuestionaire != null) {
      children.add(
        _buildDocumentWidget(
          fieldName: 'health_questionaire',
          displayName: 'Health Questionnaire',
          icon: IconsaxPlusLinear.heart,
          documentUrl: widget.staff.user!.healthQuestionaire!,
          isRequired: true,
        ),
      );
    }

    // Filter out empty widgets and hide section if all fields are verified
    final nonEmptyChildren =
        children.where((child) => child is! SizedBox).toList();
    if (nonEmptyChildren.isEmpty) return SizedBox.shrink();

    return InfoSection(title: 'Policy Compliance', children: nonEmptyChildren);
  }

  // Widget _buildStatusInformation() {
  //   final List<Widget> children = [];

  //   children.add(
  //     InfoRow(
  //       // icon: IconsaxPlusBold.status_up,
  //       iconPath: AppIcons.checkMark,
  //       title: 'Profile Status',
  //       value: ProfileUtils.formatProfileStatus(
  //         widget.staff.user?.profileStatus,
  //       ),
  //     ),
  //   );

  //   children.add(
  //     InfoRow(
  //       // icon: IconsaxPlusBold.security_user,
  //       iconPath: AppIcons.secure,
  //       title: 'Active Status',
  //       value: widget.staff.user?.isActive == true ? 'Active' : 'Inactive',
  //     ),
  //   );

  //   children.add(
  //     InfoRow(
  //       // icon: IconsaxPlusBold.clipboard_tick,
  //       iconPath: AppIcons.checkMark,
  //       title: 'Profile Completed',
  //       value: widget.staff.user?.isCompleted == true ? 'Yes' : 'No',
  //     ),
  //   );

  //   if (widget.staff.user?.defaultPassChanged != null) {
  //     children.add(
  //       InfoRow(
  //         // icon: IconsaxPlusBold.password_check,
  //         iconPath: AppIcons.secure,
  //         title: 'Default Password Changed',
  //         value: widget.staff.user!.defaultPassChanged! ? 'Yes' : 'No',
  //       ),
  //     );
  //   }

  //   if (widget.staff.user?.createdAt != null &&
  //       widget.staff.user!.createdAt!.isNotEmpty) {
  //     children.add(
  //       InfoRow(
  //         // icon: IconsaxPlusBold.calendar,
  //         iconPath: AppIcons.calendar4,
  //         title: 'Joined On',
  //         value: widget.staff.user!.createdAt!,
  //       ),
  //     );
  //   }

  //   return InfoSection(title: 'Status Information', children: children);
  // }

  // Helper method to build either verification field or regular info row
  Widget _buildFieldWidget({
    required String fieldName,
    required String displayName,
    required IconData icon,
    required String value,
    required bool hasValue,
  }) {
    if (!hasValue) {
      return SizedBox.shrink(); // Don't show if no value
    }

    // Use initial state for filtering (only check on first load)
    final bool? initialFieldStatus = _initialVerificationState[fieldName];

    // Hide already verified fields on initial load (show only pending or rejected)
    if (initialFieldStatus == true) {
      return SizedBox.shrink();
    }

    // Use current state for displaying verification status
    final bool? currentFieldStatus = widget.verificationState[fieldName];

    return VerificationField(
      fieldName: fieldName,
      displayName: displayName,
      icon: icon,
      value: value,
      staffId: widget.staffId,
      isVerified: currentFieldStatus,
    );
  }

  // Helper method to build either verification document or regular document row
  Widget _buildDocumentWidget({
    required String fieldName,
    required String displayName,
    required IconData icon,
    required String documentUrl,
    bool isRequired = false,
  }) {
    if (documentUrl.isEmpty) {
      return SizedBox.shrink(); // Don't show if no document
    }

    // Use initial state for filtering (only check on first load)
    final bool? initialFieldStatus = _initialVerificationState[fieldName];

    // Hide already verified documents on initial load (show only pending or rejected)
    if (initialFieldStatus == true) {
      return SizedBox.shrink();
    }

    // Use current state for displaying verification status
    final bool? currentFieldStatus = widget.verificationState[fieldName];

    // return VerificationDocumentRow(
    //   fieldName: fieldName,
    //   displayName: displayName,
    //   icon: icon,
    //   documentUrl: documentUrl,
    //   staffId: widget.staffId,
    //   isVerified: currentFieldStatus,
    //   isRequired: isRequired,
    // );
    return VerificationField(
      fieldName: fieldName,
      displayName: displayName,
      icon: IconsaxPlusLinear.document,
      value: documentUrl,
      staffId: widget.staffId,
      isVerified: currentFieldStatus,
      isRequired: isRequired,
      isDocument: true,
    );
  }
}
