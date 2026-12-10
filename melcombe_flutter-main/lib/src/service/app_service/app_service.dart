import 'dart:io';

import 'package:dartz/dartz.dart' hide OpenFile;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/all_admin_shift_model.dart';
import 'package:melcombe/src/models/attendance_model.dart';
import 'package:melcombe/src/models/incidence_card_model.dart';
import 'package:melcombe/src/models/incidence_detail_model.dart';
import 'package:melcombe/src/models/login.dart';
import 'package:melcombe/src/models/notification_model.dart';
import 'package:melcombe/src/models/place.dart';
import 'package:melcombe/src/models/post_code_check_model.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/models/staff_assigned_model.dart';
import 'package:melcombe/src/models/staff_schedule.dart';
import 'package:melcombe/src/models/staff_shift_detail_model.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/service/api/dio/dio_service.dart';
import 'package:melcombe/src/service/api/dio/i_dio_service.dart';
import 'package:melcombe/src/service/api/misc/api_call_mixin.dart';
import 'package:melcombe/src/service/app_service/app_endpoints.dart';
import 'package:melcombe/src/utils/file_utils.dart';
import 'package:path_provider/path_provider.dart';

final appServiceProvider = Provider<AppService>(
  (ref) => AppService(dioService: ref.read(dioServiceProviderImpl)),
);

class Failure {
  final String message;
  final int? statusCode;
  final Exception? exception;
  final StackTrace? stackTrace;
  Failure({
    required this.message,
    this.statusCode,
    this.exception,
    this.stackTrace,
  });
}

typedef Result<T> = Future<Either<Failure, T>>;

class AppService with ApiCallMixin {
  final IDioService dioService;
  AppService({required this.dioService});

  Map<String, String> getHeader(String token, {String? contentType}) {
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': contentType ?? 'application/json',
    };
  }

  Result<LoginModel> login({
    required String email,
    required String password,
    required String fcmToken,
    required String platform,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.login,
        method: HttpMethod.post,
        data: {
          'identifier': email,
          'password': password,
          'user_token': fcmToken,
          'user_os': platform,
        },
      ),
    );
    return response.fold((failure) => Left(failure), (data) {
      final loginModel = LoginModel.fromMap(data);
      return Right(loginModel);
    });
  }

  Result<void> register({required String email}) async {
    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.signup,
        method: HttpMethod.post,
        data: {'email': email},
      ),
    );
  }

  Result<void> resetPassword({required String email}) async {
    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.resetPassword,
        method: HttpMethod.post,
        data: {'email': email},
      ),
    );
  }

  Result<ShiftModel> createShift({
    required String placeName,
    required String address,
    required String postcode,
    String? picture,
    required String company,
    required double latitude,
    required double longitude,
    required String date,
    required String startTime,
    required String endTime,
    required int createdBy,
    required bool isRecurring,
    required String description,
    required bool faceValidation,
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.createShifts,
        method: HttpMethod.post,
        data: {
          'place_name': placeName,
          'address': address,
          'postcode': postcode,
          'picture': picture,
          'company': company,
          'latitude': latitude.toString(),
          'longitude': longitude.toString(),
          'date': date,
          'start': startTime,
          'end': endTime,
          'created_by': createdBy,
          'is_recurring': isRecurring,
          'description': description,
          'face_validation': faceValidation,
        },
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final shift = ShiftModel.fromJson(data);
        return Right(shift);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<StaffSchedule> fetchStaffSchedule({
    required String token,
    required int staffId,
    required String weekStart,
    required String weekEnd,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAllShiftForAWeek(
          weekStart,
          weekEnd,
          staffId.toString(),
        ),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final schedule = StaffSchedule.fromJson(data);
        return Right(schedule);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<void> assignShift({
    required int shiftId,
    required List<int> staffIds,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.assignShift,
      method: HttpMethod.post,
      data: {'shift_id': shiftId, 'staff_ids': staffIds},
      headers: getHeader(token),
    ),
  );

  Result<void> unassignShift({
    required int shiftId,
    required int staffId,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.unassignShift(shiftId, staffId),
      method: HttpMethod.patch,
      headers: getHeader(token),
    ),
  );

  Result<AllAdminShiftModel> fetchAllAdminShifts({
    required String token,
    required String date,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint:
            '${AppEndpoints.fetchAllAdminShifts}?shift_date=$date&page=$page&limit=$limit',
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final paginatedShifts = AllAdminShiftModel.fromJson(data);
        return Right(paginatedShifts);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<StaffAssignedShiftModel> fetchAllAssignedShifts({
    required String token,
    required String shiftdate,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAllAssignedShifts(shiftdate, page: page, limit: limit),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure),
     (data) {
      final shiftList = StaffAssignedShiftModel.fromJson(data);
      return Right(shiftList);
    });
  }

  Result<StaffShiftDetailModel> fetchShiftDetail({
    required String token,
    required int shiftId,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchShiftDetail(shiftId),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final shiftDetail = StaffShiftDetailModel.fromJson(data);
        return Right(shiftDetail);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<StaffShiftDetailModel> fetchAdminShiftDetail({
    required String token,
    required int shiftId,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAdminShiftDetail(shiftId),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final shiftDetail = StaffShiftDetailModel.fromJson(data);
        return Right(shiftDetail);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<void> cancelShift({
    required int shiftId,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.cancelShift(shiftId),
      method: HttpMethod.patch,
      headers: getHeader(token),
    ),
  );

  Result<StaffShiftDetailModel> fetchAssignedShiftDetail({
    required String token,
    required int shiftId,
    required int assignmentId,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAssignedShiftDetail(shiftId, assignmentId),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final shiftDetail = StaffShiftDetailModel.fromJson(data);
        return Right(shiftDetail);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<PaginatedStaffModel> fetchStaffToAssignShift({
    required int shiftId,
    required String token,
    int page = 1,
    int limit = 10,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchStaffToAssignShift(shiftId.toString()),
        method: HttpMethod.get,
        queryParameters: {"page": page, "page_size": limit},
        headers: getHeader(token),
      ),
    );
    return response.fold(
      (failure) => Left(failure),
      (data) => Right(PaginatedStaffModel.fromJson(data)),
    );
  }

  Result<void> updateShift({
    required int shiftId,
    required String startTime,
    required String endTime,
    required String description,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.updateShifts(shiftId),
      method: HttpMethod.put,
      headers: getHeader(token),
      data: {'start': startTime, 'end': endTime, 'description': description},
    ),
  );

  Result<PostCodeCheckModel> checkPostCode({required String postCode}) async {
    final response = await call(
      computation: dioService.request(
        endpoint: "https://api.postcodes.io/postcodes/$postCode",
        method: HttpMethod.get,
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final postCodeCheckModel = PostCodeCheckModel.fromJson(data);
        return Right(postCodeCheckModel);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<List<ShiftModel>> fetchMyShifts({
    required String token,
    required String shiftDate,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchMyShifts(shiftDate),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final shiftList =
            data.map((item) => ShiftModel.fromJson(item)).toList();
        return Right(shiftList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<void> respondToShift({
    required int assignmentId,
    required String response,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.respondToShift(assignmentId),
      method: HttpMethod.patch,
      data: {'response': response},
      headers: getHeader(token),
    ),
  );

  Result<void> clockInOut({
    required int assignId,
    required int userId,
    required double latitude,
    required double longitude,
    required String token,
    required bool isClockIn,
    String? photoPath,
  }) async {
    final dynamic data;

    if (isClockIn) {
      data = FormData.fromMap({
        "assign_id": assignId,
        "user_id": userId,
        "guard_lat": kDebugMode ? 51.503541 : latitude,
        "guard_lon": kDebugMode ? -0.12767 : longitude,
        if (photoPath != null && photoPath.isNotEmpty)
          "face": await MultipartFile.fromFile(photoPath),
      });
    } else {
      data = {
        "assign_id": assignId,
        "user_id": userId,
        "guard_lat": kDebugMode ? 51.503541 : latitude,
        "guard_lon": kDebugMode ? -0.12767 : longitude,
      };
    }

    return call(
      computation: dioService.request(
        endpoint: isClockIn ? AppEndpoints.clockIn : AppEndpoints.clockOut,
        method: HttpMethod.post,
        data: data,
        headers: getHeader(token),
      ),
    );
  }

  Result<List<AttendanceModel>> fetchAllStaffAttendance({
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAttendance,
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final attendanceList =
            data.map((item) => AttendanceModel.fromJson(item)).toList();
        return Right(attendanceList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<PaginatedPlaceModel> fetchAllLocations({
    required int page,
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.location(page: page),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        return Right(PaginatedPlaceModel.fromJson(data));
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<NotificationModel> fetchNotifications({
    required String token,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchNotifications(page: page, limit: limit),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final notificationModel = NotificationModel.fromJson(data);
        return Right(notificationModel);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<void> markNotificationAsRead({
    required int notificationId,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.markNotificationAsRead(notificationId),
      method: HttpMethod.patch,
      headers: getHeader(token),
    ),
  );

  Result<void> createLocation({
    required String placeName,
    required String address,
    required String postcode,
    required String company,
    required double latitude,
    required double longitude,
    required String token,
    String? picture,
  }) async {
    final dynamic data;

    if (picture != null && picture.isNotEmpty) {
      data = FormData.fromMap({
        'place_name': placeName,
        'address': address,
        'postcode': postcode,
        'company': company,
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
        'picture': await MultipartFile.fromFile(picture),
      });
    } else {
      data = {
        'place_name': placeName,
        'address': address,
        'postcode': postcode,
        'company': company,
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      };
    }

    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.location(),
        method: HttpMethod.post,
        data: data,
        headers: getHeader(token),
      ),
    );
  }

  Result<void> editLocation({
    required int placeId,
    required String placeName,
    required String address,
    required String postcode,
    required String company,
    required double latitude,
    required double longitude,
    required String token,
    String? picture,
  }) async {
    final data = FormData.fromMap({
      'place_name': placeName,
      'address': address,
      'postcode': postcode,
      'company': company,
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      if (picture != null && picture.isNotEmpty)
        'picture': await MultipartFile.fromFile(picture),
    });

    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.editLocation(placeId),
        method: HttpMethod.put,
        data: data,
        headers: getHeader(token),
      ),
    );
  }

  Result<void> deleteLocation({
    required int placeId,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.deleteLocation(placeId),
      method: HttpMethod.delete,
      headers: getHeader(token),
    ),
  );

  Result<void> changePassword({
    required int staffID,
    required String newPassword,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.changePassword(staffID),
      method: HttpMethod.put,
      data: {'password': newPassword},
      headers: getHeader(token),
    ),
  );

  Result<void> updateProfile({
    required int staffID,
    required String? badgePic,
    required String? profilePic,
    required String cv,
    required String address,
    required String historyConfirmed,
    required String niUtr,
    required String identity,
    required String rightWork,
    required String britShareId,
    required String ni,
    required String drivingStatus,
    required String workPreference,
    required bool qualityPolicy,
    required bool hasOtherJob,
    required String emergencyContact,
    required String emergencyNumber,
    required String preferedName,
    required bool hSPolicy,
    required bool complaintsPolicy,
    required String dob,
    required bool pensionPayment,
    required String fullName,
    required String relationshipWitCntat,
    required bool creditCheck,
    required String badge,
    required String phone,
    required String utr,
    required String jobCircumstance,
    required String shareCode,
    required String badgeExp,
    required String token,
    required String licenseType,
    required String declaration,
    required String healthQuestionaire,
  }) async {
    final formData = FormData.fromMap({
      if (profilePic != null)
        'profile_pic': await MultipartFile.fromFile(profilePic),
      'cv': await MultipartFile.fromFile(cv),
      'address': address,
      'history_confirmed': historyConfirmed,
      'ni_utr': await MultipartFile.fromFile(niUtr),
      'identity': await MultipartFile.fromFile(identity),
      'right_work': await MultipartFile.fromFile(rightWork),
      if (britShareId.isNotEmpty)
        'brit_share_id': await MultipartFile.fromFile(britShareId),
      'ni': ni,
      'driving_status': drivingStatus,
      'work_preference': workPreference,
      'quality_policy': qualityPolicy,
      'has_other_job': hasOtherJob,
      'emergency_contact': emergencyContact,
      'emergency_number': emergencyNumber,
      'prefered_name': preferedName,
      'h_s_policy': hSPolicy,
      'complaints_policy': complaintsPolicy,
      'dob': dob,
      'pension_payment': pensionPayment,
      'full_name': fullName,
      'relationship_wit_cntat': relationshipWitCntat,
      'credit_check': creditCheck,
      'phone': phone,
      'utr': utr,
      'job_circumstance': jobCircumstance,
      'share_code': shareCode,
      'license_type': licenseType,
      "complaints_policiy_doc": true,
      "environmental_policy": true,
      "data_protection_policy": true,
      "quality_policy_doc": true,
      "health_safety_policy": true,
      'declaration': await MultipartFile.fromFile(declaration),
      'health_questionaire': await MultipartFile.fromFile(healthQuestionaire),
    });
    if (licenseType == "sia") {
      formData.fields.add(MapEntry('badge', badge));
      formData.fields.add(MapEntry('badge_exp', badgeExp));
      formData.files.add(
        MapEntry('badge_pic', MultipartFile.fromFileSync(badgePic!)),
      );
    }
    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.updateProfile(staffID),
        method: HttpMethod.put,
        data: formData,
        headers: getHeader(token),
      ),
    );
  }

  /// Update only specific fields of the profile (partial update)
  Result<void> updateProfilePartial({
    required int staffID,
    required String token,
    required String licenseType,
    // Make all fields optional for partial updates
    String? badgePic,
    String? profilePic,
    String? cv,
    String? address,
    String? historyConfirmed,
    String? niUtr,
    String? identity,
    String? rightWork,
    String? britShareId,
    String? ni,
    String? drivingStatus,
    String? workPreference,
    bool? qualityPolicy,
    bool? hasOtherJob,
    String? emergencyContact,
    String? emergencyNumber,
    String? preferedName,
    bool? hSPolicy,
    bool? complaintsPolicy,
    String? dob,
    bool? pensionPayment,
    String? fullName,
    String? relationshipWitCntat,
    bool? creditCheck,
    String? badge,
    String? phone,
    String? utr,
    String? jobCircumstance,
    String? shareCode,
    String? badgeExp,
    String? declaration,
    String? healthQuestionaire,
  }) async {
    final formData = FormData();

    // Only add fields that are provided (not null)
    if (profilePic != null) {
      formData.files.add(
        MapEntry('profile_pic', await MultipartFile.fromFile(profilePic)),
      );
    }

    if (cv != null) {
      formData.files.add(MapEntry('cv', await MultipartFile.fromFile(cv)));
    }

    if (address != null) {
      formData.fields.add(MapEntry('address', address));
    }

    if (historyConfirmed != null) {
      formData.fields.add(MapEntry('history_confirmed', historyConfirmed));
    }

    if (niUtr != null) {
      formData.files.add(
        MapEntry('ni_utr', await MultipartFile.fromFile(niUtr)),
      );
    }

    if (identity != null) {
      formData.files.add(
        MapEntry('identity', await MultipartFile.fromFile(identity)),
      );
    }

    if (rightWork != null) {
      formData.files.add(
        MapEntry('right_work', await MultipartFile.fromFile(rightWork)),
      );
    }

    if (britShareId != null) {
      formData.files.add(
        MapEntry('brit_share_id', await MultipartFile.fromFile(britShareId)),
      );
    }

    if (ni != null) {
      formData.fields.add(MapEntry('ni', ni));
    }

    if (drivingStatus != null) {
      formData.fields.add(MapEntry('driving_status', drivingStatus));
    }

    if (workPreference != null) {
      formData.fields.add(MapEntry('work_preference', workPreference));
    }

    if (qualityPolicy != null) {
      formData.fields.add(MapEntry('quality_policy', qualityPolicy.toString()));
    }

    if (hasOtherJob != null) {
      formData.fields.add(MapEntry('has_other_job', hasOtherJob.toString()));
    }

    if (emergencyContact != null) {
      formData.fields.add(MapEntry('emergency_contact', emergencyContact));
    }

    if (emergencyNumber != null) {
      formData.fields.add(MapEntry('emergency_number', emergencyNumber));
    }

    if (preferedName != null) {
      formData.fields.add(MapEntry('prefered_name', preferedName));
    }

    if (hSPolicy != null) {
      formData.fields.add(MapEntry('h_s_policy', hSPolicy.toString()));
    }

    if (complaintsPolicy != null) {
      formData.fields.add(
        MapEntry('complaints_policy', complaintsPolicy.toString()),
      );
    }

    if (dob != null) {
      formData.fields.add(MapEntry('dob', dob));
    }

    if (pensionPayment != null) {
      formData.fields.add(
        MapEntry('pension_payment', pensionPayment.toString()),
      );
    }

    if (fullName != null) {
      formData.fields.add(MapEntry('full_name', fullName));
    }

    if (relationshipWitCntat != null) {
      formData.fields.add(
        MapEntry('relationship_wit_cntat', relationshipWitCntat),
      );
    }

    if (creditCheck != null) {
      formData.fields.add(MapEntry('credit_check', creditCheck.toString()));
    }

    if (phone != null) {
      formData.fields.add(MapEntry('phone', phone));
    }

    if (utr != null) {
      formData.fields.add(MapEntry('utr', utr));
    }

    if (jobCircumstance != null) {
      formData.fields.add(MapEntry('job_circumstance', jobCircumstance));
    }

    if (shareCode != null) {
      formData.fields.add(MapEntry('share_code', shareCode));
    }

    // Add license type (required)
    formData.fields.add(MapEntry('license_type', licenseType));

    if (declaration != null) {
      formData.files.add(
        MapEntry('declaration', await MultipartFile.fromFile(declaration)),
      );
    }

    if (healthQuestionaire != null) {
      formData.files.add(
        MapEntry(
          'health_questionaire',
          await MultipartFile.fromFile(healthQuestionaire),
        ),
      );
    }

    // SIA-specific fields
    if (licenseType == "sia") {
      if (badge != null) {
        formData.fields.add(MapEntry('badge', badge));
      }

      if (badgeExp != null) {
        formData.fields.add(MapEntry('badge_exp', badgeExp));
      }

      if (badgePic != null) {
        formData.files.add(
          MapEntry('badge_pic', await MultipartFile.fromFile(badgePic)),
        );
      }
    }

    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.updateProfile(staffID),
        method: HttpMethod.put,
        data: formData,
        headers: getHeader(token),
      ),
    );
  }

  Result<FileDownloadResult> downloadFile({
    required int staffId,
    required String fileName,
    required String token,
    Function(int received, int total)? onProgress,
  }) async {
    final Dio dio = Dio();

    try {
      // Get the appropriate directory for saving files
      final Directory saveDir = await _getSaveDirectory();

      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final String downloadUrl = AppEndpoints.downloadFile(
        fileName: fileName,
        staffId: staffId,
      );

      debugPrint('🔗 Download URL: $downloadUrl');

      // First, make a HEAD request to get the Content-Type without downloading
      String? detectedExtension;
      try {
        final headResponse = await dio.head(
          downloadUrl,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );

        final contentDisposition = headResponse.headers.value(
          'content-disposition',
        );
        if (contentDisposition != null) {
          final actualFileName = _getFileNameFromContentDisposition(
            contentDisposition,
          );
          if (actualFileName != null && actualFileName.contains('.')) {
            detectedExtension = actualFileName.substring(
              actualFileName.lastIndexOf('.'),
            );
            debugPrint(
              '📄 Extension from Content-Disposition: $detectedExtension',
            );
          }
        }

        if (detectedExtension == null) {
          final contentType = headResponse.headers.value('content-type');
          detectedExtension = _getExtensionFromContentType(contentType);
          if (detectedExtension != null && detectedExtension.isNotEmpty) {
            debugPrint('📄 Extension from Content-Type: $detectedExtension');
          }
        }
      } catch (e) {
        debugPrint('⚠️ Could not get headers via HEAD request: $e');
      }

      final String cleanFileName = _cleanFileName(fileName, detectedExtension);
      final String filePath = '${saveDir.path}/$cleanFileName';

      // Check if file already exists to avoid re-downloading
      final File existingFile = File(filePath);
      if (await existingFile.exists()) {
        debugPrint('📁 File already exists at: $filePath');
        return Right(
          FileDownloadResult(
            filePath: filePath,
            message: 'File already exists',
          ),
        );
      }

      // Download the file
      final response = await dio.download(
        downloadUrl,
        filePath,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/octet-stream',
          },
          receiveTimeout: const Duration(minutes: 5),
        ),
        onReceiveProgress:
            onProgress ??
            (receivedBytes, totalBytes) {
              if (totalBytes != -1) {
                final progress = (receivedBytes / totalBytes * 100)
                    .toStringAsFixed(1);
                debugPrint(
                  "📥 Download progress: $progress% ($receivedBytes/$totalBytes bytes)",
                );
              }
            },
      );

      if (detectedExtension == null || detectedExtension.isEmpty) {
        final contentDisposition = response.headers.value(
          'content-disposition',
        );
        if (contentDisposition != null) {
          final actualFileName = _getFileNameFromContentDisposition(
            contentDisposition,
          );
          if (actualFileName != null && actualFileName.contains('.')) {
            final newExtension = actualFileName.substring(
              actualFileName.lastIndexOf('.'),
            );

            // Rename file with correct extension
            final newFilePath = filePath.replaceAll(
              RegExp(r'_\d+$'),
              '_${DateTime.now().millisecondsSinceEpoch}$newExtension',
            );
            await File(filePath).rename(newFilePath);
            debugPrint('📄 Renamed file with extension: $newExtension');

            return Right(
              FileDownloadResult(
                filePath: newFilePath,
                message: 'File downloaded successfully',
              ),
            );
          }
        }

        final contentType = response.headers.value('content-type');
        final newExtension = _getExtensionFromContentType(contentType);
        if (newExtension != null && newExtension.isNotEmpty) {
          // Rename file with correct extension
          final newFilePath = filePath + newExtension;
          await File(filePath).rename(newFilePath);
          debugPrint('📄 Added extension from Content-Type: $newExtension');

          return Right(
            FileDownloadResult(
              filePath: newFilePath,
              message: 'File downloaded successfully',
            ),
          );
        }
      }

      // Verify the file was downloaded successfully
      final File downloadedFile = File(filePath);
      if (await downloadedFile.exists()) {
        final fileSize = await downloadedFile.length();
        debugPrint("✅ File downloaded successfully!");
        debugPrint("📁 Location: $filePath");
        debugPrint("📊 Size: ${FileUtils.formatFileSize(fileSize)}");

        return Right(
          FileDownloadResult(
            filePath: filePath,
            message: 'File downloaded successfully',
          ),
        );
      } else {
        return Left(
          Failure(message: 'Downloaded file not found at path: $filePath'),
        );
      }
    } on DioException catch (e) {
      final errorMessage = _handleDioError(e);
      debugPrint("❌ Download error: $errorMessage");
      return Left(Failure(message: errorMessage));
    } catch (e, stackTrace) {
      debugPrint("❌ Unexpected error: $e");
      debugPrint('Stack trace: $stackTrace');
      return Left(Failure(message: 'Unexpected error: ${e.toString()}'));
    }
  }

  /// Get the appropriate directory for saving files based on platform
  Future<Directory> _getSaveDirectory() async {
    if (Platform.isIOS) {
      return await getApplicationDocumentsDirectory();
    } else if (Platform.isAndroid) {
      try {
        final directory = await getDownloadsDirectory();
        if (directory != null) {
          return directory;
        }
      } catch (e) {
        debugPrint('Could not access Downloads directory: $e');
      }
      return await getApplicationDocumentsDirectory();
    } else {
      return await getApplicationDocumentsDirectory();
    }
  }

  String _cleanFileName(String fileName, String? extension) {
    final cleanedName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');

    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final ext = extension ?? '';

    return '${cleanedName}_$timestamp$ext';
  }

  /// Get file extension from Content-Type header
  String? _getExtensionFromContentType(String? contentType) {
    if (contentType == null) return null;

    final mimeType = contentType.split(';').first.trim().toLowerCase();

    final mimeTypeMap = {
      // Documents
      'application/pdf': '.pdf',
      'application/msword': '.doc',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
          '.docx',
      'application/vnd.ms-excel': '.xls',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':
          '.xlsx',
      'application/vnd.ms-powerpoint': '.ppt',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation':
          '.pptx',
      'text/plain': '.txt',
      'text/csv': '.csv',
      'application/rtf': '.rtf',

      // Images
      'image/jpeg': '.jpg',
      'image/png': '.png',
      'image/gif': '.gif',
      'image/bmp': '.bmp',
      'image/webp': '.webp',
      'image/svg+xml': '.svg',
      'image/tiff': '.tiff',

      // Archives
      'application/zip': '.zip',
      'application/x-rar-compressed': '.rar',
      'application/x-7z-compressed': '.7z',
      'application/gzip': '.gz',
      'application/x-tar': '.tar',

      // Audio
      'audio/mpeg': '.mp3',
      'audio/wav': '.wav',
      'audio/ogg': '.ogg',
      'audio/mp4': '.m4a',

      // Video
      'video/mp4': '.mp4',
      'video/mpeg': '.mpeg',
      'video/quicktime': '.mov',
      'video/x-msvideo': '.avi',
      'video/x-matroska': '.mkv',

      // Other
      'application/json': '.json',
      'application/xml': '.xml',
      'text/html': '.html',
      'text/css': '.css',
      'application/javascript': '.js',
    };

    return mimeTypeMap[mimeType];
  }

  /// Extract filename from Content-Disposition header
  String? _getFileNameFromContentDisposition(String? contentDisposition) {
    if (contentDisposition == null) return null;

    final filenameStarRegex = RegExp(
      r"filename\*=(?:UTF-8'')?([^;\r\n]+)",
      caseSensitive: false,
    );
    final filenameStarMatch = filenameStarRegex.firstMatch(contentDisposition);

    if (filenameStarMatch != null && filenameStarMatch.group(1) != null) {
      try {
        final encodedName = filenameStarMatch.group(1)!;
        return Uri.decodeComponent(encodedName);
      } catch (e) {
        debugPrint('Error decoding filename*: $e');
      }
    }

    final filenameRegex = RegExp(r'filename=([^;\r\n]+)', caseSensitive: false);
    final filenameMatch = filenameRegex.firstMatch(contentDisposition);

    if (filenameMatch != null && filenameMatch.group(1) != null) {
      var filename = filenameMatch.group(1)!.trim();
      if ((filename.startsWith('"') && filename.endsWith('"')) ||
          (filename.startsWith("'") && filename.endsWith("'"))) {
        filename = filename.substring(1, filename.length - 1);
      }
      return filename.trim();
    }

    return null;
  }

  String _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timeout. Please check your internet connection.';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode == 401) {
          return 'Authentication failed. Please login again.';
        } else if (statusCode == 403) {
          return 'Access forbidden. You do not have permission to download this file.';
        } else if (statusCode == 404) {
          return 'File not found on server.';
        } else if (statusCode! >= 500) {
          return 'Server error. Please try again later.';
        } else {
          return 'Server returned error: $statusCode';
        }
      case DioExceptionType.cancel:
        return 'Download cancelled.';
      case DioExceptionType.unknown:
        if (e.error is SocketException) {
          return 'Network error. Please check your internet connection.';
        }
        return 'Unknown error: ${e.message}';
      case DioExceptionType.badCertificate:
        return 'Security certificate error.';
      case DioExceptionType.connectionError:
        return 'Connection error. Please check your internet connection.';
    }
  }

  Result<void> reportIncidence({
    required int shiftId,
    required String details,
    required String subject,
    required String filePath,
    required String token,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
      'details': details,
      'subjet': subject,
    });

    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.reportIncidence(shiftId),
        method: HttpMethod.post,
        data: formData,
        headers: getHeader(token, contentType: 'multipart/form-data'),
      ),
    );
  }

  Result<void> uploadBankDetails({
    required String accountName,
    required String accountNumber,
    required String sortCode,
    required String bankName,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.uploadBankDetails,
      method: HttpMethod.post,
      data: {
        'acc_name': accountName,
        'acc_num': accountNumber,
        'sort_code': sortCode,
        'bank': bankName,
      },
      headers: getHeader(token),
    ),
  );

  Result<void> sendDocument({
    required String doc,
    required String subject,
    required String token,
  }) async {
    final formData = FormData.fromMap({
      'doc': await MultipartFile.fromFile(doc),
      'subject': subject,
    });

    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.sendDoc,
        method: HttpMethod.post,
        data: formData,
        headers: getHeader(token, contentType: 'multipart/form-data'),
      ),
    );
  }

  Result<void> sendMessage({
    required int receiverId,
    required String subject,
    required String body,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.messages,
      method: HttpMethod.post,
      data: {
        'receiver_id': receiverId.toString(),
        'subject': subject,
        'body': body,
      },
      headers: getHeader(token),
    ),
  );

  Result<void> confirmStaff({
    required int staffId,
    required String token,
  }) async => call(
    computation: dioService.request(
      endpoint: AppEndpoints.confirmStaff(staffId),
      method: HttpMethod.post,
      headers: getHeader(token),
    ),
  );

  Result<UserProfile> fetchUserProfile({
    required int staffId,
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchUserProfile(staffId),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final userProfile = UserProfile.fromJson(data);
        return Right(userProfile);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<List<StaffModel>> fetchPendingUsers({required String token}) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchPendingUsers,
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final staffList =
            data.map((item) => StaffModel.fromJson(item)).toList();
        return Right(staffList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<PaginatedStaffModel> fetchAllStaff({
    required String token,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAllStaff,
        method: HttpMethod.get,
        queryParameters: {"page": page},
        // data: {"page": page, "limit": limit},
        headers: getHeader(token),
      ),
    );
    return response.fold((failure) => Left(failure), (data) {
      final staffList = PaginatedStaffModel.fromJson(data);
      return Right(staffList);
    });
  }

  Result<PaginatedStaffModel> searchUsersByName({
    required String name,
    required String token,
    int page = 1,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchUsersByName(name, page: page),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        return Right(PaginatedStaffModel.fromJson(data));
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<List<StaffModel>> fetchInvitedStaff({required String token}) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchInvitedUsers,
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final staffList =
            data.map((item) => StaffModel.fromJson(item)).toList();
        return Right(staffList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  /// Fetch users by status (suspended, closed)
  Result<List<StaffModel>> fetchUsersByStatus({
    required String status,
    required String token,
  }) async {
    // Note: Assuming this returns a list similar to pending users
    // If it returns pagination, we should adapt to StaffsWithoutShiftAssignmentModel
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchUsersByStatus(status),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final staffList =
            data.map((item) => StaffModel.fromJson(item)).toList();
        return Right(staffList);
      } else if (data is Map<String, dynamic> && data.containsKey('items')) {
        // Fallback if it returns paginated structure but we just want items for now
        final items = data['items'] as List;
        final staffList =
            items.map((item) => StaffModel.fromJson(item)).toList();
        return Right(staffList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  /// Update user status (e.g., suspend or close)
  Result<void> updateStaffStatus({
    required int staffId,
    required String status, // 'suspended' or 'closed'
    required String reason,
    required String token,
  }) async {
    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.updateUserStatus(
          userId: staffId,
          status: status,
          reason: reason,
        ),
        method: HttpMethod.patch,
        headers: getHeader(token),
      ),
    );
  }

  Result<List<PlaceModel>> searchLocations({
    required String query,
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.searchLocations(query),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final places = data.map((item) => PlaceModel.fromJson(item)).toList();
        return Right(places);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<void> sendPayslip({
    required int staffId,
    required String filePath,
    required String fullName,
    required String token,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath),
      'full_name': fullName,
    });
    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.sendPaySlip(staffId),
        method: HttpMethod.post,
        data: formData,
        headers: getHeader(token),
      ),
    );
  }

  Result<List<ShiftModel>> fetchMyShiftsByDate({
    required String date,
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.meShiftsByDate(date),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final shiftList =
            data.map((item) => ShiftModel.fromJson(item)).toList();
        return Right(shiftList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<List<AttendanceModel>> fetchAttendanceByDate({
    required String date,
    required String token,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.fetchAttendanceByDate(date),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final attendanceList =
            data.map((item) => AttendanceModel.fromJson(item)).toList();
        return Right(attendanceList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<List<dynamic>> getAllInboxMessages({required String token}) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.allInbox,
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        return Right(data);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<int> getUnreadCount({required String token}) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.unreadCount,
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic> && data.containsKey('unread_count')) {
        return Right(data['unread_count'] as int);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<List<IncidenceCardModel>> fetchAllIncidencesByDate({
    required String token,
    required String date,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.getIncidenceByDate(date),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is List) {
        final incidenceList =
            data.map((item) => IncidenceCardModel.fromJson(item)).toList();
        return Right(incidenceList);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<IncidenceDetailModel> fetchIncidenceDetail({
    required String token,
    required int incidenceId,
  }) async {
    final response = await call(
      computation: dioService.request(
        endpoint: AppEndpoints.getIncidenceDetails(incidenceId),
        method: HttpMethod.get,
        headers: getHeader(token),
      ),
    );

    return response.fold((failure) => Left(failure), (data) {
      if (data is Map<String, dynamic>) {
        final incidenceDetail = IncidenceDetailModel.fromJson(data);
        return Right(incidenceDetail);
      } else {
        return Left(Failure(message: 'Unexpected data format'));
      }
    });
  }

  Result<void> verifyStaffInformation({
    required int staffID,
    required bool badgePic,
    required bool profilePic,
    required bool cv,
    required bool address,
    required bool historyConfirmed,
    required bool niUtr,
    required bool identity,
    required bool rightWork,
    required bool britShareId,
    required bool ni,
    required bool drivingStatus,
    required bool workPreference,
    //Todo
    required bool qualityPolicy,
    //Todo
    required bool hasOtherJob,
    required bool emergencyContact,
    required bool emergencyNumber,
    required bool preferedName,
    //Todo
    required bool hSPolicy,
    //Todo
    required bool complaintsPolicy,
    required bool dob,
    //Todo
    required bool pensionPayment,
    required bool fullName,
    required bool relationshipWitCntat,
    //Todo
    required bool creditCheck,
    required bool badge,
    required bool phone,
    required bool utr,
    required bool jobCircumstance,
    required bool shareCode,
    required bool badgeExp,
    required String token,
    required String licenseType,
    required String status,
    required String? subject,
    required String? message,
    required bool declaration,
    required bool healthQuestionaire,
  }) async {
    final data = {
      'badge_pic': badgePic,
      'profile_pic': profilePic,
      'cv': cv,
      'address': address,
      'history_confirmed': historyConfirmed,
      'ni_utr': niUtr,
      'identity': identity,
      'right_work': rightWork,
      'brit_share_id': britShareId,
      'ni': ni,
      'driving_status': drivingStatus,
      'work_preference': workPreference,
      'quality_policy': qualityPolicy,
      'has_other_job': hasOtherJob,
      'emergency_contact': emergencyContact,
      'emergency_number': emergencyNumber,
      'prefered_name': preferedName,
      'h_s_policy': hSPolicy,
      'complaints_policy': complaintsPolicy,
      'dob': dob,
      'pension_payment': pensionPayment,
      'full_name': fullName,
      'relationship_wit_cntat': relationshipWitCntat,
      'credit_check': creditCheck,
      'badge': badge,
      'phone': phone,
      'utr': utr,
      'job_circumstance': jobCircumstance,
      'share_code': shareCode,
      'badge_exp': badgeExp,
      'license_type': licenseType.toLowerCase(),
      'status': status,
      'subject': subject,
      'message': message,
      'declaration': declaration,
      'health_questionaire': healthQuestionaire,
    };

    if (licenseType != "sia") {
      data.remove('badge');
      data.remove('badge_exp');
      data.remove('badge_pic');
    }

    return call(
      computation: dioService.request(
        endpoint: AppEndpoints.verifyStaffInformation(staffID),
        method: HttpMethod.put,
        data: data,
        headers: getHeader(token),
      ),
    );
  }
}

/// Result class for download operation
class FileDownloadResult {
  final String filePath;
  final String message;

  FileDownloadResult({required this.filePath, required this.message});

  @override
  String toString() {
    return 'FileDownloadResult(filePath: $filePath, message: $message)';
  }
}
