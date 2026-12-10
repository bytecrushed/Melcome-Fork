import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_profile/profile_util.dart';

import 'document_row.dart';
import 'info_row.dart';
import 'info_section.dart';

class ProfileSections extends StatelessWidget {
  final UserProfile staff;
  final bool isAdmin;

  const ProfileSections({super.key, required this.staff, this.isAdmin = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildContactInformation(),
        _buildPersonalDetails(),
        if (isAdmin) ...[
          _buildLicenseIdentification(),
          _buildWorkDetails(),
          _buildEmergencyContact(),
          _buildPolicyCompliance(),
        ],
        _buildStatusInformation(),
      ],
    );
  }

  Widget _buildContactInformation() {
    final List<Widget> children = [];

    if (staff.user?.email != null && staff.user!.email!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.sms,
          title: 'Email',
          value: staff.user!.email!,
        ),
      );
    }

    if (staff.user?.phone != null && staff.user!.phone!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.call,
          title: 'Phone',
          value: staff.user!.phone!,
        ),
      );
    }

    if (staff.user?.address != null && staff.user!.address!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.location,
          title: 'Address',
          value: staff.user!.address!,
        ),
      );
    }

    return InfoSection(title: 'Contact Information', children: children);
  }

  Widget _buildPersonalDetails() {
    final List<Widget> children = [];

    if (staff.user?.dob != null && staff.user!.dob!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.calendar,
          title: 'Date of Birth',
          value: staff.user!.dob!,
        ),
      );
    }

    if (staff.user?.preferedName != null &&
        staff.user!.preferedName!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.user,
          title: 'Preferred Name',
          value: staff.user!.preferedName!,
        ),
      );
    }

    if (staff.user?.role != null && staff.user!.role!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.briefcase,
          title: 'Role',
          value: staff.user!.role!,
        ),
      );
    }

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.user_square,
        // iconPath: AppIcons.profile,
        title: 'Profile Picture',
        fieldName: 'profilePic',
        documentUrl: staff.user?.profilePic,
      ),
    );

    return InfoSection(title: 'Personal Details', children: children);
  }

  Widget _buildLicenseIdentification() {
    final List<Widget> children = [];

    if (staff.user?.licenseType != null &&
        staff.user!.licenseType!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.security_card,
          title: 'License Type',
          value: staff.user!.licenseType!.toUpperCase(),
        ),
      );
    }

    if (staff.user?.badge != null && staff.user!.badge!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.card,
          title: 'SIA Badge Number',
          value: staff.user!.badge!,
        ),
      );
    }

    if (staff.user?.badgeExp != null && staff.user!.badgeExp!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.calendar,
          title: 'Badge Expiry Date',
          value: staff.user!.badgeExp!,
        ),
      );
    }

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.security_card,
        title: 'SIA Badge Photo',
        fieldName: 'badgePic',
        documentUrl: staff.user?.badgePic,
        // isRequired: staff.user?.licenseType == 'sia',
      ),
    );

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.driver,
        title: 'ID Document (Driving License/Passport)',
        fieldName: 'identity',
        documentUrl: staff.user?.identity,
        // isRequired: true,
      ),
    );

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.document_text,
        title: 'Right to Work Document',
        fieldName: 'rightToWrk',
        documentUrl: staff.user?.rightToWrk,
        // isRequired: true,
      ),
    );

    if (staff.user?.shareCode != null && staff.user!.shareCode!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.code,
          title: 'Share Code',
          value: staff.user!.shareCode!,
        ),
      );
    }

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.flag,
        title: 'British ID Document',
        fieldName: 'britShareId',
        documentUrl: staff.user?.britShareId,
      ),
    );

    return InfoSection(title: 'License & Identification', children: children);
  }

  Widget _buildWorkDetails() {
    final List<Widget> children = [];

    if (staff.user?.ni != null && staff.user!.ni!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.card,
          title: 'National Insurance',
          value: staff.user!.ni!,
        ),
      );
    }

    if (staff.user?.utr != null && staff.user!.utr!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.document_text,
          title: 'UTR Number',
          value: staff.user!.utr!,
        ),
      );
    }

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.document_text,
        title: 'NI/UTR Document',
        fieldName: 'niUtr',
        documentUrl: staff.user?.niUtr,
        // isRequired: true,
      ),
    );

    if (staff.user?.drivingStatus != null &&
        staff.user!.drivingStatus!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.car,
          title: 'Driving Status',
          value: staff.user!.drivingStatus!,
        ),
      );
    }

    if (staff.user?.workPreference != null &&
        staff.user!.workPreference!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.clock,
          title: 'Work Preference',
          value: staff.user!.workPreference!,
        ),
      );
    }

    children.add(
      DocumentRow(
        staffId: staff.user!.id!,
        icon: IconsaxPlusBold.document_text,
        title: 'CV Document',
        fieldName: 'cv',
        documentUrl: staff.user?.cv,
        // isRequired: true,
      ),
    );

    if (staff.user?.jobCircumstance != null &&
        staff.user!.jobCircumstance!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.briefcase,
          title: 'Job Circumstance',
          value: ProfileUtils.formatJobCircumstance(
            staff.user!.jobCircumstance!,
          ),
        ),
      );
    }

    if (staff.user?.hasOtherJob != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.briefcase,
          title: 'Has Other Job',
          value: staff.user!.hasOtherJob! ? 'Yes' : 'No',
        ),
      );
    }

    if (staff.user?.pensionPayments != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.money,
          title: 'Receives Pension Payments',
          value: staff.user!.pensionPayments! ? 'Yes' : 'No',
        ),
      );
    }

    if (staff.user?.historyConfirmed != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.tick_circle,
          title: 'Work History Confirmed',
          value: staff.user!.historyConfirmed! ? 'Yes' : 'No',
        ),
      );
    }

    if (staff.user?.creditCheckConsent != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.security_card,
          title: 'Credit Check Consent',
          value: staff.user!.creditCheckConsent! ? 'Yes' : 'No',
        ),
      );
    }

    return InfoSection(title: 'Work Details', children: children);
  }

  Widget _buildEmergencyContact() {
    final List<Widget> children = [];

    if (staff.user?.emergencyCntatName != null &&
        staff.user!.emergencyCntatName!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.user,
          title: 'Name',
          value: staff.user!.emergencyCntatName!,
        ),
      );
    }

    if (staff.user?.emergencyCntactNum != null &&
        staff.user!.emergencyCntactNum!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.call,
          title: 'Phone',
          value: staff.user!.emergencyCntactNum!,
        ),
      );
    }

    if (staff.user?.relationshipWitCntat != null &&
        staff.user!.relationshipWitCntat!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.heart,
          title: 'Relationship',
          value: staff.user!.relationshipWitCntat!,
        ),
      );
    }

    return InfoSection(title: 'Emergency Contact', children: children);
  }

  Widget _buildPolicyCompliance() {
    final List<Widget> children = [];

    if (staff.user?.hSPolicy != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.security_safe,
          title: 'Health & Safety Policy',
          value: staff.user!.hSPolicy! ? 'Accepted' : 'Not Accepted',
        ),
      );
    }

    if (staff.user?.complaintsPolicy != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.message_question,
          title: 'Complaints Policy',
          value: staff.user!.complaintsPolicy! ? 'Accepted' : 'Not Accepted',
        ),
      );
    }

    if (staff.user?.qualityPolicy != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusBold.award,
          title: 'Quality Policy',
          value: staff.user!.qualityPolicy! ? 'Accepted' : 'Not Accepted',
        ),
      );
    }

    return InfoSection(title: 'Policy Compliance', children: children);
  }

  Widget _buildStatusInformation() {
    final List<Widget> children = [];

    children.add(
      InfoRow(
        icon: IconsaxPlusLinear.status_up,
        title: 'Profile Status',
        value: ProfileUtils.formatProfileStatus(staff.user?.profileStatus),
      ),
    );

    children.add(
      InfoRow(
        icon: IconsaxPlusLinear.clipboard_tick,
        title: 'Profile Completed',
        value: staff.user?.isCompleted == true ? 'Yes' : 'No',
      ),
    );

    if (staff.user?.defaultPassChanged != null) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.lock,
          title: 'Default Password Changed',
          value: staff.user!.defaultPassChanged! ? 'Yes' : 'No',
        ),
      );
    }

    if (staff.user?.createdAt != null && staff.user!.createdAt!.isNotEmpty) {
      children.add(
        InfoRow(
          icon: IconsaxPlusLinear.calendar,
          title: 'Joined On',
          value: staff.user!.createdAt!,
        ),
      );
    }

    return InfoSection(title: 'Status Information', children: children);
  }
}
