import 'dart:io';

import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:trackora/core/face/embedding_service.dart';
import 'package:trackora/core/face/spoof_detector.dart';

class FacePipeline {
  FacePipeline(this._embedding);

  final EmbeddingService _embedding;

  final SpoofDetector _spoof = SpoofDetector();

  static const double spoofThreshold = 0.6; // apne test se tune karo
  double lastRealScore = 0;
  bool lastSpoofRejected = false;

  // ArcFace standard 5 points (112x112)
  static const _ref = [
    [38.2946, 51.6963], // left eye (image ke left wali)
    [73.5318, 51.5014], // right eye
    [56.0252, 71.7366], // nose
    [41.5493, 92.3655], // left mouth
    [70.7299, 92.2041], // right mouth
  ];

  late final FaceDetector detector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.1,
    ),
  );

  Future<void> init() async {
    await _embedding.init();
    await _spoof.init();
  }

  /// Image ke SAARE faces ke embeddings (bada face pehle).
  Future<List<List<double>>> embeddingsFromImageFile(File file) async {
    final bytes = await file.readAsBytes();
    var decoded = img.decodeImage(bytes);
    if (decoded == null) return [];
    decoded = img.bakeOrientation(decoded);

    const maxSide = 1024;
    if (decoded.width > maxSide || decoded.height > maxSide) {
      decoded = decoded.width >= decoded.height
          ? img.copyResize(decoded, width: maxSide)
          : img.copyResize(decoded, height: maxSide);
    }

    final tmpDir = await getTemporaryDirectory();
    final tmpFile = File(p.join(
      tmpDir.path,
      'face_${DateTime.now().millisecondsSinceEpoch}.jpg',
    ))..writeAsBytesSync(img.encodeJpg(decoded, quality: 95));

    List<Face> faces;
    try {
      faces = await detector.processImage(InputImage.fromFilePath(tmpFile.path));
    } finally {
      try {
        await tmpFile.delete();
      } catch (_) {}
    }
    if (faces.isEmpty) return [];

    faces.sort((a, b) => (b.boundingBox.width * b.boundingBox.height)
        .compareTo(a.boundingBox.width * a.boundingBox.height));

    lastSpoofRejected = false;
    final result = <List<double>>[];
    for (final f in faces) {
      final pts = _landmarks(f);
      if (pts == null) continue;

      final real = _spoof.realScore(decoded, f.boundingBox);
      lastRealScore = real;
      print('SPOOF final real=$real threshold=$spoofThreshold');
      if (real < spoofThreshold) {
        lastSpoofRejected = true;
        continue;
      }

      result.add(_embedding.embed(_align(decoded, pts)));
    }
    return result;
  }

  /// Sabse bada face (enrollment ke liye).
  Future<List<double>?> embeddingFromImageFile(File file) async {
    final all = await embeddingsFromImageFile(file);
    return all.isEmpty ? null : all.first;
  }

  List<List<double>>? _landmarks(Face f) {
    final le = f.landmarks[FaceLandmarkType.leftEye]?.position;
    final re = f.landmarks[FaceLandmarkType.rightEye]?.position;
    final nose = f.landmarks[FaceLandmarkType.noseBase]?.position;
    final lm = f.landmarks[FaceLandmarkType.leftMouth]?.position;
    final rm = f.landmarks[FaceLandmarkType.rightMouth]?.position;
    if (le == null || re == null || nose == null || lm == null || rm == null) {
      return null;
    }
    // x-axis ke hisaab se sort, ML Kit ke left/right confusion se bachne ke liye
    final eyes = [le, re]..sort((a, b) => a.x.compareTo(b.x));
    final mouth = [lm, rm]..sort((a, b) => a.x.compareTo(b.x));
    return [
      [eyes[0].x.toDouble(), eyes[0].y.toDouble()],
      [eyes[1].x.toDouble(), eyes[1].y.toDouble()],
      [nose.x.toDouble(), nose.y.toDouble()],
      [mouth[0].x.toDouble(), mouth[0].y.toDouble()],
      [mouth[1].x.toDouble(), mouth[1].y.toDouble()],
    ];
  }

  /// Similarity transform (scale + rotate + translate), least squares
  img.Image _align(img.Image src, List<List<double>> pts) {
    double msx = 0, msy = 0, mdx = 0, mdy = 0;
    for (var i = 0; i < 5; i++) {
      msx += pts[i][0];
      msy += pts[i][1];
      mdx += _ref[i][0];
      mdy += _ref[i][1];
    }
    msx /= 5;
    msy /= 5;
    mdx /= 5;
    mdy /= 5;

    double n1 = 0, n2 = 0, den = 0;
    for (var i = 0; i < 5; i++) {
      final sx = pts[i][0] - msx, sy = pts[i][1] - msy;
      final dx = _ref[i][0] - mdx, dy = _ref[i][1] - mdy;
      n1 += sx * dx + sy * dy;
      n2 += sx * dy - sy * dx;
      den += sx * sx + sy * sy;
    }
    final a = n1 / den, b = n2 / den;
    final tx = mdx - a * msx + b * msy;
    final ty = mdy - b * msx - a * msy;
    final det = a * a + b * b;

    final out = img.Image(width: 112, height: 112);
    for (var v = 0; v < 112; v++) {
      for (var u = 0; u < 112; u++) {
        final x = (a * (u - tx) + b * (v - ty)) / det;
        final y = (-b * (u - tx) + a * (v - ty)) / det;
        out.setPixel(u, v, src.getPixelInterpolate(x, y));
      }
    }
    return out;
  }

  Future<void> dispose() async {
    await detector.close();
    _embedding.dispose();
    _spoof.dispose();
  }
}