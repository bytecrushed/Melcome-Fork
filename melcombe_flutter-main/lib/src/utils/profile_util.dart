import 'package:intl/intl.dart';

class ProfileUtil {
  /// Formats a date string into a more readable format.
  /// Input format is expected to be yyyy-MM-dd or ISO 8601.
  static String formatDateString(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) {
      return 'Not provided';
    }

    try {
      // Try parsing as ISO date first
      DateTime date;
      if (dateStr.contains('T')) {
        date = DateTime.parse(dateStr).toLocal();
      } else {
        // Otherwise try as yyyy-MM-dd
        final parts = dateStr.split('-');
        if (parts.length != 3) return dateStr;

        date = DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }

      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  /// Returns a properly formatted display value for profile fields
  static String getDisplayValue(String? value) {
    if (value == null || value.isEmpty) {
      return 'Not provided';
    }
    return value;
  }

  /// Formats a phone number for display
  static String formatPhoneNumber(String? phoneNumber) {
    if (phoneNumber == null || phoneNumber.isEmpty) {
      return 'Not provided';
    }

    // Remove any non-digit characters
    final digitsOnly = phoneNumber.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length < 10) {
      return phoneNumber; // Return original if it's too short
    }

    // Format based on length
    if (digitsOnly.length == 10) {
      return '(${digitsOnly.substring(0, 3)}) ${digitsOnly.substring(3, 6)}-${digitsOnly.substring(6)}';
    } else if (digitsOnly.length == 11) {
      return '+${digitsOnly.substring(0, 1)} (${digitsOnly.substring(1, 4)}) ${digitsOnly.substring(4, 7)}-${digitsOnly.substring(7)}';
    }

    return phoneNumber; // Return original for other formats
  }

  /// Formats an address for display
  static String formatAddress(
    String? street,
    String? city,
    String? state,
    String? zip,
  ) {
    List<String> parts = [];

    if (street != null && street.isNotEmpty) parts.add(street);
    if (city != null && city.isNotEmpty) parts.add(city);
    if (state != null && state.isNotEmpty) parts.add(state);
    if (zip != null && zip.isNotEmpty) parts.add(zip);

    if (parts.isEmpty) return 'Not provided';
    return parts.join(', ');
  }

  /// Capitalizes the first letter of each word in a string
  static String capitalizeWords(String? text) {
    if (text == null || text.isEmpty) {
      return 'Not provided';
    }

    return text
        .split(' ')
        .map((word) {
          if (word.isEmpty) return '';
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }
}
