import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:trackora/core/face/face_constants.dart';

class EmbeddingService {
  Interpreter? _interpreter;
  bool get isReady => _interpreter != null;

  Future<void> init() async {
    if (_interpreter != null) return;
    _interpreter = await Interpreter.fromAsset(
      FaceConstants.modelAsset,
      options: InterpreterOptions()..threads = 2,
    );
    final inp = _interpreter!.getInputTensor(0).shape;
    final out = _interpreter!.getOutputTensor(0).shape;
    print('========== FACE MODEL ==========');
    print('Input shape: $inp');
    print('Output shape: $out');
    print('================================');
    if (out.last != FaceConstants.embeddingSize) {
      throw StateError(
        'Model output ${out.last} hai, expected ${FaceConstants.embeddingSize}. '
            'Galat .tflite file load ho rahi hai.',
      );
    }
    embed(img.Image(width: 112, height: 112));
  }

  /// [aligned] 112x112 aligned face hona chahiye.
  List<double> embed(img.Image aligned) {
    final interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError('EmbeddingService not initialized');
    }

    const size = FaceConstants.modelInputSize;
    final input = Float32List(size * size * 3);
    var i = 0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final p = aligned.getPixel(x, y);
        input[i++] = (p.r - 127.5) / 127.5;
        input[i++] = (p.g - 127.5) / 127.5;
        input[i++] = (p.b - 127.5) / 127.5;
      }
    }

    final output = List.generate(
      1,
          (_) => List<double>.filled(FaceConstants.embeddingSize, 0.0),
    );
    interpreter.run((input as List).reshape([1, size, size, 3]), output);

    final e = List<double>.from(output[0]);
    final norm = sqrt(e.fold<double>(0, (s, v) => s + v * v));
    if (norm == 0) return e;
    return e.map((v) => v / norm).toList(); // L2 normalize
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}