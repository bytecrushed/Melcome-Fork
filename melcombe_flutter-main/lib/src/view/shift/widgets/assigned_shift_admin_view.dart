import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/widgets/shift/index.dart';

class AssignedShiftsAdminView extends ConsumerStatefulWidget {
  const AssignedShiftsAdminView({super.key});

  @override
  ConsumerState<AssignedShiftsAdminView> createState() => _ShiftScreenState();
}

class _ShiftScreenState extends ConsumerState<AssignedShiftsAdminView> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(shiftNotifierProvider.notifier).loadMoreAssignedShifts();
    }
  }

  void _onDateSelected(DateTime date) {
    ref.read(shiftNotifierProvider.notifier).setAssignShiftDateTime(date);
    ref.read(shiftNotifierProvider.notifier).fetchAssignedShifts();
  }

  @override
  Widget build(BuildContext context) {
    final currentDate = ref.watch(shiftNotifierProvider).assignedShiftsDate;
    final shiftState = ref.watch(shiftNotifierProvider);
    final isLoadingShifts =
        shiftState.allAssignedShiftStatus.isLoading &&
        shiftState.assignedShifts.isEmpty;
    final isLoadingMore =
        shiftState.allAssignedShiftStatus.isLoading &&
        shiftState.assignedShifts.isNotEmpty;
    final hasError = shiftState.allAssignedShiftStatus.isError;

    return Column(
      children: [
        HorizontalDateCalendar(
          selectedDate: currentDate,
          onDateSelected: _onDateSelected,
        ),

        Expanded(
          child: DailyShiftList(
            assignedShifts:
                shiftState.assignedShifts.map((e) => e.toShift()).toList(),
            isAdmin: true,
            isLoading: isLoadingShifts,
            isLoadingMore: isLoadingMore,
            hasError: hasError,
            errorMessage: shiftState.failure?.message,
            selectedDate: currentDate,
            scrollController: _scrollController,
            onRefresh: () async {
              await ref
                  .read(shiftNotifierProvider.notifier)
                  .fetchAssignedShifts();
            },
          ),
        ),
      ],
    );
  }
}
