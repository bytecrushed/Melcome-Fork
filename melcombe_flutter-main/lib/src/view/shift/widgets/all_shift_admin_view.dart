import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/widgets/shift/index.dart';

class AllShiftsAdminView extends ConsumerStatefulWidget {
  const AllShiftsAdminView({super.key});

  @override
  ConsumerState<AllShiftsAdminView> createState() => _AllShiftsViewState();
}

class _AllShiftsViewState extends ConsumerState<AllShiftsAdminView> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    final state = ref.read(shiftNotifierProvider);
    if (state.hasMoreShifts && state.allShiftStatus != AsyncStatus.loading) {
      setState(() {
        _isLoadingMore = true;
      });
      await ref.read(shiftNotifierProvider.notifier).loadMoreShifts();
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  void _onDateSelected(DateTime date) {
    ref.read(shiftNotifierProvider.notifier).setAllShiftDateTime(date);
    ref.read(shiftNotifierProvider.notifier).fetchShifts();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentDate = ref.watch(shiftNotifierProvider).allShiftsDate;
    final shiftState = ref.watch(shiftNotifierProvider);
    final isLoadingShifts =
        shiftState.allShiftStatus.isLoading && shiftState.allShiftsList.isEmpty;
    final hasError =
        shiftState.allShiftStatus.isError && shiftState.allShiftsList.isEmpty;

    return Column(
      children: [
        HorizontalDateCalendar(
          selectedDate: currentDate,
          onDateSelected: _onDateSelected,
        ),
        Expanded(
          child: DailyShiftList(
            scrollController: _scrollController,
            assignedShifts: [],
            allShifts: shiftState.allShiftsList,
            isAdmin: true,
            isAssignedView: false,
            isLoading: isLoadingShifts,
            isLoadingMore: _isLoadingMore,
            hasError: hasError,
            errorMessage: shiftState.failure?.message,
            selectedDate: currentDate,
            onRefresh: () async {
              await ref.read(shiftNotifierProvider.notifier).fetchShifts();
            },
          ),
        ),
      ],
    );
  }
}
