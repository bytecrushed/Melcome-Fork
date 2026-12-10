// ====================================================================
// UPDATED STATE FILE
// ====================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

enum StaffProfileSection { personalInfo, licenseId, workEmployment }

enum DriveStatus { drivesWithVehicle, drivesWithoutVehicle, noDriving }

enum EmploymentCircumstance {
  firstJobSinceApril('1st job since 6th April'),
  onlyJob('This will be my only job'),
  hasAnotherJob('I have another job');

  const EmploymentCircumstance(this.label);

  final String label;
}

class UpdateStaffInformationState {
  // Status and errors
  final AsyncStatus status;
  final Failure? failure;

  // Personal Information Section
  final String fullName;
  final String preferredName;
  final DateTime? dateOfBirth;
  final String address;
  final String phoneNumber;
  final String emergencyContactName;
  final String emergencyContactNumber;
  final String relationToEmergencyContact;
  final File? nationalInsuranceDoc;
  final String utrNumber;
  final String niNumber;
  final File? profilePicture;

  // License & Identification Section
  final String siaBadgeNumber;
  final DateTime? siaBadgeExpiryDate;
  final File? siaLicenseFrontPhoto;
  final File? idDocument; // Driving License or Passport
  final File? rightToWorkDocument;
  final File? britishIdDocument; // CHANGED: Single file instead of List<File>
  final String shareCode;

  // Work, Employment & Compliance Section
  final File? cvDocument;
  final bool canConfirmWorkHistoryImmediately;
  final bool agreeToPerformCreditChecks;
  final DriveStatus driveStatus;
  final bool hasAnotherJob;
  final bool receivesPaymentsFromPension;
  final EmploymentCircumstance employmentCircumstance;
  final String preferredWorkArea;
  final bool hasReadHealthSafetyPolicy;
  final bool hasReadComplaintsPolicy;
  final bool hasReadQualityPolicy;
  final bool hasSiaLicense; // Controls whether SIA fields are required
  final File? declarationDocument; // Staff Declaration of Confidentiality
  final File?
  healthQuestionnaireDocument; // MS Pre-employment Health Questionnaire

  UpdateStaffInformationState({
    this.status = AsyncStatus.initial,
    this.failure,

    // Personal Information
    this.fullName = '',
    this.preferredName = '',
    this.dateOfBirth,
    this.address = '',
    this.phoneNumber = '',
    this.emergencyContactName = '',
    this.emergencyContactNumber = '',
    this.relationToEmergencyContact = '',
    this.nationalInsuranceDoc,
    this.utrNumber = '',
    this.niNumber = '',
    this.profilePicture,

    // License & Identification
    this.siaBadgeNumber = '',
    this.siaBadgeExpiryDate,
    this.siaLicenseFrontPhoto,
    this.idDocument,
    this.rightToWorkDocument,
    this.britishIdDocument, // CHANGED: Single file
    this.shareCode = '',

    // Work, Employment & Compliance
    this.cvDocument,
    this.canConfirmWorkHistoryImmediately = false,
    this.agreeToPerformCreditChecks = false,
    this.driveStatus = DriveStatus.noDriving,
    this.hasAnotherJob = false,
    this.receivesPaymentsFromPension = false,
    this.employmentCircumstance = EmploymentCircumstance.hasAnotherJob,
    this.preferredWorkArea = '',
    this.hasReadHealthSafetyPolicy = false,
    this.hasReadComplaintsPolicy = false,
    this.hasReadQualityPolicy = false,
    this.hasSiaLicense = false, // Default to false (No/Steward)
    this.declarationDocument,
    this.healthQuestionnaireDocument,
  });

  UpdateStaffInformationState copyWith({
    // Status and errors
    AsyncStatus? status,
    ValueGetter<Failure?>? failure,

    // Personal Information
    String? email,
    String? fullName,
    String? preferredName,
    DateTime? dateOfBirth,
    bool clearDateOfBirth = false,
    String? address,
    String? phoneNumber,
    String? emergencyContactName,
    String? emergencyContactNumber,
    String? relationToEmergencyContact,
    File? nationalInsuranceDoc,
    bool clearNationalInsuranceDoc = false,
    String? utrNumber,
    String? niNumber,
    File? profilePicture,
    bool clearProfilePicture = false,

    // License & Identification
    String? siaBadgeNumber,
    DateTime? siaBadgeExpiryDate,
    bool clearSiaBadgeExpiryDate = false,
    File? siaLicenseFrontPhoto,
    bool clearSiaLicenseFrontPhoto = false,
    File? idDocument,
    bool clearIdDocument = false,
    File? rightToWorkDocument,
    bool clearRightToWorkDocument = false,
    File? britishIdDocument, // CHANGED: Single file
    bool clearBritishIdDocument = false,
    String? shareCode,

    // Work, Employment & Compliance
    File? cvDocument,
    bool clearCvDocument = false,
    bool? canConfirmWorkHistoryImmediately,
    bool? agreeToPerformCreditChecks,
    DriveStatus? driveStatus,
    bool? hasAnotherJob,
    bool? receivesPaymentsFromPension,
    EmploymentCircumstance? employmentCircumstance,
    String? preferredWorkArea,
    bool? hasReadHealthSafetyPolicy,
    bool? hasReadComplaintsPolicy,
    bool? hasReadQualityPolicy,
    bool? hasSiaLicense,
    File? declarationDocument,
    bool clearDeclarationDocument = false,
    File? healthQuestionnaireDocument,
    bool clearHealthQuestionnaireDocument = false,
  }) {
    return UpdateStaffInformationState(
      status: status ?? this.status,
      failure: failure != null ? failure() : this.failure,

      // Personal Information
      fullName: fullName ?? this.fullName,
      preferredName: preferredName ?? this.preferredName,
      dateOfBirth: clearDateOfBirth ? null : dateOfBirth ?? this.dateOfBirth,
      address: address ?? this.address,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      niNumber: niNumber ?? this.niNumber,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactNumber:
          emergencyContactNumber ?? this.emergencyContactNumber,
      relationToEmergencyContact:
          relationToEmergencyContact ?? this.relationToEmergencyContact,
      nationalInsuranceDoc:
          clearNationalInsuranceDoc
              ? null
              : nationalInsuranceDoc ?? this.nationalInsuranceDoc,
      utrNumber: utrNumber ?? this.utrNumber,
      profilePicture:
          clearProfilePicture ? null : profilePicture ?? this.profilePicture,

      // License & Identification
      siaBadgeNumber: siaBadgeNumber ?? this.siaBadgeNumber,
      siaBadgeExpiryDate:
          clearSiaBadgeExpiryDate
              ? null
              : siaBadgeExpiryDate ?? this.siaBadgeExpiryDate,
      siaLicenseFrontPhoto:
          clearSiaLicenseFrontPhoto
              ? null
              : siaLicenseFrontPhoto ?? this.siaLicenseFrontPhoto,
      idDocument: clearIdDocument ? null : idDocument ?? this.idDocument,
      rightToWorkDocument:
          clearRightToWorkDocument
              ? null
              : rightToWorkDocument ?? this.rightToWorkDocument,
      britishIdDocument:
          clearBritishIdDocument
              ? null
              : britishIdDocument ?? this.britishIdDocument, // CHANGED
      shareCode: shareCode ?? this.shareCode,

      // Work, Employment & Compliance
      cvDocument: clearCvDocument ? null : cvDocument ?? this.cvDocument,
      canConfirmWorkHistoryImmediately:
          canConfirmWorkHistoryImmediately ??
          this.canConfirmWorkHistoryImmediately,
      agreeToPerformCreditChecks:
          agreeToPerformCreditChecks ?? this.agreeToPerformCreditChecks,
      driveStatus: driveStatus ?? this.driveStatus,
      hasAnotherJob: hasAnotherJob ?? this.hasAnotherJob,
      receivesPaymentsFromPension:
          receivesPaymentsFromPension ?? this.receivesPaymentsFromPension,
      employmentCircumstance:
          employmentCircumstance ?? this.employmentCircumstance,
      preferredWorkArea: preferredWorkArea ?? this.preferredWorkArea,
      hasReadHealthSafetyPolicy:
          hasReadHealthSafetyPolicy ?? this.hasReadHealthSafetyPolicy,
      hasReadComplaintsPolicy:
          hasReadComplaintsPolicy ?? this.hasReadComplaintsPolicy,
      hasReadQualityPolicy: hasReadQualityPolicy ?? this.hasReadQualityPolicy,
      hasSiaLicense: hasSiaLicense ?? this.hasSiaLicense,
      declarationDocument:
          clearDeclarationDocument
              ? null
              : declarationDocument ?? this.declarationDocument,
      healthQuestionnaireDocument:
          clearHealthQuestionnaireDocument
              ? null
              : healthQuestionnaireDocument ?? this.healthQuestionnaireDocument,
    );
  }
}
