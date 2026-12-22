import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/calendar_model.dart';

class WhoIsAwayProvider extends ChangeNotifier {
  WhoIsAwayProvider() {
    _setMonth(DateTime.now());
  }

  bool isLoading = false;
  String? errorMessage;

  late DateTime month;
  late DateTime selected;
  int warnPercent = 0; // 0 = off
  int people = 0;

  Map<DateTime, List<AwayEntry>> _days = {};
  Map<DateTime, String> _holidays = {};
  int _request = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  List<AwayEntry> entriesFor(DateTime day) => _days[day] ?? const [];
  String? holidayFor(DateTime day) => _holidays[day];

  bool tooManyAway(DateTime day) {
    if (warnPercent <= 0 || people <= 0) return false;
    return entriesFor(day).length * 100 / people > warnPercent;
  }

  void _setMonth(DateTime value) {
    final now = DateTime.now();
    month = DateTime(value.year, value.month);
    // current month ho to aaj, warna 1 tarikh
    selected = (now.year == month.year && now.month == month.month)
        ? DateTime(now.year, now.month, now.day)
        : month;
  }

  Future<void> changeMonth(int step) async {
    _setMonth(DateTime(month.year, month.month + step));
    _days = {};
    _holidays = {};
    await load();
  }

  void selectDay(DateTime day) {
    selected = day;
    notifyListeners();
  }

  void setWarnPercent(int value) {
    warnPercent = value;
    notifyListeners();
  }

  void reset() {
    _request++;
    _days = {};
    _holidays = {};
    people = 0;
    warnPercent = 0;
    errorMessage = null;
    isLoading = false;
    _setMonth(DateTime.now());
    notifyListeners();
  }

  DateTime? _parseDay(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return null;
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> load() async {
    final headers = _headers;
    if (headers == null) {
      errorMessage = 'Please login again';
      notifyListeners();
      return;
    }

    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final query = <String, dynamic>{
        'month': '${month.year}-${month.month.toString().padLeft(2, '0')}',
      };
      final response = await ApiService().getRequest(
        ApiConstants.whoIsAway,
        queryParams: query,
        headers: headers,
      );
      debugPrint('CALENDAR STATUS: ${response.statusCode}');
      debugPrint('CALENDAR QUERY: $query');
      debugPrint('CALENDAR BODY: ${response.data}');

      // month jaldi badla ho to purana response ignore
      if (request != _request) return;

      final body = response.data;
      if (response.statusCode != 200 ||
          body is! Map ||
          body['success'] != true ||
          body['data'] is! Map) {
        throw Exception(
          body is Map
              ? (body['message']?.toString() ?? 'Unable to load calendar')
              : 'Unable to load calendar',
        );
      }

      final data = Map<String, dynamic>.from(body['data'] as Map);

      final days = <DateTime, List<AwayEntry>>{};
      final rawDays = data['days'];
      if (rawDays is Map) {
        rawDays.forEach((key, value) {
          final day = _parseDay(key);
          if (day == null || value is! List) return;
          days[day] = value
              .whereType<Map>()
              .map((e) => AwayEntry.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        });
      }

      final holidays = <DateTime, String>{};
      for (final raw in data['holidays'] as List? ?? []) {
        if (raw is! Map) continue;
        final day = _parseDay(raw['date']);
        if (day == null) continue;
        var name = raw['name']?.toString() ?? 'Holiday';
        if (raw['isOptional'] == true) name = '$name (Optional)';
        holidays[day] =
        holidays.containsKey(day) ? '${holidays[day]}, $name' : name;
      }

      _days = days;
      _holidays = holidays;
      people = (data['people'] as num?)?.toInt() ?? 0;
    } catch (e) {
      if (request != _request) return;
      _days = {};
      _holidays = {};
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('CALENDAR ERROR: $e');
    }

    if (request != _request) return;
    isLoading = false;
    notifyListeners();
  }
}