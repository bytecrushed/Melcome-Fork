import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/models/staff_schedule.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/dashboard/weekly_schedule_notifier.dart';
import 'package:melcombe/src/view/shift/assigned_shift_details_page.dart';

const _kDayLabels = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

class WeeklyScheduleView extends ConsumerStatefulWidget {
  const WeeklyScheduleView({super.key});

  @override
  ConsumerState<WeeklyScheduleView> createState() => _WeeklyScheduleViewState();
}

class _WeeklyScheduleViewState extends ConsumerState<WeeklyScheduleView> {
  late DateTime _weekStart;
  final DateTime _today = DateTime.now();

  @override
  void initState() {
    super.initState();
    _weekStart = _mondayOf(DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchSchedule());
  }

  // ── helpers ──────────────────────────────────────────────────────────────

  DateTime _mondayOf(DateTime d) =>
      DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  String _fmt(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<UnitSchedule>? _shiftsFor(Calendar? cal, int index) {
    if (cal == null) return null;
    return switch (index) {
      0 => cal.l0,
      1 => cal.l1,
      2 => cal.l2,
      3 => cal.l3,
      4 => cal.l4,
      5 => cal.l5,
      6 => cal.l6,
      _ => null,
    };
  }

  int _totalHours(Calendar? cal) {
    if (cal == null) return 0;
    int minutes = 0;
    for (int i = 0; i < 7; i++) {
      for (final s in _shiftsFor(cal, i) ?? []) {
        if (s.start != null && s.end != null) {
          try {
            minutes +=
                DateTime.parse(
                  s.end!,
                ).difference(DateTime.parse(s.start!)).inMinutes;
          } catch (_) {}
        }
      }
    }
    return (minutes / 60).round();
  }

  // ── data ─────────────────────────────────────────────────────────────────

  void _fetchSchedule() {
    final end = _weekStart.add(const Duration(days: 6));
    ref
        .read(weeklyScheduleNotifierProvider.notifier)
        .fetchWeeklySchedule(weekStart: _fmt(_weekStart), weekEnd: _fmt(end));
  }

  void _prevWeek() {
    setState(() => _weekStart = _weekStart.subtract(const Duration(days: 7)));
    _fetchSchedule();
  }

  void _nextWeek() {
    setState(() => _weekStart = _weekStart.add(const Duration(days: 7)));
    _fetchSchedule();
  }

  // ── build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(weeklyScheduleNotifierProvider);
    final cal = state.schedule?.calendar;
    final weekEnd = _weekStart.add(const Duration(days: 6));

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          _buildTopBar(context),
          _buildDayStrip(cal),
          _buildRangeBar(cal, weekEnd),
          const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
          Expanded(child: _buildBody(context, state, cal)),
        ],
      ),
    );
  }

  // ── top bar (primary colour, back + month title) ──────────────────────────

  Widget _buildTopBar(BuildContext context) {
    return Container(
      color: MelColors.primaryColor,
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top,
        left: 4,
        right: 16,
        bottom: 4,
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(IconsaxPlusLinear.arrow_left, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Text(
              DateFormat('MMMM yyyy').format(_weekStart),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // balance the row width
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  // ── day number strip ───────────────────────────────────────────────────────

  Widget _buildDayStrip(Calendar? cal) {
    final todayNorm = DateTime(_today.year, _today.month, _today.day);

    return Container(
      color: MelColors.primaryColor,
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          _ArrowBtn(icon: Icons.chevron_left, onTap: _prevWeek),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(7, (i) {
                final day = _weekStart.add(Duration(days: i));
                final dayNorm = DateTime(day.year, day.month, day.day);
                final isToday = _sameDay(dayNorm, todayNorm);
                final hasShift = (_shiftsFor(cal, i) ?? []).isNotEmpty;

                return _DayCell(
                  day: day.day,
                  label: _kDayLabels[i],
                  isToday: isToday,
                  hasShift: hasShift,
                );
              }),
            ),
          ),
          _ArrowBtn(icon: Icons.chevron_right, onTap: _nextWeek),
        ],
      ),
    );
  }

  // ── week range + hours bar ─────────────────────────────────────────────────

  Widget _buildRangeBar(Calendar? cal, DateTime weekEnd) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${DateFormat('d MMM').format(_weekStart)} – '
            '${DateFormat('d MMM').format(weekEnd)}',
            style: const TextStyle(fontSize: 13, color: Colors.black45),
          ),
          Text(
            '${_totalHours(cal)}h',
            style: const TextStyle(fontSize: 13, color: Colors.black45),
          ),
        ],
      ),
    );
  }

  // ── body: loading / error / list ───────────────────────────────────────────

  Widget _buildBody(
    BuildContext context,
    WeeklyScheduleState state,
    Calendar? cal,
  ) {
    if (state.status.isLoading) {
      return Center(
        child: SpinKitFadingCircle(color: MelColors.primaryColor, size: 50),
      );
    }

    if (state.status.isError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              IconsaxPlusBold.info_circle,
              size: 64,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 16),
            Text(
              state.failure?.message ?? 'Failed to load schedule',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchSchedule,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return _buildWeekList(cal);
  }

  // ── week list (7 day rows) ─────────────────────────────────────────────────

  Widget _buildWeekList(Calendar? cal) {
    final todayNorm = DateTime(_today.year, _today.month, _today.day);

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: 7,
      separatorBuilder:
          (_, __) =>
              const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
      itemBuilder: (context, i) {
        final day = _weekStart.add(Duration(days: i));
        final dayNorm = DateTime(day.year, day.month, day.day);
        final isToday = _sameDay(dayNorm, todayNorm);
        final shifts = _shiftsFor(cal, i) ?? [];

        return Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day number + label
              SizedBox(
                width: 44,
                child: Column(
                  children: [
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color:
                            isToday ? MelColors.primaryColor : Colors.black87,
                      ),
                    ),
                    Text(
                      _kDayLabels[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color:
                            isToday ? MelColors.primaryColor : Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Shifts or empty message
              Expanded(
                child:
                    shifts.isNotEmpty
                        ? Column(
                          children:
                              shifts
                                  .map((s) => _buildShiftCard(context, s))
                                  .toList(),
                        )
                        : Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            isToday
                                ? 'No shift today, just relax.'
                                : 'No shift scheduled.',
                            style: TextStyle(
                              fontSize: 14,
                              color: isToday ? Colors.black87 : Colors.black38,
                              fontWeight:
                                  isToday ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                        ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── shift card (orange) ────────────────────────────────────────────────────

  Widget _buildShiftCard(BuildContext context, UnitSchedule shift) {
    String timeLine = '';
    String durationLabel = '';

    if (shift.start != null && shift.end != null) {
      try {
        final start = DateTime.parse(shift.start!).toLocal();
        final end = DateTime.parse(shift.end!).toLocal();
        final dur = end.difference(start);
        final h = dur.inHours;
        final m = dur.inMinutes.remainder(60);
        timeLine =
            '${DateFormat('h:mm a').format(start)} - ${DateFormat('h:mm a').format(end)}';
        durationLabel = m > 0 ? ' • ${h}h ${m}min' : ' • ${h}h';
      } catch (_) {}
    }

    return GestureDetector(
      onTap: () {
        if (shift.shiftId != null) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (_) => AssignedShiftDetailPage(
                    assignmentId: shift.assignmentId ?? 0,
                    shiftId: shift.shiftId!,
                    isAdmin:
                        ref.read(authControllerProvider).loginModel?.role ==
                        'admin',
                  ),
            ),
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF47B34),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$timeLine$durationLabel',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    shift.placeName ?? 'Unknown Location',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (shift.postcode != null) ...[
                  const Text(' • ', style: TextStyle(color: Colors.white70)),
                  Text(
                    shift.postcode!,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── small reusable widgets ─────────────────────────────────────────────────────

class _ArrowBtn extends StatelessWidget {
  const _ArrowBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.label,
    required this.isToday,
    required this.hasShift,
  });

  final int day;
  final String label;
  final bool isToday;
  final bool hasShift;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: isToday ? Colors.white : Colors.white60,
            fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isToday ? Colors.white : Colors.transparent,
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isToday ? MelColors.primaryColor : Colors.white70,
            ),
          ),
        ),
        const SizedBox(height: 4),
        hasShift
            ? Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
            )
            : const SizedBox(height: 6),
      ],
    );
  }
}
