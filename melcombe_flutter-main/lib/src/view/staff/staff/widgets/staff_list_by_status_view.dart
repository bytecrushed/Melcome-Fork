import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_profile_view.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_card.dart'; // Reuse existing card

class StaffListByStatusView extends ConsumerStatefulWidget {
  final String status; // 'suspended' or 'closed'

  const StaffListByStatusView({super.key, required this.status});

  @override
  ConsumerState<StaffListByStatusView> createState() =>
      _StaffListByStatusViewState();
}

class _StaffListByStatusViewState extends ConsumerState<StaffListByStatusView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = ref.read(staffNotifierProvider);
      if (state.closedStaffStatus.isInitial ||
          state.suspendedStaffStatus.isInitial) {
        ref
            .read(staffNotifierProvider.notifier)
            .fetchStaffByStatus(widget.status);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final staffState = ref.watch(staffNotifierProvider);
    final isSuspended = widget.status == 'suspended';

    final list =
        isSuspended ? staffState.suspendedStaff : staffState.closedStaff;
    final status =
        isSuspended
            ? staffState.suspendedStaffStatus
            : staffState.closedStaffStatus;

    if (status.isLoading) {
      return Center(
        child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
      );
    }

    if (list.isEmpty) {
      final icon =
          isSuspended
              ? IconsaxPlusLinear.user_minus
              : IconsaxPlusLinear.user_remove;
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No ${widget.status} staff found',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref
                    .read(staffNotifierProvider.notifier)
                    .fetchStaffByStatus(widget.status);
              },
              icon: Icon(IconsaxPlusLinear.refresh),
              label: Text('Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: MelColors.primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh:
          () async => ref
              .read(staffNotifierProvider.notifier)
              .fetchStaffByStatus(widget.status),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 12, bottom: 80),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final staff = list[index];
          return StaffCard(
            staff: staff,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => StaffProfileView(
                        staffId: staff.id!,
                        pendingAdminApproval: false,
                        name: staff.name ?? 'Staff',
                        underReview: false,
                      ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
