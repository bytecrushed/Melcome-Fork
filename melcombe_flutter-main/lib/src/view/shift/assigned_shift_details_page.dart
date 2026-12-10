import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/staff_shift_detail_model.dart';
import 'package:melcombe/src/view/dashboard/dashboard_notifier.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/widgets/admin_shift_details_page_widget/shift_detail_utils.dart';
import 'package:melcombe/src/view/widgets/confirmation_dialog.dart';
import 'package:melcombe/src/view/widgets/network_image.dart';
import 'package:oktoast/oktoast.dart';

class AssignedShiftDetailPage extends ConsumerStatefulWidget {
  final int assignmentId;
  final int shiftId;
  final bool isAdmin;

  const AssignedShiftDetailPage({
    super.key,
    required this.assignmentId,
    required this.shiftId,
    this.isAdmin = true,
  });

  @override
  ConsumerState<AssignedShiftDetailPage> createState() =>
      _AssignedShiftDetailScreenState();
}

class _AssignedShiftDetailScreenState
    extends ConsumerState<AssignedShiftDetailPage> {
  final color = MelColors.primaryColor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchShiftDetail();
    });
  }

  Future<void> _fetchShiftDetail() async {
    if (widget.isAdmin) {
      await ref
          .read(shiftNotifierProvider.notifier)
          .fetchAssignedShiftDetail(widget.shiftId, widget.assignmentId);
    } else {
      await ref
          .read(shiftNotifierProvider.notifier)
          .fetchShiftDetail(widget.shiftId);
    }
  }

  Future<void> _handleDeclineShift(int assignId, String shiftTitle) async {
    await showConfirmationDialog(
      context: context,
      title: 'Decline Shift',
      message:
          'Are you sure you want to decline the shift at $shiftTitle? This action cannot be undone.',
      confirmButtonText: 'Decline',
      type: ConfirmationDialogType.destructive,
      onConfirm: () async {
        await ref
            .read(dashboardNotifierProvider.notifier)
            .respondToShift(assignId: assignId, accept: false);
      },
    );
  }

  Future<void> _handleClockIn(int assignId) async {
    await showConfirmationDialog(
      context: context,
      title: 'Clock In',
      message: 'Are you sure you want to clock in for this shift?',
      confirmButtonText: 'Clock In',
      type: ConfirmationDialogType.success,
      onConfirm: () async {
        await ref
            .read(dashboardNotifierProvider.notifier)
            .clockInClockOut(
              assignId: assignId,
              shiftId: widget.shiftId,
              isClockIn: true,
            );
      },
    );
  }

  Future<void> _handleClockOut(int assignId) async {
    await showConfirmationDialog(
      context: context,
      title: 'Clock Out',
      message: 'Are you sure you want to clock out of this shift?',
      confirmButtonText: 'Clock Out',
      type: ConfirmationDialogType.destructive,
      onConfirm: () async {
        await ref
            .read(dashboardNotifierProvider.notifier)
            .clockInClockOut(
              assignId: assignId,
              shiftId: widget.shiftId,
              isClockIn: false,
            );
      },
    );
  }

  Future<void> _handleCancelShift() async {
    final shiftDetail = ref.read(shiftNotifierProvider).shiftDetail;

    if (shiftDetail == null) return;

    final shiftLocation = shiftDetail.placeName ?? 'this shift';

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Cancel Shift',
      message:
          'Are you sure you want to cancel the shift at $shiftLocation? This will unassign you from the shift and cannot be undone.',
      confirmButtonText: 'Cancel Shift',
      type: ConfirmationDialogType.destructive,
      onConfirm: () async {
        await ref
            .read(shiftNotifierProvider.notifier)
            .cancelShift(shiftId: widget.shiftId);
      },
    );

    if (confirmed == true && mounted) {
      final notifierState = ref.read(shiftNotifierProvider);

      if (notifierState.cancelShiftStatus.isSuccess) {
        showToast(
          'Shift cancelled successfully!',
          position: ToastPosition.bottom,
          backgroundColor: Colors.green,
          textStyle: const TextStyle(color: Colors.white),
        );
        Navigator.pop(context);
      } else if (notifierState.cancelShiftStatus.isError) {
        showToast(
          'Failed to cancel shift',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    }
  }

  Future<void> _handleUnassignStaff() async {
    final shiftDetail = ref.read(shiftNotifierProvider).shiftDetail;

    if (shiftDetail == null) return;

    final staffName = shiftDetail.staffUser?.fullName ?? 'this staff member';
    final shiftLocation = shiftDetail.placeName ?? 'this shift';

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Unassign Staff',
      message:
          'Are you sure you want to unassign $staffName from $shiftLocation? This action cannot be undone.',
      confirmButtonText: 'Unassign',
      type: ConfirmationDialogType.destructive,
      onConfirm: () async {
        final staffId = shiftDetail.staffUser?.userId;
        final shiftId = widget.shiftId;

        if (staffId != null) {
          await ref
              .read(shiftNotifierProvider.notifier)
              .unassignShiftFromStaff(shiftId: shiftId, staffId: staffId);
        }
      },
    );

    if (confirmed == true && mounted) {
      final notifierState = ref.read(shiftNotifierProvider);

      if (notifierState.assignedShiftsStatus == AsyncStatus.success) {
        showToast(
          'Staff unassigned successfully!',
          position: ToastPosition.bottom,
          backgroundColor: Colors.green,
          textStyle: const TextStyle(color: Colors.white),
        );
        // Navigate back to the previous screen
        Navigator.pop(context);
      } else if (notifierState.assignedShiftsStatus == AsyncStatus.error) {
        showToast(
          notifierState.assignedFailure?.message ?? 'Failed to unassign staff',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    }
  }

  List<Widget> _buildShiftResponseButtons(StaffShiftDetailModel shiftDetail) {
    final endTime =
        shiftDetail.end != null ? DateTime.tryParse(shiftDetail.end!) : null;
    if (endTime != null && endTime.isBefore(DateTime.now())) {
      return [];
    }

    final response = shiftDetail.response?.toLowerCase() ?? '';
    final userAttendance = shiftDetail.userAttendance;
    final hasClockIn =
        userAttendance != null && userAttendance['clock_in_time'] != null;

    if (response == 'cancelled') {
      return [];
    }

    // If user has clocked in, don't show any response buttons
    if (hasClockIn) {
      return [];
    }

    return [
      // Accept Shift Button (only show if not yet accepted)
      if (response == 'seen' ||
          response == 'pending' ||
          response == 'declined') ...[
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () async {
              await ref
                  .read(dashboardNotifierProvider.notifier)
                  .respondToShift(
                    assignId: shiftDetail.staffAssignmentId ?? 0,
                    accept: true,
                  );
              _fetchShiftDetail();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              padding: const EdgeInsets.symmetric(vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 28),
                SizedBox(width: 8),
                Text(
                  'Accept Shift',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 15),
      ],

      if (response == 'pending' || response == 'declined')
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed:
                () => _handleDeclineShift(
                  shiftDetail.staffAssignmentId ?? shiftDetail.id ?? 0,
                  shiftDetail.placeName ?? 'this shift',
                ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF942D0B),
              padding: const EdgeInsets.symmetric(vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cancel, color: Colors.white, size: 28),
                SizedBox(width: 8),
                Text(
                  'Decline Shift',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  bool _isShiftActive(StaffShiftDetailModel shiftDetail) {
    bool isActive = false;
    if (shiftDetail.status == 'cancelled' ||
        shiftDetail.status == 'completed') {
      isActive = false;
    }

    final now = DateTime.now();
    final startTime =
        shiftDetail.start != null
            ? DateTime.tryParse(shiftDetail.start!)
            : null;
    final endTime =
        shiftDetail.end != null ? DateTime.tryParse(shiftDetail.end!) : null;

    if (startTime == null || endTime == null) {
      isActive = false;
      return isActive;
    }

    final isStartToday =
        startTime.year == now.year &&
        startTime.month == now.month &&
        startTime.day == now.day;
    final isEndToday =
        endTime.year == now.year &&
        endTime.month == now.month &&
        endTime.day == now.day;

    if (isStartToday || isEndToday) {
      isActive = true;
    }

    return isActive;
  }

  List<Widget> _buildGuardActionButtons(StaffShiftDetailModel shiftDetail) {
    final endTime =
        shiftDetail.end != null ? DateTime.tryParse(shiftDetail.end!) : null;
    final now = DateTime.now();
    final clockOutWindowClosed =
        endTime != null && endTime.add(const Duration(hours: 1)).isBefore(now);

    // Hide all buttons once the 1-hour clock-out window has passed
    if (clockOutWindowClosed) {
      return [];
    }

    final List<Widget> actionButtons = [];
    final response = shiftDetail.response?.toLowerCase() ?? '';
    final userAttendance = shiftDetail.userAttendance;
    final hasClockIn =
        userAttendance != null && userAttendance['clock_in_time'] != null;
    final hasClockOut =
        userAttendance != null && userAttendance['clock_out_time'] != null;

    if (response == 'cancelled') {
      return actionButtons;
    }

    // Check if shift is accepted/seen
    if (response == 'seen' || response == 'accepted' || response == 'ongoing') {
      final isActive = _isShiftActive(shiftDetail);

      if (isActive) {
        if (!hasClockIn) {
          actionButtons.add(
            SizedBox(
              width: double.infinity,
              height: 72,
              child: ElevatedButton(
                onPressed:
                    () => _handleClockIn(
                      shiftDetail.staffAssignmentId ?? shiftDetail.id ?? 0,
                    ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      IconsaxPlusLinear.login,
                      color: Colors.white,
                      size: 24,
                    ),

                    SizedBox(width: 12),
                    Text(
                      'CLOCK IN',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        } else if (!hasClockOut) {
          actionButtons.add(
            SizedBox(
              height: 72,
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    () => _handleClockOut(
                      shiftDetail.staffAssignmentId ?? shiftDetail.id ?? 0,
                    ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      IconsaxPlusLinear.logout,
                      color: Colors.white,
                      size: 24,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'CLOCK OUT',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
      }
    }

    return actionButtons;
  }

  @override
  Widget build(BuildContext context) {
    final shiftState = ref.watch(shiftNotifierProvider);
    final shiftDetailStatus = shiftState.shiftDetailStatus;
    final shiftDetail = shiftState.shiftDetail;

    final userAttendance = shiftDetail?.userAttendance;
    final hasClockIn =
        userAttendance != null && userAttendance['clock_in_time'] != null;

    ref.listen(dashboardNotifierProvider, (previous, next) {
      if (previous?.respondToShiftStatus != next.respondToShiftStatus &&
          next.respondToShiftStatus.isSuccess) {
        _fetchShiftDetail();
      }
    });

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(IconsaxPlusLinear.arrow_left),
        ),
      ),

      body:
          shiftDetailStatus == AsyncStatus.loading
              ? const Center(child: CircularProgressIndicator())
              : shiftDetailStatus == AsyncStatus.error
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load shift details',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _fetchShiftDetail,
                      child: Text('Retry'),
                    ),
                  ],
                ),
              )
              : shiftDetail == null
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'Shift not found',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  ],
                ),
              )
              : SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Header Section with gradient background
                      Column(
                        children: [
                          if (shiftDetail.picture != null &&
                              shiftDetail.picture!.isNotEmpty) ...[
                            AppCacheImage(
                              imageUrl: shiftDetail.picture ?? '',
                              height: 140,
                              width: double.infinity,
                              borderRadius: 12,
                            ),
                          ] else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                'images/shift_location_default.jpg',
                                height: 140,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            IconsaxPlusLinear.location,
                            size: 20,
                            color: color,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: HeaderText(
                              shiftDetail.address ?? 'N/A',
                              fontSize: 16,
                              textOverflow: null,
                              maxLines: 3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      //Company Information
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: MelColors.text1Color.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  IconsaxPlusLinear.building,
                                  size: 20,
                                  color: MelColors.text1Color,
                                ),
                                SizedBox(width: 8),
                                BodyText("Company"),
                              ],
                            ),
                            SizedBox(height: 8),
                            HeaderText(
                              shiftDetail.company ?? 'N/A',
                              fontSize: 14,
                            ),
                            SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(
                                  IconsaxPlusLinear.calendar_1,
                                  size: 20,
                                  color: MelColors.text1Color,
                                ),
                                SizedBox(width: 8),
                                BodyText("Start Shift"),
                              ],
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                HeaderText(
                                  ShiftDetailUtils.formatDateOnly(
                                    shiftDetail.start,
                                  ),
                                  fontSize: 14,
                                ),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),

                                  decoration: BoxDecoration(
                                    color: MelColors.primaryColor.withValues(
                                      alpha: 0.2,
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(width: 8),
                                      Icon(
                                        IconsaxPlusLinear.clock_1,
                                        size: 16,
                                        color: MelColors.primaryColor,
                                      ),
                                      SizedBox(width: 4),
                                      BodyText(
                                        ShiftDetailUtils.formatTimeOnly(
                                          shiftDetail.start,
                                        ),
                                        color: MelColors.primaryColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      SizedBox(width: 8),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(
                                  IconsaxPlusLinear.calendar_1,
                                  size: 20,
                                  color: MelColors.text1Color,
                                ),
                                SizedBox(width: 8),
                                BodyText("End Shift"),
                              ],
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                HeaderText(
                                  ShiftDetailUtils.formatDateOnly(
                                    shiftDetail.end,
                                  ),
                                  fontSize: 14,
                                ),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 8,
                                  ),

                                  decoration: BoxDecoration(
                                    color: MelColors.primaryColor.withValues(
                                      alpha: 0.2,
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(width: 8),
                                      Icon(
                                        IconsaxPlusLinear.clock_1,
                                        size: 16,
                                        color: MelColors.primaryColor,
                                      ),
                                      SizedBox(width: 4),
                                      BodyText(
                                        ShiftDetailUtils.formatTimeOnly(
                                          shiftDetail.end,
                                        ),
                                        color: MelColors.primaryColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      SizedBox(width: 8),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      //Shift Details
                      SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(IconsaxPlusLinear.building_3, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: HeaderText(
                              shiftDetail.placeName ?? "N/A",
                              fontSize: 24,
                              maxLines: 3,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: MelColors.text1Color.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BodyText("Shift details"),
                            SizedBox(height: 8),
                         
                            Text(
                              shiftDetail.description == null ||
                                      shiftDetail.description == ""
                                  ? 'No Details Provided'
                                  : shiftDetail.description!,
                              style: TextStyle(fontSize: 14),
                            ),
                            SizedBox(height: 16),
                            BodyText("Work Partners"),
                            SizedBox(height: 8),
                            if (shiftDetail.assignedUsers != null &&
                                shiftDetail.assignedUsers!.isNotEmpty) ...[
                              SizedBox(
                                height: 60,
                                child: ListView.separated(
                                  shrinkWrap: true,
                                  scrollDirection: Axis.horizontal,
                                  itemCount: shiftDetail.assignedUsers!.length,
                                  separatorBuilder:
                                      (context, index) =>
                                          const SizedBox(width: 10),
                                  itemBuilder: (context, index) {
                                    final user =
                                        shiftDetail.assignedUsers![index];
                                    return _buildPartnerAvatar(user);
                                  },
                                ),
                              ),
                              const SizedBox(height: 25),
                            ] else ...[
                              HeaderText(
                                "No Work Partners Assigned",
                                fontSize: 14,
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 20),
                      _buildAssignedShiftStatusBadge(shiftDetail),
                      _buildUnifiedCancelButton(shiftDetail),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!widget.isAdmin) ...[
                            const SizedBox(height: 16),
                            ..._buildShiftResponseButtons(shiftDetail),
                            const SizedBox(height: 30),
                          ],

                          // Attendance Section
                          if (shiftDetail.userAttendance != null) ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: MelColors.text1Color.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),

                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.start,
                                    children: [
                                      Icon(
                                        IconsaxPlusLinear.calendar_tick,
                                        size: 24,
                                        color: MelColors.text1Color,
                                      ),
                                      SizedBox(width: 15),
                                      HeaderText('Attendance', fontSize: 18),
                                    ],
                                  ),
                                  const SizedBox(height: 21),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                IconsaxPlusLinear.login,
                                                color: MelColors.text1Color,
                                              ),
                                              SizedBox(width: 4),
                                              BodyText(
                                                'Clocked in',
                                                fontSize: 20,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 11),
                                          HeaderText(
                                            hasClockIn
                                                ? ShiftDetailUtils.formatTime(
                                                  userAttendance!['clock_in_time'],
                                                )
                                                : '--:--',
                                            fontSize: 24,
                                          ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                IconsaxPlusLinear.logout,
                                                color: MelColors.text1Color,
                                              ),
                                              SizedBox(width: 4),
                                              BodyText(
                                                'Clocked Out',
                                                fontSize: 20,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 13),
                                          HeaderText(
                                            shiftDetail.userAttendance?['clock_out_time'] !=
                                                    null
                                                ? ShiftDetailUtils.formatTime(
                                                  shiftDetail
                                                      .userAttendance!['clock_out_time'],
                                                )
                                                : '--:--',
                                            fontSize: 24,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          if (!widget.isAdmin) ...[
                            ..._buildGuardActionButtons(shiftDetail),
                            const SizedBox(height: 20),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildAssignedShiftStatusBadge(StaffShiftDetailModel shiftDetail) {
    final isCancelled =
        shiftDetail.status == 'cancelled' ||
        shiftDetail.response?.toLowerCase() == 'cancelled';
    final isDeclined = shiftDetail.response?.toLowerCase() == 'declined';

    if (!isCancelled && !isDeclined) return const SizedBox.shrink();

    final label = isCancelled ? 'CANCELLED' : 'DECLINED';
    final badgeColor =
        isCancelled ? const Color(0xFF942D0B) : Colors.orange.shade800;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isCancelled
                ? IconsaxPlusLinear.close_circle
                : IconsaxPlusLinear.slash,
            color: badgeColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: badgeColor,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnifiedCancelButton(StaffShiftDetailModel shiftDetail) {
    final isCancelled =
        shiftDetail.status == 'cancelled' ||
        shiftDetail.response?.toLowerCase() == 'cancelled';
    final isDeclined = shiftDetail.response?.toLowerCase() == 'declined';
    final endTime =
        shiftDetail.end != null ? DateTime.tryParse(shiftDetail.end!) : null;
    final isPast = endTime != null && endTime.isBefore(DateTime.now());

    if (isCancelled || isDeclined || isPast) return const SizedBox.shrink();

    // For guard, only show when they have accepted/seen the shift
    if (!widget.isAdmin) {
      final response = shiftDetail.response?.toLowerCase() ?? '';
      if (response != 'accepted' && response != 'seen') {
        return const SizedBox.shrink();
      }
    }

    return Column(
      children: [
        SizedBox(
          height: 48,
          width: double.infinity,
          child: ElevatedButton(
            onPressed:
                widget.isAdmin ? _handleUnassignStaff : _handleCancelShift,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF942D0B),
              padding: const EdgeInsets.symmetric(vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(IconsaxPlusLinear.close_circle, color: Colors.white),
                const SizedBox(width: 8),
                const Text(
                  'Cancel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPartnerAvatar(AssignedUsers user) {
    return Column(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: MelColors.primaryColor.withValues(alpha: 0.2),
          child: Text(
            user.fullName != null && user.fullName!.isNotEmpty
                ? user.fullName![0].toUpperCase()
                : 'U',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: MelColors.primaryColor,
            ),
          ),
        ),
        SizedBox(height: 2),
        HeaderText(user.fullName ?? 'N/A', fontSize: 14),
      ],
    );
  }
}
