import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_state.dart';

class UpdateStaffInformationNotifier
    extends StateNotifier<UpdateStaffInformationState> {
  final AppService? appService;
  final Ref ref;

  UpdateStaffInformationNotifier({this.appService, required this.ref})
    : super(UpdateStaffInformationState());

  // Personal Information Section
  void updateEmail(String email) {
    state = state.copyWith(email: email);
  }

  void updateFullName(String fullName) {
    state = state.copyWith(fullName: fullName);
  }

  void updatePreferredName(String preferredName) {
    state = state.copyWith(preferredName: preferredName);
  }

  void updateDateOfBirth(DateTime? dateOfBirth) {
    state = state.copyWith(
      dateOfBirth: dateOfBirth,
      clearDateOfBirth: dateOfBirth == null,
    );
  }

  void updateAddress(String address) {
    state = state.copyWith(address: address);
  }

  void updatePhoneNumber(String phoneNumber) {
    state = state.copyWith(phoneNumber: phoneNumber);
  }

  void updateEmergencyContactName(String name) {
    state = state.copyWith(emergencyContactName: name);
  }

  void updateEmergencyContactNumber(String number) {
    state = state.copyWith(emergencyContactNumber: number);
  }

  void updateRelationToEmergencyContact(String relation) {
    state = state.copyWith(relationToEmergencyContact: relation);
  }

  void updateNationalInsuranceDoc(File? file) {
    state = state.copyWith(
      nationalInsuranceDoc: file,
      clearNationalInsuranceDoc: file == null,
    );
  }

  void updateUtrNumber(String utrNumber) {
    state = state.copyWith(utrNumber: utrNumber);
  }

  void updateNINumber(String niNumber) {
    state = state.copyWith(niNumber: niNumber);
  }

  void updateProfilePicture(File? file) {
    state = state.copyWith(
      profilePicture: file,
      clearProfilePicture: file == null,
    );
  }

  void uploadDeclarationform(File? file) {
    state = state.copyWith(
      declarationDocument: file,
      clearDeclarationDocument: file == null,
    );
  }

  void uploadHealthQuestionnaireform(File? file) {
    state = state.copyWith(
      healthQuestionnaireDocument: file,
      clearHealthQuestionnaireDocument: file == null,
    );
  }

  // License & Identification Section
  void updateHasSiaLicense(bool hasSiaLicense) {
    state = state.copyWith(hasSiaLicense: hasSiaLicense);
  }

  void updateSiaBadgeNumber(String number) {
    state = state.copyWith(siaBadgeNumber: number);
  }

  void updateSiaBadgeExpiryDate(DateTime? date) {
    state = state.copyWith(
      siaBadgeExpiryDate: date,
      clearSiaBadgeExpiryDate: date == null,
    );
  }

  void updateSiaLicenseFrontPhoto(File? photo) {
    state = state.copyWith(
      siaLicenseFrontPhoto: photo,
      clearSiaLicenseFrontPhoto: photo == null,
    );
  }

  void updateIdDocument(File? document) {
    state = state.copyWith(
      idDocument: document,
      clearIdDocument: document == null,
    );
  }

  void updateRightToWorkDocument(File? document) {
    state = state.copyWith(
      rightToWorkDocument: document,
      clearRightToWorkDocument: document == null,
    );
  }

  // CHANGED: Single file instead of list
  void updateBritishIdDocument(File? document) {
    state = state.copyWith(
      britishIdDocument: document,
      clearBritishIdDocument: document == null,
    );
  }

  void updateShareCode(String code) {
    state = state.copyWith(shareCode: code);
  }

  // Work, Employment & Compliance Section
  void updateCvDocument(File? document) {
    state = state.copyWith(
      cvDocument: document,
      clearCvDocument: document == null,
    );
  }

  void updateCanConfirmWorkHistory(bool canConfirm) {
    state = state.copyWith(canConfirmWorkHistoryImmediately: canConfirm);
  }

  void updateAgreeToPerformCreditChecks(bool agree) {
    state = state.copyWith(agreeToPerformCreditChecks: agree);
  }

  void updateDriveStatus(DriveStatus status) {
    state = state.copyWith(driveStatus: status);
  }

  void updateHasAnotherJob(bool hasJob) {
    state = state.copyWith(hasAnotherJob: hasJob);
  }

  void updateReceivesPaymentsFromPension(bool receives) {
    state = state.copyWith(receivesPaymentsFromPension: receives);
  }

  void updateEmploymentCircumstance(EmploymentCircumstance circumstance) {
    state = state.copyWith(employmentCircumstance: circumstance);
  }

  void updatePreferredWorkArea(String area) {
    state = state.copyWith(preferredWorkArea: area);
  }

  void updateHasReadHealthSafetyPolicy(bool hasRead) {
    state = state.copyWith(hasReadHealthSafetyPolicy: hasRead);
  }

  void updateHasReadComplaintsPolicy(bool hasRead) {
    state = state.copyWith(hasReadComplaintsPolicy: hasRead);
  }

  void updateHasReadQualityPolicy(bool hasRead) {
    state = state.copyWith(hasReadQualityPolicy: hasRead);
  }

  void updateDeclarationDocument(File? document) {
    state = state.copyWith(
      declarationDocument: document,
      clearDeclarationDocument: document == null,
    );
  }

  void updateHealthQuestionnaireDocument(File? document) {
    state = state.copyWith(
      healthQuestionnaireDocument: document,
      clearHealthQuestionnaireDocument: document == null,
    );
  }

  Future<void> submitStaffInformation() async {
    state = state.copyWith(status: AsyncStatus.loading, failure: () => null);

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;
      final staffId = authState.loginModel?.userId;

      if (token == null || staffId == null) {
        state = state.copyWith(
          status: AsyncStatus.error,
          failure:
              () => Failure(
                message: 'Authentication error. Please log in again.',
              ),
        );
        return;
      }

      // Convert DriveStatus to string for API
      String drivingStatus;
      switch (state.driveStatus) {
        case DriveStatus.drivesWithVehicle:
          drivingStatus = 'drives_with_vehicle';
          break;
        case DriveStatus.drivesWithoutVehicle:
          drivingStatus = 'drives_without_vehicle';
          break;
        case DriveStatus.noDriving:
          drivingStatus = 'no_driving';
          break;
      }

      // Convert EmploymentCircumstance to string for API
      String jobCircumstance;
      switch (state.employmentCircumstance) {
        case EmploymentCircumstance.firstJobSinceApril:
          jobCircumstance = 'first_job_since_april';
          break;
        case EmploymentCircumstance.onlyJob:
          jobCircumstance = 'only_job';
          break;
        case EmploymentCircumstance.hasAnotherJob:
          jobCircumstance = 'has_another_job';
          break;
      }

      // Format date of birth and badge expiry to string
      final dobFormatted =
          state.dateOfBirth != null
              ? "${state.dateOfBirth!.year}-${state.dateOfBirth!.month.toString().padLeft(2, '0')}-${state.dateOfBirth!.day.toString().padLeft(2, '0')}"
              : '';

      final badgeExpFormatted =
          state.siaBadgeExpiryDate != null
              ? "${state.siaBadgeExpiryDate!.year}-${state.siaBadgeExpiryDate!.month.toString().padLeft(2, '0')}-${state.siaBadgeExpiryDate!.day.toString().padLeft(2, '0')}"
              : '';

      // Handle NI and UTR from nationalInsuranceDoc
      final niValue = state.niNumber;
      final utrValue = state.utrNumber;

      // Validate all required documents before proceeding
      final niUtrFile = state.nationalInsuranceDoc;
      final identityFile = state.idDocument;
      final rightWorkFile = state.rightToWorkDocument;
      final cvFile = state.cvDocument;
      final declarationFile = state.declarationDocument;
      final healthQuestionnaireFile = state.healthQuestionnaireDocument;

      if (niUtrFile == null ||
          identityFile == null ||
          rightWorkFile == null ||
          cvFile == null ||
          declarationFile == null ||
          healthQuestionnaireFile == null) {
        final missing = <String>[];
        if (niUtrFile == null) missing.add('National Insurance/UTR document');
        if (identityFile == null) missing.add('ID document');
        if (rightWorkFile == null) missing.add('Right to work document');
        if (cvFile == null) missing.add('CV document');
        if (declarationFile == null) missing.add('Declaration form');
        if (healthQuestionnaireFile == null) {
          missing.add('Health questionnaire');
        }
        state = state.copyWith(
          status: AsyncStatus.error,
          failure:
              () => Failure(
                message:
                    'Missing required documents: ${missing.join(', ')}. Please go back and upload them.',
              ),
        );
        return;
      }

      final badgePicDoc = state.siaLicenseFrontPhoto?.path;
      final profilePicDoc = state.profilePicture?.path;
      final britishShareIdDoc = state.britishIdDocument?.path;

      final result = await appService!.updateProfile(
        staffID: staffId,
        // Personal Information
        fullName: state.fullName,
        preferedName: state.preferredName,
        dob: dobFormatted,
        address: state.address,
        phone: state.phoneNumber,
        emergencyContact: state.emergencyContactName,
        emergencyNumber: state.emergencyContactNumber,
        relationshipWitCntat: state.relationToEmergencyContact,
        niUtr: niUtrFile.path,
        ni: niValue,
        utr: utrValue,

        // License & Identification
        badge: state.siaBadgeNumber,
        badgeExp: badgeExpFormatted,
        badgePic: badgePicDoc,
        profilePic: profilePicDoc,
        identity: identityFile.path,
        rightWork: rightWorkFile.path,
        britShareId: britishShareIdDoc ?? '',
        shareCode: state.shareCode,

        // Work, Employment & Compliance
        cv: cvFile.path,
        historyConfirmed: state.canConfirmWorkHistoryImmediately.toString(),
        creditCheck: state.agreeToPerformCreditChecks,
        drivingStatus: drivingStatus,
        hasOtherJob: state.hasAnotherJob,
        pensionPayment: state.receivesPaymentsFromPension,
        jobCircumstance: jobCircumstance,
        workPreference: state.preferredWorkArea,
        hSPolicy: state.hasReadHealthSafetyPolicy,
        complaintsPolicy: state.hasReadComplaintsPolicy,
        qualityPolicy: state.hasReadQualityPolicy,
        token: token,
        licenseType: state.hasSiaLicense ? "sia" : "steward",
        declaration: declarationFile.path,
        healthQuestionaire: healthQuestionnaireFile.path,
      );

      result.fold(
        (failure) =>
            state = state.copyWith(
              status: AsyncStatus.error,
              failure: () => failure,
            ),
        (_) {
          final AuthState updatedAuthState = authState.copyWith(
            loginModel: authState.loginModel!.copyWith(
              profileStatus: "reviewing",
            ),
          );
          ref
              .read(authControllerProvider.notifier)
              .login(updatedAuthState.loginModel!);

          state = state.copyWith(status: AsyncStatus.success);
        },
      );
    } catch (e) {
      state = state.copyWith(
        status: AsyncStatus.error,
        failure:
            () => Failure(
              message: 'An unexpected error occurred: ${e.toString()}',
            ),
      );
    }
  }

  // Helper method to check if a section is complete
  bool isSectionComplete(StaffProfileSection section) {
    switch (section) {
      case StaffProfileSection.personalInfo:
        return state.fullName.isNotEmpty &&
            state.dateOfBirth != null &&
            state.address.isNotEmpty &&
            state.phoneNumber.isNotEmpty &&
            state.emergencyContactName.isNotEmpty &&
            state.emergencyContactNumber.isNotEmpty &&
            state.nationalInsuranceDoc != null;

      case StaffProfileSection.licenseId:
        bool baseRequirements =
            state.idDocument != null && state.rightToWorkDocument != null;

        // If has SIA license, additional requirements
        if (state.hasSiaLicense) {
          return baseRequirements &&
              state.siaBadgeNumber.isNotEmpty &&
              state.siaBadgeExpiryDate != null &&
              state.siaLicenseFrontPhoto != null;
        }

        return baseRequirements;

      case StaffProfileSection.workEmployment:
        return state.cvDocument != null &&
            state.preferredWorkArea.isNotEmpty &&
            state.hasReadHealthSafetyPolicy &&
            state.hasReadComplaintsPolicy &&
            state.hasReadQualityPolicy &&
            state.declarationDocument != null &&
            state.healthQuestionnaireDocument != null;
    }
  }

  // Reset state to initial values
  void resetState() {
    state = UpdateStaffInformationState();
  }
}

final updateStaffInformationProvider = StateNotifierProvider<
  UpdateStaffInformationNotifier,
  UpdateStaffInformationState
>(
  (ref) => UpdateStaffInformationNotifier(
    appService: ref.read(appServiceProvider),
    ref: ref,
  ),
);
