import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/view/staff/staff/staff_profile_view.dart';
import 'package:melcombe/src/view/widgets/user_avatar.dart';

class PendingStaffCard extends StatefulWidget {
  final StaffModel staff;
  final String accessToken;

  const PendingStaffCard({
    super.key,
    required this.staff,
    required this.accessToken,
  });

  @override
  State<PendingStaffCard> createState() => _PendingStaffCardState();
}

class _PendingStaffCardState extends State<PendingStaffCard> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (widget.staff.id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => StaffProfileView(
                    staffId: widget.staff.id!,
                    pendingAdminApproval: true,
                    name: widget.staff.name ?? 'Staff',
                    underReview: true,
                  ),
            ),
          );
        }
      },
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
            AppUserAvatar(
              userId: widget.staff.id!,
              userName: widget.staff.name,
            ),
            const SizedBox(width: 8),

            // Staff Information
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BodyText(
                    widget.staff.name ?? 'Unknown',
                    color: MelColors.text2Color,
                    fontWeight: FontWeight.w600,
                  ),
                  const SizedBox(height: 4),
                  BodyText(
                    'Staff ID - ${widget.staff.staffId ?? 'N/A'}',
                    fontSize: 12,
                  ),
                ],
              ),
            ),

            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'PENDING',
                style: TextStyle(
                  color: Colors.orange,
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
