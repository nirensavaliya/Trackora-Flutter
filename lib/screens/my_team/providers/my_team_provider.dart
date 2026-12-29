import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/my_team_model.dart';

enum TeamRelation { direct, indirect, peers }

class MyTeamProvider extends ChangeNotifier {
  MyTeamProvider() {
    final now = DateTime.now();
    month = DateTime(now.year, now.month);
  }

  bool isLoading = false;
  String? errorMessage;
  String query = '';
  TeamRelation relation = TeamRelation.direct;
  late DateTime month;
  MyTeamData? data;
  int _request = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  String get today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  bool get isCurrentMonth {
    final now = DateTime.now();
    return now.year == month.year && now.month == month.month;
  }

  List<String> get dates => data?.dates ?? const [];
  int get total => data?.members.length ?? 0;
  TeamSummary get summary => data?.summary ?? const TeamSummary();
  List<TeamPerson> get onLeave => data?.onLeave ?? const [];
  List<TeamPerson> get pending => data?.pending ?? const [];

  List<MyTeamMember> get members {
    final all = data?.members ?? const <MyTeamMember>[];
    final text = query.trim().toLowerCase();
    if (text.isEmpty) return all;
    return all
        .where((m) => '${m.name} ${m.employeeCode}'.toLowerCase().contains(text))
        .toList();
  }

  int countOf(TeamRelation value) {
    final counts = data?.counts ?? const TeamCounts();
    return switch (value) {
      TeamRelation.direct => counts.direct,
      TeamRelation.indirect => counts.indirect,
      TeamRelation.peers => counts.peers,
    };
  }

  void search(String value) {
    query = value;
    notifyListeners();
  }

  Future<void> changeRelation(TeamRelation value) async {
    if (value == relation || isLoading) return;
    relation = value;
    await load();
  }

  Future<void> changeMonth(int step) async {
    month = DateTime(month.year, month.month + step);
    await load();
  }

  Future<void> changeYear(int year) async {
    if (year == month.year) return;
    month = DateTime(year, month.month);
    await load();
  }

  Future<void> load() async {
    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final headers = _headers;
      if (headers == null) throw Exception('Please login again');
      final query = <String, dynamic>{
        'relation': relation.name,
        'year': month.year,
        'month': month.month,
      };
      final response = await ApiService().getRequest(
        ApiConstants.team,
        queryParams: query,
        headers: headers,
      );
      debugPrint('MY TEAM STATUS: ${response.statusCode} QUERY: $query');
      if (request != _request) return;

      final body = response.data;
      if (response.statusCode != 200 ||
          body is! Map ||
          body['success'] != true ||
          body['data'] is! Map) {
        throw Exception(
          body is Map
              ? (body['message']?.toString() ?? 'Unable to load team')
              : 'Unable to load team',
        );
      }
      data = MyTeamData.fromJson(Map<String, dynamic>.from(body['data'] as Map));
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('MY TEAM ERROR: $e');
    }

    isLoading = false;
    notifyListeners();
  }
}
