import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:oktoast/oktoast.dart';

// Signup State class
class EditShiftState {
  final AsyncStatus status;

  final Failure? errorMessage;

  const EditShiftState({this.status = AsyncStatus.initial, this.errorMessage});

  EditShiftState copyWith({AsyncStatus? status, Failure? errorMessage}) {
    return EditShiftState(
      status: status ?? this.status,

      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

// StateNotifier for Signup
class EditShiftNotifier extends StateNotifier<EditShiftState> {
  final AppService authService;
  final Ref ref;

  EditShiftNotifier({required this.authService, required this.ref})
    : super(const EditShiftState());

  Future<void> editShift({
    required TimeOfDay startTime,
    required TimeOfDay endTime,
    required DateTime date,
    required DateTime endDate,
    required int shiftId,
    required String description,
  }) async {
    final validationError = _validateFields(startTime, endTime, date, endDate);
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
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    final result = await authService.updateShift(
      shiftId: shiftId,
      startTime:
          date
              .copyWith(hour: startTime.hour, minute: startTime.minute)
              .toUtc()
              .toIso8601String(),
      endTime:
          endDate
              .copyWith(hour: endTime.hour, minute: endTime.minute)
              .toUtc()
              .toIso8601String(),
      description: description,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: failure,
        );
      },
      (success) {
        state = state.copyWith(status: AsyncStatus.success, errorMessage: null);
        ref.read(shiftNotifierProvider.notifier).fetchShifts();
      },
    );
  }

  // Method to reset state if needed
  void resetState() {
    state = const EditShiftState();
  }

  String? _validateFields(
    TimeOfDay startTime,
    TimeOfDay endTime,
    DateTime startDate,
    DateTime endDate,
  ) {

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


    if (endDateOnly.isBefore(startDateOnly)) {
      return "End date cannot be before start date";
    }

    return null;
  }
}

// Updated Provider
final editShiftNotifierProvider =
    StateNotifierProvider<EditShiftNotifier, EditShiftState>(
      (ref) => EditShiftNotifier(
        authService: ref.watch(appServiceProvider),
        ref: ref,
      ),
    );
