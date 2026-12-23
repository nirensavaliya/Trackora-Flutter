import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/documents_model.dart';

class DocumentsProvider extends ChangeNotifier {
  static const letterTemplates = [
    'Offer Letter',
    'Appointment Letter',
    'Experience Letter',
    'Relieving Letter',
    'Salary Certificate',
  ];

  List<MyDocument> documents = [];
  List<DocumentOption> documentOptions = [];
  List<MyLetter> letters = [];
  List<LetterEmployee> employees = [];
  List<OrgDocument> orgDocuments = [];

  final Set<String> _sending = {};
  bool isLettersLoading = false;
  bool isGeneratingLetter = false;
  bool isOrgLoading = false;
  bool isSavingOrgDocument = false;
  bool isDocumentsLoading = false;
  bool isSavingDocument = false;
  bool isDeletingDocument = false;
  String? downloadingLetterId;
  bool isDownloadingAttachment = false;
  String? lettersError;
  String? orgError;
  String? documentsError;
  String? selectedEmployeeId;
  String? myEmployeeId;

  bool isSending(String id) => _sending.contains(id);

  int get pendingCount => orgDocuments.where((d) => d.needsAction).length;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {
      'Authorization': 'Bearer $token',
      'accept': 'application/json',
    };
  }

  String? _message(dynamic body, String fallback) {
    if (body is Map) {
      final message = body['message']?.toString().trim() ?? '';
      if (message.isNotEmpty) return message;
    }
    return fallback;
  }

  bool _ok(dynamic body) {
    if (body is! Map) return false;
    if (body['success'] == false) return false;
    return body['data'] != null;
  }

  Future<String?> _resolveMyEmployeeId(Map<String, String> headers) async {
    if (myEmployeeId != null && myEmployeeId!.isNotEmpty) return myEmployeeId;
    if (employees.isEmpty) await _loadEmployees(headers);
    final userId =
        GetStorageData.readString(GetStorageData.userId)?.toString() ?? '';
    for (final employee in employees) {
      if (employee.userId == userId) {
        myEmployeeId = employee.id;
        return myEmployeeId;
      }
    }
    return null;
  }

  Future<void> loadMyDocuments() async {
    final headers = _headers;
    if (headers == null) {
      documentsError = 'Please login again';
      notifyListeners();
      return;
    }

    isDocumentsLoading = true;
    documentsError = null;
    notifyListeners();
    try {
      final employeeId = await _resolveMyEmployeeId(headers);
      if (employeeId == null) {
        throw Exception('Employee profile was not found');
      }
      await _loadDocumentOptions(headers, employeeId);
      final response = await ApiService().getRequest(
        ApiConstants.employeeDocumentList(employeeId),
        headers: headers,
      );
      debugPrint('MY DOCUMENT LIST STATUS: ${response.statusCode}');
      debugPrint('MY DOCUMENT LIST BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(_message(response.data, 'Unable to load documents'));
      }
      final list = response.data['data'] as List? ?? [];
      documents = list
          .whereType<Map>()
          .map((item) => MyDocument.fromJson(Map<String, dynamic>.from(item)))
          .where((doc) => doc.id.isNotEmpty)
          .toList();
    } catch (e) {
      documents = [];
      documentsError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('MY DOCUMENT LIST ERROR: $e');
    }
    isDocumentsLoading = false;
    notifyListeners();
  }

  Future<void> _loadDocumentOptions(
    Map<String, String> headers,
    String employeeId,
  ) async {
    final response = await ApiService().getRequest(
      ApiConstants.employeeDocumentOptions(employeeId),
      headers: headers,
    );
    debugPrint('MY DOCUMENT OPTIONS STATUS: ${response.statusCode}');
    debugPrint('MY DOCUMENT OPTIONS BODY: ${response.data}');
    if (response.statusCode != 200 || !_ok(response.data)) {
      throw Exception(_message(response.data, 'Unable to load document types'));
    }
    final list = response.data['data'] as List? ?? [];
    documentOptions = list
        .whereType<Map>()
        .map((item) => DocumentOption.fromJson(Map<String, dynamic>.from(item)))
        .where((option) => option.value.isNotEmpty)
        .toList();
  }

  String documentTypeLabel(String value) {
    for (final option in documentOptions) {
      if (option.value == value) return option.label;
    }
    return value;
  }

  Future<String?> saveMyDocument({
    required String documentType,
    required String name,
    required String documentNo,
    required String dateOfBirth,
    required String gender,
    required String issueDate,
    required String expiryDate,
    required String companyName,
    required String degree,
    required String address,
    String? filePath,
    String? fileName,
    List<String> existingUrls = const [],
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSavingDocument) return 'Document is already saving';

    isSavingDocument = true;
    notifyListeners();
    try {
      final employeeId = await _resolveMyEmployeeId(headers);
      if (employeeId == null) return 'Employee profile was not found';

      final urls = [...existingUrls];
      if (filePath != null && filePath.isNotEmpty) {
        urls.add(await _uploadAttachment(
          headers: headers,
          path: filePath,
          fileName: fileName ?? filePath.split('/').last,
        ));
      }

      final payload = {
        'document_type': documentType,
        'document_details': {
          'name': name.trim(),
          'document_no': documentNo.trim(),
          'date_of_birth': dateOfBirth,
          'gender': gender,
          'issue_date': issueDate,
          'expiry_date': expiryDate,
          'company_name': companyName.trim(),
          'degree': degree.trim(),
          'address': address.trim(),
          'document_url': urls,
        },
      };
      final response = await ApiService().postRequest(
        ApiConstants.employeeDocument(employeeId),
        data: payload,
        headers: headers,
      );
      debugPrint('MY DOCUMENT SAVE STATUS: ${response.statusCode}');
      debugPrint('MY DOCUMENT SAVE BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to save document');
      }
      await loadMyDocuments();
      return null;
    } catch (e) {
      debugPrint('MY DOCUMENT SAVE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSavingDocument = false;
      notifyListeners();
    }
  }

  Future<String?> deleteMyDocument(String documentId) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (documentId.trim().isEmpty) return 'Document id is missing';
    if (isDeletingDocument) return 'Document is already deleting';

    isDeletingDocument = true;
    notifyListeners();
    try {
      final employeeId = await _resolveMyEmployeeId(headers);
      if (employeeId == null) return 'Employee profile was not found';

      final response = await ApiService().deleteRequest(
        ApiConstants.employeeDocumentById(employeeId, documentId),
        headers: headers,
      );
      debugPrint('MY DOCUMENT DELETE STATUS: ${response.statusCode}');
      debugPrint('MY DOCUMENT DELETE BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to delete document');
      }
      await loadMyDocuments();
      return null;
    } catch (e) {
      debugPrint('MY DOCUMENT DELETE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isDeletingDocument = false;
      notifyListeners();
    }
  }

  Future<void> loadLetters() async {
    final headers = _headers;
    if (headers == null) {
      lettersError = 'Please login again';
      notifyListeners();
      return;
    }

    isLettersLoading = true;
    lettersError = null;
    notifyListeners();

    await _loadEmployees(headers);
    if (selectedEmployeeId == null ||
        employees.every((employee) => employee.id != selectedEmployeeId)) {
      selectedEmployeeId = _defaultEmployeeId();
    }
    if (selectedEmployeeId == null) {
      letters = [];
      lettersError ??= 'No employees found';
    } else {
      await _loadLetterList(headers, selectedEmployeeId!);
    }

    isLettersLoading = false;
    notifyListeners();
  }

  Future<void> selectEmployee(String employeeId) async {
    if (employeeId == selectedEmployeeId) return;
    selectedEmployeeId = employeeId;
    final headers = _headers;
    if (headers == null) return;
    isLettersLoading = true;
    notifyListeners();
    await _loadLetterList(headers, employeeId);
    isLettersLoading = false;
    notifyListeners();
  }

  Future<({Uint8List? bytes, String? error})> downloadAttachment(
    String url,
  ) async {
    if (url.trim().isEmpty) {
      return (bytes: null, error: 'Attachment link is missing');
    }
    if (isDownloadingAttachment) {
      return (bytes: null, error: 'An attachment is already downloading');
    }

    isDownloadingAttachment = true;
    notifyListeners();
    try {
      final response = await Dio().get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: true,
          validateStatus: (_) => true,
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      final bytes = _asBytes(response.data);
      debugPrint('ATTACHMENT DOWNLOAD STATUS: ${response.statusCode}');
      debugPrint('ATTACHMENT DOWNLOAD BYTES: ${bytes.length}');
      if (response.statusCode != 200 || bytes.isEmpty) {
        return (bytes: null, error: 'Unable to download attachment');
      }
      return (bytes: Uint8List.fromList(bytes), error: null);
    } catch (e) {
      debugPrint('ATTACHMENT DOWNLOAD ERROR: $e');
      return (
        bytes: null,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      isDownloadingAttachment = false;
      notifyListeners();
    }
  }

  Future<({Uint8List? bytes, String? error})> downloadLetterPdf(
    String letterId,
  ) async {
    final headers = _headers;
    final employeeId = selectedEmployeeId;
    if (headers == null) {
      return (bytes: null, error: 'Please login again');
    }
    if (employeeId == null || employeeId.isEmpty || letterId.trim().isEmpty) {
      return (bytes: null, error: 'Letter details are missing');
    }
    if (downloadingLetterId != null) {
      return (bytes: null, error: 'A letter is already downloading');
    }

    downloadingLetterId = letterId;
    notifyListeners();
    try {
      final response = await ApiService().getRequest(
        ApiConstants.employeeLetterFile(employeeId, letterId),
        queryParams: {'fileType': 'pdf'},
        headers: {
          ...headers,
          'accept': 'application/pdf, application/json',
        },
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 60),
        validateStatus: (_) => true,
      );
      final bytes = _asBytes(response.data);
      final contentType =
          response.headers.value('content-type')?.toLowerCase() ?? '';
      debugPrint('LETTER PDF STATUS: ${response.statusCode}');
      debugPrint('LETTER PDF ID: $letterId');
      debugPrint('LETTER PDF TYPE: $contentType');
      debugPrint('LETTER PDF BYTES: ${bytes.length}');

      if (response.statusCode != 200 && response.statusCode != 201) {
        return (
          bytes: null,
          error: _messageFromBytes(bytes) ?? 'Unable to download letter',
        );
      }
      if (_isPdf(bytes)) {
        return (bytes: Uint8List.fromList(bytes), error: null);
      }

      final decoded = _decodeJson(bytes);
      if (decoded is Map && decoded['success'] == false) {
        return (
          bytes: null,
          error: decoded['message']?.toString() ?? 'Unable to download letter',
        );
      }
      final embedded = _pdfFromJson(decoded);
      if (embedded != null) return (bytes: embedded, error: null);
      return (
        bytes: null,
        error: _messageFromBytes(bytes) ?? 'Letter PDF was not returned',
      );
    } catch (e) {
      debugPrint('LETTER PDF ERROR: $e');
      return (
        bytes: null,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      downloadingLetterId = null;
      notifyListeners();
    }
  }

  List<int> _asBytes(dynamic data) {
    if (data is Uint8List) return data;
    if (data is List<int>) return data;
    if (data is String) return utf8.encode(data);
    return const [];
  }

  bool _isPdf(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46;
  }

  dynamic _decodeJson(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(bytes));
    } catch (_) {
      return null;
    }
  }

  String? _messageFromBytes(List<int> bytes) {
    final decoded = _decodeJson(bytes);
    if (decoded is Map) {
      final message = decoded['message']?.toString().trim() ?? '';
      if (message.isNotEmpty) return message;
    }
    return null;
  }

  Uint8List? _pdfFromJson(dynamic decoded) {
    if (decoded is! Map) return null;
    final candidates = <dynamic>[
      decoded['data'],
      decoded['pdf'],
      decoded['file'],
      if (decoded['data'] is Map) (decoded['data'] as Map)['pdf'],
      if (decoded['data'] is Map) (decoded['data'] as Map)['file'],
      if (decoded['data'] is Map) (decoded['data'] as Map)['content'],
    ];
    for (final candidate in candidates) {
      if (candidate is! String || candidate.trim().isEmpty) continue;
      final raw = candidate.contains(',')
          ? candidate.substring(candidate.indexOf(',') + 1)
          : candidate;
      try {
        final bytes = base64Decode(raw);
        if (_isPdf(bytes)) return bytes;
      } catch (_) {}
    }
    return null;
  }

  Future<String?> generateLetter({
    required String employeeId,
    required String templateName,
    required String content,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isGeneratingLetter) return 'Letter is already generating';

    isGeneratingLetter = true;
    notifyListeners();
    try {
      final response = await ApiService().postRequest(
        ApiConstants.employeeLetter(employeeId),
        data: {
          'template_name': templateName,
          'content': content.trim(),
        },
        headers: headers,
      );
      debugPrint('LETTER GENERATE STATUS: ${response.statusCode}');
      debugPrint('LETTER GENERATE BODY: ${response.data}');
      if ((response.statusCode != 200 && response.statusCode != 201) ||
          !_ok(response.data)) {
        return _message(response.data, 'Unable to generate letter');
      }

      selectedEmployeeId = employeeId;
      await _loadLetterList(headers, employeeId);
      return null;
    } catch (e) {
      debugPrint('LETTER GENERATE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isGeneratingLetter = false;
      notifyListeners();
    }
  }

  String? _defaultEmployeeId() {
    if (employees.isEmpty) return null;
    final userId =
        GetStorageData.readString(GetStorageData.userId)?.toString() ?? '';
    if (userId.isNotEmpty) {
      for (final employee in employees) {
        if (employee.userId == userId) return employee.id;
      }
    }
    return employees.first.id;
  }

  Future<void> _loadEmployees(Map<String, String> headers) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.employees,
        headers: headers,
      );
      debugPrint('LETTER EMPLOYEES STATUS: ${response.statusCode}');
      debugPrint('LETTER EMPLOYEES BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(_message(response.data, 'Unable to load employees'));
      }
      final list = response.data['data'] as List? ?? [];
      employees = list
          .whereType<Map>()
          .map((item) => LetterEmployee.fromJson(Map<String, dynamic>.from(item)))
          .where((employee) => employee.id.isNotEmpty)
          .toList();
    } catch (e) {
      employees = [];
      lettersError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('LETTER EMPLOYEES ERROR: $e');
    }
  }

  Future<void> _loadLetterList(
    Map<String, String> headers,
    String employeeId,
  ) async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.employeeLetterList(employeeId),
        headers: headers,
      );
      debugPrint('LETTER LIST STATUS: ${response.statusCode}');
      debugPrint('LETTER LIST BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(_message(response.data, 'Unable to load letters'));
      }
      final list = response.data['data'] as List? ?? [];
      letters = list
          .whereType<Map>()
          .map((item) => MyLetter.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      lettersError = null;
    } catch (e) {
      letters = [];
      lettersError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('LETTER LIST ERROR: $e');
    }
  }

  bool _saved(Response response) {
    if (response.statusCode != 200 && response.statusCode != 201) return false;
    final body = response.data;
    if (body is Map && body['success'] == false) return false;
    return true;
  }

  Future<void> loadOrgDocuments() async {
    final headers = _headers;
    if (headers == null) {
      orgError = 'Please login again';
      notifyListeners();
      return;
    }

    isOrgLoading = true;
    orgError = null;
    notifyListeners();
    try {
      final response = await ApiService().getRequest(
        ApiConstants.organizationDocumentList,
        headers: headers,
      );
      debugPrint('ORG DOCUMENT LIST STATUS: ${response.statusCode}');
      debugPrint('ORG DOCUMENT LIST BODY: ${response.data}');
      if (response.statusCode != 200 || !_ok(response.data)) {
        throw Exception(
          _message(response.data, 'Unable to load company documents'),
        );
      }
      final list = response.data['data'] as List? ?? [];
      orgDocuments = list
          .whereType<Map>()
          .map((item) => OrgDocument.fromJson(Map<String, dynamic>.from(item)))
          .where((doc) => doc.id.isNotEmpty)
          .toList();
    } catch (e) {
      orgDocuments = [];
      orgError = e.toString().replaceFirst('Exception: ', '');
      debugPrint('ORG DOCUMENT LIST ERROR: $e');
    }
    isOrgLoading = false;
    notifyListeners();
  }

  Future<String?> addOrgDocument({
    required String folderName,
    required String documentName,
    required String description,
    required bool acknowledgementRequired,
    String? filePath,
    String? fileName,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSavingOrgDocument) return 'Document is already saving';

    isSavingOrgDocument = true;
    notifyListeners();
    try {
      var attachmentUrl = '';
      if (filePath != null && filePath.isNotEmpty) {
        attachmentUrl = await _uploadAttachment(
          headers: headers,
          path: filePath,
          fileName: fileName ?? filePath.split('/').last,
        );
      }

      final payload = {
        'folder_name': folderName.trim(),
        'document_name': documentName.trim(),
        'description': description.trim(),
        'attachment_url': attachmentUrl,
        'is_acknowledgement_required': acknowledgementRequired,
      };
      final response = await ApiService().postRequest(
        ApiConstants.organizationDocument,
        data: payload,
        headers: headers,
      );
      debugPrint('ORG DOCUMENT SAVE STATUS: ${response.statusCode}');
      debugPrint('ORG DOCUMENT SAVE BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to save organization document');
      }
      await loadOrgDocuments();
      return null;
    } catch (e) {
      debugPrint('ORG DOCUMENT SAVE ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSavingOrgDocument = false;
      notifyListeners();
    }
  }

  Future<String> _uploadAttachment({
    required Map<String, String> headers,
    required String path,
    required String fileName,
  }) async {
    final lower = fileName.toLowerCase();
    final mediaType = lower.endsWith('.pdf')
        ? DioMediaType('application', 'pdf')
        : lower.endsWith('.png')
            ? DioMediaType('image', 'png')
            : DioMediaType('image', 'jpeg');
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        path,
        filename: fileName,
        contentType: mediaType,
      ),
    });
    final response = await ApiService().postRequest(
      ApiConstants.upload,
      data: form,
      headers: headers,
    );
    debugPrint('ORG DOCUMENT UPLOAD STATUS: ${response.statusCode}');
    debugPrint('ORG DOCUMENT UPLOAD BODY: ${response.data}');
    if (!_saved(response)) {
      throw Exception(_message(response.data, 'Unable to upload attachment'));
    }
    final data = response.data is Map ? response.data['data'] : null;
    if (data is Map && data['files'] is List && (data['files'] as List).isNotEmpty) {
      return (data['files'] as List).first.toString();
    }
    if (data is String && data.isNotEmpty) return data;
    throw Exception('Attachment upload did not return a file URL');
  }

  Future<String?> markOrgDocument(OrgDocument doc) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (!_sending.add(doc.id)) return 'Please wait';
    notifyListeners();
    try {
      final response = await ApiService().patchRequest(
        ApiConstants.organizationDocumentAction(doc.id),
        headers: headers,
      );
      debugPrint('ORG DOCUMENT ACTION STATUS: ${response.statusCode}');
      debugPrint('ORG DOCUMENT ACTION BODY: ${response.data}');
      if (!_saved(response)) {
        return _message(response.data, 'Unable to update document');
      }
      await loadOrgDocuments();
      return null;
    } catch (e) {
      debugPrint('ORG DOCUMENT ACTION ERROR: $e');
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      _sending.remove(doc.id);
      notifyListeners();
    }
  }
}
