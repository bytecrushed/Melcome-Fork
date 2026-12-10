import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:melcombe/src/models/login.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/utils/file_picker_utils.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:oktoast/oktoast.dart';

class DashboardState {
  final AsyncStatus myShiftStatus;
  final AsyncStatus respondToShiftStatus;
  final AsyncStatus clockInOutStatus;
  final List<ShiftModel> shifts;

  final Failure? failure;
  final Failure? respondToShiftFailure;
  final Failure? clockInOutFailure;
  final DateTime shiftDate;

  DashboardState({
    required this.myShiftStatus,
    required this.respondToShiftStatus,
    required this.clockInOutStatus,
    required this.shifts,
    required this.failure,
    required this.respondToShiftFailure,
    required this.clockInOutFailure,
    required this.shiftDate,
  });

  factory DashboardState.initial() {
    return DashboardState(
      myShiftStatus: AsyncStatus.initial,
      respondToShiftStatus: AsyncStatus.initial,
      clockInOutStatus: AsyncStatus.initial,
      shifts: [],
      failure: null,
      respondToShiftFailure: null,
      clockInOutFailure: null,
      shiftDate: DateTime.now(),
    );
  }

  DashboardState copyWith({
    AsyncStatus? myShiftStatus,
    AsyncStatus? respondToShiftStatus,
    AsyncStatus? clockInOutStatus,
    List<ShiftModel>? shifts,
    ValueGetter<Failure?>? failure,
    ValueGetter<Failure?>? respondToShiftFailure,
    ValueGetter<Failure?>? clockInOutFailure,
    DateTime? shiftDate,
  }) {
    return DashboardState(
      myShiftStatus: myShiftStatus ?? this.myShiftStatus,
      respondToShiftStatus: respondToShiftStatus ?? this.respondToShiftStatus,
      clockInOutStatus: clockInOutStatus ?? this.clockInOutStatus,
      shifts: shifts ?? this.shifts,
      failure: failure != null ? failure() : this.failure,
      respondToShiftFailure:
          respondToShiftFailure != null
              ? respondToShiftFailure()
              : this.respondToShiftFailure,
      clockInOutFailure:
          clockInOutFailure != null
              ? clockInOutFailure()
              : this.clockInOutFailure,
      shiftDate: shiftDate ?? this.shiftDate,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardState> {
  final AppService authService;
  final Ref ref;
  DashboardNotifier({required this.authService, required this.ref})
    : super(DashboardState.initial());

  Future<void> fetchMyShifts() async {
    state = state.copyWith(myShiftStatus: AsyncStatus.loading);
    final result = await authService.fetchMyShifts(
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      shiftDate:
          "${state.shiftDate.year.toString().padLeft(4, '0')}-"
          "${state.shiftDate.month.toString().padLeft(2, '0')}-"
          "${state.shiftDate.day.toString().padLeft(2, '0')}",
    );
    result.fold(
      (failure) =>
          state = state.copyWith(
            myShiftStatus: AsyncStatus.error,
            failure: () => failure,
          ),
      (shifts) =>
          state = state.copyWith(
            myShiftStatus: AsyncStatus.success,
            shifts: shifts,
          ),
    );
  }

  void setDateTime(DateTime? date) {
    state = state.copyWith(
      shiftDate: date ?? DateTime.now(),
      shifts: [],
      myShiftStatus: AsyncStatus.loading,
    );
  }

  Future<void> respondToShift({
    required int assignId,
    required bool accept,
  }) async {
    final response = accept ? "accepted" : "declined";

    state = state.copyWith(respondToShiftStatus: AsyncStatus.loading);
    final result = await authService.respondToShift(
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      assignmentId: assignId,
      response: response,
    );
    result.fold(
      (failure) {
        state = state.copyWith(
          respondToShiftStatus: AsyncStatus.error,
          respondToShiftFailure: () => failure,
        );
        // Show error toast
        showToast(
          'Error occurred while ${accept ? "accepting" : "declining"} shift: ${failure.message}',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
        );
      },
      (_) {
        showToast(
          'Shift $response successfully',
          position: ToastPosition.bottom,
          backgroundColor: Colors.green,
        );

        // Update the shift status in the list
        final updatedShifts =
            state.shifts.map((shift) {
              if (shift.assignId == assignId) {
                return shift.copyWith(response: response);
              }
              return shift;
            }).toList();

        state = state.copyWith(
          respondToShiftStatus: AsyncStatus.success,
          shifts: updatedShifts,
          respondToShiftFailure: () => null,
        );

        fetchMyShifts();
      },
    );
  }

  Future<Position?> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          showToast(
            'Location permissions are denied, Check your settings.',
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.red,
          );
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        showToast(
          'Location permissions are permanently denied, we cannot request permissions.',
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.red,
        );
        return null;
      }

      return await Geolocator.getCurrentPosition();
    } catch (e) {
      return null;
    }
  }

  Future<void> clockInClockOut({
    required int assignId,
    required int shiftId,
    required bool isClockIn,
  }) async {
    state = state.copyWith(clockInOutStatus: AsyncStatus.loading);
    // Take selfie if required
    File? facePath;
    final faceRequired =
        ref.read(shiftNotifierProvider).shiftDetail?.faceValidation ?? false;
    if (isClockIn && faceRequired) {
      facePath = await FilePickerUtils.pickImage(source: ImageSource.camera);
      if (facePath == null) {
        showToast(
          'Selfie is required for clocking in.',
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.red,
        );
        state = state.copyWith(clockInOutStatus: AsyncStatus.error);
        return;
      }
    }

    final Position? position = await _getCurrentLocation();
    if (position == null) {
      showToast(
        'Could not retrieve location. Please enable location services.',
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.red,
      );
      state = state.copyWith(clockInOutStatus: AsyncStatus.error);
      // Handle the case where location could not be retrieved
      return;
    }
    final LoginModel? loginModel = ref.read(authControllerProvider).loginModel;
    if (loginModel == null) {
      // Handle the case where login model is not available
      return;
    }
    final result = await authService.clockInOut(
      assignId: assignId,
      userId: loginModel.userId ?? 0,
      latitude: position.latitude,
      longitude: position.longitude,
      // latitude: 51.863977,
      // longitude: 0.141593,
      token: loginModel.accessToken ?? '',
      isClockIn: isClockIn, // Assuming this is a clock-in action
      photoPath: facePath?.path,
    );
    result.fold(
      (failure) {
        state = state.copyWith(
          clockInOutStatus: AsyncStatus.error,
          clockInOutFailure: () => failure,
        );
        showToast(
          'Clock ${isClockIn ? "in" : "out"} failed: ${failure.message}',
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.red,
        );
      },
      (_) {
        state = state.copyWith(
          clockInOutStatus: AsyncStatus.success,
          clockInOutFailure: () => null,
        );
        showToast(
          'Clock ${isClockIn ? "in" : "out"} successful',
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.green,
        );
        ref.read(shiftNotifierProvider.notifier).fetchShiftDetail(shiftId);
        fetchMyShifts();
      },
    );
  }

  void resetState() {
    state = DashboardState.initial();
  }
}

final dashboardNotifierProvider =
    StateNotifierProvider<DashboardNotifier, DashboardState>(
      (ref) => DashboardNotifier(
        authService: ref.read(appServiceProvider),
        ref: ref,
      ),
    );
