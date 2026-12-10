import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/models/all_admin_shift_model.dart';
import 'package:melcombe/src/view/shift/shift_details_page.dart';

enum AllShiftStatus {
  cancelled('CANCELLED', Colors.red),
  active('ACTIVE', Colors.green),
  inactive('EXPIRED', Colors.grey);

  const AllShiftStatus(this.label, this.color);

  final String label;
  final Color color;

  static AllShiftStatus fromShift(BaseShifts shift) {
    if (shift.status?.toLowerCase() == 'cancelled') {
      return AllShiftStatus.cancelled;
    }
    final endTime = shift.end != null ? DateTime.tryParse(shift.end!) : null;
    final isPast = endTime != null && endTime.isBefore(DateTime.now());
    if (isPast) {
      return AllShiftStatus.inactive;
    }

    return AllShiftStatus.active;
  }
}

class AllShiftCard extends StatelessWidget {
  final BaseShifts shift;

  const AllShiftCard({super.key, required this.shift});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ShiftDetailPage(shiftId: shift.id ?? 0),
          ),
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 140,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: MelColors.text1Color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPlaceName(),
            const SizedBox(height: 8),

            // Divider
            Divider(
              height: 0.5,
              thickness: 0.5,
              color: MelColors.text1Color.withValues(alpha: 0.3),
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: _buildShiftTime()),
                Text(
                  shift.postcode ?? 'Unknown Postcode',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftTime() {
    return Column(
      spacing: 5,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Start: ',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Flexible(
              child: BodyText(
                shift.start != null
                    ? DateFormat(
                      'dd MMM yyyy: hh:mm a',
                    ).format(DateTime.parse(shift.start!).toLocal())
                    : 'N/A',
                fontSize: 12,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Text(
              'End: ',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            Flexible(
              child: BodyText(
                shift.end != null
                    ? DateFormat(
                      'dd MMM yyyy: hh:mm a',
                    ).format(DateTime.parse(shift.end!).toLocal())
                    : 'N/A',
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlaceName() {
    final status = AllShiftStatus.fromShift(shift);
    return Row(
      children: [
        Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: Color(0xffE3FCFE),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              shift.placeName != null && shift.placeName!.isNotEmpty
                  ? shift.placeName![0].toUpperCase()
                  : 'U',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BodyText(
                      shift.placeName ?? 'Unknown Location',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      color: MelColors.text2Color,
                      fontWeight: FontWeight.w600,
                    ),
                    BodyText(
                      shift.company ?? 'No Company Assigned',
                      fontSize: 12,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Container(
                padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(1234),
                ),
                alignment: Alignment.center,
                child: Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 10,
                    color: status.color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
