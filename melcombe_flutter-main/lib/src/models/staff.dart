class StaffModel {
  int? id;
  String? staffId;
  String? profilePic;
  String? name;
  String? licenceType;
  String? email;

  StaffModel({
    this.id,
    this.profilePic,
    this.name,
    this.licenceType,
    this.email,
  });

  StaffModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    profilePic = json['profile_pic'];
    staffId = json['staff_id'];
    name = json['name'] ?? json['full_name'];
    licenceType = json['license_type'];
    email = json['email'];
  }
}

class PaginatedStaffModel {
  int? total;
  int? page;
  int? pageSize;
  List<StaffModel>? items;

  PaginatedStaffModel({this.total, this.page, this.pageSize, this.items});

  PaginatedStaffModel.fromJson(Map<String, dynamic> json) {
    total = json['total'];
    page = json['page'];
    pageSize = json['page_size'];
    if (json['items'] != null) {
      items = <StaffModel>[];
      json['items'].forEach((v) {
        items!.add(StaffModel.fromJson(v));
      });
    }
  }
}
