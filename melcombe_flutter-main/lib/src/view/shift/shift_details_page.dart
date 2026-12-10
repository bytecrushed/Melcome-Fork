import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/models/staff_shift_detail_model.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/dashboard/dashboard_notifier.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/shift/assign_shift_to_staff/assign_shift_to_staff.dart';
import 'package:melcombe/src/view/shift/edit_shift/edit_shift.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/widgets/admin_shift_details_page_widget/shift_detail_utils.dart';
import 'package:melcombe/src/view/widgets/confirmation_dialog.dart';
import 'package:melcombe/src/view/widgets/network_image.dart';
import 'package:oktoast/oktoast.dart';

class ShiftDetailPage extends ConsumerStatefulWidget {
  final int shiftId;

  const ShiftDetailPage({super.key, required this.shiftId});

  @override
  ConsumerState<ShiftDetailPage> createState() => _ShiftDetailScreenState();
}

class _ShiftDetailScreenState extends ConsumerState<ShiftDetailPage> {
  final color = MelColors.primaryColor;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchShiftDetail();
    });
  }

  Future<void> _fetchShiftDetail() async {
    final isAdmin =
        ref.read(authControllerProvider).loginModel?.role == 'admin';
    await ref
        .read(shiftNotifierProvider.notifier)
        .fetchShiftDetail(widget.shiftId, isAdmin: isAdmin);
  }

  Future<void> _handleCancelShift() async {
    final shiftDetail = ref.read(shiftNotifierProvider).shiftDetail;

    if (shiftDetail == null) return;

    final shiftLocation = shiftDetail.placeName ?? 'this shift';

    final confirmed = await showConfirmationDialog(
      context: context,
      title: 'Cancel Shift',
      message:
          'Are you sure you want to cancel the shift at $shiftLocation? This will unassign all staff and cannot be undone.',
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
      }
    }
  }

  ShiftModel _convertToShiftModel(StaffShiftDetailModel shiftDetail) {
    return ShiftModel(
      id: shiftDetail.id,
      assignId: shiftDetail.staffAssignmentId,
      placeName: shiftDetail.placeName,
      company: shiftDetail.company,
      postcode: shiftDetail.postcode,
      latitude: shiftDetail.latitude,
      longitude: shiftDetail.longitude,
      startTime: shiftDetail.start,
      endTime: shiftDetail.end,
      clockInTime: shiftDetail.userAttendance?.clockInTime,
      clockOutTime: shiftDetail.userAttendance?.clockOutTime,
      description: shiftDetail.description,
    );
  }

  @override
  Widget build(BuildContext context) {
    final shiftState = ref.watch(shiftNotifierProvider);
    final shiftDetailStatus = shiftState.shiftDetailStatus;
    final shiftDetail = shiftState.shiftDetail;

    // final theme = Theme.of(context);
    // final colorScheme = theme.colorScheme;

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
        actions: [
          if (shiftDetailStatus == AsyncStatus.success &&
              shiftDetail != null &&
              shiftDetail.start != null &&
              DateTime.tryParse(shiftDetail.start!) != null &&
              DateTime.tryParse(shiftDetail.start!)!.isAfter(DateTime.now()))
            IconButton(
              onPressed: () {
                final shiftModel = _convertToShiftModel(shiftDetail);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditShiftScreen(shiftId: shiftModel),
                  ),
                ).then((_) => _fetchShiftDetail());
              },
              icon: Icon(IconsaxPlusLinear.edit),
            ),
        ],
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
                      // Header Section with image
                      Column(
                        children: [
                          if (shiftDetail.picture != null &&
                              shiftDetail.picture!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AppCacheImage(
                                imageUrl: shiftDetail.picture ?? '',
                                height: 180,
                                width: double.infinity,
                                borderRadius: 12,
                              ),
                            )
                          else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.asset(
                                'images/shift_location_default.jpg',
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Location Header
                      Row(
                        children: [
                          Icon(
                            IconsaxPlusLinear.location,
                            color: color,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: HeaderText(
                              shiftDetail.address ?? 'Unknown Address',
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Company Information Card
                      Container(
                        padding: const EdgeInsets.symmetric(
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
                            // Company
                            Row(
                              children: [
                                Icon(IconsaxPlusLinear.buildings, size: 16),
                                const SizedBox(width: 8),
                                BodyText('Company'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            HeaderText(
                              shiftDetail.company ?? 'Unknown Company',
                              fontSize: 14,
                            ),
                            const SizedBox(height: 16),

                            // Start Shift
                            Row(
                              children: [
                                Icon(IconsaxPlusLinear.calendar_1, size: 16),
                                const SizedBox(width: 8),
                                BodyText('Start Shift'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: HeaderText(
                                    ShiftDetailUtils.formatDateOnly(
                                      shiftDetail.start,
                                    ),
                                    fontSize: 14,
                                  ),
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
                                      Icon(
                                        IconsaxPlusLinear.clock_1,
                                        color: color,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      BodyText(
                                        ShiftDetailUtils.formatTimeOnly(
                                          shiftDetail.start,
                                        ),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: color,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // End Shift
                            Row(
                              children: [
                                Icon(IconsaxPlusLinear.calendar_1, size: 16),
                                const SizedBox(width: 8),
                                BodyText('End Shift'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: HeaderText(
                                    ShiftDetailUtils.formatDateOnly(
                                      shiftDetail.end,
                                    ),
                                    fontSize: 14,
                                  ),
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
                                      Icon(
                                        IconsaxPlusLinear.clock_1,
                                        color: color,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 6),
                                      BodyText(
                                        ShiftDetailUtils.formatTimeOnly(
                                          shiftDetail.end,
                                        ),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: color,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Place Name
                      HeaderText(shiftDetail.placeName ?? 'N/A', fontSize: 24),
                      const SizedBox(height: 8),

                      // Shift Details Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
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
                                Icon(IconsaxPlusLinear.document_text, size: 16),
                                const SizedBox(width: 8),
                                BodyText('Shift Details'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              shiftDetail.description == null ||
                                      shiftDetail.description == ""
                                  ? 'No Details Provided'
                                  : shiftDetail.description!,
                              style: TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 16),
                            if (shiftDetail.assignedUsers != null &&
                                shiftDetail.assignedUsers!.isNotEmpty)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  BodyText('Work Partners'),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 60,
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      scrollDirection: Axis.horizontal,
                                      itemCount:
                                          shiftDetail.assignedUsers!.length,
                                      separatorBuilder:
                                          (context, index) =>
                                              const SizedBox(width: 12),
                                      itemBuilder: (context, index) {
                                        final user =
                                            shiftDetail.assignedUsers![index];
                                        return _buildPartnerAvatar(user);
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Status badge for cancelled / expired shifts
                      _buildShiftStatusBadge(shiftDetail),

                      // Admin action buttons — hidden when cancelled or shift is in the past
                      if (shiftDetail.status != 'cancelled' &&
                          (shiftDetail.end == null ||
                              DateTime.tryParse(shiftDetail.end!) == null ||
                              DateTime.tryParse(
                                shiftDetail.end!,
                              )!.isAfter(DateTime.now()))) ...[
                        // Admin: Assign Staff Button
                        if (shiftDetail.status == null)
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton(
                              onPressed: () {
                                final shiftModel = _convertToShiftModel(
                                  shiftDetail,
                                );
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => StaffToAssignShiftScreen(
                                          shift: shiftModel,
                                        ),
                                  ),
                                ).then((_) => _fetchShiftDetail());
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: color,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(
                                    IconsaxPlusLinear.user_add,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Assign Staff',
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
                        if (shiftDetail.status == null)
                          const SizedBox(height: 15),

                        // Admin: Cancel Shift Button
                        SizedBox(
                          height: 48,
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _handleCancelShift,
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
                                const Icon(
                                  IconsaxPlusLinear.close_circle,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  'Cancel Shift',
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
                      ],

                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildShiftStatusBadge(StaffShiftDetailModel shiftDetail) {
    final isCancelled = shiftDetail.status == 'cancelled';
    final endTime =
        shiftDetail.end != null ? DateTime.tryParse(shiftDetail.end!) : null;
    final isExpired =
        !isCancelled && endTime != null && endTime.isBefore(DateTime.now());

    if (!isCancelled && !isExpired) return const SizedBox.shrink();

    final label = isCancelled ? 'CANCELLED' : 'EXPIRED';
    final color = isCancelled ? const Color(0xFF942D0B) : Colors.grey.shade700;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isCancelled
                ? IconsaxPlusLinear.close_circle
                : IconsaxPlusLinear.clock,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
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
        const SizedBox(height: 2),
        HeaderText(user.fullName ?? 'N/A', fontSize: 14),
      ],
    );
  }
}
