import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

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

String fileNameFromUrl(String url, {String fallback = 'attachment'}) {
  final path = Uri.tryParse(url)?.path ?? url;
  final name = path.split('/').where((part) => part.isNotEmpty).lastOrNull;
  if (name == null || name.trim().isEmpty) return fallback;
  return Uri.decodeComponent(name);
}
