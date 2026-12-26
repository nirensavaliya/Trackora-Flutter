import 'package:flutter/foundation.dart';
// TODO: apne project ke sahi import paths lagao
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../../core/constants/api_service.dart';
import '../../../../data/models/crm_report_model.dart';

class CrmReportProvider extends ChangeNotifier {
  final List<ReportType> types = const [
    ReportType(
      'pipeline',
      'Pipeline value by stage',
      'Open deals in a pipeline: count, value and probability-weighted value per stage.',
    ),
    ReportType(
      'funnel',
      'Lead funnel',
      'Leads created in the period by the stage they are in now, and how many converted.',
    ),
    ReportType(
      'sources',
      'Leads by source',
      'Leads created in the period by source, how many converted and the won value.',
    ),
    ReportType(
      'won_lost',
      'Won and lost deals',
      'Won and lost deals in the period, with the lost reason.',
    ),
    ReportType(
      'leaderboard',
      'Salesperson leaderboard',
      'Salesperson performance in the period: new leads, conversions, deals won and activities.',
    ),
    ReportType(
      'activities',
      'Activities per person',
      'Activities done per person in the period, by type.',
    ),
    ReportType(
      'overdue',
      'Overdue follow-ups',
      'Follow-ups that are past their due date.',
    ),
  ];

  /// value = API ka `period` param. Backend ke hisab se adjust karo.
  final Map<String, String> periods = const {
    'thisWeek': 'This week',
    'thisMonth': 'This month',
    'lastMonth': 'Last month',
    'last7': 'Last 7 days',
    'last12Months': 'Last 12 month',
  };

  late ReportType selectedType = types.first;
  String selectedPeriod = 'thisMonth';

  ReportData? reportData;
  bool isLoading = false;
  String? errorMessage;
  int _reqId = 0; // purani slow response ignore karne ke liye

  // TODO: jaise baaki providers me token aata hai waisa hi
  String get token => GetStorageData.readString(GetStorageData.token) ?? '';

  /// Period dropdown sirf tab jab API usesRange = true de
  bool get showPeriod => reportData?.usesRange ?? false;

  void changeType(ReportType t) {
    if (t.key == selectedType.key) return;
    selectedType = t;
    getReport();
  }

  void changePeriod(String p) {
    if (p == selectedPeriod) return;
    selectedPeriod = p;
    getReport();
  }

  Future<void> getReport() async {
    final id = ++_reqId;
    isLoading = true;
    errorMessage = null;
    reportData = null;
    notifyListeners();

    try {
      final url =
          '${ApiConstants.crmReports}/${selectedType.key}?period=$selectedPeriod';

      debugPrint('REPORT URL = $url');

      final response = await ApiService().getRequest(
        url,
        headers: {'Authorization': 'Bearer $token'},
      );

      if (id != _reqId) return; // dusri request aa chuki hai

      debugPrint('REPORT STATUS = ${response.statusCode}');
      debugPrint('REPORT RESPONSE = ${response.data}');

      final body = response.data;
      if (response.statusCode == 200 &&
          body is Map &&
          body['success'] == true) {
        reportData = ReportData.fromJson(
          Map<String, dynamic>.from(body['data']),
        );
      } else {
        errorMessage =
            (body is Map ? body['message'] : null)?.toString() ??
            response.statusMessage ??
            'Unable to fetch report';
      }
    } catch (e) {
      if (id != _reqId) return;
      errorMessage = e.toString();
      debugPrint('GET REPORT ERROR = $e');
    } finally {
      if (id == _reqId) {
        isLoading = false;
        notifyListeners();
      }
    }
  }
}
