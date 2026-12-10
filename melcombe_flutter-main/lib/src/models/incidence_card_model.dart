class IncidenceCardModel {
  int? id;
  int? shiftId;
  String? placeName;
  String? profilePic;
  String? fullName;

  IncidenceCardModel({
    this.id,
    this.shiftId,
    this.placeName,
    this.profilePic,
    this.fullName,
  });

  IncidenceCardModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    shiftId = json['shift_id'];
    placeName = json['place_name'];
    profilePic = json['profile_pic'];
    fullName = json['full_name'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['shift_id'] = shiftId;
    data['place_name'] = placeName;
    data['profile_pic'] = profilePic;
    data['full_name'] = fullName;
    return data;
  }
}
