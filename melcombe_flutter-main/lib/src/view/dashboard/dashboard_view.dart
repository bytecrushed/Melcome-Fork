import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/dashboard/dashboard_notifier.dart';
import 'package:melcombe/src/view/dashboard/weekly_schedule_view.dart';
import 'package:melcombe/src/view/home/home_screen.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';
import 'package:melcombe/src/view/notifications/notification_view.dart';
import 'package:melcombe/src/view/onboarding/document_download_screen.dart';
import 'package:melcombe/src/view/update_rejected_fields/update_rejected_fields_screen.dart';
import 'package:melcombe/src/view/widgets/shift/index.dart';
import 'package:oktoast/oktoast.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  // Timer? _timer;
  Timer? _debounce;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (ref.read(authControllerProvider).refreshStatus.isInitial) {
        await ref.read(authControllerProvider.notifier).refreshLogin();
      } else {
        ref
            .read(authControllerProvider.notifier)
            .updateRefreshStatus(AsyncStatus.initial);
      }

      if (!mounted) return;
      if (ref.read(dashboardNotifierProvider).myShiftStatus.isInitial ||
          ref.read(dashboardNotifierProvider).myShiftStatus.isError ||
          ref.read(dashboardNotifierProvider).shifts.isEmpty) {
        ref.read(dashboardNotifierProvider.notifier).fetchMyShifts();
      }
    });

    // Start timer for active shift duration updates
    // _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
    //   if (mounted) setState(() {});
    // });
  }

  @override
  void dispose() {
    // _timer?.cancel();
    _debounce?.cancel();
    super.dispose();
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDate = date;
    });

    // Update the date in the notifier
    ref.read(dashboardNotifierProvider.notifier).setDateTime(date);

    // Debounce fetch request
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(dashboardNotifierProvider.notifier).fetchMyShifts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final shiftState = ref.watch(dashboardNotifierProvider);
    final authState = ref.watch(authControllerProvider);
    final notificationCount = ref.watch(notificationProvider).unreadCount;

    // Authentication State Listeners
    ref.listen(authControllerProvider, (previous, next) {
      if (previous?.refreshStatus.isSuccess == false &&
          next.refreshStatus.isSuccess) {
        final AuthState authState = ref.read(authControllerProvider);
        final profileStatus = authState.loginModel?.profileStatus;
        final role = authState.loginModel?.role;

        if (role == "guard") {
          if (profileStatus == "pending") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            );
          } else if (profileStatus == "incomplete") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const UpdateRejectedFieldsScreen(),
              ),
            );
          } else if (profileStatus == "reviewing" || profileStatus == null) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const Home()),
            );
          }
        }
      }
    });

    // Shift Action Listeners
    ref.listen<DashboardState>(dashboardNotifierProvider, (previous, next) {
      if (previous?.respondToShiftStatus.isError != true &&
          next.respondToShiftStatus.isError) {
        showToast(
          next.respondToShiftFailure?.message ?? 'Failed to respond to shift',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    });

    final isProfileReviewing =
        authState.loginModel?.profileStatus == 'reviewing';

    return Scaffold(
      body: SafeArea(
        child:
            authState.refreshStatus.isLoading
                ? _buildRefreshingState()
                : isProfileReviewing
                ? _buildReviewingState()
                : Column(
                  children: [
                    // Custom Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const HeaderText("Shift", fontSize: 24),
                          Row(
                            children: [
                              if (!isProfileReviewing)
                                IconButton(
                                  icon: Icon(
                                    IconsaxPlusLinear.calendar_1,
                                    color: MelColors.text1Color,
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder:
                                            (_) => const WeeklyScheduleView(),
                                      ),
                                    );
                                  },
                                ),
                              IconButton(
                                icon: Badge.count(
                                  count: notificationCount,
                                  child: Icon(
                                    IconsaxPlusLinear.notification,
                                    color: MelColors.text1Color,
                                  ),
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (_) => const NotificationScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    HorizontalDateCalendar(
                      selectedDate: _selectedDate,
                      onDateSelected: _onDateSelected,
                    ),
                    Expanded(
                      child: DailyShiftList(
                        assignedShifts: shiftState.shifts,
                        isLoading: shiftState.myShiftStatus.isLoading,
                        hasError: shiftState.myShiftStatus.isError,
                        errorMessage: shiftState.failure?.message,
                        selectedDate: _selectedDate,
                        onRefresh: () async {
                          await ref
                              .read(dashboardNotifierProvider.notifier)
                              .fetchMyShifts();
                        },
                      ),
                    ),
                  ],
                ),
      ),
    );
  }

  Widget _buildRefreshingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SpinKitCircle(color: MelColors.primaryColor, size: 50),
        const SizedBox(height: 20),
        const Text(
          'Refreshing session...',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, color: Colors.black87),
        ),
      ],
    );
  }

  Widget _buildReviewingState() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset("images/melcombe.png"),
        const SizedBox(height: 20),
        const Text(
          'Your profile is under review. Please wait for approval.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, color: Colors.black87),
        ),
      ],
    );
  }
}
