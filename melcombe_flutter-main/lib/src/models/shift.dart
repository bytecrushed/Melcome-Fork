// ignore_for_file: public_member_api_docs, sort_constructors_first
class ShiftModel {
  int? id;
  int? assignId;
  int? userId;
  String? placeName;
  String? picture;
  String? licenseType;
  String? company;
  String? postcode;
  String? latitude;
  String? longitude;
  // String? date;
  String? startTime;
  String? endTime;
  String? response;
  String? status;
  String? clockInTime;
  String? clockOutTime;
  dynamic attendanceStatus;
  String? description;

  ShiftModel({
    this.id,
    this.assignId,
    this.userId,
    this.placeName,
    this.picture,
    this.licenseType,
    this.company,
    this.postcode,
    this.latitude,
    this.longitude,
    // this.date,
    this.startTime,
    this.endTime,
    this.response,
    this.status,
    this.clockInTime,
    this.clockOutTime,
    this.attendanceStatus,
    this.description
  });

  ShiftModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    assignId = json['assign_id'];
    userId = json['user_id'];
    placeName = json['place_name'];
    picture = json['picture'];
    licenseType = json['license_type'];
    company = json['company'];
    postcode = json['postcode'];
    latitude = json['latitude'];
    longitude = json['longitude'];
    // date = json['date'];
    startTime = json['start'];
    endTime = json['end'];
    response = json['response'];
    status = json['status'] ?? json['shift_assignment_status'];
    clockInTime = json['clock_in_time'];
    clockOutTime = json['clock_out_time'];
    attendanceStatus = json['attendance_status'];
  }

  ShiftModel copyWith({
    int? id,
    int? assignId,
    int? userId,
    String? placeName,
    String? picture,
    String? licenseType,
    String? company,
    String? postcode,
    String? latitude,
    String? longitude,
    String? date,
    String? startTime,
    String? endTime,
    String? response,
    String? status,
    String? clockInTime,
    String? clockOutTime,
    dynamic attendanceStatus,
  }) {
    return ShiftModel(
      id: id ?? this.id,
      assignId: assignId ?? this.assignId,
      userId: userId ?? this.userId,
      placeName: placeName ?? this.placeName,
      picture: picture ?? this.picture,
      licenseType: licenseType ?? this.licenseType,
      company: company ?? this.company,
      postcode: postcode ?? this.postcode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      // date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      response: response ?? this.response,
      status: status ?? this.status,
      clockInTime: clockInTime ?? this.clockInTime,
      clockOutTime: clockOutTime ?? this.clockOutTime,
      attendanceStatus: attendanceStatus ?? this.attendanceStatus,
    );
  }
}
