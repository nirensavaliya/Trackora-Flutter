import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';

import '../../core/constants/api_service.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_loader.dart';

class ReceiptViewerScreen extends StatefulWidget {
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

  @override
  void initState() {
    super.initState();
    _file = _download();
  }

  Future<Uint8List> _download() async {
    final source = widget.source.trim();

    if (source.isEmpty) throw Exception('Receipt not found');

    final path = source.startsWith('http') || source.startsWith('/')
        ? source
        : '${ApiConstants.expenseReceipts}/$source';

    final response = await _api
        .getRequest(
          path,
          headers: {'Accept': '*/*'},
          responseType: ResponseType.bytes,
        )
        .timeout(const Duration(seconds: 60));

    final bytes = Uint8List.fromList(
      response.data is Uint8List
          ? response.data
          : List<int>.from(response.data),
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

    if (bytes.isEmpty || (!isPdf && !isJpeg && !isPng)) {
      throw Exception('Invalid receipt file');
    }

    return bytes;
  }

  void _retry() {
    setState(() => _file = _download());
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.appColor;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 4,
        title: Text(
          widget.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'RECEIPT',
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<Uint8List>(
        future: _file,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: AppLoader(size: 70));
          }

          if (snapshot.hasError ||
              snapshot.data == null ||
              snapshot.data!.isEmpty) {
            return Center(
              child: Container(
                margin: const EdgeInsets.all(28),
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE7EEEC)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 64,
                      width: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF1F0),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: Color(0xFFE56B63),
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Receipt unavailable',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'We couldn’t load this receipt. Please try again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: _retry,
                      style: FilledButton.styleFrom(
                        backgroundColor: color,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          final bytes = snapshot.data!;
          final isPdf = String.fromCharCodes(bytes.take(4)) == '%PDF';

          // if (isPdf) {
          //   return PdfViewer.data(bytes, sourceName: widget.name);
          // }

          return InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            child: Center(
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) =>
                    const Center(child: Text('Unable to preview image')),
              ),
            ),
          );
        },
      ),
    );
  }
}
