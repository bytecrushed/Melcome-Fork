class AppEndpoints {
  static const String baseUrl = 'https://melcombe-security.co.uk/';
  static const String login = '/users/login';
  static const String signup = '/users/create-user';
  static const String resetPassword = '/users/reset-password';
  static const String createShifts = '/shifts/shift_create';
  static String updateShifts(int shiftId) =>
      '/shifts/admin/edit_shift/$shiftId';
  static const String assignShift = '/shifts/assign_shifts';
  static String unassignShift(int shiftId, int staffId) =>
      '/shifts/$shiftId/unassign/$staffId';
  static const String fetchAllShifts = '/shifts/admin/base_shifts';
  // Cancel shift by admin
  static String cancelShift(int shiftId) => '/shifts/$shiftId/admin-cancel';
  static const String fetchAllAdminShifts = '/shifts/admin/shifts';
  static String fetchAdminShiftDetail(int shiftId) => '/shifts/admin/$shiftId';
  static String fetchAssignedShiftDetail(int shiftId, int assignmentId) =>
      '/shifts/admin/$shiftId/$assignmentId';
  static String fetchShiftDetail(int shiftId) =>
      '/shifts/my_shift_detail?shift_id=$shiftId';
  static String fetchAllAssignedShifts(
    String shiftdate, {
    int page = 1,
    int limit = 50,
  }) => '/shifts/all_assigned_by_date?shift_date=$shiftdate&page=$page&limit=$limit';
  static String fetchAllShiftForAWeek(
    String startDate,
    String endDate,
    String userId,
  ) => '/shifts/staff/$userId/calendar?start=$startDate&end=$endDate';
  static String fetchStaffToAssignShift(String shiftId) =>
      'shifts/$shiftId/users_not_assigned';
  static String fetchMyShifts(String shiftdate) =>
      '/shifts/my_shifts_by_date?shift_date=$shiftdate';

  static String respondToShift(int shiftId) => '/shifts/$shiftId/respond';
  static const String clockOut = '/shifts/clock-out';
  static const String clockIn = '/shifts/clock-in';
  static const String fetchAttendance = '/all-attendance';
  static String location({int page = 1}) => '/locations?page=$page';
  static String changePassword(int staffID) =>
      '/users/change-password/$staffID';
  static String updateProfile(int staffID) => '/users/update/$staffID';
  static String reportIncidence(int staffID) => '/report_incidence/$staffID';
  static const String uploadBankDetails = '/upload-bank-details';
  static const String messages = '/messages';
  static const String sendDoc = '/send_doc';

  static String confirmStaff(int staffID) => '/confirm_user/$staffID';
  static String fetchUserProfile(int staffID) => '/users/fetch_user/$staffID';
  static const String fetchPendingUsers = '/users/fetch_pending_users';
  static const String fetchAllStaff = '/users/fetch_all_staff';
  static String sendPaySlip(int staffId) => '/payslips/send_payslip/$staffId';
  static String verifyStaffInformation(int staffId) => 'users/verify/$staffId';

  static String meShiftsByDate(String date) =>
      '/my_shifts_by_date?shift_date=$date';
  static String fetchAttendanceByDate(String date) =>
      '/attendance-by-date?shift_date=$date';
  static const String allInbox = '/messages/all_inbox';
  static const String unreadCount = '/messages/unread_count';
  static String getIncidenceByDate(String date) => '/incidences?by-date=$date';
  static String getIncidenceDetails(int id) => '/incidence/$id';
  static String fetchNotifications({int? page = 1, int limit = 20}) =>
      '/notifications/my_notifications?page=$page&limit=$limit';
  static String markNotificationAsRead(int notificationId) =>
      '/notifications/$notificationId/read';

  static String downloadFile({
    required String fileName,
    required int staffId,
  }) => '${baseUrl}users/download/$fileName/$staffId';

  static String downloadClockInFace({required int attnId}) =>
      '${baseUrl}users/view/clockin-face/$attnId';

  static String fetchUsersByName(String name, {int page = 1}) =>
      '/users/fetch_users_by_name?name=$name&page=$page';

  static const String fetchInvitedUsers = '/users/fetch_invited_users';

  static String searchLocations(String query) => '/search_locations?q=$query';
  static String editLocation(int placeId) => '/locations_edit/$placeId';
  static String deleteLocation(int placeId) => '/locations_delete/$placeId';

  static String updateUserStatus({
    required int userId,
    required String status,
    required String reason,
  }) => '/users/update_status/$userId?profile_status=$status&reason=$reason';

  // Fetch users by status (suspended, closed)
  static String fetchUsersByStatus(String status) =>
      '/users/fetch_users_status?profile_status=$status';
}
