import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/my_team_model.dart';

enum TeamFilter { all, inToday, late, notIn, onLeave }

class MyTeamProvider extends ChangeNotifier {
  static const int pageSize = 20; // list pagination
  static const int _summaryPageSize = 100; // poori team ke counts ke liye

  MyTeamProvider() {
    final now = DateTime.now();
    month = DateTime(now.year, now.month);
  }

  bool isLoading = false;
  bool isLoadingMore = false;
  bool loadMoreFailed = false;
  String? errorMessage;
  String query = '';
  TeamFilter filter = TeamFilter.all;

  late DateTime month;
  List<String> dates = [];
  int total = 0;

  final List<MyTeamMember> _paged = [];
  List<MyTeamMember> _all = [];
  bool summaryReady = false;
  int _page = 0;
  int _request = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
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

  bool get hasMore => _paged.length < total;

  /// search / filter lage to poori team me dhundo
  bool get isFiltering =>
      query.trim().isNotEmpty || filter != TeamFilter.all;

  List<MyTeamMember> get members {
    if (!isFiltering) return _paged;
    final text = query.trim().toLowerCase();
    final source = summaryReady ? _all : _paged;
    return source.where((m) {
      final matches = text.isEmpty ||
          '${m.name} ${m.employeeCode}'.toLowerCase().contains(text);
      return matches && _matchesFilter(m);
    }).toList();
  }

  bool _matchesFilter(MyTeamMember member) {
    final day = member.days[today];
    switch (filter) {
      case TeamFilter.all:
        return true;
      case TeamFilter.inToday:
        return day?.isIn == true;
      case TeamFilter.late:
        return day?.isIn == true && day!.isLate;
      case TeamFilter.notIn:
        return day == null || (!day.isIn && !day.isOnLeave && !day.isOff);
      case TeamFilter.onLeave:
        return day?.isOnLeave == true;
    }
  }

  List<MyTeamMember> byFilter(TeamFilter value) {
    final day = today;
    return _all.where((m) {
      final d = m.days[day];
      switch (value) {
        case TeamFilter.all:
          return true;
        case TeamFilter.inToday:
          return d?.isIn == true;
        case TeamFilter.late:
          return d?.isIn == true && d!.isLate;
        case TeamFilter.notIn:
          return d == null || (!d.isIn && !d.isOnLeave && !d.isOff);
        case TeamFilter.onLeave:
          return d?.isOnLeave == true;
      }
    }).toList();
  }

  int get monthPresent => _all.fold(0, (s, m) => s + m.present);
  int get monthAbsent => _all.fold(0, (s, m) => s + m.absent);
  int get monthLeave => _all.fold(0, (s, m) => s + m.leave);
  int get monthLate => _all.fold(0, (s, m) => s + m.lateCount);

  void search(String value) {
    query = value;
    notifyListeners();
  }

  void toggleFilter(TeamFilter value) {
    filter = filter == value ? TeamFilter.all : value;
    notifyListeners();
  }

  Future<void> changeMonth(int step) async {
    month = DateTime(month.year, month.month + step);
    dates = [];
    await load();
  }

  void reset() {
    _request++;
    final now = DateTime.now();
    month = DateTime(now.year, now.month);
    _clear();
    query = '';
    errorMessage = null;
    isLoading = false;
    notifyListeners();
  }

  void _clear() {
    _paged.clear();
    _all = [];
    total = 0;
    _page = 0;
    summaryReady = false;
    isLoadingMore = false;
    loadMoreFailed = false;
    filter = TeamFilter.all;
  }

  Future<MyTeamPage> _fetch(int page, int size) async {
    final headers = _headers;
    if (headers == null) throw Exception('Please login again');

    final query = <String, dynamic>{
      'year': month.year,
      'month': month.month,
      'page': page,
      'pageSize': size,
    };
    final response = await ApiService().getRequest(
      ApiConstants.attendanceMuster,
      queryParams: query,
      headers: headers,
    );
    debugPrint('MY TEAM STATUS: ${response.statusCode} QUERY: $query');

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
    return MyTeamPage.fromJson(Map<String, dynamic>.from(body['data'] as Map));
  }

  Future<void> load() async {
    final request = ++_request;
    _clear();
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await _fetch(1, pageSize);
      if (request != _request) return;
      _page = 1;
      dates = result.dates;
      total = result.total;
      _paged.addAll(result.items);
    } catch (e) {
      if (request != _request) return;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('MY TEAM ERROR: $e');
    }

    isLoading = false;
    notifyListeners();
    if (errorMessage == null) await _loadSummary(request);
  }

  /// Counts sirf pehle page se galat aate, isliye poori team alag se
  Future<void> _loadSummary(int request) async {
    try {
      var everyone = List<MyTeamMember>.of(_paged);
      if (total > everyone.length) {
        everyone = [];
        var page = 1;
        while (true) {
          final result = await _fetch(page, _summaryPageSize);
          if (request != _request) return;
          everyone.addAll(result.items);
          if (result.items.isEmpty || everyone.length >= result.total) break;
          page++;
        }
      }
      _all = everyone;
      summaryReady = true;
    } catch (e) {
      debugPrint('MY TEAM SUMMARY ERROR: $e');
    }
    if (request == _request) notifyListeners();
  }

  Future<void> loadMore({bool retry = false}) async {
    if (isLoading || isLoadingMore || isFiltering || !hasMore) return;
    if (loadMoreFailed && !retry) return;

    final request = _request;
    isLoadingMore = true;
    loadMoreFailed = false;
    notifyListeners();

    try {
      final result = await _fetch(_page + 1, pageSize);
      if (request != _request) return;
      _page++;
      _paged.addAll(result.items);
      // server ne khali page diya to aage request mat karo
      total = result.items.isEmpty ? _paged.length : result.total;
    } catch (e) {
      if (request != _request) return;
      loadMoreFailed = true;
      debugPrint('MY TEAM LOAD MORE ERROR: $e');
    }

    isLoadingMore = false;
    notifyListeners();
  }
}