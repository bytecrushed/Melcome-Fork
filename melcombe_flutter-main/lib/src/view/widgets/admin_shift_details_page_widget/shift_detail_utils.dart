import 'package:intl/intl.dart';

class ShiftDetailUtils {
  static String formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeStr).toLocal();
      return DateFormat('MMM dd, yyyy • hh:mm a').format(dateTime);
    } catch (e) {
      return dateTimeStr;
    }
  }

  static String formatDateTime2(String? dateTimeStr) {
    if (dateTimeStr == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateTimeStr).toLocal();
      return DateFormat('EEE, dd MMM • hh:mm a').format(dateTime);
    } catch (e) {
      return dateTimeStr;
    }
  }

  static String formatDateOnly(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateStr).toLocal();
      return DateFormat("MMMM EEEE dd, yyyy").format(dateTime);
    } catch (e) {
      return dateStr;
    }
  }

  static String formatTimeOnly(String? timeStr) {
    if (timeStr == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(timeStr).toLocal();
      return DateFormat('hh:mm a').format(dateTime);
    } catch (e) {
      return timeStr;
    }
  }

  // Formats date to 'Fri, 24 Mar'
  static String formatDate(String? dateStr) {
    if (dateStr == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(dateStr).toLocal();
      return DateFormat('EEE, dd MMM').format(dateTime);
    } catch (e) {
      return dateStr;
    }
  }

  // Formats time to '14:30'
  static String formatTime(String? timeStr) {
    if (timeStr == null) return 'N/A';
    try {
      final dateTime = DateTime.parse(timeStr).toLocal();
      return DateFormat('HH:mm').format(dateTime);
    } catch (e) {
      return timeStr;
    }
  }

  static String calculateDuration(String? startStr, String? endStr) {
    if (startStr == null || endStr == null) return 'N/A';
    try {
      final start = DateTime.parse(startStr);
      final end = DateTime.parse(endStr);
      final duration = end.difference(start);

      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);

      if (hours > 0 && minutes > 0) {
        return '$hours hr $minutes min';
      } else if (hours > 0) {
        return '$hours hr';
      } else {
        return '$minutes min';
      }
    } catch (e) {
      return 'N/A';
    }
  }
}
