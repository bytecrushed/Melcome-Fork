import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';

class HorizontalDateCalendar extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;

  const HorizontalDateCalendar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  State<HorizontalDateCalendar> createState() => _HorizontalDateCalendarState();
}

class _HorizontalDateCalendarState extends State<HorizontalDateCalendar> {
  late final ScrollController _scrollController;
  final int _centerIndex = 3650; // 10 years in days
  final double _itemWidth = 68.0; // 60 width + 8 margin

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToSelectedDate(animate: false),
    );
  }

  @override
  void didUpdateWidget(covariant HorizontalDateCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != oldWidget.selectedDate) {
      _scrollToSelectedDate(animate: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelectedDate({bool animate = true}) {
    if (!_scrollController.hasClients) return;

    final today = DateTime.now();

    // Normalize dates to ignore time components for accurate day difference
    final todayDate = DateTime(today.year, today.month, today.day);
    final selectedDate = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );

    final diff = selectedDate.difference(todayDate).inDays;
    final targetIndex = _centerIndex + diff;

    final double screenWidth = MediaQuery.of(context).size.width;
    final double offset =
        (targetIndex * _itemWidth) - (screenWidth / 2) + (_itemWidth / 2);

    final clampedOffset = offset.clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );

    if (animate) {
      _scrollController.animateTo(
        clampedOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _scrollController.jumpTo(clampedOffset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayYear = today.year;
    final todayMonth = today.month;
    final todayDay = today.day;

    return Container(
      height: 80,
      decoration: BoxDecoration(color: Colors.transparent),
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemExtent: _itemWidth,
        itemCount: 7300, // 20 years total
        itemBuilder: (context, index) {
          final daysFromToday = index - _centerIndex;
          final date = today.add(Duration(days: daysFromToday));

          final isSelected =
              date.year == widget.selectedDate.year &&
              date.month == widget.selectedDate.month &&
              date.day == widget.selectedDate.day;

          final isToday =
              date.year == todayYear &&
              date.month == todayMonth &&
              date.day == todayDay;

          return GestureDetector(
            onTap: () => widget.onDateSelected(date),
            child: Container(
              width: 60,
              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? MelColors.primaryColor : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color:
                      isSelected
                          ? MelColors.primaryColor
                          : isToday
                          ? MelColors.primaryColor.withValues(alpha: 0.3)
                          : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(date).toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : MelColors.text1Color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    date.day.toString(),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : MelColors.text1Color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('MMM').format(date).toUpperCase(),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color:
                          isSelected
                              ? Colors.white.withValues(alpha: 0.9)
                              : MelColors.text1Color,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
