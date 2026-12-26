import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';

Future<String> saveDownloadedFile({
  required String fileName,
  required Uint8List bytes,
}) async {
  Directory? directory;
  try {
    directory = await getDownloadsDirectory();
  } catch (_) {}
  directory ??= await getApplicationDocumentsDirectory();

  final safeName = fileName.replaceAll(RegExp(r'[\\/]+'), '_').trim();
  final file = File(
    '${directory.path}/${safeName.isEmpty ? 'download' : safeName}',
  );
  await file.writeAsBytes(bytes, flush: true);
  return file.path;
}

/// Authenticated GET ko bytes me laata hai aur file save karta hai.
/// Success par saved path, warna error message throw hota hai.
Future<String> downloadApiFile({
  required String endpoint,
  required String fileName,
  Map<String, dynamic>? queryParams,
  bool expectXlsx = false,
}) async {
  final token = GetStorageData.readString(GetStorageData.token) ?? '';
  final response = await ApiService().getRequest(
    endpoint,
    queryParams: queryParams,
    responseType: ResponseType.bytes,
    receiveTimeout: const Duration(seconds: 60),
    validateStatus: (_) => true,
    headers: {
      'Authorization': 'Bearer $token',
      'Accept': '*/*',
    },
  );

  final bytes = _asBytes(response.data);
  final status = response.statusCode ?? 0;
  final failed = status < 200 || status >= 300;
  final notXlsx = expectXlsx &&
      (bytes.length < 2 || bytes[0] != 0x50 || bytes[1] != 0x4B);

  if (failed || bytes.isEmpty || notXlsx) {
    throw Exception(
      _messageFromBytes(bytes) ??
          (notXlsx
              ? 'Server did not return an Excel file'
              : 'Unable to download file'),
    );
  }

  return saveDownloadedFile(fileName: fileName, bytes: bytes);
}

Uint8List _asBytes(dynamic data) {
  if (data is Uint8List) return data;
  if (data is List<int>) return Uint8List.fromList(data);
  if (data is String) return Uint8List.fromList(utf8.encode(data));
  return Uint8List(0);
}

String? _messageFromBytes(Uint8List bytes) {
  if (bytes.isEmpty) return null;
  try {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is Map) {
      final error = decoded['error'];
      final message =
          decoded['message'] ?? (error is Map ? error['message'] : error);
      final text = message?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
  } catch (_) {}
  return null;
}

String fileNameFromUrl(String url, {String fallback = 'attachment'}) {
  final path = Uri.tryParse(url)?.path ?? url;
  final name = path.split('/').where((part) => part.isNotEmpty).lastOrNull;
  if (name == null || name.trim().isEmpty) return fallback;
  return Uri.decodeComponent(name);
}
