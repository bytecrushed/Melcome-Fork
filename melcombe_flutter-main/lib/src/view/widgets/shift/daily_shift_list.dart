import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/models/all_admin_shift_model.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/view/shift/widgets/all_shift_card.dart';
import 'package:melcombe/src/view/widgets/shift/shift_card.dart';

class DailyShiftList extends StatelessWidget {
  final List<ShiftModel> assignedShifts;
  final List<BaseShifts> allShifts;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasError;
  final bool isAdmin;
  final bool isAssignedView;
  final String? errorMessage;
  final DateTime selectedDate;
  final Future<void> Function() onRefresh;
  final ScrollController? scrollController;

  const DailyShiftList({
    super.key,
    required this.assignedShifts,
    required this.isLoading,
    required this.hasError,
    this.isLoadingMore = false,
    this.allShifts = const [],
    this.isAdmin = false,
    this.isAssignedView = true,
    this.errorMessage,
    required this.selectedDate,
    required this.onRefresh,
    this.scrollController,
  });

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Filters out shifts that only end on the selected date but started on a
  /// different day (carry-over / overnight shifts).
  bool _shouldShowAssignedShift(ShiftModel shift) {
    if (shift.endTime == null) return true;
    final endDate = DateTime.tryParse(shift.endTime!);
    if (endDate == null) return true;
    if (!_isSameDay(endDate, selectedDate)) return true;
    // End date matches selected date — only hide if start date is different
    if (shift.startTime == null) return true;
    final startDate = DateTime.tryParse(shift.startTime!);
    if (startDate == null) return true;
    return _isSameDay(startDate, selectedDate);
  }

  bool _shouldShowBaseShift(BaseShifts shift) {
    if (shift.end == null) return true;
    final endDate = DateTime.tryParse(shift.end!);
    if (endDate == null) return true;
    if (!_isSameDay(endDate, selectedDate)) return true;
    if (shift.start == null) return true;
    final startDate = DateTime.tryParse(shift.start!);
    if (startDate == null) return true;
    return _isSameDay(startDate, selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    // Filter out carry-over shifts whose end date matches the viewing date
    final filteredAssignedShifts =
        assignedShifts.where(_shouldShowAssignedShift).toList();
    final filteredAllShifts = allShifts.where(_shouldShowBaseShift).toList();

    // 1. Initial Loading (No data yet)
    if (isLoading && filteredAssignedShifts.isEmpty) {
      return Center(
        child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
      );
    }

    // 2. Error State
    if (hasError && errorMessage != "No shifts found for user") {
      return _buildErrorState();
    }

    // 3. Empty State
    if (isAssignedView
        ? filteredAssignedShifts.isEmpty
        : filteredAllShifts.isEmpty) {
      return _buildEmptyState();
    }

    // 4. List Content
    return RefreshIndicator.adaptive(
      onRefresh: onRefresh,
      child: Stack(
        children: [
          ListView.separated(
            controller: scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            itemCount:
                (isAssignedView
                    ? filteredAssignedShifts.length
                    : filteredAllShifts.length) +
                (isLoadingMore ? 1 : 0),
            shrinkWrap: true,
            physics: const AlwaysScrollableScrollPhysics(),
            separatorBuilder: (context, index) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final length =
                  isAssignedView
                      ? filteredAssignedShifts.length
                      : filteredAllShifts.length;
              if (isLoadingMore && index >= length) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SpinKitCircle(
                      color: MelColors.primaryColor,
                      size: 30,
                    ),
                  ),
                );
              }

              if (isAssignedView) {
                final shift = filteredAssignedShifts[index];
                final type = ShiftListType.fromShift(shift: shift);

                return ShiftCard(
                  shift: shift,
                  shiftListType: type,
                  isAdmin: isAdmin,
                );
              } else {
                final shift = filteredAllShifts[index];
                return AllShiftCard(shift: shift);
              }
            },
          ),
          // Loading Overlay (for pull-to-refresh or background updates)
          if (isLoading &&
              (isAssignedView
                  ? filteredAssignedShifts.isNotEmpty
                  : filteredAllShifts.isNotEmpty))
            Positioned(top: 8, left: 0, right: 0, child: _buildLoadingToast()),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, color: Colors.red, size: 50),
          const SizedBox(height: 8),
          const Text(
            'Failed to load shifts',
            style: TextStyle(color: Colors.red, fontSize: 16),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => onRefresh(),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.calendar_today, color: Colors.grey, size: 50),
          const SizedBox(height: 8),
          Text(
            'No shifts for ${DateFormat('MMM dd, yyyy').format(selectedDate)}',
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 150,
            child: OutlinedButton(
              onPressed: () => onRefresh(),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: MelColors.primaryColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Refresh',
                style: TextStyle(
                  color: MelColors.primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingToast() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: MelColors.primaryColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Loading...',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
