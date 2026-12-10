import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/view/shift/assigned_shift_details_page.dart';

enum AssignStatus {
  accepted,
  declined,
  pending;

  bool get isAccepted => this == AssignStatus.accepted;
  bool get isDeclined => this == AssignStatus.declined;
  bool get isPending => this == AssignStatus.pending;
}

enum ShiftListType {
  accepted('Accepted', Colors.blue),
  ongoing('Ongoing', Colors.orange),
  pending('Waiting', Colors.grey),
  completed('Done', Colors.green),
  rejected('Rejected', Colors.red),
  cancelled('Cancelled', Colors.red),
  seen('Acknowledged', Colors.blue),
  noShow('NO_SHOW', Colors.deepPurple),
  missedClockout('MISSED CLOCKOUT', Colors.deepOrange);

  const ShiftListType(this.label, this.color);

  final String label;
  final Color color;

  // Get type from string
  static ShiftListType fromShift({required ShiftModel shift}) {
    // final response = shift.response?.toLowerCase() ?? 'pending';
    final status = shift.status;
    final hasClockIn = shift.clockInTime != null;
    final hasClockOut = shift.clockOutTime != null;
    final endTime =
        shift.endTime != null ? DateTime.tryParse(shift.endTime!) : null;
    final now = DateTime.now();
    final isPast = endTime != null && endTime.isBefore(now);
    final isAfterBuffer =
        endTime != null &&
        endTime.add(const Duration(hours: 1)).isBefore(now);

    if (status == 'pending') {
      if (isPast) {
        return ShiftListType.noShow;
      }
      return ShiftListType.pending;
    } else if (status == 'seen' ||
        status == 'accepted' ||
        status == 'ongoing') {
      // if (status == 'completed') {
      //   return ShiftListType.completed;
      // }
      if (hasClockIn) {
        if (isAfterBuffer && !hasClockOut) {
          return ShiftListType.missedClockout;
        }
        return ShiftListType.ongoing;
      }
      if (isPast) {
        return ShiftListType.noShow;
      }
      return status == 'seen' ? ShiftListType.seen : ShiftListType.accepted;
    } else if (status == 'declined' || status == 'rejected') {
      return ShiftListType.rejected;
    } else if (status == 'cancelled') {
      return ShiftListType.cancelled;
    } else if (status == 'ongoing') {
      if (hasClockIn && !hasClockOut) {
        if (isAfterBuffer) {
          return ShiftListType.missedClockout;
        }
        return ShiftListType.ongoing;
      }
      if (isPast && !hasClockIn) {
        return ShiftListType.noShow;
      }
      return ShiftListType.ongoing;
    } else if (status == 'completed') {
      return ShiftListType.completed;
    } else {
      return ShiftListType.pending;
    }
  }
}

class ShiftCard extends ConsumerStatefulWidget {
  final ShiftModel shift;
  final VoidCallback? onEdit;
  final VoidCallback? onAssignStaff;
  final VoidCallback? onDeclineShift;
  final VoidCallback? onAcceptShift;
  final VoidCallback? onClockIn;
  final VoidCallback? onClockOut;
  // final bool isAssigned;
  final AssignStatus assignStatus;
  final ShiftListType shiftListType;
  final bool isAdmin;

  const ShiftCard({
    super.key,
    required this.shift,
    this.onEdit,
    this.onAssignStaff,
    this.onDeclineShift,
    this.onAcceptShift,
    this.onClockIn,
    this.onClockOut,
    // this.isAssigned = false,
    this.assignStatus = AssignStatus.pending,
    required this.shiftListType,
    this.isAdmin = false,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ShiftCardState();
}

class _ShiftCardState extends ConsumerState<ShiftCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Start timer for active shifts with clock in time
    if (widget.shiftListType == ShiftListType.ongoing &&
        widget.shift.clockInTime != null &&
        widget.shift.clockOutTime == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        if (widget.shift.id != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => AssignedShiftDetailPage(
                    assignmentId: widget.shift.assignId ?? 0,
                    shiftId: widget.shift.id!,
                    isAdmin: widget.isAdmin,
                  ),
            ),
          );
        }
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
            _buildPlaceName(isAdmin: widget.isAdmin),

            // const SizedBox(height: 20),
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
                  widget.shift.postcode ?? 'Unknown Postcode',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
        ), // Close Column
      ), // Close Container (child of InkWell)
    ); // Close InkWell
  }

  Column _buildShiftTime() {
    return Column(
      spacing: 5,
      children: [
        Row(
          children: [
            Text(
              'Start: ',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            // 5 Dec 2025: 11:30am
            BodyText(
              widget.shift.startTime != null
                  ? DateFormat(
                    'dd MMM yyyy: hh:mm a',
                  ).format(DateTime.parse(widget.shift.startTime!).toLocal())
                  : 'N/A',
              fontSize: 12,
            ),
          ],
        ),
        Row(
          children: [
            Text(
              'End: ',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            BodyText(
              widget.shift.startTime != null
                  ? DateFormat(
                    'dd MMM yyyy: hh:mm a',
                  ).format(DateTime.parse(widget.shift.endTime!).toLocal())
                  : 'N/A',
              fontSize: 12,
            ),
          ],
        ),
      ],
    );
  }

  Row _buildPlaceName({required bool isAdmin}) {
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
              widget.shift.placeName != null &&
                      widget.shift.placeName!.isNotEmpty
                  ? widget.shift.placeName![0].toUpperCase()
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
                      widget.shift.placeName ?? 'Unknown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      color: MelColors.text2Color,
                      fontWeight: FontWeight.w600,
                    ),
                    BodyText(
                      widget.shift.company ?? 'No Company Assigned',
                      fontSize: 12,
                    ),
                  ],
                ),
              ),
              // Spacer(),
              Container(
                padding: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: BoxDecoration(
                  color: widget.shiftListType.color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(1234),
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.shiftListType.name.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    color: widget.shiftListType.color,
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

extension StringExtension on String {
  String capitalizeFirst() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }
}
