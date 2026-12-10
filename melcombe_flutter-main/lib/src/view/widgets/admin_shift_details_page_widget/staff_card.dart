import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/src/models/staff_shift_detail_model.dart';

class StaffCard extends StatelessWidget {
  final AssignedUsers user;

  const StaffCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: Colors.blue.shade100,
          backgroundImage:
              user.profilePic != null && user.profilePic!.isNotEmpty
                  ? NetworkImage(user.profilePic!)
                  : null,
          child:
              user.profilePic == null || user.profilePic!.isEmpty
                  ? Icon(IconsaxPlusBold.user, color: Colors.blue, size: 24)
                  : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.fullName ?? 'N/A',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (user.phone != null)
                Row(
                  children: [
                    Icon(
                      IconsaxPlusLinear.call,
                      size: 12,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      user.phone!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
