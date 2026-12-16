export const API_BASE =
  (typeof window !== 'undefined' && window.__MELCOMBE_API_BASE__) ||
  (typeof window !== 'undefined' && window.location?.origin && window.location.origin !== 'null'
    ? window.location.origin
    : 'https://melcombe-security.co.uk');

/* All values are paths only — apiFetch() prepends API_BASE */
export const API = {
  login:        '/users/login',
  refresh:      '/refresh',
  staffList:    (page = 1) => `/users/fetch_all_staff?page=${page}`,
  pendingStaff:  '/users/fetch_pending_users',
  invitedStaff:  '/users/fetch_invited_users',
  fetchUser:        (id)     => `/users/fetch_user/${id}`,
  staffByStatus:    (status) => `/users/fetch_users_status?profile_status=${status}`,
  verifyUser:       (id)           => `/users/verify/${id}`,
  updateStatus:     (id, s, r)    => `/users/update_status/${id}?profile_status=${s}&reason=${encodeURIComponent(r || '')}`,
  updateUser:       (id)          => `/users/update/${id}`,
  updateStaff:      (id)          => `/users/update-staff/${id}`,
  profilePic:       (id)          => `/users/download/profile_pic/${id}`,
  createUser:   '/users/create-user',
  createUserManual: '/users/create-user/manual',
  nameSearch:   (name, page = 1) => `/users/fetch_users_by_name?name=${encodeURIComponent(name)}&page=${page}`,
  myNotifications:       (page = 1) => `/notifications/my_notifications?page=${page}`,
  readNotification:      (id)       => `/notifications/${id}/read`,
  readAllNotifications:  '/notifications/notifications/read-all',
  sendNotification:      '/notifications/send_notification',
  sendNotificationToAll: '/notifications/send_notification_to_all',
  wsAdmin:               (userId)   => `/ws/admin/${userId}`,
  wsNotification:        (userId)   => `/ws/test-notification/${userId}`,
  locations:       (page = 1) => `/locations?page=${page}`,
  locationById:    (id)       => `/locations/${id}`,
  createLocation:  '/locations',
  editLocation:    (id)       => `/locations_edit/${id}`,
  deleteLocation:  (id)       => `/locations_delete/${id}`,
  searchLocations: (q)        => `/search_locations?q=${encodeURIComponent(q)}`,
  statusHistory:   (id)       => `/users/fetch_user_status_history/${id}`,
  downloadDoc:     (field, id) => `/users/download/${field}/${id}`,

  /* ── Shifts ──────────────────────────────────────────────────── */
  shiftsByDate:     (date, page = 1, pageSize = 10) => `/shifts/admin/shifts?shift_date=${date}&page=${page}&page_size=${pageSize}`,
  shiftDetail:      (id)               => `/shifts/admin/${id}`,
  createShift:                             '/shifts/shift_create',
  editShift:        (id)               => `/shifts/admin/edit_shift/${id}`,
  assignShifts:                            '/shifts/assign_shifts',
  unassignStaff:    (shiftId, asgId)   => `/shifts/${shiftId}/unassign/${asgId}`,
  usersNotAssigned: (id, page, size)   => `/shifts/${id}/users_not_assigned?page=${page}&page_size=${size}`,
  clockIn:                                 '/shifts/admin/staff-clock-in',
  clockOut:                                '/shifts/admin/staff-clock-out',
  adminAttendance:    (assignId)          => `/shifts/admin/attendance/${assignId}`,
  cancelShift:      (id)                => `/shifts/${id}/admin-cancel`,
  assignmentDetail: (shiftId, assignId) => `/shifts/admin/${shiftId}/${assignId}`,
  allAssignedShifts:                       '/all_assigned_shifts',
  allAttendance:                           '/all-attendance',
  staffAttendance:   (id)    => `/attendance/staff/${id}`,
  workforceYearlyTrend: (year) => `/attendance/workforce/yearly_trend?year=${year}`,
  allAssignedByDate:   (date, page = 1, pageSize = 50) => `/shifts/all_assigned_by_date?shift_date=${date}&page=${page}&page_size=${pageSize}`,
  allAssignedPending:                         '/all_assigned_pending',
  staffCalendar:       (id, start, end)    => `/shifts/admin/staff/${id}/calendar?start=${start}&end=${end}`,
  baseShifts:                              '/shifts/admin/base_shifts',
  attendanceByDate:    (date) => `/attendance/daily?shift_date=${date}`,
  locationFailureLogs: (date) => `/attendance/admin/location-failures?date=${date}`,

  /* ── Rota ────────────────────────────────────────────────────── */
  rotasByMonth:     (month, year) => `/rota/rotas?month=${month}&year=${year}`,
  rotaCreate:                            '/rota/create-rota',
  rotaDetail:       (id)               => `/rota/rotas/${id}`,
  rotaDeleteDraft:  (id)               => `/rota/rotas/${id}`, // DELETE — draft rotas only
  rotaCreateShift:  (id)               => `/rota/rotas/${id}/shifts`,
  rotaDeleteShift:  (rotaShiftId)      => `/rota/rota-shifts/${rotaShiftId}`,
  rotaEditShift:    (rotaShiftId)      => `/rota/rota-shifts/${rotaShiftId}`,
  rotaShiftAssignStaff:   (rotaShiftId)          => `/rota/rota-shifts/${rotaShiftId}/staff`,
  rotaShiftUnassignStaff: (rotaShiftId, userId)  => `/rota/rota-shifts/${rotaShiftId}/staff/${userId}`,
  rotaPublish:            (id)                   => `/rota/${id}/publish`,
  rotaUnpublish:          (id)                   => `/rota/${id}/unpublish`,
  staffScheduleCalendar:  (userId, start, end)   => `/shifts/staff/${userId}/calendar?start=${start}&end=${end}`,

  /* ── Rota — published-rota mutations (separate namespace: cancel, not
     delete, and a dedicated edit endpoint that doesn't exist for drafts) ── */
  rotaCreateShiftPublished:      (rotaId)                => `/rota/published/rotas/${rotaId}/shifts`,
  rotaCancelShiftPublished:      (rotaShiftId)           => `/rota/published/rota-shifts/${rotaShiftId}/cancel`,
  rotaEditShiftPublished:        (rotaShiftId)           => `/rota/published/rota-shifts/${rotaShiftId}`,
  rotaShiftAssignStaffPublished: (rotaShiftId)           => `/rota/published/rota-shifts/${rotaShiftId}/staff`,
  rotaShiftCancelStaffPublished: (rotaShiftId, userId)   => `/rota/published/rota-shifts/${rotaShiftId}/staff/${userId}/cancel`,
};
