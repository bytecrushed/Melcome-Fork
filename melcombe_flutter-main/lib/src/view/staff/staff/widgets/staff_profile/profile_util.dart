class ProfileUtils {
  /// Format profile status for display
  static String formatProfileStatus(String? status) {
    if (status == null || status.isEmpty) return 'Unknown';

    switch (status.toLowerCase()) {
      case 'pending':
        return 'Pending Review';
      case 'reviewing':
        return 'Under Review';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return status;
    }
  }

  /// Format job circumstance for display
  static String formatJobCircumstance(String jobCircumstance) {
    switch (jobCircumstance) {
      case 'first_job_since_april':
        return 'First Job Since April';
      case 'only_job':
        return 'Only Job';
      case 'has_another_job':
        return 'Has Another Job';
      default:
        return jobCircumstance;
    }
  }

  /// Check if a string is not null and not empty
  static bool isNotEmpty(String? value) {
    return value != null && value.isNotEmpty;
  }

  /// Format boolean values for display
  static String formatBooleanValue(bool? value, {String trueText = 'Yes', String falseText = 'No'}) {
    if (value == null) return 'Unknown';
    return value ? trueText : falseText;
  }

  /// Format license type for display
  static String formatLicenseType(String? licenseType) {
    if (licenseType == null || licenseType.isEmpty) return 'None';
    return licenseType.toUpperCase();
  }

  /// Check if SIA badge is required based on license type
  static bool isSiaBadgeRequired(String? licenseType) {
    return licenseType?.toLowerCase() == 'sia';
  }

  /// Format display name with fallback
  static String formatDisplayName(String? fullName, {String fallback = 'Unknown'}) {
    return isNotEmpty(fullName) ? fullName! : fallback;
  }

  /// Get initials from a name
  static String getInitials(String? name) {
    if (!isNotEmpty(name)) return '';
    
    final words = name!.trim().split(' ');
    if (words.isEmpty) return '';
    
    if (words.length == 1) {
      return words[0][0].toUpperCase();
    }
    
    return '${words[0][0]}${words[words.length - 1][0]}'.toUpperCase();
  }

  /// Format ID display
  static String formatStaffId(String? staffId) {
    return isNotEmpty(staffId) ? 'ID: $staffId' : 'ID: N/A';
  }

  /// Format acceptance status for policies
  static String formatAcceptanceStatus(bool? accepted) {
    return formatBooleanValue(accepted, trueText: 'Accepted', falseText: 'Not Accepted');
  }

  /// Format active status
  static String formatActiveStatus(bool? isActive) {
    return formatBooleanValue(isActive, trueText: 'Active', falseText: 'Inactive');
  }

  /// Format completion status
  static String formatCompletionStatus(bool? isCompleted) {
    return formatBooleanValue(isCompleted);
  }
}