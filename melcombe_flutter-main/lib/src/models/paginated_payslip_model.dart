// class PaginatedPayslipModel {
//   int? total;
//   int? page;
//   int? pageSize;
//   int? month;
//   int? year;
//   String? nextUrl;
//   String? previousUrl;
//   List<Items>? items;

//   PaginatedPayslipModel({
//     this.total,
//     this.page,
//     this.pageSize,
//     this.month,
//     this.year,
//     this.nextUrl,
//     this.previousUrl,
//     this.items,
//   });

//   PaginatedPayslipModel.fromJson(Map<String, dynamic> json) {
//     total = json['total'];
//     page = json['page'];
//     pageSize = json['page_size'];
//     month = json['month'];
//     year = json['year'];
//     nextUrl = json['next'];
//     previousUrl = json['previous'];
//     if (json['results'] != null) {
//       items = <Items>[];
//       json['results'].forEach((v) {
//         items!.add(Items.fromJson(v));
//       });
//     }
//   }
// }

// class Items {
//   String? file;
//   int? userId;
//   String? fullName;
//   String? createdAt;
//   int? id;

//   Items({this.file, this.userId, this.fullName, this.createdAt, this.id});

//   Items.fromJson(Map<String, dynamic> json) {
//     file = json['file'];
//     userId = json['user_id'];
//     fullName = json['full_name'];
//     createdAt = json['created_at'];
//     id = json['id'];
//   }

//   Map<String, dynamic> toJson() {
//     final Map<String, dynamic> data = <String, dynamic>{};
//     data['file'] = file;
//     data['user_id'] = userId;
//     data['start_date'] = fullName;
//     data['end_date'] = createdAt;
//     data['id'] = id;
//     return data;
//   }
// }
