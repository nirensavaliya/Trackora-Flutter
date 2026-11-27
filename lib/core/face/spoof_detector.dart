import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class SpoofDetector {
  Interpreter? _m27;
  Interpreter? _m40;

  static const int _size = 80;
  static const int _realIndex = 1;

  Future<void> init() async {
    _m27 ??= await Interpreter.fromAsset('assets/models/spoof_model_scale_2_7.tflite',
        options: InterpreterOptions()..threads = 4);
    _m40 ??= await Interpreter.fromAsset('assets/models/spoof_model_scale_4_0.tflite',
        options: InterpreterOptions()..threads = 4);
    final dummy = img.Image(width: 80, height: 80);
    _predict(_m27!, dummy);
    _predict(_m40!, dummy);
  }


  /// 0..1 "real" score. [full] = upright original image, [box] = ML Kit face box.
  double realScore(img.Image full, Rect box) {
    final p1 = _predict(_m27!, _crop(full, box, 2.7));
    print('SPOOF 2.7=$p1');
    if (p1[_realIndex] < 0.2) return p1[_realIndex];
    final p2 = _predict(_m40!, _crop(full, box, 4.0));
    print('SPOOF 2.7=$p1  4.0=$p2');
    return (p1[_realIndex] + p2[_realIndex]) / 2;
/*    final p1 = _predict(_m27!, _crop(full, box, 2.7));
    final p2 = _predict(_m40!, _crop(full, box, 4.0));
    print('SPOOF 2.7=$p1  4.0=$p2');
    final sum = List.generate(3, (i) => p1[i] + p2[i]);
    return sum[_realIndex] / 2;*/
  }

  img.Image _crop(img.Image src, Rect box, double scale) {
    final sw = src.width.toDouble(), sh = src.height.toDouble();
    final bw = box.width, bh = box.height;
    final s = [(sh - 1) / bh, (sw - 1) / bw, scale].reduce(min);
    final nw = bw * s, nh = bh * s;
    final cx = box.left + bw / 2, cy = box.top + bh / 2;
    var l = cx - nw / 2, t = cy - nh / 2, r = cx + nw / 2, b = cy + nh / 2;
    if (l < 0) { r -= l; l = 0; }
    if (t < 0) { b -= t; t = 0; }
    if (r > sw - 1) { l -= r - (sw - 1); r = sw - 1; }
    if (b > sh - 1) { t -= b - (sh - 1); b = sh - 1; }
    l = max(0, l); t = max(0, t);
    final crop = img.copyCrop(src,
        x: l.round(), y: t.round(),
        width: max(1, (r - l).round()), height: max(1, (b - t).round()));
    return img.copyResize(crop,
        width: _size, height: _size, interpolation: img.Interpolation.linear);
  }

  List<double> _predict(Interpreter m, img.Image face) {
    final input = Float32List(_size * _size * 3);
    var i = 0;
    for (var y = 0; y < _size; y++) {
      for (var x = 0; x < _size; x++) {
        final p = face.getPixel(x, y);
        input[i++] = p.b.toDouble(); // BGR, 0..255
        input[i++] = p.g.toDouble();
        input[i++] = p.r.toDouble();
      }
    }
    final out = [List<double>.filled(3, 0)];
    m.run(input.reshape([1, _size, _size, 3]), out);
    final mx = out[0].reduce(max);
    final ex = out[0].map((v) => exp(v - mx)).toList();
    final sum = ex.reduce((a, b) => a + b);
    return ex.map((v) => v / sum).toList();
  }

  void dispose() {
    _m27?.close();
    _m40?.close();
  }
}