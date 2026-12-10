import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/staff/staff/widgets/pending_staff_card.dart';
import 'package:oktoast/oktoast.dart';

class PendingStaffView extends ConsumerWidget {
  const PendingStaffView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffState = ref.watch(staffNotifierProvider);
    final isLoading = staffState.pendingStaffStatus == AsyncStatus.loading;
    final hasError = staffState.pendingStaffStatus == AsyncStatus.error;

    // Listen for confirm staff status changes
    ref.listen(staffNotifierProvider, (previous, current) {
      if (previous?.confirmStaffStatus == AsyncStatus.loading &&
          current.confirmStaffStatus == AsyncStatus.success) {
        showToast(
          'Staff confirmed successfully',
          position: ToastPosition.bottom,
          backgroundColor: Colors.green,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      } else if (previous?.confirmStaffStatus != AsyncStatus.error &&
          current.confirmStaffStatus == AsyncStatus.error) {
        showToast(
          current.confirmError?.message ?? 'Failed to confirm staff',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    });

    return isLoading
        ? Center(child: SpinKitCircle(color: MelColors.primaryColor, size: 50))
        : hasError
        ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(IconsaxPlusLinear.info_circle, color: Colors.red, size: 48),
              SizedBox(height: 16),
              Text(
                'Failed to load pending staff',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  ref.read(staffNotifierProvider.notifier).fetchPendingStaff();
                },
                icon: Icon(IconsaxPlusLinear.refresh),
                label: Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MelColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        )
        : staffState.pendingStaff.isEmpty
        ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(IconsaxPlusLinear.clock, size: 48, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No pending staff available',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  ref.read(staffNotifierProvider.notifier).fetchPendingStaff();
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
        )
        : RefreshIndicator.adaptive(
          onRefresh: () async {
            await ref.read(staffNotifierProvider.notifier).fetchPendingStaff();
          },
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 12, bottom: 80),
            itemCount: staffState.pendingStaff.length,
            itemBuilder: (context, index) {
              final staff = staffState.pendingStaff[index];

              return PendingStaffCard(
                staff: staff,
                accessToken:
                    ref.read(authControllerProvider).loginModel!.accessToken ??
                    '',
              );
            },
          ),
        );
  }
}
