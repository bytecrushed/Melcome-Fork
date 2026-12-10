class AllAdminShiftModel {
  int? page;
  int? pageSize;
  int? total;
  String? next;
  String? prev;
  List<BaseShifts>? baseShifts;

  AllAdminShiftModel({
    this.page,
    this.pageSize,
    this.total,
    this.next,
    this.prev,
    this.baseShifts,
  });

  AllAdminShiftModel.fromJson(Map<String, dynamic> json) {
    page = json['page'];
    pageSize = json['page_size'];
    total = json['total'];
    next = json['next'];
    prev = json['prev'];
    if (json['results'] != null) {
      baseShifts = <BaseShifts>[];
      json['results'].forEach((v) {
        baseShifts!.add(BaseShifts.fromJson(v));
      });
    }
  }

  AllAdminShiftModel copyWith({
    int? page,
    int? pageSize,
    int? total,
    String? next,
    String? prev,
    List<BaseShifts>? baseShifts,
  }) {
    return AllAdminShiftModel(
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      total: total ?? this.total,
      next: next ?? this.next,
      prev: prev ?? this.prev,
      baseShifts: baseShifts ?? this.baseShifts,
    );
  }
}

class BaseShifts {
  int? id;
  String? placeName;
  String? address;
  String? company;
  String? postcode;
  String? start;
  String? end;
  String? status;
  int? createdBy;
  String? createdAt;

  BaseShifts({
    this.id,
    this.placeName,
    this.address,
    this.company,
    this.postcode,
    this.start,
    this.end,
    this.status,
    this.createdBy,
    this.createdAt,
  });

  BaseShifts.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    placeName = json['place_name'];
    address = json['address'];
    company = json['company'];
    postcode = json['postcode'];
    start = json['start'];
    end = json['end'];
    status = json['status'];
    createdBy = json['created_by'];
    createdAt = json['created_at'];
  }
}
