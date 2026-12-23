import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../core/constants/api_service.dart';

class ReceiptViewerScreen extends StatefulWidget {
  // Receipt URL if API sends one, otherwise receipt key.
  final String source;
  final String name;

  const ReceiptViewerScreen({
    super.key,
    required this.source,
    required this.name,
  });

  @override
  State<ReceiptViewerScreen> createState() => _ReceiptViewerScreenState();
}

class _ReceiptViewerScreenState extends State<ReceiptViewerScreen> {
  final ApiService _api = ApiService();

  late Future<Uint8List> _file;

  static const Duration _downloadTimeout = Duration(seconds: 60);

  @override
  void initState() {
    super.initState();
    _file = _download();
  }

  Future<Uint8List> _download() async {
    try {
      final source = widget.source.trim();

      if (source.isEmpty) {
        throw Exception('Receipt source is empty');
      }

      final path =
          source.startsWith('http://') ||
              source.startsWith('https://') ||
              source.startsWith('/')
          ? source
          : '${ApiConstants.expenseReceipts}/$source';

      debugPrint('RECEIPT DOWNLOAD PATH: $path');

      // Use ApiService singleton.
      // This automatically uses the stored access token
      // and its 401 refresh interceptor.
      final response = await _api
          .getRequest(
            path,
            headers: {'Accept': '*/*'},
            responseType: ResponseType.bytes,
          )
          .timeout(_downloadTimeout);

      final data = response.data;

      if (data == null || data.isEmpty) {
        throw Exception('Receipt file is empty');
      }

      final bytes = Uint8List.fromList(
        data is Uint8List ? data : List<int>.from(data),
      );

      final isPdf =
          bytes.length >= 4 && String.fromCharCodes(bytes.take(4)) == '%PDF';

      final isJpeg =
          bytes.length >= 3 &&
          bytes[0] == 0xFF &&
          bytes[1] == 0xD8 &&
          bytes[2] == 0xFF;

      final isPng =
          bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47;

      if (!isPdf && !isJpeg && !isPng) {
        throw Exception(
          'Invalid receipt file. Server did not return PDF or image.',
        );
      }

      debugPrint('RECEIPT DOWNLOADED: ${bytes.length} bytes');

      return bytes;
    } catch (e, stackTrace) {
      debugPrint('RECEIPT DOWNLOAD ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  void _retry() {
    setState(() {
      _file = _download();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name, overflow: TextOverflow.ellipsis)),
      body: FutureBuilder<Uint8List>(
        future: _file,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          final bytes = snapshot.data;

          if (snapshot.hasError || bytes == null || bytes.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  const Text('Could not load receipt'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final isPdf =
              bytes.length >= 4 &&
              String.fromCharCodes(bytes.take(4)) == '%PDF';

          if (isPdf) {
            return PdfViewer.data(bytes, sourceName: widget.name);
          }

          return InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            child: Center(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) {
                  return const Text('This file cannot be previewed');
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
