class UserProfile {
  User? user;
  Verification? verification;
  Decrypted? decrypted;

  UserProfile({this.user, this.verification, this.decrypted});

  UserProfile.fromJson(Map<String, dynamic> json) {
    user =
        json['user'] != null
            ? User.fromJson(json['user'], decryptedJson: json['decrypted'])
            : null;
    print('User License: ${user?.licenseType}');
    verification =
        json['verification'] != null
            ? Verification.fromJson(json['verification'])
            : null;
    print(
      'Verification License: ${verification?.checks?.licenceType?.submitted}',
    );
    decrypted =
        json['decrypted'] != null
            ? Decrypted.fromJson(json['decrypted'])
            : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (user != null) {
      data['user'] = user!.toJson();
    }
    if (verification != null) {
      data['verification'] = verification!.toJson();
    }
    if (decrypted != null) {
      data['decrypted'] = decrypted!.toJson();
    }
    return data;
  }
}

class User {
  int? id;
  String? address;
  String? fcmToken;
  bool? pensionPayments;
  bool? isCompleted;
  String? createdAt;
  String? staffId;
  String? phone;
  String? userOs;
  String? jobCircumstance;
  bool? defaultPassChanged;
  String? ni;
  String? passwordHash;
  String? badgeExp;
  String? workPreference;
  String? cv;
  String? utr;
  String? email;
  String? badgePic;
  String? profilePic;
  bool? creditCheckConsent;
  String? shareCode;
  bool? isActive;
  String? identity;
  String? rightToWrk;
  bool? historyConfirmed;
  String? preferedName;
  String? emergencyCntactNum;
  String? role;
  String? drivingStatus;
  String? niUtr;
  bool? hSPolicy;
  String? fullName;
  String? emergencyCntatName;
  String? profileStatus;
  bool? hasOtherJob;
  String? licenseType;
  bool? complaintsPolicy;
  String? dob;
  String? badge;
  String? britShareId;
  String? relationshipWitCntat;
  bool? qualityPolicy;
  String? declaration;
  String? healthQuestionaire;

  User({
    this.id,
    this.address,
    this.fcmToken,
    this.pensionPayments,
    this.isCompleted,
    this.createdAt,
    this.staffId,
    this.phone,
    this.userOs,
    this.jobCircumstance,
    this.defaultPassChanged,
    this.ni,
    this.passwordHash,
    this.badgeExp,
    this.workPreference,
    this.cv,
    this.utr,
    this.email,
    this.badgePic,
    this.profilePic,
    this.creditCheckConsent,
    this.shareCode,
    this.isActive,
    this.identity,
    this.rightToWrk,
    this.historyConfirmed,
    this.preferedName,
    this.emergencyCntactNum,
    this.role,
    this.drivingStatus,
    this.niUtr,
    this.hSPolicy,
    this.fullName,
    this.emergencyCntatName,
    this.profileStatus,
    this.hasOtherJob,
    this.licenseType,
    this.complaintsPolicy,
    this.dob,
    this.badge,
    this.britShareId,
    this.relationshipWitCntat,
    this.qualityPolicy,
    this.declaration,
    this.healthQuestionaire,
  });

  /// Helper method to determine actual license type
  /// Falls back to badge field presence if licenseType is not set
  String getActualLicenseType() {
    // If license type is explicitly set, use it
    if (licenseType != null && licenseType!.isNotEmpty) {
      return licenseType!.toLowerCase();
    }

    // Otherwise, infer from badge fields
    // If user has badge-related fields, they have SIA license
    final hasBadgeFields =
        (badgePic != null && badgePic!.isNotEmpty) ||
        (badge != null && badge!.isNotEmpty) ||
        (badgeExp != null && badgeExp!.isNotEmpty);

    return hasBadgeFields ? 'sia' : 'steward';
  }

  User.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? decryptedJson,
  }) {
    id = json['id'];
    address = decryptedJson != null ? decryptedJson['address'] : "";
    fcmToken = json['fcm_token'];
    pensionPayments = json['pension_payments'];
    isCompleted = json['is_completed'];
    createdAt = json['created_at'];
    staffId = json['staff_id'];
    phone = decryptedJson != null ? decryptedJson['phone'] : "";
    userOs = json['user_os'];
    jobCircumstance = json['job_circumstance'];
    defaultPassChanged = json['default_pass_changed'];
    ni = decryptedJson != null ? decryptedJson['ni'] : "";
    passwordHash = json['password_hash'];
    badgeExp = json['badge_exp'];
    workPreference = json['work_preference'];
    cv = json['cv'];
    utr = decryptedJson != null ? decryptedJson['utr'] : "";
    email = json['email'];
    badgePic = json['badge_pic'];
    profilePic = json['profile_pic'];
    creditCheckConsent = json['credit_check_consent'];
    shareCode = decryptedJson != null ? decryptedJson['share_code'] : "";
    isActive = json['is_active'];
    identity = json['identity'];
    rightToWrk = json['right_to_wrk'];
    historyConfirmed = json['history_confirmed'];
    preferedName = decryptedJson != null ? decryptedJson['prefered_name'] : "";
    emergencyCntactNum =
        decryptedJson != null ? decryptedJson['emergency_cntact_num'] : "";
    role = json['role'];
    drivingStatus = json['driving_status'];
    niUtr = json['ni_utr'];
    hSPolicy = json['h_s_policy'];
    fullName = decryptedJson != null ? decryptedJson['full_name'] : "";
    emergencyCntatName =
        decryptedJson != null ? decryptedJson['emergency_cntact_name'] : "";
    profileStatus = json['profile_status'];
    hasOtherJob = json['has_other_job'];
    licenseType = json['license_type'];
    complaintsPolicy = json['complaints_policy'];
    dob = decryptedJson != null ? decryptedJson['dob'] : "";
    badge = json['badge'];
    britShareId = json['brit_share_id'];
    relationshipWitCntat = json['relationship_wit_cntat'];
    qualityPolicy = json['quality_policy'];
    declaration = json['declaration'];
    healthQuestionaire = json['health_questionaire'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['_encrypted_address'] = address;
    data['fcm_token'] = fcmToken;
    data['pension_payments'] = pensionPayments;
    data['is_completed'] = isCompleted;
    data['created_at'] = createdAt;
    data['staff_id'] = staffId;
    data['_encrypted_phone'] = phone;
    data['user_os'] = userOs;
    data['job_circumstance'] = jobCircumstance;
    data['default_pass_changed'] = defaultPassChanged;
    data['_encrypted_ni'] = ni;
    data['password_hash'] = passwordHash;
    data['badge_exp'] = badgeExp;
    data['work_preference'] = workPreference;
    data['cv'] = cv;
    data['_encrypted_utr'] = utr;
    data['email'] = email;
    data['badge_pic'] = badgePic;
    data['profile_pic'] = profilePic;
    data['credit_check_consent'] = creditCheckConsent;
    data['_encrypted_share_code'] = shareCode;
    data['is_active'] = isActive;
    data['identity'] = identity;
    data['right_to_wrk'] = rightToWrk;
    data['history_confirmed'] = historyConfirmed;
    data['_encrypted_prefered_name'] = preferedName;
    data['_encrypted_emergency_cntact_num'] = emergencyCntactNum;
    data['role'] = role;
    data['driving_status'] = drivingStatus;
    data['ni_utr'] = niUtr;
    data['h_s_policy'] = hSPolicy;
    data['_encrypted_full_name'] = fullName;
    data['_encrypted_emergency_cntat_name'] = emergencyCntatName;
    data['profile_status'] = profileStatus;
    data['has_other_job'] = hasOtherJob;
    data['license_type'] = licenseType;
    data['complaints_policy'] = complaintsPolicy;
    data['_encrypted_dob'] = dob;
    data['badge'] = badge;
    data['brit_share_id'] = britShareId;
    data['relationship_wit_cntat'] = relationshipWitCntat;
    data['quality_policy'] = qualityPolicy;
    data['declaration'] = declaration;
    data['health_questionaire'] = healthQuestionaire;
    return data;
  }
}

class Verification {
  int? userId;
  int? verifiedBy;
  bool? isCurrent;
  String? updatedAt;
  Checks? checks;
  int? id;
  String? createdAt;

  bool get allVerified {
    if (checks == null) return false;

    final allFields = [
      checks?.badgePic,
      checks?.profilePic,
      checks?.identity,
      checks?.niUtr,
      checks?.britShareId,
      checks?.rightToWrk,
      checks?.cv,
      checks?.fullName,
      checks?.preferedName,
      checks?.address,
      checks?.phone,
      checks?.emergencyContact,
      checks?.emergencyNumber,
      checks?.ni,
      checks?.utr,
      checks?.shareCode,
      checks?.dob,
      checks?.licenceType,
      checks?.badge,
      checks?.badgeExp,
      checks?.drivingStatus,
      checks?.jobCircumstance,
      checks?.workPreference,
      checks?.relationshipWitCntat,
      checks?.hasOtherJob,
      checks?.pensionPayment,
      checks?.creditCheck,
      checks?.historyConfirmed,
      checks?.hSPolicy,
      checks?.qualityPolicy,
      checks?.complaintsPolicy,
      checks?.declaration,
      checks?.healthQuestionaire,
    ];

    for (var field in allFields) {
      if (field == null || field.verified != true) {
        return false;
      }
    }
    return true;
  }

  Verification({
    this.userId,
    this.verifiedBy,
    this.isCurrent,
    this.updatedAt,
    this.checks,
    this.id,
    this.createdAt,
  });

  Verification.fromJson(Map<String, dynamic> json) {
    userId = json['user_id'];
    verifiedBy = json['verified_by'];
    isCurrent = json['is_current'];
    updatedAt = json['updated_at'];
    checks = json['checks'] != null ? Checks.fromJson(json['checks']) : null;
    id = json['id'];
    createdAt = json['created_at'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['user_id'] = userId;
    data['verified_by'] = verifiedBy;
    data['is_current'] = isCurrent;
    data['updated_at'] = updatedAt;
    if (checks != null) {
      data['checks'] = checks!.toJson();
    }
    data['id'] = id;
    data['created_at'] = createdAt;
    return data;
  }
}

class Checks {
  BadgePic? badgePic;
  BadgePic? profilePic;
  BadgePic? identity;
  BadgePic? niUtr;
  BadgePic? britShareId;
  BadgePic? rightToWrk;
  BadgePic? cv;
  BadgePic? fullName;
  BadgePic? preferedName;
  BadgePic? address;
  BadgePic? phone;
  BadgePic? emergencyContact;
  BadgePic? emergencyNumber;
  BadgePic? ni;
  BadgePic? utr;
  BadgePic? shareCode;
  BadgePic? dob;
  BadgePic? licenceType;
  BadgePic? badge;
  BadgePic? badgeExp;
  BadgePic? drivingStatus;
  BadgePic? jobCircumstance;
  BadgePic? workPreference;
  BadgePic? relationshipWitCntat;
  BadgePic? hasOtherJob;
  BadgePic? pensionPayment;
  BadgePic? creditCheck;
  BadgePic? historyConfirmed;
  BadgePic? hSPolicy;
  BadgePic? qualityPolicy;
  BadgePic? complaintsPolicy;
  BadgePic? declaration;
  BadgePic? healthQuestionaire;
  BadgePic? complaintsPolicyDoc;
  BadgePic? environmentalPolicy;
  BadgePic? dataProtectionPolicy;
  BadgePic? qualityPolicyDoc;
  BadgePic? healthSafetyPolicy;

  Checks({
    this.badgePic,
    this.profilePic,
    this.identity,
    this.niUtr,
    this.britShareId,
    this.rightToWrk,
    this.cv,
    this.fullName,
    this.preferedName,
    this.address,
    this.phone,
    this.emergencyContact,
    this.emergencyNumber,
    this.ni,
    this.utr,
    this.shareCode,
    this.dob,
    this.licenceType,
    this.badge,
    this.badgeExp,
    this.drivingStatus,
    this.jobCircumstance,
    this.workPreference,
    this.relationshipWitCntat,
    this.hasOtherJob,
    this.pensionPayment,
    this.creditCheck,
    this.historyConfirmed,
    this.hSPolicy,
    this.qualityPolicy,
    this.complaintsPolicy,
    this.declaration,
    this.healthQuestionaire,
    this.complaintsPolicyDoc,
    this.environmentalPolicy,
    this.dataProtectionPolicy,
    this.qualityPolicyDoc,
    this.healthSafetyPolicy,
  });

  Checks.fromJson(Map<String, dynamic> json) {
    badgePic =
        json['badge_pic'] != null ? BadgePic.fromJson(json['badge_pic']) : null;
    profilePic =
        json['profile_pic'] != null
            ? BadgePic.fromJson(json['profile_pic'])
            : null;
    identity =
        json['identity'] != null ? BadgePic.fromJson(json['identity']) : null;
    niUtr = json['ni_utr'] != null ? BadgePic.fromJson(json['ni_utr']) : null;
    britShareId =
        json['brit_share_id'] != null
            ? BadgePic.fromJson(json['brit_share_id'])
            : null;
    rightToWrk =
        json['right_to_wrk'] != null
            ? BadgePic.fromJson(json['right_to_wrk'])
            : null;
    cv = json['cv'] != null ? BadgePic.fromJson(json['cv']) : null;
    fullName =
        json['full_name'] != null ? BadgePic.fromJson(json['full_name']) : null;
    preferedName =
        json['prefered_name'] != null
            ? BadgePic.fromJson(json['prefered_name'])
            : null;
    address =
        json['address'] != null ? BadgePic.fromJson(json['address']) : null;
    phone = json['phone'] != null ? BadgePic.fromJson(json['phone']) : null;
    emergencyContact =
        json['emergency_contact'] != null
            ? BadgePic.fromJson(json['emergency_contact'])
            : null;
    emergencyNumber =
        json['emergency_number'] != null
            ? BadgePic.fromJson(json['emergency_number'])
            : null;
    ni = json['ni'] != null ? BadgePic.fromJson(json['ni']) : null;
    utr = json['utr'] != null ? BadgePic.fromJson(json['utr']) : null;
    shareCode =
        json['share_code'] != null
            ? BadgePic.fromJson(json['share_code'])
            : null;
    dob = json['dob'] != null ? BadgePic.fromJson(json['dob']) : null;
    licenceType =
        json['license_type'] != null
            ? BadgePic.fromJson(json['license_type'])
            : json['licence_type'] != null
            ? BadgePic.fromJson(json['licence_type'])
            : null;
    badge = json['badge'] != null ? BadgePic.fromJson(json['badge']) : null;
    badgeExp =
        json['badge_exp'] != null ? BadgePic.fromJson(json['badge_exp']) : null;
    drivingStatus =
        json['driving_status'] != null
            ? BadgePic.fromJson(json['driving_status'])
            : null;
    jobCircumstance =
        json['job_circumstance'] != null
            ? BadgePic.fromJson(json['job_circumstance'])
            : null;
    workPreference =
        json['work_preference'] != null
            ? BadgePic.fromJson(json['work_preference'])
            : null;
    relationshipWitCntat =
        json['relationship_wit_cntat'] != null
            ? BadgePic.fromJson(json['relationship_wit_cntat'])
            : null;
    hasOtherJob =
        json['has_other_job'] != null
            ? BadgePic.fromJson(json['has_other_job'])
            : null;
    pensionPayment =
        json['pension_payment'] != null
            ? BadgePic.fromJson(json['pension_payment'])
            : null;
    creditCheck =
        json['credit_check'] != null
            ? BadgePic.fromJson(json['credit_check'])
            : null;
    historyConfirmed =
        json['history_confirmed'] != null
            ? BadgePic.fromJson(json['history_confirmed'])
            : null;
    hSPolicy =
        json['h_s_policy'] != null
            ? BadgePic.fromJson(json['h_s_policy'])
            : null;
    qualityPolicy =
        json['quality_policy'] != null
            ? BadgePic.fromJson(json['quality_policy'])
            : null;
    complaintsPolicy =
        json['complaints_policy'] != null
            ? BadgePic.fromJson(json['complaints_policy'])
            : null;
    declaration =
        json['declaration'] != null
            ? BadgePic.fromJson(json['declaration'])
            : null;
    healthQuestionaire =
        json['health_questionaire'] != null
            ? BadgePic.fromJson(json['health_questionaire'])
            : null;
    complaintsPolicyDoc =
        json['complaints_policy_doc'] != null
            ? BadgePic.fromJson(json['complaints_policy_doc'])
            : null;
    environmentalPolicy =
        json['environmental_policy'] != null
            ? BadgePic.fromJson(json['environmental_policy'])
            : null;
    dataProtectionPolicy =
        json['data_protection_policy'] != null
            ? BadgePic.fromJson(json['data_protection_policy'])
            : null;
    qualityPolicyDoc =
        json['quality_policy_doc'] != null
            ? BadgePic.fromJson(json['quality_policy_doc'])
            : null;
    healthSafetyPolicy =
        json['health_safety_policy'] != null
            ? BadgePic.fromJson(json['health_safety_policy'])
            : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (badgePic != null) {
      data['badge_pic'] = badgePic!.toJson();
    }
    if (profilePic != null) {
      data['profile_pic'] = profilePic!.toJson();
    }
    if (identity != null) {
      data['identity'] = identity!.toJson();
    }
    if (niUtr != null) {
      data['ni_utr'] = niUtr!.toJson();
    }
    if (britShareId != null) {
      data['brit_share_id'] = britShareId!.toJson();
    }
    if (rightToWrk != null) {
      data['right_to_wrk'] = rightToWrk!.toJson();
    }
    if (cv != null) {
      data['cv'] = cv!.toJson();
    }
    if (fullName != null) {
      data['full_name'] = fullName!.toJson();
    }
    if (preferedName != null) {
      data['prefered_name'] = preferedName!.toJson();
    }
    if (address != null) {
      data['address'] = address!.toJson();
    }
    if (phone != null) {
      data['phone'] = phone!.toJson();
    }
    if (emergencyContact != null) {
      data['emergency_contact'] = emergencyContact!.toJson();
    }
    if (emergencyNumber != null) {
      data['emergency_number'] = emergencyNumber!.toJson();
    }
    if (ni != null) {
      data['ni'] = ni!.toJson();
    }
    if (utr != null) {
      data['utr'] = utr!.toJson();
    }
    if (shareCode != null) {
      data['share_code'] = shareCode!.toJson();
    }
    if (dob != null) {
      data['dob'] = dob!.toJson();
    }
    if (licenceType != null) {
      data['license_type'] = licenceType!.toJson();
    }
    if (badge != null) {
      data['badge'] = badge!.toJson();
    }
    if (badgeExp != null) {
      data['badge_exp'] = badgeExp!.toJson();
    }
    if (drivingStatus != null) {
      data['driving_status'] = drivingStatus!.toJson();
    }
    if (jobCircumstance != null) {
      data['job_circumstance'] = jobCircumstance!.toJson();
    }
    if (workPreference != null) {
      data['work_preference'] = workPreference!.toJson();
    }
    if (relationshipWitCntat != null) {
      data['relationship_wit_cntat'] = relationshipWitCntat!.toJson();
    }
    if (hasOtherJob != null) {
      data['has_other_job'] = hasOtherJob!.toJson();
    }
    if (pensionPayment != null) {
      data['pension_payment'] = pensionPayment!.toJson();
    }
    if (creditCheck != null) {
      data['credit_check'] = creditCheck!.toJson();
    }
    if (historyConfirmed != null) {
      data['history_confirmed'] = historyConfirmed!.toJson();
    }
    if (hSPolicy != null) {
      data['h_s_policy'] = hSPolicy!.toJson();
    }
    if (qualityPolicy != null) {
      data['quality_policy'] = qualityPolicy!.toJson();
    }
    if (complaintsPolicy != null) {
      data['complaints_policy'] = complaintsPolicy!.toJson();
    }
    if (declaration != null) {
      data['declaration'] = declaration!.toJson();
    }
    if (healthQuestionaire != null) {
      data['health_questionaire'] = healthQuestionaire!.toJson();
    }
    if (complaintsPolicyDoc != null) {
      data['complaints_policy_doc'] = complaintsPolicyDoc!.toJson();
    }
    if (environmentalPolicy != null) {
      data['environmental_policy'] = environmentalPolicy!.toJson();
    }
    if (dataProtectionPolicy != null) {
      data['data_protection_policy'] = dataProtectionPolicy!.toJson();
    }
    if (qualityPolicyDoc != null) {
      data['quality_policy_doc'] = qualityPolicyDoc!.toJson();
    }
    if (healthSafetyPolicy != null) {
      data['health_safety_policy'] = healthSafetyPolicy!.toJson();
    }
    return data;
  }
}

class BadgePic {
  bool? submitted;
  bool? verified;

  BadgePic({this.submitted, this.verified});

  BadgePic.fromJson(Map<String, dynamic> json) {
    submitted = json['submitted'];
    verified = json['verified'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['submitted'] = submitted;
    data['verified'] = verified;
    return data;
  }
}

class Decrypted {
  String? fullName;
  String? emergencyCntactName;
  String? emergencyCntactNum;
  String? shareCode;
  String? ni;
  String? preferedName;
  String? dob;
  String? address;
  String? phone;
  String? utr;

  Decrypted({
    this.fullName,
    this.emergencyCntactName,
    this.emergencyCntactNum,
    this.shareCode,
    this.ni,
    this.preferedName,
    this.dob,
    this.address,
    this.phone,
    this.utr,
  });

  Decrypted.fromJson(Map<String, dynamic> json) {
    fullName = json['full_name'];
    emergencyCntactName = json['emergency_cntact_name'];
    emergencyCntactNum = json['emergency_cntact_num'];
    shareCode = json['share_code'];
    ni = json['ni'];
    preferedName = json['prefered_name'];
    dob = json['dob'];
    address = json['address'];
    phone = json['phone'];
    utr = json['utr'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['full_name'] = fullName;
    data['emergency_cntact_name'] = emergencyCntactName;
    data['emergency_cntact_num'] = emergencyCntactNum;
    data['share_code'] = shareCode;
    data['ni'] = ni;
    data['prefered_name'] = preferedName;
    data['dob'] = dob;
    data['address'] = address;
    data['phone'] = phone;
    data['utr'] = utr;
    return data;
  }
}
