int _int(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

String _str(dynamic value) => value?.toString().trim() ?? '';

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final last = parts.length > 1 ? parts.last[0] : '';
  return '${parts.first[0]}$last'.toUpperCase();
}

class MyTeamDay {
  final String date; // yyyy-MM-dd
  final String code;
  final bool isLateMark;
  final bool unpaidLeave;

  const MyTeamDay({
    required this.date,
    required this.code,
    this.isLateMark = false,
    this.unpaidLeave = false,
  });

  bool get isMarked => code.isNotEmpty;
  bool get isPresent => code == 'P' || code == 'HD' || code == 'MP';
  bool get isAbsent => code == 'A';
  bool get isOff => code == 'WO' || code == 'H';
  bool get isLeave =>
      unpaidLeave || (isMarked && !isPresent && !isAbsent && !isOff);

  factory MyTeamDay.fromJson(Map<String, dynamic> json) => MyTeamDay(
    date: _str(json['date']),
    code: _str(json['code']).toUpperCase(),
    isLateMark: json['isLateMark'] == true,
    unpaidLeave: json['unpaidLeave'] == true,
  );
}

class TeamPerson {
  final String id;
  final String name;

  const TeamPerson({required this.id, required this.name});

  String get initials => _initials(name);
  String get firstName => name.trim().split(' ').first;

  factory TeamPerson.fromJson(Map<String, dynamic> json) {
    final employee = json['employee'] is Map ? json['employee'] as Map : json;
    return TeamPerson(
      id: _str(json['id'] ?? json['employeeId'] ?? employee['id']),
      name: _str(json['name'] ?? employee['name']),
    );
  }
}

class MyTeamMember {
  final String id;
  final String employeeCode;
  final String name;
  final String email;
  final String designation;
  final String department;
  final String branch;
  final String todayState;
  final Map<String, MyTeamDay> days; // date -> day

  const MyTeamMember({
    required this.id,
    required this.employeeCode,
    required this.name,
    this.email = '',
    this.designation = '',
    this.department = '',
    this.branch = '',
    this.todayState = '',
    this.days = const {},
  });

  String get initials => _initials(name);
  String get firstName => name.trim().split(' ').first;

  int get present => days.values.where((d) => d.isPresent).length;
  int get absent => days.values.where((d) => d.isAbsent).length;
  int get leave => days.values.where((d) => d.isLeave).length;
  int get lateCount => days.values.where((d) => d.isLateMark).length;

  factory MyTeamMember.fromJson(
    Map<String, dynamic> json,
    Map<String, MyTeamDay> days,
  ) {
    String name(dynamic v) => v is Map ? _str(v['name']) : _str(v);
    return MyTeamMember(
      id: _str(json['id']),
      employeeCode: _str(json['employeeCode']),
      name: _str(json['name']),
      email: _str(json['email']),
      designation: name(json['designation']),
      department: name(json['department']),
      branch: name(json['branch']),
      todayState: _str(json['todayState']).toUpperCase(),
      days: days,
    );
  }
}

class TeamCounts {
  final int direct;
  final int indirect;
  final int peers;

  const TeamCounts({this.direct = 0, this.indirect = 0, this.peers = 0});

  factory TeamCounts.fromJson(Map json) => TeamCounts(
    direct: _int(json['direct']),
    indirect: _int(json['indirect']),
    peers: _int(json['peers']),
  );
}

class TeamSummary {
  final int onTime;
  final int late;
  final int remote;
  final int onLeave;
  final int pending;

  const TeamSummary({
    this.onTime = 0,
    this.late = 0,
    this.remote = 0,
    this.onLeave = 0,
    this.pending = 0,
  });

  factory TeamSummary.fromJson(Map json) => TeamSummary(
    onTime: _int(json['onTime']),
    late: _int(json['late']),
    remote: _int(json['remote']),
    onLeave: _int(json['onLeave']),
    pending: _int(json['pending']),
  );
}

class MyTeamData {
  final TeamCounts counts;
  final TeamSummary summary;
  final List<TeamPerson> onLeave;
  final List<TeamPerson> pending;
  final List<MyTeamMember> members;
  final List<String> dates;

  const MyTeamData({
    required this.counts,
    required this.summary,
    required this.onLeave,
    required this.pending,
    required this.members,
    required this.dates,
  });

  factory MyTeamData.fromJson(Map<String, dynamic> json) {
    List<TeamPerson> people(dynamic list) => [
      if (list is List)
        for (final item in list)
          if (item is Map) TeamPerson.fromJson(Map<String, dynamic>.from(item)),
    ];

    final calendar = json['calendar'] is Map ? json['calendar'] as Map : {};
    final daysById = <String, Map<String, MyTeamDay>>{};
    final rowNames = <String, String>{};
    for (final row in (calendar['rows'] as List? ?? []).whereType<Map>()) {
      final id = _str(row['employeeId']);
      final days = <String, MyTeamDay>{};
      for (final item in (row['days'] as List? ?? []).whereType<Map>()) {
        final day = MyTeamDay.fromJson(Map<String, dynamic>.from(item));
        days[day.date] = day;
      }
      daysById[id] = days;
      rowNames[id] = _str(row['name']);
    }

    final members = [
      for (final item in (json['members'] as List? ?? []).whereType<Map>())
        MyTeamMember.fromJson(
          Map<String, dynamic>.from(item),
          daysById[_str(item['id'])] ?? const {},
        ),
    ];
    final known = {for (final m in members) m.id};
    for (final id in daysById.keys) {
      if (known.contains(id)) continue;
      members.add(
        MyTeamMember(
          id: id,
          employeeCode: '',
          name: rowNames[id] ?? '',
          days: daysById[id]!,
        ),
      );
    }

    return MyTeamData(
      counts: json['counts'] is Map
          ? TeamCounts.fromJson(json['counts'] as Map)
          : const TeamCounts(),
      summary: json['summary'] is Map
          ? TeamSummary.fromJson(json['summary'] as Map)
          : const TeamSummary(),
      onLeave: people(json['onLeave']),
      pending: people(json['pending']),
      members: members,
      dates: (calendar['dates'] as List? ?? []).map((e) => '$e').toList(),
    );
  }
}
