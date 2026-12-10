class StaffShiftDetailModel {
  int? id;
  String? placeName;
  String? address;
  String? company;
  String? postcode;
  String? picture;
  String? latitude;
  String? longitude;
  String? description;
  bool? faceValidation;
  String? start;
  String? end;
  String? status;
  int? createdBy;
  bool? isRecurring;
  List<AssignedUsers>? assignedUsers;
  dynamic userAttendance;
  int? staffAssignmentId;
  String? response;
  AssignedUsers? staffUser;

  StaffShiftDetailModel({
    this.id,
    this.placeName,
    this.address,
    this.company,
    this.postcode,
    this.latitude,
    this.longitude,
    this.description,
    this.faceValidation,
    this.start,
    this.end,
    this.status,
    this.createdBy,
    this.isRecurring,
    this.assignedUsers,
    this.userAttendance,
    this.staffAssignmentId,
    this.response,
    this.staffUser,
  });

  StaffShiftDetailModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    placeName = json['place_name'];
    address = json['address'];
    company = json['company'];
    postcode = json['postcode'];
    picture = json['picture'];
    latitude = json['latitude'];
    longitude = json['longitude'];
    description = json['description'];
    faceValidation = json['face_validation'];
    start = json['start'];
    end = json['end'];
    status = json['status'];
    createdBy = json['created_by'];
    isRecurring = json['is_recurring'];
    if (json['assigned_users'] != null || json['assignments'] != null) {
      assignedUsers = <AssignedUsers>[];
      (json['assigned_users'] ?? json['assignments']).forEach((v) {
        assignedUsers!.add(AssignedUsers.fromJson(v));
      });
    }
    userAttendance = json['user_attendance'];
    staffAssignmentId = json['staff_assignment_id'];
    response = json['response'];
    staffUser = json['staff_user'] != null ? AssignedUsers.fromJson(json['staff_user']) : null;
  }
}

class AssignedUsers {
  int? userId;
  String? fullName;
  String? phone;
  String? profilePic;

  AssignedUsers({this.userId, this.fullName, this.phone, this.profilePic});

  AssignedUsers.fromJson(Map<String, dynamic> json) {
    userId = json['user_id'];
    fullName = json['full_name'];
    phone = json['phone'];
    profilePic = json['profile_pic'];
  }
}
