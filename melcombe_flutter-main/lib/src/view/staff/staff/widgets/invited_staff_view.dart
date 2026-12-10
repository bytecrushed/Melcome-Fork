import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';

class InvitedStaffView extends ConsumerWidget {
  const InvitedStaffView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffState = ref.watch(staffNotifierProvider);
    final theme = Theme.of(context);

    if (staffState.invitedStaffStatus.isLoading) {
      return Center(
        child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
      );
    }

    if (staffState.invitedStaff.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(IconsaxPlusLinear.user_add, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No invited staff found',
              style: theme.textTheme.bodyLarge?.copyWith(color: Colors.grey),
            ),
            SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.read(staffNotifierProvider.notifier).fetchInvitedStaff();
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
          () async =>
              ref.read(staffNotifierProvider.notifier).fetchInvitedStaff(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 12, bottom: 80),
        itemCount: staffState.invitedStaff.length,
        itemBuilder: (context, index) {
          final staff = staffState.invitedStaff[index];
          return Container(
            height: 80,
            margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MelColors.text1Color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                // Email Icon Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    IconsaxPlusLinear.sms,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 8),

                // Staff Information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BodyText(
                        staff.email ?? 'No Email',
                        color: MelColors.text2Color,
                        fontWeight: FontWeight.w600,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      BodyText(
                        'Staff ID - ${staff.staffId ?? 'N/A'}',
                        fontSize: 12,
                      ),
                    ],
                  ),
                ),

                // Invited Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: MelColors.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'INVITED',
                    style: TextStyle(
                      color: MelColors.primaryColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
