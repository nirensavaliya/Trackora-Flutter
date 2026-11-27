import 'dart:math';

import 'package:trackora/core/face/face_constants.dart';

class FaceMatchResult {
  const FaceMatchResult({
    required this.similarity,
    required this.matchPercent,
    required this.passed,
  });

  final double similarity;
  final double matchPercent;
  final bool passed;
}

class FaceMatcher {
  /// Dono L2-normalized hain, to dot product = cosine similarity
  double cosine(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return -1;
    var s = 0.0;
    for (var i = 0; i < a.length; i++) {
      s += a[i] * b[i];
    }
    return s;
  }

  double similarityToPercent(double sim) {
    final raw = sim /
        FaceConstants.cosineMatchThreshold *
        FaceConstants.matchPercentThreshold;
    return max(0.0, min(100.0, raw));
  }

  FaceMatchResult match({
    required List<List<double>> liveEmbeddings,
    required List<List<double>> enrolledEmbeddings,
  }) {
    var best = -1.0;
    for (final live in liveEmbeddings) {
      for (final enrolled in enrolledEmbeddings) {
        best = max(best, cosine(live, enrolled));
      }
    }
    return FaceMatchResult(
      similarity: best,
      matchPercent: similarityToPercent(best),
      passed: best >= FaceConstants.cosineMatchThreshold,
    );
  }
}