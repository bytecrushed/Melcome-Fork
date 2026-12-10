class StaffSchedule {
  int? userId;
  Calendar? calendar;

  StaffSchedule({this.userId, this.calendar});

  // static StaffSchedule get sample => StaffSchedule(
  //   userId: 104,
  //   calendar: Calendar(
  //     l0: [
  //       UnitSchedule(
  //         assignmentId: 1001,
  //         shiftId: 201,
  //         postcode: 'SW1A 1AA',
  //         placeName: 'Buckingham Gate Office',
  //         start: '2026-03-09T08:00:00',
  //         end: '2026-03-09T16:00:00',
  //         isRecurring: true,
  //         parentId: null,
  //       ),
  //     ],
  //     l1: [
  //       UnitSchedule(
  //         assignmentId: 1002,
  //         shiftId: 202,
  //         postcode: 'EC2V 8RF',
  //         placeName: 'City of London Hub',
  //         start: '2026-03-10T07:00:00',
  //         end: '2026-03-10T15:00:00',
  //         isRecurring: true,
  //         parentId: null,
  //       ),
  //       UnitSchedule(
  //         assignmentId: 1003,
  //         shiftId: 203,
  //         postcode: 'EC2V 8RF',
  //         placeName: 'City of London Hub',
  //         start: '2026-03-10T19:00:00',
  //         end: '2026-03-10T23:00:00',
  //         isRecurring: false,
  //         parentId: 1002,
  //       ),
  //     ],
  //     l2: [
  //       UnitSchedule(
  //         assignmentId: 1004,
  //         shiftId: 204,
  //         postcode: 'SE1 7PB',
  //         placeName: 'Southwark Gate Complex',
  //         start: '2026-03-11T06:00:00',
  //         end: '2026-03-11T14:00:00',
  //         isRecurring: true,
  //         parentId: null,
  //       ),
  //     ],
  //     l3: [],
  //     l4: [
  //       UnitSchedule(
  //         assignmentId: 1005,
  //         shiftId: 205,
  //         postcode: 'W1K 4HR',
  //         placeName: 'Mayfair Residential Tower',
  //         start: '2026-03-13T14:00:00',
  //         end: '2026-03-13T22:00:00',
  //         isRecurring: true,
  //         parentId: null,
  //       ),
  //     ],
  //     l5: [
  //       UnitSchedule(
  //         assignmentId: 1006,
  //         shiftId: 206,
  //         postcode: 'N1 9GU',
  //         placeName: 'Islington Retail Park',
  //         start: '2026-03-14T08:00:00',
  //         end: '2026-03-14T20:00:00',
  //         isRecurring: false,
  //         parentId: null,
  //       ),
  //     ],
  //     l6: [
  //       UnitSchedule(
  //         assignmentId: 1007,
  //         shiftId: 207,
  //         postcode: 'E14 5AB',
  //         placeName: 'Canary Wharf Plaza',
  //         start: '2026-03-15T10:00:00',
  //         end: '2026-03-15T18:00:00',
  //         isRecurring: true,
  //         parentId: null,
  //       ),
  //     ],
  //   ),
  // );

  StaffSchedule.fromJson(Map<String, dynamic> json) {
    userId = json['user_id'];
    calendar =
        json['calendar'] != null ? Calendar.fromJson(json['calendar']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['user_id'] = userId;
    if (calendar != null) {
      data['calendar'] = calendar!.toJson();
    }
    return data;
  }
}

class Calendar {
  List<UnitSchedule>? l0;
  List<UnitSchedule>? l1;
  List<UnitSchedule>? l2;
  List<UnitSchedule>? l3;
  List<UnitSchedule>? l4;
  List<UnitSchedule>? l5;
  List<UnitSchedule>? l6;

  Calendar({this.l0, this.l1, this.l2, this.l3, this.l4, this.l5, this.l6});

  Calendar.fromJson(Map<String, dynamic> json) {
    if (json['0'] != null) {
      l0 = <UnitSchedule>[];
      json['0'].forEach((v) {
        l0!.add(UnitSchedule.fromJson(v));
      });
    }
    if (json['1'] != null) {
      l1 = <UnitSchedule>[];
      json['1'].forEach((v) {
        l1!.add(UnitSchedule.fromJson(v));
      });
    }
    if (json['2'] != null) {
      l2 = <UnitSchedule>[];
      json['2'].forEach((v) {
        l2!.add(UnitSchedule.fromJson(v));
      });
    }
    if (json['3'] != null) {
      l3 = <UnitSchedule>[];
      json['3'].forEach((v) {
        l3!.add(UnitSchedule.fromJson(v));
      });
    }
    if (json['4'] != null) {
      l4 = <UnitSchedule>[];
      json['4'].forEach((v) {
        l4!.add(UnitSchedule.fromJson(v));
      });
    }
    if (json['5'] != null) {
      l5 = <UnitSchedule>[];
      json['5'].forEach((v) {
        l5!.add(UnitSchedule.fromJson(v));
      });
    }
    if (json['6'] != null) {
      l6 = <UnitSchedule>[];
      json['6'].forEach((v) {
        l6!.add(UnitSchedule.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (l0 != null) {
      data['0'] = l0!.map((v) => v.toJson()).toList();
    }
    if (l1 != null) {
      data['1'] = l1!.map((v) => v.toJson()).toList();
    }
    if (l2 != null) {
      data['2'] = l2!.map((v) => v.toJson()).toList();
    }
    if (l3 != null) {
      data['3'] = l3!.map((v) => v.toJson()).toList();
    }
    if (l4 != null) {
      data['4'] = l4!.map((v) => v.toJson()).toList();
    }
    if (l5 != null) {
      data['5'] = l5!.map((v) => v.toJson()).toList();
    }
    if (l6 != null) {
      data['6'] = l6!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class UnitSchedule {
  int? assignmentId;
  int? shiftId;
  String? postcode;
  String? placeName;
  String? start;
  String? end;
  bool? isRecurring;
  dynamic parentId;

  UnitSchedule({
    this.assignmentId,
    this.shiftId,
    this.postcode,
    this.placeName,
    this.start,
    this.end,
    this.isRecurring,
    this.parentId,
  });

  UnitSchedule.fromJson(Map<String, dynamic> json) {
    assignmentId = json['assignment_id'];
    shiftId = json['shift_id'];
    postcode = json['postcode'];
    placeName = json['place_name'];
    start = json['start'];
    end = json['end'];
    isRecurring = json['is_recurring'];
    parentId = json['parent_id'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['assignment_id'] = assignmentId;
    data['shift_id'] = shiftId;
    data['postcode'] = postcode;
    data['place_name'] = placeName;
    data['start'] = start;
    data['end'] = end;
    data['is_recurring'] = isRecurring;
    data['parent_id'] = parentId;
    return data;
  }
}
