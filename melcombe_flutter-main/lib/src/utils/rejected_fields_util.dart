import 'package:melcombe/src/models/user_profile_model.dart';

class RejectedFieldsUtil {
  static bool _isRejected(BadgePic? check) {
    return check?.submitted == true && check?.verified == false;
  }

  /// Identifies which fields were rejected by the admin
  static List<String> getRejectedFields(UserProfile profile) {
    if (profile.verification?.checks == null) return [];

    final checks = profile.verification!.checks!;
    final List<String> rejectedFields = [];

    final licenseType = profile.user!.getActualLicenseType().toLowerCase();

    // Check each field for rejection only when it was submitted and not verified.
    if (_isRejected(checks.licenceType)) {
      rejectedFields.add('licenseType');
    }
    if (licenseType == 'sia' && _isRejected(checks.badgePic)) {
      rejectedFields.add('badgePic');
    }
    if (_isRejected(checks.profilePic)) rejectedFields.add('profilePic');
    if (_isRejected(checks.cv)) rejectedFields.add('cv');
    if (_isRejected(checks.address)) rejectedFields.add('address');
    if (_isRejected(checks.historyConfirmed)) {
      rejectedFields.add('historyConfirmed');
    }
    if (_isRejected(checks.niUtr)) rejectedFields.add('niUtr');
    if (_isRejected(checks.identity)) rejectedFields.add('identity');
    if (_isRejected(checks.rightToWrk)) rejectedFields.add('rightToWrk');
    if (_isRejected(checks.britShareId)) {
      rejectedFields.add('britShareId');
    }
    if (_isRejected(checks.ni)) rejectedFields.add('ni');
    if (_isRejected(checks.drivingStatus)) {
      rejectedFields.add('drivingStatus');
    }
    if (_isRejected(checks.workPreference)) {
      rejectedFields.add('workPreference');
    }
    if (_isRejected(checks.qualityPolicy)) {
      rejectedFields.add('qualityPolicy');
    }
    if (_isRejected(checks.hasOtherJob)) {
      rejectedFields.add('hasOtherJob');
    }
    if (_isRejected(checks.emergencyContact)) {
      rejectedFields.add('emergencyContact');
    }
    if (_isRejected(checks.emergencyNumber)) {
      rejectedFields.add('emergencyNumber');
    }
    if (_isRejected(checks.preferedName)) {
      rejectedFields.add('preferedName');
    }
    if (_isRejected(checks.hSPolicy)) rejectedFields.add('hSPolicy');
    if (_isRejected(checks.complaintsPolicy)) {
      rejectedFields.add('complaintsPolicy');
    }
    if (_isRejected(checks.dob)) rejectedFields.add('dob');
    if (_isRejected(checks.pensionPayment)) {
      rejectedFields.add('pensionPayment');
    }
    if (_isRejected(checks.fullName)) rejectedFields.add('fullName');
    if (_isRejected(checks.relationshipWitCntat)) {
      rejectedFields.add('relationshipWitCntat');
    }
    if (_isRejected(checks.creditCheck)) {
      rejectedFields.add('creditCheck');
    }
    if (licenseType == 'sia' && _isRejected(checks.badge)) {
      rejectedFields.add('badge');
    }
    if (_isRejected(checks.phone)) rejectedFields.add('phone');
    if (_isRejected(checks.utr)) rejectedFields.add('utr');
    if (_isRejected(checks.jobCircumstance)) {
      rejectedFields.add('jobCircumstance');
    }
    if (_isRejected(checks.shareCode)) rejectedFields.add('shareCode');
    if (licenseType == 'sia' && _isRejected(checks.badgeExp)) {
      rejectedFields.add('badgeExp');
    }
    // if (checks.healthSafetyPolicy?.verified == false) {
    //   rejectedFields.add('healthSafetyPolicy');
    // }
    if (_isRejected(checks.declaration)) {
      rejectedFields.add('declaration');
    }
    if (_isRejected(checks.healthQuestionaire)) {
      rejectedFields.add('healthQuestionaire');
    }
    // if (checks.complaintsPolicyDoc?.verified == false) {
    //   rejectedFields.add('complaintsPolicyDoc');
    // }
    // if (checks.qualityPolicyDoc?.verified == false) {
    //   rejectedFields.add('qualityPolicyDoc');
    // }
    // if (checks.environmentalPolicy?.verified == false) {
    //   rejectedFields.add('environmentalPolicy');
    // }
    // if (checks.dataProtectionPolicy?.verified == false) {
    //   rejectedFields.add('dataProtectionPolicy');
    // }

    return rejectedFields;
  }

  /// Gets the display name for a field
  static String getFieldDisplayName(String fieldName) {
    switch (fieldName) {
      case 'badgePic':
        return 'SIA Badge Photo';
      case 'licenseType':
        return 'License Type';
      case 'profilePic':
        return 'Profile Picture';
      case 'cv':
        return 'CV Document';
      case 'address':
        return 'Address';
      case 'historyConfirmed':
        return 'Work History Confirmed';
      case 'niUtr':
        return 'NI/UTR Document';
      case 'identity':
        return 'ID Document (Driving License/Passport)';
      case 'rightToWrk':
        return 'Right to Work Document';
      case 'britShareId':
        return 'British ID Document';
      case 'ni':
        return 'National Insurance';
      case 'drivingStatus':
        return 'Driving Status';
      case 'workPreference':
        return 'Work Preference';
      case 'qualityPolicy':
        return 'Quality Policy';
      case 'hasOtherJob':
        return 'Has Other Job';
      case 'emergencyContact':
        return 'Emergency Contact Name';
      case 'emergencyNumber':
        return 'Emergency Contact Number';
      case 'preferedName':
        return 'Preferred Name';
      case 'hSPolicy':
        return 'Health & Safety Policy';
      case 'complaintsPolicy':
        return 'Complaints Policy';
      case 'dob':
        return 'Date of Birth';
      case 'pensionPayment':
        return 'Receives Pension Payments';
      case 'fullName':
        return 'Full Name';
      case 'relationshipWitCntat':
        return 'Relationship to Emergency Contact';
      case 'creditCheck':
        return 'Credit Check Consent';
      case 'badge':
        return 'SIA Badge Number';
      case 'phone':
        return 'Phone Number';
      case 'utr':
        return 'UTR Number';
      case 'jobCircumstance':
        return 'Job Circumstance';
      case 'shareCode':
        return 'Share Code';
      case 'badgeExp':
        return 'Badge Expiry Date';
      case 'declaration':
        return 'Staff Declaration of Confidentiality';
      case 'healthQuestionaire':
        return 'MS Pre-employment Health Questionnaire';
      case 'complaintsPolicyDoc':
        return 'MS Complaints Policy';
      case 'qualityPolicyDoc':
        return 'Quality Policy Document';
      case 'environmentalPolicy':
        return 'Environmental Policy';
      case 'dataProtectionPolicy':
        return 'Data Protection Policy';
      case 'healthSafetyPolicy':
        return 'Health & Safety Policy';
      default:
        return fieldName;
    }
  }

  /// Checks if a field is a document field (requires file upload)
  static bool isDocumentField(String fieldName) {
    const documentFields = [
      'badgePic',
      'profilePic',
      'cv',
      'niUtr',
      'identity',
      'rightToWrk',
      'britShareId',
      'healthQuestionaire',
      'declaration',
    ];
    return documentFields.contains(fieldName);
  }

  /// Checks if a field is a boolean field
  static bool isBooleanField(String fieldName) {
    const booleanFields = [
      'historyConfirmed',
      'qualityPolicy',
      'hasOtherJob',
      'hSPolicy',
      'complaintsPolicy',
      'pensionPayment',
      'creditCheck',
    ];
    return booleanFields.contains(fieldName);
  }
}
