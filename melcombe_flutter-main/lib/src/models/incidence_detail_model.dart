class IncidenceDetailModel {
  String? subject;
  String? details;
  String? file;
  String? placeName;
  String? postcode;
  String? profilePic;
  String? fullName;

  IncidenceDetailModel({
    this.subject,
    this.details,
    this.file,
    this.placeName,
    this.postcode,
    this.profilePic,
    this.fullName,
  });

  IncidenceDetailModel.fromJson(Map<String, dynamic> json) {
    subject = json['subject'];
    details = json['details'];
    file = json['file'];
    placeName = json['place_name'];
    postcode = json['postcode'];
    profilePic = json['profile_pic'];
    fullName = json['full_name'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['subject'] = subject;
    data['details'] = details;
    data['file'] = file;
    data['place_name'] = placeName;
    data['postcode'] = postcode;
    data['profile_pic'] = profilePic;
    data['full_name'] = fullName;
    return data;
  }
}
