class PlaceModel {
  int? id;
  String? placeName;
  String? address;
  String? postcode;
  String? picture;
  String? company;
  double? latitude;
  double? longitude;

  PlaceModel({
    this.id,
    this.placeName,
    this.address,
    this.postcode,
    this.picture,
    this.company,
    this.latitude,
    this.longitude,
  });

  PlaceModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    placeName = json['place_name'];
    address = json['address'];
    postcode = json['postcode'];
    picture = json['picture'];
    company = json['company'];
    latitude = json['latitude'];
    longitude = json['longitude'];
  }
}

class PaginatedPlaceModel {
  final List<PlaceModel> data;
  final String? nextUrl;
  final String? previousUrl;
  final bool hasNext;
  final int? total;
  final int? page;

  PaginatedPlaceModel({
    required this.data,
    this.nextUrl,
    this.previousUrl,
    this.hasNext = false,
    this.total,
    this.page,
  });

  factory PaginatedPlaceModel.fromJson(Map<String, dynamic> json) {
    return PaginatedPlaceModel(
      data:
          (json['data'] as List?)
              ?.map((item) => PlaceModel.fromJson(item))
              .toList() ??
          [],
      nextUrl: json['next_url'],
      previousUrl: json['previous_url'],
      hasNext: (json['next_url'] != null) ? true : false,
      total: json['total'],
      page: json['page'],
    );
  }

  PaginatedPlaceModel copyWith({
    List<PlaceModel>? data,
    String? nextUrl,
    String? previousUrl,
    bool? hasNext,
    int? total,
    int? page,
  }) {
    return PaginatedPlaceModel(
      data: data ?? this.data,
      nextUrl: nextUrl ?? this.nextUrl,
      previousUrl: previousUrl ?? this.previousUrl,
      hasNext: hasNext ?? this.hasNext,
      total: total ?? this.total,
      page: page ?? this.page,
    );
  }
}
