// class PaySlipModel {
//   String? fullName;
//   String? profilePic;
//   String? file;
//   String? startDate;
//   String? endDate;

//   PaySlipModel({
//     this.fullName,
//     this.profilePic,
//     this.file,
//     this.startDate,
//     this.endDate,
//   });

//   PaySlipModel.fromJson(Map<String, dynamic> json) {
//     fullName = json['full_name'];
//     profilePic = json['profile_pic'];
//     file = json['file'];
//     startDate = json['start_date'];
//     endDate = json['end_date'];
//   }

//   Future<Map<String, dynamic>> toJson() async {
//     final Map<String, dynamic> data = <String, dynamic>{};
//     data['full_name'] = fullName;
//     data['profile_pic'] = profilePic;
//     data['file'] = file;
//     data['start_date'] = startDate;
//     data['end_date'] = endDate;
//     return data;
//   }
// }
