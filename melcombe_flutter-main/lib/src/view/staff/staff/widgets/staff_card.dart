import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/view/widgets/user_avatar.dart';

class StaffCard extends StatelessWidget {
  final StaffModel staff;
  final VoidCallback onTap;

  const StaffCard({super.key, required this.staff, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 80,
        margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MelColors.text1Color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            // Profile Image
            AppUserAvatar(userId: staff.id!, userName: staff.name),
            const SizedBox(width: 8),

            // Staff Information
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BodyText(
                    staff.name ?? 'Unknown',
                    color: MelColors.text2Color,
                    fontWeight: FontWeight.w600,
                  ),
                  const SizedBox(height: 4),
                  BodyText(
                    'Staff ID - ${staff.staffId ?? 'N/A'}',
                    fontSize: 12,
                  ),
                ],
              ),
            ),

            // License Type Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: MelColors.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                (staff.licenceType ?? 'Steward').toUpperCase(),
                style: TextStyle(
                  color: MelColors.primaryColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
