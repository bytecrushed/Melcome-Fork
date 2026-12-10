import 'package:flutter/material.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

class StaffState {
  final AsyncStatus allStaffStatus;
  final AsyncStatus pendingStaffStatus;
  final AsyncStatus confirmStaffStatus;
  final AsyncStatus userProfileStatus;
  final AsyncStatus verifyFieldStatus;
  final AsyncStatus downloadStatus;
  final List<StaffModel> allStaff;
  final List<StaffModel> pendingStaff;
  final UserProfile? userProfile;
  final Failure? error;
  final Failure? confirmError;
  final Failure? profileError;
  final Failure? verifyError;
  final Failure? downloadError;

  // Pagination fields for all staff
  final int? totalStaff;
  final int? currentStaffPage;
  final int? totalStaffPages;
  final bool hasMoreStaff;
  final bool isLoadingMore;

  // Download related properties
  final double downloadProgress;
  final String? currentDownloadField;
  final Map<String, String> downloadedFilePaths;

  // Verification state fields for each check - null means unverified, true = verified, false = rejected
  final Map<String, bool?> fieldVerificationState;

  // Search
  final AsyncStatus searchStatus;
  final List<StaffModel> searchResults;
  final bool isSearching;

  // Invited Staff
  final AsyncStatus invitedStaffStatus;
  final List<StaffModel> invitedStaff;

  // Suspended Staff
  final AsyncStatus suspendedStaffStatus;
  final List<StaffModel> suspendedStaff;

  // Closed Staff
  final AsyncStatus closedStaffStatus;
  final List<StaffModel> closedStaff;

  // Update Status
  final AsyncStatus updateStatusStatus;

  StaffState({
    this.allStaffStatus = AsyncStatus.initial,
    this.pendingStaffStatus = AsyncStatus.initial,
    this.confirmStaffStatus = AsyncStatus.initial,
    this.userProfileStatus = AsyncStatus.initial,
    this.verifyFieldStatus = AsyncStatus.initial,
    this.downloadStatus = AsyncStatus.initial,
    this.allStaff = const [],
    this.pendingStaff = const [],
    this.userProfile,
    this.error,
    this.confirmError,
    this.profileError,
    this.verifyError,
    this.downloadError,
    this.downloadProgress = 0.0,
    this.currentDownloadField,
    this.downloadedFilePaths = const {},
    this.totalStaff,
    this.currentStaffPage,
    this.totalStaffPages,
    this.hasMoreStaff = false,
    this.isLoadingMore = false,
    this.searchStatus = AsyncStatus.initial,
    this.searchResults = const [],
    this.isSearching = false,
    this.invitedStaffStatus = AsyncStatus.initial,
    this.invitedStaff = const [],
    this.suspendedStaffStatus = AsyncStatus.initial,
    this.suspendedStaff = const [],
    this.closedStaffStatus = AsyncStatus.initial,
    this.closedStaff = const [],
    this.updateStatusStatus = AsyncStatus.initial,
    this.fieldVerificationState = const {
      'badgePic': null,
      'profilePic': null,
      'cv': null,
      'address': null,
      'historyConfirmed': null,
      'niUtr': null,
      'identity': null,
      'rightToWrk': null,
      'britShareId': null,
      'ni': null,
      'drivingStatus': null,
      'workPreference': null,
      'qualityPolicy': null,
      'hasOtherJob': null,
      'emergencyContact': null,
      'emergencyNumber': null,
      'preferedName': null,
      'hSPolicy': null,
      'complaintsPolicy': null,
      'dob': null,
      'pensionPayment': null,
      'fullName': null,
      'relationshipWitCntat': null,
      'creditCheck': null,
      'badge': null,
      'phone': null,
      'utr': null,
      'jobCircumstance': null,
      'shareCode': null,
      'badgeExp': null,
      // 'licenseType': null,
      // 'email': null,
    },
  });

  StaffState copyWith({
    AsyncStatus? allStaffStatus,
    AsyncStatus? pendingStaffStatus,
    AsyncStatus? confirmStaffStatus,
    AsyncStatus? userProfileStatus,
    AsyncStatus? verifyFieldStatus,
    AsyncStatus? downloadStatus,
    List<StaffModel>? allStaff,
    List<StaffModel>? pendingStaff,
    UserProfile? userProfile,
    ValueGetter<Failure?>? error,

    ValueGetter<Failure?>? confirmError,
    ValueGetter<Failure?>? profileError,
    ValueGetter<Failure?>? verifyError,
    ValueGetter<Failure?>? downloadError,
    double? downloadProgress,
    String? currentDownloadField,
    Map<String, String>? downloadedFilePaths,
    Map<String, bool?>? fieldVerificationState,
    int? totalStaff,
    int? currentStaffPage,
    int? totalStaffPages,
    bool? hasMoreStaff,
    bool? isLoadingMore,
    AsyncStatus? searchStatus,
    List<StaffModel>? searchResults,
    bool? isSearching,
    AsyncStatus? invitedStaffStatus,
    List<StaffModel>? invitedStaff,
    AsyncStatus? suspendedStaffStatus,
    List<StaffModel>? suspendedStaff,
    AsyncStatus? closedStaffStatus,
    List<StaffModel>? closedStaff,
    AsyncStatus? updateStatusStatus,
  }) {
    return StaffState(
      allStaffStatus: allStaffStatus ?? this.allStaffStatus,
      pendingStaffStatus: pendingStaffStatus ?? this.pendingStaffStatus,
      confirmStaffStatus: confirmStaffStatus ?? this.confirmStaffStatus,
      userProfileStatus: userProfileStatus ?? this.userProfileStatus,
      verifyFieldStatus: verifyFieldStatus ?? this.verifyFieldStatus,
      downloadStatus: downloadStatus ?? this.downloadStatus,
      allStaff: allStaff ?? this.allStaff,
      pendingStaff: pendingStaff ?? this.pendingStaff,
      userProfile: userProfile ?? this.userProfile,
      error: error != null ? error() : this.error,
      confirmError: confirmError != null ? confirmError() : this.confirmError,
      profileError: profileError != null ? profileError() : this.profileError,
      verifyError: verifyError != null ? verifyError() : this.verifyError,
      downloadError:
          downloadError != null ? downloadError() : this.downloadError,
      downloadProgress: downloadProgress ?? this.downloadProgress,
      currentDownloadField: currentDownloadField ?? this.currentDownloadField,
      downloadedFilePaths: downloadedFilePaths ?? this.downloadedFilePaths,
      fieldVerificationState:
          fieldVerificationState ?? this.fieldVerificationState,
      totalStaff: totalStaff ?? this.totalStaff,
      currentStaffPage: currentStaffPage ?? this.currentStaffPage,
      totalStaffPages: totalStaffPages ?? this.totalStaffPages,
      hasMoreStaff: hasMoreStaff ?? this.hasMoreStaff,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      searchStatus: searchStatus ?? this.searchStatus,
      searchResults: searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      invitedStaffStatus: invitedStaffStatus ?? this.invitedStaffStatus,
      invitedStaff: invitedStaff ?? this.invitedStaff,
      suspendedStaffStatus: suspendedStaffStatus ?? this.suspendedStaffStatus,
      suspendedStaff: suspendedStaff ?? this.suspendedStaff,
      closedStaffStatus: closedStaffStatus ?? this.closedStaffStatus,
      closedStaff: closedStaff ?? this.closedStaff,
      updateStatusStatus: updateStatusStatus ?? this.updateStatusStatus,
    );
  }

  // Getters for download state
  bool get isDownloading => downloadStatus.isLoading;
  bool get isDownloadSuccess => downloadStatus.isSuccess;
  bool get isDownloadError => downloadStatus.isError;
  bool get hasDownloadInProgress =>
      downloadStatus.isLoading && downloadProgress > 0;

  // Percentage for progress indicators
  int get downloadProgressPercentage => (downloadProgress * 100).round();

  // Check if any field is pending admin approval (has false verification)
  bool get hasPendingAdminApproval {
    return fieldVerificationState.values.any((value) => value == false);
  }

  // Check if all submitted fields are verified
  bool get isFullyVerified {
    final submittedFields = _getSubmittedFields();
    if (submittedFields.isEmpty) return false;

    return submittedFields.every(
      (field) => fieldVerificationState[field] == true,
    );
  }

  List<String> get unverifiedFields {
    final submittedFields = _getSubmittedFields();
    return submittedFields
        .where((field) => fieldVerificationState[field] == null)
        .toList();
  }

  List<String> _getSubmittedFields() {
    if (userProfile?.verification?.checks == null) return [];

    final checks = userProfile!.verification!.checks!;
    final List<String> submittedFields = [];

    if (checks.badgePic?.submitted == true) submittedFields.add('badgePic');
    if (checks.profilePic?.submitted == true) submittedFields.add('profilePic');
    if (checks.cv?.submitted == true) submittedFields.add('cv');
    if (checks.address?.submitted == true) submittedFields.add('address');
    if (checks.historyConfirmed?.submitted == true) {
      submittedFields.add('historyConfirmed');
    }
    if (checks.niUtr?.submitted == true) submittedFields.add('niUtr');
    if (checks.identity?.submitted == true) submittedFields.add('identity');
    if (checks.rightToWrk?.submitted == true) submittedFields.add('rightToWrk');
    if (checks.britShareId?.submitted == true) {
      submittedFields.add('britShareId');
    }
    if (checks.ni?.submitted == true) submittedFields.add('ni');
    if (checks.drivingStatus?.submitted == true) {
      submittedFields.add('drivingStatus');
    }
    if (checks.workPreference?.submitted == true) {
      submittedFields.add('workPreference');
    }
    if (checks.qualityPolicy?.submitted == true) {
      submittedFields.add('qualityPolicy');
    }
    if (checks.hasOtherJob?.submitted == true) {
      submittedFields.add('hasOtherJob');
    }
    if (checks.emergencyContact?.submitted == true) {
      submittedFields.add('emergencyContact');
    }
    if (checks.emergencyNumber?.submitted == true) {
      submittedFields.add('emergencyNumber');
    }
    if (checks.preferedName?.submitted == true) {
      submittedFields.add('preferedName');
    }
    if (checks.hSPolicy?.submitted == true) submittedFields.add('hSPolicy');
    if (checks.complaintsPolicy?.submitted == true) {
      submittedFields.add('complaintsPolicy');
    }
    if (checks.dob?.submitted == true) submittedFields.add('dob');
    if (checks.pensionPayment?.submitted == true) {
      submittedFields.add('pensionPayment');
    }
    if (checks.fullName?.submitted == true) submittedFields.add('fullName');
    if (checks.relationshipWitCntat?.submitted == true) {
      submittedFields.add('relationshipWitCntat');
    }
    if (checks.creditCheck?.submitted == true) {
      submittedFields.add('creditCheck');
    }
    if (checks.badge?.submitted == true) submittedFields.add('badge');
    if (checks.phone?.submitted == true) submittedFields.add('phone');
    if (checks.utr?.submitted == true) submittedFields.add('utr');
    if (checks.jobCircumstance?.submitted == true) {
      submittedFields.add('jobCircumstance');
    }
    if (checks.shareCode?.submitted == true) submittedFields.add('shareCode');
    if (checks.badgeExp?.submitted == true) submittedFields.add('badgeExp');

    return submittedFields;
  }

  //this is going to check is any of the field is fals
  bool get isAnyFieldRejected {
    return fieldVerificationState.values.any((value) => value == false);
  }

  // Check if any displayed field is not reviewed (null verification status)
  bool get isAnyFieldNotReviewed {
    if (userProfile?.verification?.checks == null) return true;

    final List<String> displayedFields = [];

    // Contact Information
    if (userProfile?.user?.email != null &&
        userProfile!.user!.email!.isNotEmpty) {
      displayedFields.add('email');
    }
    if (userProfile?.user?.phone != null &&
        userProfile!.user!.phone!.isNotEmpty) {
      displayedFields.add('phone');
    }
    if (userProfile?.user?.address != null &&
        userProfile!.user!.address!.isNotEmpty) {
      displayedFields.add('address');
    }

    // Personal Details
    if (userProfile?.user?.fullName != null &&
        userProfile!.user!.fullName!.isNotEmpty) {
      displayedFields.add('fullName');
    }
    if (userProfile?.user?.preferedName != null &&
        userProfile!.user!.preferedName!.isNotEmpty) {
      displayedFields.add('preferedName');
    }
    if (userProfile?.user?.dob != null && userProfile!.user!.dob!.isNotEmpty) {
      displayedFields.add('dob');
    }
    if (userProfile?.user?.profilePic != null &&
        userProfile!.user!.profilePic!.isNotEmpty) {
      displayedFields.add('profilePic');
    }

    // License & Identification
    if (userProfile?.user?.licenseType != null) {
      displayedFields.add('licenseType');
    }
    if (userProfile?.user?.badge != null &&
        userProfile!.user!.badge!.isNotEmpty) {
      displayedFields.add('badge');
    }
    if (userProfile?.user?.badgeExp != null &&
        userProfile!.user!.badgeExp!.isNotEmpty) {
      displayedFields.add('badgeExp');
    }
    if (userProfile?.user?.badgePic != null &&
        userProfile!.user!.badgePic!.isNotEmpty) {
      displayedFields.add('badgePic');
    }
    if (userProfile?.user?.identity != null &&
        userProfile!.user!.identity!.isNotEmpty) {
      displayedFields.add('identity');
    }
    if (userProfile?.user?.rightToWrk != null &&
        userProfile!.user!.rightToWrk!.isNotEmpty) {
      displayedFields.add('rightToWrk');
    }
    if (userProfile?.user?.shareCode != null) {
      displayedFields.add('shareCode');
    }
    if (userProfile?.user?.britShareId != null &&
        userProfile!.user!.britShareId!.isNotEmpty) {
      displayedFields.add('britShareId');
    }

    // Work Details
    if (userProfile?.user?.ni != null) {
      displayedFields.add('ni');
    }
    if (userProfile?.user?.utr != null) {
      displayedFields.add('utr');
    }
    if (userProfile?.user?.niUtr != null &&
        userProfile!.user!.niUtr!.isNotEmpty) {
      displayedFields.add('niUtr');
    }
    if (userProfile?.user?.drivingStatus != null &&
        userProfile!.user!.drivingStatus!.isNotEmpty) {
      displayedFields.add('drivingStatus');
    }
    if (userProfile?.user?.workPreference != null &&
        userProfile!.user!.workPreference!.isNotEmpty) {
      displayedFields.add('workPreference');
    }
    if (userProfile?.user?.cv != null && userProfile!.user!.cv!.isNotEmpty) {
      displayedFields.add('cv');
    }
    if (userProfile?.user?.jobCircumstance != null &&
        userProfile!.user!.jobCircumstance!.isNotEmpty) {
      displayedFields.add('jobCircumstance');
    }
    if (userProfile?.user?.hasOtherJob != null) {
      displayedFields.add('hasOtherJob');
    }
    if (userProfile?.user?.pensionPayments != null) {
      displayedFields.add('pensionPayment');
    }
    if (userProfile?.user?.historyConfirmed != null) {
      displayedFields.add('historyConfirmed');
    }
    if (userProfile?.user?.creditCheckConsent != null) {
      displayedFields.add('creditCheck');
    }

    // Emergency Contact
    if (userProfile?.user?.emergencyCntatName != null &&
        userProfile!.user!.emergencyCntatName!.isNotEmpty) {
      displayedFields.add('emergencyContact');
    }
    if (userProfile?.user?.emergencyCntactNum != null &&
        userProfile!.user!.emergencyCntactNum!.isNotEmpty) {
      displayedFields.add('emergencyNumber');
    }
    if (userProfile?.user?.relationshipWitCntat != null &&
        userProfile!.user!.relationshipWitCntat!.isNotEmpty) {
      displayedFields.add('relationshipWitCntat');
    }

    // Policy Compliance
    if (userProfile?.user?.hSPolicy != null) {
      displayedFields.add('hSPolicy');
    }
    if (userProfile?.user?.complaintsPolicy != null) {
      displayedFields.add('complaintsPolicy');
    }
    if (userProfile?.user?.qualityPolicy != null) {
      displayedFields.add('qualityPolicy');
    }

    // Check if any displayed field is not reviewed (null verification status)
    return displayedFields.any(
      (field) => fieldVerificationState[field] == null,
    );
  }
}
