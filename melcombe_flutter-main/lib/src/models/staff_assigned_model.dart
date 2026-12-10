import 'package:melcombe/src/models/shift.dart';

class StaffAssignedShiftModel {
  final int total;
  final int page;
  final int pageSize;
  final dynamic nextPage;
  final dynamic previousPage;
  final List<StaffAssignedShift> items;

  StaffAssignedShiftModel({
    required this.total,
    required this.page,
    required this.pageSize,
    this.nextPage,
    this.previousPage,
    required this.items,
  });

  StaffAssignedShiftModel.fromJson(Map<String, dynamic> json)
    : total = json['total'],
      page = json['page'],
      pageSize = json['page_size'],
      nextPage = json['next_page'],
      previousPage = json['previous_page'],
      items =
          (json['items'] as List)
              .map((item) => StaffAssignedShift.fromJson(item))
              .toList();
}

class StaffAssignedShift {
  int? id;
  int? userId;
  int? shiftId;
  String? response;
  String? status;
  String? placeName;
  String? postcode;
  String? startTime;
  String? endTime;
  String? fullName;
  dynamic profilePic;
  String? clockInTime;
  String? clockOutTime;

  StaffAssignedShift({
    this.id,
    this.shiftId,
    this.userId,
    this.response,
    this.status,
    this.placeName,
    this.postcode,

    this.startTime,
    this.endTime,
    this.fullName,
    this.profilePic,
    this.clockInTime,
    this.clockOutTime,
  });

  StaffAssignedShift.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    shiftId = json['shift_id'];
    userId = json['user_id'];
    response = json['response'];
    status = json['status'] ?? json['shift_assignment_status'];
    placeName = json['place_name'];
    postcode = json['postcode'];
    startTime = json['start'];
    endTime = json['end'];
    fullName = json['full_name'];
    profilePic = json['profile_pic'] ?? json['picture'];
    clockInTime = json['clock_in_time'];
    clockOutTime = json['clock_out_time'];
  }

  ShiftModel toShift() {
    return ShiftModel(
      id: shiftId,
      assignId: id,
      userId: userId,
      response: response,
      status: status,
      placeName: fullName,
      company: placeName,
      postcode: postcode,
      latitude: '',
      longitude: '',
      startTime: startTime,
      endTime: endTime,
      clockInTime: clockInTime,
      clockOutTime: clockOutTime,
    );
  }
}
