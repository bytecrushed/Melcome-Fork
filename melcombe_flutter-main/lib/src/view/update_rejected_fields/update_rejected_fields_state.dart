import 'dart:io';

import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

class UpdateRejectedFieldsState {
  final AsyncStatus status;
  final AsyncStatus submitStatus;
  final Failure? failure;
  final List<String> rejectedFields;
  final String selectedLicenseType;
  final Map<String, dynamic> fieldValues;
  final Map<String, File?> documentFiles;
  final Set<String> loadingFileFields;
  final UserProfile? userProfile;

  UpdateRejectedFieldsState({
    this.status = AsyncStatus.initial,
    this.failure,
    this.userProfile,
    this.submitStatus = AsyncStatus.initial,
    this.rejectedFields = const [],
    this.selectedLicenseType = 'steward',
    this.loadingFileFields = const {},
    Map<String, dynamic>? fieldValues,
    Map<String, File?>? documentFiles,
  }) : fieldValues = fieldValues ?? {},
       documentFiles = documentFiles ?? {};

  UpdateRejectedFieldsState copyWith({
    AsyncStatus? status,
    AsyncStatus? submitStatus,
    Failure? failure,
    List<String>? rejectedFields,
    String? selectedLicenseType,
    Map<String, dynamic>? fieldValues,
    Set<String>? loadingFileFields,
    Map<String, File?>? documentFiles,
    UserProfile? userProfile,
  }) {
    return UpdateRejectedFieldsState(
      status: status ?? this.status,
      submitStatus: submitStatus ?? this.submitStatus,
      failure: failure ?? this.failure,
      rejectedFields: rejectedFields ?? this.rejectedFields,
      selectedLicenseType: selectedLicenseType ?? this.selectedLicenseType,
      loadingFileFields: loadingFileFields ?? this.loadingFileFields,
      fieldValues: fieldValues ?? this.fieldValues,
      documentFiles: documentFiles ?? this.documentFiles,
      userProfile: userProfile ?? this.userProfile,
    );
  }
}
