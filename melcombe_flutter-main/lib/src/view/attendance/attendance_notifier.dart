import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/attendance_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

final attendanceNotifierProvider =
    StateNotifierProvider<AttendanceNotifier, AttendanceState>(
      (ref) => AttendanceNotifier(
        authService: ref.read(appServiceProvider),
        ref: ref,
      ),
    );

class AttendanceState {
  final AsyncStatus staffAttendanceStatus;
  final List<AttendanceModel> attendanceList;
  final List<AttendanceModel> filteredAttendanceList;
  final DateTime? selectedDate;
  final Failure? failure;

  AttendanceState({
    required this.staffAttendanceStatus,
    required this.attendanceList,
    this.filteredAttendanceList = const [],
    this.selectedDate,
    this.failure,
  });

  factory AttendanceState.initial() {
    return AttendanceState(
      staffAttendanceStatus: AsyncStatus.initial,
      attendanceList: [],
      filteredAttendanceList: [],
      selectedDate: null,
      failure: null,
    );
  }

  AttendanceState copyWith({
    AsyncStatus? staffAttendanceStatus,
    List<AttendanceModel>? attendanceList,
    List<AttendanceModel>? filteredAttendanceList,
    DateTime? selectedDate,
    bool clearSelectedDate = false,
    ValueGetter<Failure?>? failure,
  }) {
    return AttendanceState(
      staffAttendanceStatus:
          staffAttendanceStatus ?? this.staffAttendanceStatus,
      attendanceList: attendanceList ?? this.attendanceList,
      filteredAttendanceList:
          filteredAttendanceList ?? this.filteredAttendanceList,
      selectedDate:
          clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
      failure: failure != null ? failure() : this.failure,
    );
  }
}

class AttendanceNotifier extends StateNotifier<AttendanceState> {
  final AppService authService;
  final Ref ref;

  AttendanceNotifier({required this.authService, required this.ref})
    : super(AttendanceState.initial());

  Future<void> fetchAllAttendance() async {
    state = state.copyWith(staffAttendanceStatus: AsyncStatus.loading);

    final token =
        ref.read(authControllerProvider).loginModel?.accessToken ?? '';

    final result = await authService.fetchAllStaffAttendance(token: token);

    result.fold(
      (failure) =>
          state = state.copyWith(
            staffAttendanceStatus: AsyncStatus.error,
            failure: () => failure,
          ),
      (attendanceList) =>
          state = state.copyWith(
            staffAttendanceStatus: AsyncStatus.success,
            attendanceList: attendanceList,
            filteredAttendanceList: attendanceList,
          ),
    );
  }

  void filterAttendanceByDate(DateTime date) {
    final formattedDate =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final filtered =
        state.attendanceList.where((attendance) {
          if (attendance.shift?.date == null) return false;
          return attendance.shift!.date == formattedDate;
        }).toList();

    state = state.copyWith(
      filteredAttendanceList: filtered,
      selectedDate: date,
    );
  }

  void clearFilter() {
    state = state.copyWith(
      filteredAttendanceList: state.attendanceList,
      clearSelectedDate: true,
    );
  }

  void resetState() {
    state = AttendanceState.initial();
  }
}
