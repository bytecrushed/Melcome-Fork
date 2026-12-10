class PostCodeCheckModel {
  int? status;
  Result? result;

  PostCodeCheckModel({this.status, this.result});

  PostCodeCheckModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    result = json['result'] != null ? Result.fromJson(json['result']) : null;
  }
}

class Result {
  String? postcode;
  int? quality;
  int? eastings;
  int? northings;
  String? country;
  String? nhsHa;
  double? longitude;
  double? latitude;
  String? europeanElectoralRegion;
  String? primaryCareTrust;
  String? region;
  String? lsoa;
  String? msoa;
  String? incode;
  String? outcode;
  String? parliamentaryConstituency;
  String? parliamentaryConstituency2024;
  String? adminDistrict;
  String? parish;
  dynamic adminCounty;
  String? dateOfIntroduction;
  String? adminWard;
  dynamic ced;
  String? ccg;
  String? nuts;
  String? pfa;
  Codes? codes;

  Result({
    this.postcode,
    this.quality,
    this.eastings,
    this.northings,
    this.country,
    this.nhsHa,
    this.longitude,
    this.latitude,
    this.europeanElectoralRegion,
    this.primaryCareTrust,
    this.region,
    this.lsoa,
    this.msoa,
    this.incode,
    this.outcode,
    this.parliamentaryConstituency,
    this.parliamentaryConstituency2024,
    this.adminDistrict,
    this.parish,
    this.adminCounty,
    this.dateOfIntroduction,
    this.adminWard,
    this.ced,
    this.ccg,
    this.nuts,
    this.pfa,
    this.codes,
  });

  Result.fromJson(Map<String, dynamic> json) {
    postcode = json['postcode'];
    quality = json['quality'];
    eastings = json['eastings'];
    northings = json['northings'];
    country = json['country'];
    nhsHa = json['nhs_ha'];
    longitude = json['longitude'];
    latitude = json['latitude'];
    europeanElectoralRegion = json['european_electoral_region'];
    primaryCareTrust = json['primary_care_trust'];
    region = json['region'];
    lsoa = json['lsoa'];
    msoa = json['msoa'];
    incode = json['incode'];
    outcode = json['outcode'];
    parliamentaryConstituency = json['parliamentary_constituency'];
    parliamentaryConstituency2024 = json['parliamentary_constituency_2024'];
    adminDistrict = json['admin_district'];
    parish = json['parish'];
    adminCounty = json['admin_county'];
    dateOfIntroduction = json['date_of_introduction'];
    adminWard = json['admin_ward'];
    ced = json['ced'];
    ccg = json['ccg'];
    nuts = json['nuts'];
    pfa = json['pfa'];
    codes = json['codes'] != null ? Codes.fromJson(json['codes']) : null;
  }
}

class Codes {
  String? adminDistrict;
  String? adminCounty;
  String? adminWard;
  String? parish;
  String? parliamentaryConstituency;
  String? parliamentaryConstituency2024;
  String? ccg;
  String? ccgId;
  String? ced;
  String? nuts;
  String? lsoa;
  String? msoa;
  String? lau2;
  String? pfa;

  Codes({
    this.adminDistrict,
    this.adminCounty,
    this.adminWard,
    this.parish,
    this.parliamentaryConstituency,
    this.parliamentaryConstituency2024,
    this.ccg,
    this.ccgId,
    this.ced,
    this.nuts,
    this.lsoa,
    this.msoa,
    this.lau2,
    this.pfa,
  });

  Codes.fromJson(Map<String, dynamic> json) {
    adminDistrict = json['admin_district'];
    adminCounty = json['admin_county'];
    adminWard = json['admin_ward'];
    parish = json['parish'];
    parliamentaryConstituency = json['parliamentary_constituency'];
    parliamentaryConstituency2024 = json['parliamentary_constituency_2024'];
    ccg = json['ccg'];
    ccgId = json['ccg_id'];
    ced = json['ced'];
    nuts = json['nuts'];
    lsoa = json['lsoa'];
    msoa = json['msoa'];
    lau2 = json['lau2'];
    pfa = json['pfa'];
  }
}
