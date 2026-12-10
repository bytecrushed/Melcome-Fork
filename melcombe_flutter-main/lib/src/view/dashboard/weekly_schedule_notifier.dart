import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/staff_schedule.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

class WeeklyScheduleState {
  final AsyncStatus status;
  final StaffSchedule? schedule;
  final Failure? failure;

  const WeeklyScheduleState({
    this.status = AsyncStatus.initial,
    this.schedule,
    this.failure,
  });

  factory WeeklyScheduleState.initial() => WeeklyScheduleState(
    status: AsyncStatus.initial,
    schedule: null,
    failure: null,
  );

  WeeklyScheduleState copyWith({
    AsyncStatus? status,
    StaffSchedule? schedule,
    Failure? failure,
  }) {
    return WeeklyScheduleState(
      status: status ?? this.status,
      schedule: schedule ?? this.schedule,
      failure: failure ?? this.failure,
    );
  }
}

class WeeklyScheduleNotifier extends StateNotifier<WeeklyScheduleState> {
  final AppService appService;
  final Ref ref;

  WeeklyScheduleNotifier({required this.appService, required this.ref})
    : super(WeeklyScheduleState.initial());

  Future<void> fetchWeeklySchedule({
    required String weekStart,
    required String weekEnd,
  }) async {
    state = state.copyWith(status: AsyncStatus.loading, failure: null);

    final authModel = ref.read(authControllerProvider).loginModel;
    final token = authModel?.accessToken ?? '';
    final staffId = authModel?.userId ?? 0;

    final result = await appService.fetchStaffSchedule(
      token: token,
      staffId: staffId,
      weekStart: weekStart,
      weekEnd: weekEnd,
    );

    result.fold(
      (failure) {
        state = state.copyWith(status: AsyncStatus.error, failure: failure);
      },
      (schedule) {
        state = state.copyWith(
          status: AsyncStatus.success,
          schedule: schedule,
          //  StaffSchedule.sample,
          failure: null,
        );
      },
    );
  }

  void resetState() {
    state = const WeeklyScheduleState();
  }
}

final weeklyScheduleNotifierProvider = StateNotifierProvider.autoDispose<
  WeeklyScheduleNotifier,
  WeeklyScheduleState
>(
  (ref) => WeeklyScheduleNotifier(
    appService: ref.watch(appServiceProvider),
    ref: ref,
  ),
);
