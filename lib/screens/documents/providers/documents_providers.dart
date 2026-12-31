import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

import '../../../data/models/documents_model.dart';

class DocumentsProvider extends ChangeNotifier {
  List<OrgFolder> folders = [];
  List<OrgDocument> documents = [];
  OrgFolder? selectedFolder;

  // Names shown on folder cards.
  String companyName = '';
  Map<String, String> departmentNames = {};
  Map<String, String> branchNames = {};
  Map<String, String> businessUnitNames = {};

  bool isFoldersLoading = false;
  bool isDocumentsLoading = false;
  bool isDownloading = false;
  bool isSavingFolder = false;
  bool isDeletingFolder = false;
  bool isSavingDocument = false;
  bool isDeletingDocument = false;
  String? foldersError;
  String? documentsError;

  // Ignores a slow, older response after the folder has changed.
  int _documentsRequest = 0;

  Map<String, String>? get _headers {
    final token = GetStorageData.readString(GetStorageData.token)?.toString();
    if (token == null || token.isEmpty) return null;
    return {'Authorization': 'Bearer $token', 'accept': 'application/json'};
  }

  Future<List<Map<String, dynamic>>> _getList(
      String path,
      String fallback, {
        Map<String, dynamic>? query,
      }) async {
    final headers = _headers;
    if (headers == null) throw Exception('Please login again');

    final response = await ApiService().getRequest(
      path,
      queryParams: query,
      headers: headers,
    );
    debugPrint('GET $path STATUS: ${response.statusCode}');

    final body = response.data;
    if (response.statusCode != 200 || body is! Map || body['success'] == false) {
      final message = body is Map ? body['message']?.toString() : null;
      throw Exception(message ?? fallback);
    }
    // Plain list, or {items: [...]} when the API paginates.
    final data = body['data'];
    final list = data is Map ? data['items'] : data;
    return (list is List ? list : const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _clean(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> loadFolders() async {
    isFoldersLoading = true;
    foldersError = null;
    notifyListeners();
    try {
      final list = await _getList(
        ApiConstants.orgDocumentFolders,
        'Unable to load folders',
      );
      folders = list.map(OrgFolder.fromJson).toList();
      // Cards appear first; names fill in as they arrive.
      _loadCompanyName();
      _loadNames(ApiConstants.departments, (v) => departmentNames = v);
      _loadNames(ApiConstants.branches, (v) => branchNames = v);
      _loadNames(ApiConstants.businessUnits, (v) => businessUnitNames = v);
    } catch (e) {
      folders = [];
      foldersError = _clean(e);
    }
    isFoldersLoading = false;
    notifyListeners();
  }

  Future<void> _loadNames(
      String path,
      void Function(Map<String, String>) assign,
      ) async {
    try {
      final list = await loadAudience(path);
      assign({for (final o in list) o.id: o.name});
      notifyListeners();
    } catch (e) {
      debugPrint('FOLDER NAMES ERROR $path: $e');
    }
  }

  Future<void> _loadCompanyName() async {
    final headers = _headers;
    if (headers == null) return;
    try {
      final response = await ApiService().getRequest(
        ApiConstants.tenants,
        headers: headers,
      );
      final body = response.data;
      final data = body is Map ? body['data'] : null;
      if (data is Map) {
        companyName = '${data['name'] ?? data['companyName'] ?? ''}';
        notifyListeners();
      }
    } catch (e) {
      debugPrint('COMPANY NAME ERROR: $e');
    }
  }

  /// Departments, branches or business units, for limiting who sees a folder.
  Future<List<({String id, String name})>> loadAudience(String path) async {
    final list = await _getList(path, 'Unable to load options');
    return [
      for (final item in list)
        (
        id: '${item['id'] ?? item['value'] ?? ''}',
        name: '${item['name'] ?? item['label'] ?? ''}',
        ),
    ].where((o) => o.id.isNotEmpty && o.name.isNotEmpty).toList();
  }

  /// Returns null on success, otherwise the message to show.
  /// Creates a folder, or updates the one with [id].
  Future<String?> saveFolder({
    String? id,
    required String name,
    required String description,
    required bool allCompany,
    required List<String> departmentIds,
    required List<String> branchIds,
    required List<String> businessUnitIds,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSavingFolder) return 'Folder is already saving';

    isSavingFolder = true;
    notifyListeners();
    try {
      final payload = {
        'name': name.trim(),
        'description': description.trim(),
        'allCompany': allCompany,
        'departmentIds': allCompany ? <String>[] : departmentIds,
        'branchIds': allCompany ? <String>[] : branchIds,
        'businessUnitIds': allCompany ? <String>[] : businessUnitIds,
      };
      final response = id == null
          ? await ApiService().postRequest(
        ApiConstants.orgDocumentFolders,
        data: payload,
        headers: headers,
      )
          : await ApiService().patchRequest(
        ApiConstants.orgDocumentFolderById(id),
        data: payload,
        headers: headers,
      );
      debugPrint('SAVE FOLDER STATUS: ${response.statusCode}');

      final body = response.data;
      final ok = response.statusCode == 200 || response.statusCode == 201;
      if (!ok || (body is Map && body['success'] == false)) {
        final message = body is Map ? body['message']?.toString() : null;
        return message ?? 'Unable to save folder';
      }
      await loadFolders();
      // Keep the Documents tab in step with a renamed folder.
      if (id != null && selectedFolder?.id == id) {
        final match = folders.where((f) => f.id == id);
        await selectFolder(match.isEmpty ? null : match.first);
      } else if (id != null) {
        await loadDocuments();
      }
      return null;
    } catch (e) {
      debugPrint('SAVE FOLDER ERROR: $e');
      return _clean(e);
    } finally {
      isSavingFolder = false;
      notifyListeners();
    }
  }

  Future<String?> deleteFolder(String id) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isDeletingFolder) return 'Folder is already deleting';

    isDeletingFolder = true;
    notifyListeners();
    try {
      final response = await ApiService().deleteRequest(
        ApiConstants.orgDocumentFolderById(id),
        headers: headers,
      );
      debugPrint('DELETE FOLDER STATUS: ${response.statusCode}');

      final body = response.data;
      final ok = response.statusCode == 200 || response.statusCode == 204;
      if (!ok || (body is Map && body['success'] == false)) {
        final message = body is Map ? body['message']?.toString() : null;
        return message ?? 'Unable to delete folder';
      }
      await loadFolders();
      await selectFolder(selectedFolder?.id == id ? null : selectedFolder);
      return null;
    } catch (e) {
      debugPrint('DELETE FOLDER ERROR: $e');
      return _clean(e);
    } finally {
      isDeletingFolder = false;
      notifyListeners();
    }
  }

  /// Returns the uploaded file's URL and size.
  Future<({String url, String size})> _upload(
      Map<String, String> headers,
      String path,
      String fileName,
      ) async {
    final lower = fileName.toLowerCase();
    final file = await MultipartFile.fromFile(
      path,
      filename: fileName,
      contentType: lower.endsWith('.pdf')
          ? DioMediaType('application', 'pdf')
          : lower.endsWith('.png')
          ? DioMediaType('image', 'png')
          : DioMediaType('image', 'jpeg'),
    );
    final response = await ApiService().postRequest(
      ApiConstants.upload,
      data: FormData.fromMap({'file': file}),
      headers: headers,
    );
    final body = response.data;
    final data = body is Map && body['success'] != false ? body['data'] : null;
    final files = data is Map ? data['files'] : null;
    final url = data is String
        ? data
        : (files is List && files.isNotEmpty ? '${files.first}' : '');
    if (url.isEmpty) {
      final message = body is Map ? body['message']?.toString() : null;
      throw Exception(message ?? 'Unable to upload attachment');
    }
    final kb = (file.length / 1024).ceil();
    return (
    url: url,
    size: kb < 1024 ? '$kb KB' : '${(kb / 1024).toStringAsFixed(1)} MB',
    );
  }

  /// Creates a document in [folderId], or updates the one with [id].
  Future<String?> saveDocument({
    String? id,
    String? folderId,
    required String name,
    required String description,
    required String expiresOn,
    required bool acknowledgementRequired,
    required bool allowDownload,
    String? filePath,
    String? fileName,
  }) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isSavingDocument) return 'Document is already saving';

    isSavingDocument = true;
    notifyListeners();
    try {
      final file = filePath == null
          ? null
          : await _upload(headers, filePath, fileName ?? 'document');
      // Untouched values are left out, so an edit keeps the current
      // folder and attachment.
      final payload = {
        if (folderId != null) 'folderId': folderId,
        'documentName': name.trim(),
        'description': description.trim(),
        if (expiresOn.isNotEmpty) 'expiresOn': expiresOn,
        'isAcknowledgementRequired': acknowledgementRequired,
        'allowDownload': allowDownload,
        if (file != null) 'attachmentUrl': file.url,
        if (file != null) 'attachmentFileSize': file.size,
      };
      final response = id == null
          ? await ApiService().postRequest(
        ApiConstants.orgDocuments,
        data: payload,
        headers: headers,
      )
          : await ApiService().patchRequest(
        ApiConstants.orgDocumentById(id),
        data: payload,
        headers: headers,
      );
      debugPrint('SAVE DOCUMENT STATUS: ${response.statusCode}');

      final body = response.data;
      final ok = response.statusCode == 200 || response.statusCode == 201;
      if (!ok || (body is Map && body['success'] == false)) {
        final message = body is Map ? body['message']?.toString() : null;
        return message ?? 'Unable to save document';
      }
      await loadDocuments();
      await loadFolders(); // document counts
      return null;
    } catch (e) {
      debugPrint('SAVE DOCUMENT ERROR: $e');
      return _clean(e);
    } finally {
      isSavingDocument = false;
      notifyListeners();
    }
  }

  Future<String?> deleteDocument(String id) async {
    final headers = _headers;
    if (headers == null) return 'Please login again';
    if (isDeletingDocument) return 'Document is already deleting';

    isDeletingDocument = true;
    notifyListeners();
    try {
      final response = await ApiService().deleteRequest(
        ApiConstants.orgDocumentById(id),
        headers: headers,
      );
      final body = response.data;
      final ok = response.statusCode == 200 || response.statusCode == 204;
      if (!ok || (body is Map && body['success'] == false)) {
        final message = body is Map ? body['message']?.toString() : null;
        return message ?? 'Unable to delete document';
      }
      await loadDocuments();
      await loadFolders();
      return null;
    } catch (e) {
      debugPrint('DELETE DOCUMENT ERROR: $e');
      return _clean(e);
    } finally {
      isDeletingDocument = false;
      notifyListeners();
    }
  }

  Future<void> loadDocuments() async {
    final request = ++_documentsRequest;
    final folderId = selectedFolder?.id;
    isDocumentsLoading = true;
    documentsError = null;
    notifyListeners();
    try {
      final list = await _getList(
        ApiConstants.orgDocuments,
        'Unable to load documents',
        query: folderId == null ? null : {'folderId': folderId},
      );
      if (request != _documentsRequest) return;
      documents = list.map(OrgDocument.fromJson).toList();
    } catch (e) {
      if (request != _documentsRequest) return;
      documents = [];
      documentsError = _clean(e);
    }
    isDocumentsLoading = false;
    notifyListeners();
  }

  /// Pass null to show documents from every folder.
  Future<void> selectFolder(OrgFolder? folder) {
    selectedFolder = folder;
    documents = [];
    return loadDocuments();
  }

  Future<({Uint8List? bytes, String? error})> downloadAttachment(
      String url,
      ) async {
    if (isDownloading) {
      return (bytes: null, error: 'A file is already downloading');
    }
    isDownloading = true;
    notifyListeners();
    try {
      final response = await Dio().get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        return (bytes: null, error: 'Unable to download attachment');
      }
      return (bytes: Uint8List.fromList(data), error: null);
    } catch (e) {
      debugPrint('ATTACHMENT DOWNLOAD ERROR: $e');
      return (bytes: null, error: 'Unable to download attachment');
    } finally {
      isDownloading = false;
      notifyListeners();
    }
  }
}