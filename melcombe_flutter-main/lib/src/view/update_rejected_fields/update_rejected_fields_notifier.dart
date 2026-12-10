import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/utils/rejected_fields_util.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/update_rejected_fields/update_rejected_fields_state.dart';

class UpdateRejectedFieldsNotifier
    extends StateNotifier<UpdateRejectedFieldsState> {
  final AppService? appService;
  final Ref ref;

  UpdateRejectedFieldsNotifier({this.appService, required this.ref})
    : super(UpdateRejectedFieldsState());

  /// Fetch user profile
  Future<void> fetchUserProfile(int staffId) async {
    state = state.copyWith(status: AsyncStatus.loading, failure: null);

    final authState = ref.read(authControllerProvider);
    final token = authState.loginModel?.accessToken;

    if (token == null) {
      state = state.copyWith(
        status: AsyncStatus.error,
        failure: Failure(message: 'Authentication token not found'),
      );
      return;
    }

    final result = await appService?.fetchUserProfile(
      staffId: staffId,
      token: token,
    );

    if (result != null) {
      result.fold(
        (failure) {
          state = state.copyWith(status: AsyncStatus.error, failure: failure);
        },
        (userProfile) {
          // Initialize with rejected fields from the fetched profile
          _initializeWithUserProfile(userProfile);
        },
      );
    } else {
      state = state.copyWith(
        status: AsyncStatus.error,
        failure: Failure(message: 'Failed to fetch user profile'),
      );
    }
  }

  /// Initialize the state with rejected fields from user profile
  void _initializeWithUserProfile(UserProfile profile) {
    final rejectedFields = RejectedFieldsUtil.getRejectedFields(profile);
    final fieldValues = <String, dynamic>{};
    final documentFiles = <String, File?>{};
    final selectedLicenseType =
        profile.user?.licenseType?.trim().toLowerCase().isNotEmpty == true
            ? profile.user!.licenseType!.trim().toLowerCase()
            : profile.user?.getActualLicenseType() ?? 'steward';

    // Pre-fill existing values for rejected fields
    if (profile.user != null) {
      final user = profile.user!;

      for (String field in rejectedFields) {
        switch (field) {
          case 'fullName':
            fieldValues[field] = user.fullName ?? '';
            break;
          case 'preferedName':
            fieldValues[field] = user.preferedName ?? '';
            break;
          case 'dob':
            fieldValues[field] = user.dob ?? '';
            break;
          case 'address':
            fieldValues[field] = user.address ?? '';
            break;
          case 'phone':
            fieldValues[field] = user.phone ?? '';
            break;
          case 'emergencyContact':
            fieldValues[field] = user.emergencyCntatName ?? '';
            break;
          case 'emergencyNumber':
            fieldValues[field] = user.emergencyCntactNum ?? '';
            break;
          case 'relationshipWitCntat':
            fieldValues[field] = user.relationshipWitCntat ?? '';
            break;
          case 'ni':
            fieldValues[field] = user.ni ?? '';
            break;
          case 'utr':
            fieldValues[field] = user.utr ?? '';
            break;
          case 'drivingStatus':
            fieldValues[field] = user.drivingStatus ?? '';
            break;
          case 'workPreference':
            fieldValues[field] = user.workPreference ?? '';
            break;
          case 'jobCircumstance':
            fieldValues[field] = user.jobCircumstance ?? '';
            break;
          case 'shareCode':
            fieldValues[field] = user.shareCode ?? '';
            break;
          case 'licenseType':
            fieldValues[field] = selectedLicenseType;
            break;
          case 'badge':
            fieldValues[field] = user.badge ?? '';
            break;
          case 'badgeExp':
            fieldValues[field] = user.badgeExp ?? '';
            break;
          // Boolean fields
          case 'historyConfirmed':
            fieldValues[field] = user.historyConfirmed ?? false;
            break;
          case 'hasOtherJob':
            fieldValues[field] = user.hasOtherJob ?? false;
            break;
          case 'pensionPayment':
            fieldValues[field] = user.pensionPayments ?? false;
            break;
          case 'creditCheck':
            fieldValues[field] = user.creditCheckConsent ?? false;
            break;
          case 'hSPolicy':
            fieldValues[field] = user.hSPolicy ?? false;
            break;
          case 'complaintsPolicy':
            fieldValues[field] = user.complaintsPolicy ?? false;
            break;
          case 'qualityPolicy':
            fieldValues[field] = user.qualityPolicy ?? false;
            break;
          // Document fields - initialize as null, user needs to re-upload
          case 'badgePic':
          case 'profilePic':
          case 'cv':
          case 'niUtr':
          case 'identity':
          case 'rightToWrk':
          case 'britShareId':
          case 'declaration':
          case 'healthQuestionaire':
            documentFiles[field] = null;
            break;
        }
      }
    }

    state = state.copyWith(
      status: AsyncStatus.success,
      rejectedFields: rejectedFields,
      selectedLicenseType: selectedLicenseType,
      fieldValues: fieldValues,
      documentFiles: documentFiles,
      userProfile: profile, // Store the profile for later use
    );
  }

  /// Update a text field value
  void updateFieldValue(String fieldName, dynamic value) {
    final updatedValues = Map<String, dynamic>.from(state.fieldValues);
    updatedValues[fieldName] = value;
    state = state.copyWith(fieldValues: updatedValues);
  }

  void updateLicenseType(String licenseType) {
    final normalizedLicenseType = licenseType.toLowerCase();
    final updatedValues = Map<String, dynamic>.from(state.fieldValues);
    final updatedFiles = Map<String, File?>.from(state.documentFiles);

    updatedValues['licenseType'] = normalizedLicenseType;

    if (normalizedLicenseType == 'sia') {
      updatedValues.putIfAbsent('badge', () => '');
      updatedValues.putIfAbsent('badgeExp', () => '');
      updatedFiles.putIfAbsent('badgePic', () => null);
    }

    if (normalizedLicenseType != 'sia') {
      updatedValues.remove('badge');
      updatedValues.remove('badgeExp');
      updatedFiles.remove('badgePic');
    }

    state = state.copyWith(
      selectedLicenseType: normalizedLicenseType,
      fieldValues: updatedValues,
      documentFiles: updatedFiles,
    );
  }

  /// Update a document file
  void updateDocumentFile(String fieldName, File? file) {
    final updatedFiles = Map<String, File?>.from(state.documentFiles);
    updatedFiles[fieldName] = file;
    state = state.copyWith(documentFiles: updatedFiles);
  }

  /// Set a field to loading state while picking file
  void setFileLoadingState(String fieldName, bool isLoading) {
    final updatedLoadingFields = Set<String>.from(state.loadingFileFields);
    if (isLoading) {
      updatedLoadingFields.add(fieldName);
    } else {
      updatedLoadingFields.remove(fieldName);
    }
    state = state.copyWith(loadingFileFields: updatedLoadingFields);
  }

  /// Get the license type from user profile
  String _getLicenseType() {
    return state.selectedLicenseType;
  }

  List<String> _getVisibleFields() {
    final visibleFields = <String>[...state.rejectedFields];

    if (state.selectedLicenseType == 'sia') {
      for (final field in const ['badge', 'badgeExp', 'badgePic']) {
        if (!visibleFields.contains(field)) {
          visibleFields.add(field);
        }
      }
    }

    return visibleFields;
  }

  /// Prepare field values for partial update - only include rejected fields
  Map<String, dynamic> _preparePartialUpdateData() {
    final Map<String, dynamic> updateData = {};
    final licenseType = _getLicenseType();

    for (final field in _getVisibleFields()) {
      if (RejectedFieldsUtil.isDocumentField(field)) {
        // Handle document fields
        final file = state.documentFiles[field];
        if (file != null) {
          switch (field) {
            case 'badgePic':
              if (licenseType == "sia") updateData['badgePic'] = file.path;
              break;
            case 'profilePic':
              updateData['profilePic'] = file.path;
              break;
            case 'cv':
              updateData['cv'] = file.path;
              break;
            case 'niUtr':
              updateData['niUtr'] = file.path;
              break;
            case 'identity':
              updateData['identity'] = file.path;
              break;
            case 'rightToWrk':
              updateData['rightWork'] = file.path;
              break;
            case 'britShareId':
              updateData['britShareId'] = file.path;
              break;
          }
        }
      } else {
        // Handle text and boolean fields
        final value = state.fieldValues[field];
        if (value != null) {
          switch (field) {
            case 'fullName':
              updateData['fullName'] = value;
              break;
            case 'preferedName':
              updateData['preferedName'] = value;
              break;
            case 'dob':
              updateData['dob'] = value;
              break;
            case 'address':
              updateData['address'] = value;
              break;
            case 'phone':
              updateData['phone'] = value;
              break;
            case 'emergencyContact':
              updateData['emergencyContact'] = value;
              break;
            case 'emergencyNumber':
              updateData['emergencyNumber'] = value;
              break;
            case 'relationshipWitCntat':
              updateData['relationshipWitCntat'] = value;
              break;
            case 'ni':
              updateData['ni'] = value;
              break;
            case 'utr':
              updateData['utr'] = value;
              break;
            case 'drivingStatus':
              updateData['drivingStatus'] = value;
              break;
            case 'workPreference':
              updateData['workPreference'] = value;
              break;
            case 'jobCircumstance':
              updateData['jobCircumstance'] = value;
              break;
            case 'shareCode':
              updateData['shareCode'] = value;
              break;
            case 'licenseType':
              updateData['licenseType'] = value;
              break;
            case 'badge':
              if (licenseType == "sia") updateData['badge'] = value;
              break;
            case 'badgeExp':
              if (licenseType == "sia") updateData['badgeExp'] = value;
              break;
            // Boolean fields
            case 'historyConfirmed':
              updateData['historyConfirmed'] = value.toString();
              break;
            case 'hasOtherJob':
              updateData['hasOtherJob'] = value;
              break;
            case 'pensionPayment':
              updateData['pensionPayment'] = value;
              break;
            case 'creditCheck':
              updateData['creditCheck'] = value;
              break;
            case 'hSPolicy':
              updateData['hSPolicy'] = value;
              break;
            case 'complaintsPolicy':
              updateData['complaintsPolicy'] = value;
              break;
            case 'qualityPolicy':
              updateData['qualityPolicy'] = value;
              break;
            case 'declaration':
              updateData['declaration'] = value;
              break;
            case 'healthQuestionaire':
              updateData['healthQuestionaire'] = value;
              break;
          }
        }
      }
    }

    return updateData;
  }

  /// Submit the updated rejected fields using partial update
  Future<void> submitRejectedFields() async {
    state = state.copyWith(submitStatus: AsyncStatus.loading, failure: null);

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;
      final userId = authState.loginModel?.userId;

      if (token == null || userId == null || state.userProfile == null) {
        state = state.copyWith(
          submitStatus: AsyncStatus.error,
          failure: Failure(message: 'Authentication data or profile not found'),
        );
        return;
      }

      // Prepare partial update data - only rejected fields
      final updateData = _preparePartialUpdateData();
      final licenseType = _getLicenseType();

      // Validate that we have data to update
      if (updateData.isEmpty) {
        state = state.copyWith(
          submitStatus: AsyncStatus.error,
          failure: Failure(message: 'No fields to update'),
        );
        return;
      }

      // Call partial update API
      final result = await appService?.updateProfilePartial(
        staffID: userId,
        token: token,
        licenseType: licenseType,
        // Text fields
        fullName: updateData['fullName'],
        preferedName: updateData['preferedName'],
        dob: updateData['dob'],
        address: updateData['address'],
        phone: updateData['phone'],
        emergencyContact: updateData['emergencyContact'],
        emergencyNumber: updateData['emergencyNumber'],
        relationshipWitCntat: updateData['relationshipWitCntat'],
        ni: updateData['ni'],
        utr: updateData['utr'],
        drivingStatus: updateData['drivingStatus'],
        workPreference: updateData['workPreference'],
        jobCircumstance: updateData['jobCircumstance'],
        shareCode: updateData['shareCode'],
        badge: updateData['badge'],
        badgeExp: updateData['badgeExp'],
        // Boolean fields
        historyConfirmed: updateData['historyConfirmed'],
        hasOtherJob: updateData['hasOtherJob'],
        pensionPayment: updateData['pensionPayment'],
        creditCheck: updateData['creditCheck'],
        hSPolicy: updateData['hSPolicy'],
        complaintsPolicy: updateData['complaintsPolicy'],
        qualityPolicy: updateData['qualityPolicy'],
        // Document fields
        badgePic: updateData['badgePic'],
        profilePic: updateData['profilePic'],
        cv: updateData['cv'],
        niUtr: updateData['niUtr'],
        identity: updateData['identity'],
        rightWork: updateData['rightWork'],
        britShareId: updateData['britShareId'],
        declaration: updateData['declaration'],
        healthQuestionaire: updateData['healthQuestionaire'],
      );

      if (result != null) {
        result.fold(
          (failure) {
            state = state.copyWith(
              submitStatus: AsyncStatus.error,
              failure: failure,
            );
          },
          (_) {
            // After successful update, reset verification status
            // _resetVerificationStatus(userId);
            final AuthState updatedAuthState = authState.copyWith(
              loginModel: authState.loginModel!.copyWith(
                profileStatus: "reviewing",
              ),
            );
            ref
                .read(authControllerProvider.notifier)
                .login(updatedAuthState.loginModel!);

            state = state.copyWith(submitStatus: AsyncStatus.success);
          },
        );
      } else {
        final AuthState updatedAuthState = authState.copyWith(
          loginModel: authState.loginModel!.copyWith(
            profileStatus: "reviewing",
          ),
        );
        ref
            .read(authControllerProvider.notifier)
            .login(updatedAuthState.loginModel!);
        state = state.copyWith(submitStatus: AsyncStatus.success);
        // state = state.copyWith(
        //   submitStatus: AsyncStatus.error,
        //   failure: Failure(message: 'Update failed'),
        // );
      }
    } catch (e) {
      state = state.copyWith(
        submitStatus: AsyncStatus.error,
        failure: Failure(
          message: 'An unexpected error occurred: ${e.toString()}',
        ),
      );
    }
  }

  /// Check if all required fields are filled
  bool get areAllRequiredFieldsFilled {
    for (final field in _getVisibleFields()) {
      if (RejectedFieldsUtil.isDocumentField(field)) {
        if (state.documentFiles[field] == null) {
          return false;
        }
      } else {
        final value = state.fieldValues[field];
        if (value == null || value == '') {
          return false;
        }
      }
    }
    return true;
  }

  /// Reset the state
  void resetState() {
    state = UpdateRejectedFieldsState();
  }
}

final updateRejectedFieldsProvider = StateNotifierProvider<
  UpdateRejectedFieldsNotifier,
  UpdateRejectedFieldsState
>((ref) {
  return UpdateRejectedFieldsNotifier(
    appService: ref.read(appServiceProvider),
    ref: ref,
  );
});
