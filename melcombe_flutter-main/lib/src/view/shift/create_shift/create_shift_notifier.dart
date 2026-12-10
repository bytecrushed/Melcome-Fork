import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:oktoast/oktoast.dart';

// Signup State class
class CreateShiftState {
  final AsyncStatus status;
  final AsyncStatus postCodeStatus;
  final String placeName;
  final String address;
  final String postCode;
  final double? latitude;
  final double? longitude;
  final String? picture;
  final String company;
  final String description;
  final bool isRecurring;
  final bool faceValidation;
  final Failure? errorMessage;
  final ShiftModel? createdShift;

  const CreateShiftState({
    this.status = AsyncStatus.initial,
    this.postCodeStatus = AsyncStatus.initial,
    this.placeName = '',
    this.address = '',
    this.postCode = '',
    this.picture,
    this.company = '',
    this.description = '',
    this.isRecurring = false,
    this.faceValidation = false,
    this.latitude,
    this.longitude,
    this.errorMessage,
    this.createdShift,
  });

  CreateShiftState copyWith({
    AsyncStatus? status,
    AsyncStatus? postCodeStatus,
    String? placeName,
    String? address,
    String? postCode,
    String? picture,
    String? company,
    String? description,
    bool? isRecurring,
    bool? faceValidation,
    double? latitude,
    double? longitude,
    Failure? errorMessage,
    ShiftModel? createdShift,
  }) {
    return CreateShiftState(
      status: status ?? this.status,
      postCodeStatus: postCodeStatus ?? this.postCodeStatus,
      placeName: placeName ?? this.placeName,
      address: address ?? this.address,
      postCode: postCode ?? this.postCode,
      picture: picture ?? this.picture,
      company: company ?? this.company,
      description: description ?? this.description,
      isRecurring: isRecurring ?? this.isRecurring,
      faceValidation: faceValidation ?? this.faceValidation,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      errorMessage: errorMessage ?? this.errorMessage,
      createdShift: createdShift ?? this.createdShift,
    );
  }
}

// StateNotifier for Signup
class CreateShiftNotifier extends StateNotifier<CreateShiftState> {
  final AppService authService;
  final Ref ref;

  CreateShiftNotifier({required this.authService, required this.ref})
    : super(const CreateShiftState());

  void setPlaceName(String placeName) {
    state = state.copyWith(placeName: placeName);
  }

  void setAddress(String address) {
    state = state.copyWith(address: address);
  }

  void setPostCode(String postCode) {
    state = state.copyWith(postCode: postCode);
  }

  void setPicture(String picture) {
    state = state.copyWith(picture: picture);
  }

  void setCompany(String company) {
    state = state.copyWith(company: company);
  }

  void setDescription(String description) {
    state = state.copyWith(description: description);
  }

  // void setIsRecurring(bool isRecurring) {
  //   state = state.copyWith(isRecurring: isRecurring);
  // }

  void setFaceValidation(bool faceValidation) {
    state = state.copyWith(faceValidation: faceValidation);
  }

  void setLatLong(double latitude, double longitude) {
    state = state.copyWith(
      latitude: latitude,
      longitude: longitude,
      postCodeStatus: AsyncStatus.success,
    );
  }

  Future<void> getLongLatFromPostCode({
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final validationError = _validateFields(
      startTime,
      endTime,
      startDate,
      endDate,
    );

    if (validationError != null) {
      showToast(
        validationError,
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        textStyle: const TextStyle(color: Colors.white),
        radius: 8.0,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    state = state.copyWith(
      postCodeStatus: AsyncStatus.loading,
      errorMessage: null,
    );
    final result = await authService.checkPostCode(postCode: state.postCode);
    result.fold(
      (failure) {
        state = state.copyWith(
          postCodeStatus: AsyncStatus.error,
          errorMessage: failure,
        );
      },
      (postCodeCheckModel) {
        state = state.copyWith(
          postCodeStatus: AsyncStatus.success,
          latitude: postCodeCheckModel.result?.latitude,
          longitude: postCodeCheckModel.result?.longitude,
        );
        createShift(
          startTime: startTime,
          endTime: endTime,
          startDate: startDate,
          endDate: endDate,
        );
      },
    );
  }

  Future<void> createShift({
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    final formattedDate =
        '${startDate.year}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}';

    final authModel = ref.read(authControllerProvider).loginModel;

    final result = await authService.createShift(
      placeName: state.placeName,
      address: state.address,
      postcode: state.postCode,
      picture: state.picture,
      company: state.company,
      latitude: state.latitude ?? 0.0,
      longitude: state.longitude ?? 0.0,
      date: formattedDate,
      startTime:
          startDate
              .copyWith(hour: startTime.hour, minute: startTime.minute)
              .toUtc()
              .toIso8601String(),
      endTime:
          endDate
              .copyWith(hour: endTime.hour, minute: endTime.minute)
              .toUtc()
              .toIso8601String(),
      createdBy: authModel?.userId ?? 0,
      isRecurring: false,
      description: state.description,
      faceValidation: state.faceValidation,
      token: authModel?.accessToken ?? '',
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: failure,
        );
      },
      (shift) {
        state = state.copyWith(
          createdShift: shift,
          status: AsyncStatus.success,
          errorMessage: null,
        );
        // ref.read(shiftNotifierProvider.notifier).fetchShifts();
      },
    );
  }

  // Method to reset state if needed
  void resetState() {
    state = const CreateShiftState();
  }

  String? _validateFields(
    TimeOfDay startTime,
    TimeOfDay endTime,
    DateTime startDate,
    DateTime endDate,
  ) {
    // Validate place name
    if (state.placeName.trim().isEmpty) {
      return "Please enter a place name";
    }

    // Validate address
    if (state.address.trim().isEmpty) {
      return "Please enter an address";
    }

    // Validate postcode
    if (state.postCode.trim().isEmpty) {
      return "Please enter a postcode";
    }

    // Validate postcode format (basic UK postcode validation)
    final postcodeRegex = RegExp(r'^[A-Z]{1,2}[0-9R][0-9A-Z]? [0-9][A-Z]{2}$');
    if (!postcodeRegex.hasMatch(state.postCode.trim().toUpperCase())) {
      return "Please enter a valid UK postcode (e.g., SW4 7SQ)";
    }

    // Validate company
    if (state.company.trim().isEmpty) {
      return "Please enter a company name";
    }

    final startDateOnly = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
      startTime.hour,
      startTime.minute,
    );
    final endDateOnly = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
      endTime.hour,
      endTime.minute,
    );

    // if (startDateOnly.isBefore(todayOnly)) {
    //   return "Shift date cannot be in the past";
    // }

    if (endDateOnly.isBefore(startDateOnly)) {
      return "End date cannot be before start date";
    }

    // If we reach here, all validations passed
    return null;
  }
}

// Updated Provider
final createShiftNotifierProvider =
    StateNotifierProvider<CreateShiftNotifier, CreateShiftState>(
      (ref) => CreateShiftNotifier(
        authService: ref.watch(appServiceProvider),
        ref: ref,
      ),
    );
