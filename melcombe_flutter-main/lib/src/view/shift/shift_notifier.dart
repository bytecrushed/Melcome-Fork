import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/all_admin_shift_model.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/models/staff_assigned_model.dart';
import 'package:melcombe/src/models/staff_shift_detail_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:oktoast/oktoast.dart';

class ShiftState {
  final AsyncStatus allShiftStatus;
  final AsyncStatus allAssignedShiftStatus;
  final AsyncStatus unAssignedStaffsStatus;
  final AsyncStatus assignedShiftsStatus;
  final AsyncStatus shiftDetailStatus;
  final AsyncStatus cancelShiftStatus;
  final List<ShiftModel> shifts;
  final AllAdminShiftModel? allShiftsAdminVersion;
  final List<StaffAssignedShift> assignedShifts;
  final List<StaffModel> unAssignedStaffsToShift;
  final StaffShiftDetailModel? shiftDetail;
  final Failure? failure;
  final Failure? assignedFailure;
  final Failure? unAssignedStaffFailure;
  final Failure? assignedShiftsFailure;
  final Failure? shiftDetailFailure;
  final DateTime allShiftsDate;
  final DateTime assignedShiftsDate;
  final int? totalShifts;
  final int? currentPage;
  final int? totalPages;
  final bool hasMoreShifts;
  final int? totalUnassignedStaff;
  final int? currentUnassignedStaffPage;
  final int? totalUnassignedStaffPages;
  final bool hasMoreUnassignedStaff;
  final int? totalAssignedShifts;
  final int? currentAssignedShiftsPage;
  final int? totalAssignedShiftsPages;
  final bool hasMoreAssignedShifts;

  ShiftState({
    required this.allShiftStatus,
    required this.shifts,
    this.allShiftsAdminVersion,
    required this.failure,
    required this.allAssignedShiftStatus,
    required this.unAssignedStaffsStatus,
    required this.assignedShiftsStatus,
    required this.shiftDetailStatus,
    required this.cancelShiftStatus,
    required this.assignedShifts,
    required this.assignedFailure,
    required this.assignedShiftsFailure,
    this.shiftDetail,
    this.shiftDetailFailure,
    this.unAssignedStaffsToShift = const [],
    this.unAssignedStaffFailure,
    required this.allShiftsDate,
    required this.assignedShiftsDate,
    this.totalShifts,
    this.currentPage,
    this.totalPages,
    this.hasMoreShifts = false,
    this.totalUnassignedStaff,
    this.currentUnassignedStaffPage,
    this.totalUnassignedStaffPages,
    this.hasMoreUnassignedStaff = false,
    this.totalAssignedShifts,
    this.currentAssignedShiftsPage,
    this.totalAssignedShiftsPages,
    this.hasMoreAssignedShifts = false,
  });

  factory ShiftState.initial() {
    return ShiftState(
      allShiftStatus: AsyncStatus.initial,
      allAssignedShiftStatus: AsyncStatus.initial,
      unAssignedStaffsStatus: AsyncStatus.initial,
      assignedShiftsStatus: AsyncStatus.initial,
      shiftDetailStatus: AsyncStatus.initial,
      cancelShiftStatus: AsyncStatus.initial,
      assignedShifts: [],
      shifts: [],
      failure: null,
      assignedFailure: null,
      unAssignedStaffsToShift: [],
      unAssignedStaffFailure: null,
      assignedShiftsFailure: null,
      shiftDetail: null,
      shiftDetailFailure: null,
      allShiftsDate: DateTime.now(),
      assignedShiftsDate: DateTime.now(),
      totalShifts: null,
      currentPage: null,
      totalPages: null,
      hasMoreShifts: false,
      totalUnassignedStaff: null,
      currentUnassignedStaffPage: null,
      totalUnassignedStaffPages: null,
      hasMoreUnassignedStaff: false,
      totalAssignedShifts: null,
      currentAssignedShiftsPage: null,
      totalAssignedShiftsPages: null,
      hasMoreAssignedShifts: false,
    );
  }

  List<BaseShifts> get allShiftsList {
    return allShiftsAdminVersion?.baseShifts ?? [];
  }

  ShiftState copyWith({
    AsyncStatus? allAssignedShiftStatus,
    AsyncStatus? allShiftStatus,
    AsyncStatus? unAssignedStaffsStatus,
    AsyncStatus? assignedShiftsStatus,
    AsyncStatus? shiftDetailStatus,
    AsyncStatus? cancelShiftStatus,
    List<ShiftModel>? shifts,
    AllAdminShiftModel? allShiftsAdminVersion,
    List<StaffAssignedShift>? assignedShifts,
    ValueGetter<Failure?>? failure,
    ValueGetter<Failure?>? assignedFailure,
    List<StaffModel>? unAssignedStaffsToShift,
    ValueGetter<Failure?>? unAssignedStaffFailure,
    ValueGetter<Failure?>? assignedShiftsFailure,
    ValueGetter<StaffShiftDetailModel?>? shiftDetail,
    ValueGetter<Failure?>? shiftDetailFailure,
    DateTime? allShiftsDate,
    DateTime? assignedShiftsDate,
    int? totalShifts,
    int? currentPage,
    int? totalPages,
    bool? hasMoreShifts,
    int? totalUnassignedStaff,
    int? currentUnassignedStaffPage,
    int? totalUnassignedStaffPages,
    bool? hasMoreUnassignedStaff,
    int? totalAssignedShifts,
    int? currentAssignedShiftsPage,
    int? totalAssignedShiftsPages,
    bool? hasMoreAssignedShifts,
  }) {
    return ShiftState(
      allShiftStatus: allShiftStatus ?? this.allShiftStatus,
      allAssignedShiftStatus:
          allAssignedShiftStatus ?? this.allAssignedShiftStatus,
      unAssignedStaffsStatus:
          unAssignedStaffsStatus ?? this.unAssignedStaffsStatus,
      assignedShiftsStatus: assignedShiftsStatus ?? this.assignedShiftsStatus,
      shiftDetailStatus: shiftDetailStatus ?? this.shiftDetailStatus,
      cancelShiftStatus: cancelShiftStatus ?? this.cancelShiftStatus,
      shifts: shifts ?? this.shifts,
      allShiftsAdminVersion:
          allShiftsAdminVersion ?? this.allShiftsAdminVersion,
      assignedShifts: assignedShifts ?? this.assignedShifts,
      assignedFailure:
          assignedFailure != null ? assignedFailure() : this.assignedFailure,
      failure: failure != null ? failure() : this.failure,
      unAssignedStaffsToShift:
          unAssignedStaffsToShift ?? this.unAssignedStaffsToShift,
      unAssignedStaffFailure:
          unAssignedStaffFailure != null
              ? unAssignedStaffFailure()
              : this.unAssignedStaffFailure,
      assignedShiftsFailure:
          assignedShiftsFailure != null
              ? assignedShiftsFailure()
              : this.assignedShiftsFailure,
      shiftDetail: shiftDetail != null ? shiftDetail() : this.shiftDetail,
      shiftDetailFailure:
          shiftDetailFailure != null
              ? shiftDetailFailure()
              : this.shiftDetailFailure,
      allShiftsDate: allShiftsDate ?? this.allShiftsDate,
      assignedShiftsDate: assignedShiftsDate ?? this.assignedShiftsDate,
      totalShifts: totalShifts ?? this.totalShifts,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      hasMoreShifts: hasMoreShifts ?? this.hasMoreShifts,
      totalUnassignedStaff: totalUnassignedStaff ?? this.totalUnassignedStaff,
      currentUnassignedStaffPage:
          currentUnassignedStaffPage ?? this.currentUnassignedStaffPage,
      totalUnassignedStaffPages:
          totalUnassignedStaffPages ?? this.totalUnassignedStaffPages,
      hasMoreUnassignedStaff:
          hasMoreUnassignedStaff ?? this.hasMoreUnassignedStaff,
      totalAssignedShifts: totalAssignedShifts ?? this.totalAssignedShifts,
      currentAssignedShiftsPage:
          currentAssignedShiftsPage ?? this.currentAssignedShiftsPage,
      totalAssignedShiftsPages:
          totalAssignedShiftsPages ?? this.totalAssignedShiftsPages,
      hasMoreAssignedShifts:
          hasMoreAssignedShifts ?? this.hasMoreAssignedShifts,
    );
  }
}

class ShiftNotifier extends StateNotifier<ShiftState> {
  final AppService authService;
  final Ref ref;
  ShiftNotifier({required this.authService, required this.ref})
    : super(ShiftState.initial());

  Future<void> fetchShifts({int page = 1, bool isLoadMore = false}) async {
    if (!isLoadMore) {
      state = state.copyWith(allShiftStatus: AsyncStatus.loading);
    }

    final result = await authService.fetchAllAdminShifts(
      page: page,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      date:
          "${state.allShiftsDate.year.toString().padLeft(4, '0')}-"
          "${state.allShiftsDate.month.toString().padLeft(2, '0')}-"
          "${state.allShiftsDate.day.toString().padLeft(2, '0')}",
    );

    result.fold(
      (failure) =>
          state = state.copyWith(
            allShiftStatus: AsyncStatus.error,
            failure: () => failure,
          ),
      (paginatedShifts) {
        final newShifts = paginatedShifts.baseShifts ?? [];

        final updatedShifts =
            isLoadMore
                ? [...?state.allShiftsAdminVersion?.baseShifts, ...newShifts]
                : newShifts;

        state = state.copyWith(
          allShiftStatus: AsyncStatus.success,
          allShiftsAdminVersion: paginatedShifts.copyWith(
            baseShifts: updatedShifts,
          ),
          hasMoreShifts: paginatedShifts.next != null,
          currentPage: paginatedShifts.page,
        );
      },
    );
  }

  Future<void> loadMoreShifts() async {
    if (state.hasMoreShifts && state.allShiftStatus != AsyncStatus.loading) {
      final nextPage = (state.currentPage ?? 0) + 1;
      await fetchShifts(page: nextPage, isLoadMore: true);
    }
  }

  Future<void> fetchShiftDetail(int shiftId, {bool isAdmin = false}) async {
    state = state.copyWith(shiftDetailStatus: AsyncStatus.loading);
    final token =
        ref.read(authControllerProvider).loginModel?.accessToken ?? '';
    final result =
        isAdmin
            ? await authService.fetchAdminShiftDetail(
              token: token,
              shiftId: shiftId,
            )
            : await authService.fetchShiftDetail(
              token: token,
              shiftId: shiftId,
            );

    result.fold(
      (failure) {
        state = state.copyWith(
          shiftDetailStatus: AsyncStatus.error,
          shiftDetailFailure: () => failure,
        );
      },
      (shiftDetail) {
        state = state.copyWith(
          shiftDetailStatus: AsyncStatus.success,
          shiftDetail: () => shiftDetail,
        );
      },
    );
  }

  Future<void> fetchAssignedShiftDetail(int shiftId, int id) async {
    state = state.copyWith(shiftDetailStatus: AsyncStatus.loading);
    final token =
        ref.read(authControllerProvider).loginModel?.accessToken ?? '';
    final result = await authService.fetchAssignedShiftDetail(
      token: token,
      assignmentId: id,
      shiftId: shiftId,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          shiftDetailStatus: AsyncStatus.error,
          shiftDetailFailure: () => failure,
        );
      },
      (shiftDetail) {
        state = state.copyWith(
          shiftDetailStatus: AsyncStatus.success,
          shiftDetail: () => shiftDetail,
        );
      },
    );
  }

  void setAssignShiftDateTime(DateTime? date) {
    state = state.copyWith(
      assignedShiftsDate: date ?? DateTime.now(),
      assignedShifts: [],
      allAssignedShiftStatus: AsyncStatus.loading,
    );
  }

  void setAllShiftDateTime(DateTime? date) {
    state = state.copyWith(
      allShiftsDate: date ?? DateTime.now(),
      allShiftsAdminVersion: AllAdminShiftModel(baseShifts: []),
      allShiftStatus: AsyncStatus.loading,
    );
  }

  Future<void> fetchAssignedShifts({
    int page = 1,
    bool isLoadMore = false,
  }) async {
    if (!isLoadMore) {
      state = state.copyWith(allAssignedShiftStatus: AsyncStatus.loading);
    }

    final result = await authService.fetchAllAssignedShifts(
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      page: page,
      shiftdate:
          "${state.assignedShiftsDate.year.toString().padLeft(4, '0')}-"
          "${state.assignedShiftsDate.month.toString().padLeft(2, '0')}-"
          "${state.assignedShiftsDate.day.toString().padLeft(2, '0')}",
    );

    result.fold(
      (failure) =>
          state = state.copyWith(
            allAssignedShiftStatus: AsyncStatus.error,
            assignedFailure: () => failure,
          ),
      (paginatedShifts) {
        final newShifts = paginatedShifts.items;

        // Sort assigned shifts by date (newest first)
        newShifts.sort((a, b) {
          // Parse dates from startTime field
          DateTime dateA = _parseShiftDateTime(a.startTime);
          DateTime dateB = _parseShiftDateTime(b.startTime);
          // Compare dates (newer dates first)
          return dateB.compareTo(dateA);
        });

        final updatedShifts =
            isLoadMore ? [...state.assignedShifts, ...newShifts] : newShifts;

        state = state.copyWith(
          allAssignedShiftStatus: AsyncStatus.success,
          assignedShifts: updatedShifts,
          totalAssignedShifts: paginatedShifts.total,
          currentAssignedShiftsPage: paginatedShifts.page,
          totalAssignedShiftsPages:
              (paginatedShifts.total / paginatedShifts.pageSize).ceil(),
          hasMoreAssignedShifts: paginatedShifts.nextPage != null,
        );
      },
    );
  }

  Future<void> loadMoreAssignedShifts() async {
    if (state.hasMoreAssignedShifts &&
        state.allAssignedShiftStatus != AsyncStatus.loading) {
      final nextPage = (state.currentAssignedShiftsPage ?? 0) + 1;
      state = state.copyWith(allAssignedShiftStatus: AsyncStatus.loading);
      await fetchAssignedShifts(page: nextPage, isLoadMore: true);
    }
  }

  Future<void> staffsToAssign({
    required int shiftId,
    int page = 1,
    bool isLoadMore = false,
  }) async {
    if (!isLoadMore) {
      state = state.copyWith(
        unAssignedStaffsStatus: AsyncStatus.loading,
        failure: () => null,
      );
    }

    final result = await authService.fetchStaffToAssignShift(
      shiftId: shiftId,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      page: page,
      limit: 20,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          unAssignedStaffFailure: () => failure,
          unAssignedStaffsStatus: AsyncStatus.error,
        );
      },
      (paginatedStaff) {
        final newStaffList = paginatedStaff.items ?? [];
        final updatedList =
            isLoadMore
                ? [...state.unAssignedStaffsToShift, ...newStaffList]
                : newStaffList;

        state = state.copyWith(
          unAssignedStaffsToShift: updatedList,
          unAssignedStaffsStatus: AsyncStatus.success,
          totalUnassignedStaff: paginatedStaff.total,
          currentUnassignedStaffPage: paginatedStaff.page,
          totalUnassignedStaffPages:
              paginatedStaff.total != null && paginatedStaff.pageSize != null
                  ? (paginatedStaff.total! / paginatedStaff.pageSize!).ceil()
                  : null,
          hasMoreUnassignedStaff:
              paginatedStaff.page != null &&
              paginatedStaff.total != null &&
              paginatedStaff.pageSize != null &&
              (paginatedStaff.page! * paginatedStaff.pageSize!) <
                  paginatedStaff.total!,
        );
      },
    );
  }

  Future<void> loadMoreUnassignedStaff(int shiftId) async {
    if (!state.hasMoreUnassignedStaff ||
        state.unAssignedStaffsStatus.isLoading) {
      return;
    }
    final nextPage = (state.currentUnassignedStaffPage ?? 1) + 1;
    state = state.copyWith(unAssignedStaffsStatus: AsyncStatus.loading);
    await staffsToAssign(shiftId: shiftId, page: nextPage, isLoadMore: true);
  }

  Future<void> assignShiftToStaff({
    required int shiftId,
    required List<int> staffIds,
  }) async {
    state = state.copyWith(assignedShiftsStatus: AsyncStatus.loading);
    final result = await authService.assignShift(
      shiftId: shiftId,
      staffIds: staffIds,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
    );
    result.fold(
      (failure) {
        state = state.copyWith(
          assignedShiftsStatus: AsyncStatus.error,
          assignedFailure: () => failure,
        );
      },
      (_) {
        state = state.copyWith(
          assignedShiftsStatus: AsyncStatus.success,
          assignedShiftsFailure: null,
        );
        fetchAssignedShifts();
      },
    );
  }

  Future<void> unassignShiftFromStaff({
    required int shiftId,
    required int staffId,
  }) async {
    state = state.copyWith(assignedShiftsStatus: AsyncStatus.loading);
    final result = await authService.unassignShift(
      shiftId: shiftId,
      staffId: staffId,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
    );
    result.fold(
      (failure) {
        state = state.copyWith(
          assignedShiftsStatus: AsyncStatus.error,
          assignedFailure: () => failure,
        );
      },
      (_) {
        state = state.copyWith(
          assignedShiftsStatus: AsyncStatus.success,
          assignedShiftsFailure: null,
        );
        fetchAssignedShifts();
      },
    );
  }

  Future<void> cancelShift({required int shiftId}) async {
    state = state.copyWith(cancelShiftStatus: AsyncStatus.loading);
    final token =
        ref.read(authControllerProvider).loginModel?.accessToken ?? '';

    final result = await authService.cancelShift(
      shiftId: shiftId,
      token: token,
    );

    result.fold(
      (failure) {
        state = state.copyWith(cancelShiftStatus: AsyncStatus.error);
        showToast(
          'Error occurred while cancelling shift: ${failure.message}',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
        );
      },
      (_) {
        state = state.copyWith(cancelShiftStatus: AsyncStatus.success);
        // // refresh the shift detail after cancelling
        // fetchShiftDetail(shiftId, isAdmin: true);
        fetchAssignedShifts();
      },
    );
  }

  // Helper method to parse shift dates from datetime strings
  DateTime _parseShiftDateTime(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) {
      return DateTime(1900); // Default date for null/empty strings
    }

    try {
      // Try parsing as ISO 8601 datetime
      return DateTime.parse(dateTimeStr);
    } catch (e) {
      print('Error parsing datetime: $dateTimeStr - $e');
    }

    // Return a default date if parsing fails
    return DateTime(1900);
  }

  // Reset state to initial values
  void resetState() {
    state = ShiftState.initial();
  }
}

final shiftNotifierProvider = StateNotifierProvider.autoDispose<
  ShiftNotifier,
  ShiftState
>((ref) => ShiftNotifier(authService: ref.read(appServiceProvider), ref: ref));
