class AttendanceModel {
  int? assignmentId;
  String? assignedAt;
  String? response;
  String? status;
  User? user;
  Shift? shift;
  Attendance? attendance;

  AttendanceModel({
    this.assignmentId,
    this.assignedAt,
    this.response,
    this.status,
    this.user,
    this.shift,
    this.attendance,
  });

  AttendanceModel.fromJson(Map<String, dynamic> json) {
    assignmentId = json['assignment_id'];
    assignedAt = json['assigned_at'];
    response = json['response'];
    status = json['status'];
    user = json['user'] != null ? User.fromJson(json['user']) : null;
    shift = json['shift'] != null ? Shift.fromJson(json['shift']) : null;
    attendance =
        json['attendance'] != null
            ? Attendance.fromJson(json['attendance'])
            : null;
  }
}

class User {
  int? id;
  String? staffId;
  String? firstName;
  String? lastName;
  String? profilePic;

  User({this.id, this.staffId, this.firstName, this.lastName, this.profilePic});

  User.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    staffId = json['staff_id'];
    firstName = json['first_name'];
    lastName = json['last_name'];
    profilePic = json['profile_pic'];
  }
}

class Shift {
  int? id;
  String? placeName;
  String? company;
  String? postcode;
  String? latitude;
  String? longitude;
  String? date;
  String? startTime;
  String? endTime;

  Shift({
    this.id,
    this.placeName,
    this.company,
    this.postcode,
    this.latitude,
    this.longitude,
    this.date,
    this.startTime,
    this.endTime,
  });

  Shift.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    placeName = json['place_name'];
    company = json['company'];
    postcode = json['postcode'];
    latitude = json['latitude'];
    longitude = json['longitude'];
    date = json['date'];
    startTime = json['start_time'];
    endTime = json['end_time'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['place_name'] = placeName;
    data['company'] = company;
    data['postcode'] = postcode;
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['date'] = date;
    data['start_time'] = startTime;
    data['end_time'] = endTime;
    return data;
  }
}

class Attendance {
  int? id;
  String? clockInTime;
  double? clockInLat;
  double? clockInLon;
  String? clockOutTime;
  double? clockOutLat;
  double? clockOutLon;
  String? status;
  bool? checked;

  Attendance({
    this.id,
    this.clockInTime,
    this.clockInLat,
    this.clockInLon,
    this.clockOutTime,
    this.clockOutLat,
    this.clockOutLon,
    this.status,
    this.checked,
  });

  Attendance.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    clockInTime = json['clock_in_time'];
    clockInLat = json['clock_in_lat'];
    clockInLon = json['clock_in_lon'];
    clockOutTime = json['clock_out_time'];
    clockOutLat = json['clock_out_lat'];
    clockOutLon = json['clock_out_lon'];
    status = json['status'];
    checked = json['checked'];
  }
}
