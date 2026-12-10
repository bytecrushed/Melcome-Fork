import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/models/attendance_model.dart';
import 'package:melcombe/src/view/attendance/attendance_notifier.dart';
import 'package:intl/intl.dart';

class AttendancePage extends ConsumerStatefulWidget {
  const AttendancePage({super.key});

  @override
  ConsumerState<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends ConsumerState<AttendancePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref
              .read(attendanceNotifierProvider)
              .staffAttendanceStatus
              .isInitial ||
          ref.read(attendanceNotifierProvider).staffAttendanceStatus.isError ||
          ref.read(attendanceNotifierProvider).attendanceList.isEmpty) {
        ref.read(attendanceNotifierProvider.notifier).fetchAllAttendance();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final attendanceState = ref.watch(attendanceNotifierProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Staff Attendance",
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: colorScheme.primary,
        leading: IconButton(
          icon: const Icon(IconsaxPlusLinear.arrow_left, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Filter icon for date selection
          IconButton(
            icon: const Icon(IconsaxPlusLinear.calendar, color: Colors.white),
            onPressed: () => _showDateFilterOptions(context),
          ),
        ],
        bottom:
            attendanceState.selectedDate != null
                ? PreferredSize(
                  preferredSize: const Size.fromHeight(50),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    width: double.infinity,
                    color: colorScheme.primaryContainer,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Filtered by date: ${DateFormat('dd/MM/yyyy').format(attendanceState.selectedDate!)}",
                            style: TextStyle(
                              color: colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: colorScheme.onPrimaryContainer,
                          ),
                          onPressed: () {
                            ref
                                .read(attendanceNotifierProvider.notifier)
                                .clearFilter();
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                )
                : null,
      ),
      body:
          attendanceState.staffAttendanceStatus.isLoading
              ? const Center(
                child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
              )
              : attendanceState.staffAttendanceStatus.isError
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: colorScheme.error,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      attendanceState.failure?.message ?? 'An error occurred',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        ref
                            .read(attendanceNotifierProvider.notifier)
                            .fetchAllAttendance();
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
              : _buildAttendanceList(
                attendanceState.filteredAttendanceList,
                'No attendance records found',
              ),
    );
  }

  void _showDateFilterOptions(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).colorScheme.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      ref
          .read(attendanceNotifierProvider.notifier)
          .filterAttendanceByDate(pickedDate);
    }
  }

  Widget _buildAttendanceList(
    List<AttendanceModel> attendanceList,
    String emptyMessage,
  ) {
    if (attendanceList.isEmpty) {
      return Center(
        child: Text(emptyMessage, style: Theme.of(context).textTheme.bodyLarge),
      );
    }

    return RefreshIndicator.adaptive(
      onRefresh: () async {
        await ref
            .read(attendanceNotifierProvider.notifier)
            .fetchAllAttendance();
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: attendanceList.length,
        itemBuilder: (context, index) {
          final attendance = attendanceList[index];
          return AttendanceCard(
            attendance: attendance,
            onViewDetails: () {
              _showAttendanceDetails(context, attendance);
            },
          );
        },
      ),
    );
  }

  void _showAttendanceDetails(
    BuildContext context,
    AttendanceModel attendance,
  ) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Attendance Details",
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildDetailRow(
                "Staff Name",
                "${attendance.user?.firstName ?? ''} ${attendance.user?.lastName ?? 'N/A'}",
              ),
              _buildDetailRow(
                "Shift Date",
                attendance.shift?.date != null
                    ? _formatDisplayDate(attendance.shift!.date!)
                    : "N/A",
              ),
              _buildDetailRow(
                "Shift Time",
                "${attendance.shift?.startTime != null ? _formatDisplayTime(attendance.shift!.startTime!) : 'N/A'} - ${attendance.shift?.endTime != null ? _formatDisplayTime(attendance.shift!.endTime!) : 'N/A'}",
              ),
              _buildDetailRow("Status", attendance.attendance?.status ?? "N/A"),
              if (attendance.attendance != null) ...[
                _buildDetailRow(
                  "Clock In",
                  attendance.attendance?.clockInTime != null
                      ? _formatDisplayTime(attendance.attendance!.clockInTime!)
                      : "Not clocked in",
                ),
                _buildDetailRow(
                  "Clock Out",
                  attendance.attendance?.clockOutTime != null
                      ? _formatDisplayTime(attendance.attendance!.clockOutTime!)
                      : "Not clocked out",
                ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  String _formatDisplayDate(String dateStr) {
    try {
      final dateParts = dateStr.split('-');
      if (dateParts.length == 3) {
        final year = int.parse(dateParts[0]);
        final month = int.parse(dateParts[1]);
        final day = int.parse(dateParts[2]);
        return DateFormat('dd/MM/yyyy').format(DateTime(year, month, day));
      }
    } catch (e) {
      // Handle parsing error
    }
    return dateStr; // Return original if parsing fails
  }

  String _formatDisplayTime(String timeStr) {
    try {
      // Handle different time formats
      DateTime? time;
      if (timeStr.contains('T')) {
        // ISO format
        time = DateTime.parse(timeStr).toLocal();
      } else if (timeStr.contains(':')) {
        // HH:mm:ss format
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          final hour = int.parse(parts[0]);
          final minute = int.parse(parts[1]);
          time = DateTime(2022, 1, 1, hour, minute);
        }
      }

      if (time != null) {
        return DateFormat('hh:mm a').format(time);
      }
    } catch (e) {
      // Handle parsing error
    }
    return timeStr; // Return original if parsing fails
  }
}

class AttendanceCard extends StatelessWidget {
  final AttendanceModel attendance;
  final VoidCallback? onViewDetails;

  const AttendanceCard({
    super.key,
    required this.attendance,
    this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.1),
            spreadRadius: 0,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            spreadRadius: 0,
            blurRadius: 2,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section - Staff Information
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                // Profile Picture
                CircleAvatar(
                  backgroundColor: colorScheme.primaryContainer,
                  radius: 20,
                  child:
                      attendance.user?.profilePic != null
                          ? ClipOval(
                            child: Image.network(
                              attendance.user!.profilePic!,
                              width: 40,
                              height: 40,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (context, _, __) => Icon(
                                    Icons.person,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                            ),
                          )
                          : Icon(
                            Icons.person,
                            color: colorScheme.onPrimaryContainer,
                          ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatName(
                          attendance.user?.firstName,
                          attendance.user?.lastName,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (attendance.user?.staffId != null)
                        Text(
                          'ID: ${attendance.user!.staffId}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                _buildStatusChip(context),
              ],
            ),
          ),

          // Content Section - Shift Information
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // Shift Location Info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.business,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              attendance.shift?.company ?? 'No Company',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (attendance.shift?.placeName != null)
                              Text(
                                attendance.shift!.placeName!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Time and Date Info
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildTimeInfo(
                          context,
                          'Date',
                          attendance.shift?.date ?? 'N/A',
                          Icons.calendar_today,
                          colorScheme.secondary,
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 32,
                        color: colorScheme.outline,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      Expanded(
                        child: _buildTimeInfo(
                          context,
                          'Shift Time',
                          '${_formatTime(attendance.shift?.startTime)} - ${_formatTime(attendance.shift?.endTime)}',
                          Icons.access_time,
                          colorScheme.tertiary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Clock In/Out times for completed shifts
                if (attendance.attendance?.clockInTime != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainer.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: colorScheme.outline.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTimeInfo(
                            context,
                            'Clock In',
                            attendance.attendance?.clockInTime != null
                                ? DateFormat('hh:mm a').format(
                                  DateTime.parse(
                                    attendance.attendance!.clockInTime!,
                                  ).toLocal(),
                                )
                                : 'N/A',
                            IconsaxPlusLinear.login,
                            Colors.green,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 32,
                          color: colorScheme.outline,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        Expanded(
                          child: _buildTimeInfo(
                            context,
                            'Clock Out',
                            attendance.attendance?.clockOutTime != null
                                ? DateFormat('hh:mm a').format(
                                  DateTime.parse(
                                    attendance.attendance!.clockOutTime!,
                                  ).toLocal(),
                                )
                                : 'N/A',
                            IconsaxPlusLinear.logout,
                            Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onViewDetails,
                    icon: Icon(Icons.visibility, size: 18),
                    label: Text('View Details'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.primary,
                      side: BorderSide(color: colorScheme.outline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context) {
    final theme = Theme.of(context);

    Color chipColor;
    Color textColor;
    String statusText;

    final response = attendance.response?.toLowerCase() ?? 'pending';
    final hasClockIn = attendance.attendance?.clockInTime != null;
    final hasClockOut = attendance.attendance?.clockOutTime != null;

    if (response == 'accepted') {
      if (hasClockIn) {
        if (hasClockOut) {
          chipColor = Colors.green.withValues(alpha: 0.2);
          textColor = Colors.green.shade800;
          statusText = 'Completed';
        } else {
          chipColor = Colors.blue.withValues(alpha: 0.2);
          textColor = Colors.blue.shade800;
          statusText = 'Active';
        }
      } else {
        chipColor = Colors.amber.withValues(alpha: 0.2);
        textColor = Colors.amber.shade800;
        statusText = 'Accepted';
      }
    } else if (response == 'declined' || response == 'rejected') {
      chipColor = Colors.red.withValues(alpha: 0.2);
      textColor = Colors.red.shade800;
      statusText = 'Declined';
    } else {
      chipColor = Colors.grey.withValues(alpha: 0.2);
      textColor = Colors.grey.shade800;
      statusText = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: chipColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        statusText,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTimeInfo(
    BuildContext context,
    String label,
    String? value,
    IconData icon,
    Color iconColor,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Icon(icon, color: iconColor, size: 18),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          label == 'Date' ? _formatDate(value) : (value ?? 'N/A'),
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  String _formatName(String? firstName, String? lastName) {
    if (firstName == null && lastName == null) return 'Unknown';
    return '${firstName ?? ''} ${lastName ?? ''}'.trim();
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';

    try {
      final date = DateTime.parse(dateString).toLocal();
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  String _formatTime(String? timeString) {
    if (timeString == null) return 'N/A';

    try {
      // Try to parse as datetime first
      final dateTime = DateTime.parse(timeString).toLocal();
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } catch (e) {
      // If it's not a full datetime, try to parse just the time part
      final parts = timeString.split(':');
      if (parts.length >= 2) {
        return '${parts[0]}:${parts[1]}';
      }
      return timeString;
    }
  }
}
