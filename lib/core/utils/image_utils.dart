import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ImageUtils {
  static Future<File> preprocessForOcr(
    File input, {
    required File output,
    int maxWidth = 1600,
  }) async {
    final bytes = await input.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw StateError('Unable to decode image');
    }

    // Bake orientation if present.
    var image = img.bakeOrientation(decoded);

    if (image.width > maxWidth) {
      image = img.copyResize(image, width: maxWidth);
    }

    // Mild contrast stretch to help OCR on noisy backgrounds.
    image = _contrastStretch(image);

    // If image is very colorful / noisy, grayscale can improve OCR stability.
    image = img.grayscale(image);

    final outBytes = Uint8List.fromList(img.encodeJpg(image, quality: 90));
    await output.writeAsBytes(outBytes, flush: true);
    return output;
  }

  /// A simple sharpness metric (variance of Laplacian) on a downsampled grayscale.
  /// Higher values typically mean sharper images.
  static Future<double> laplacianVariance(File input, {int downsampleTo = 256}) async {
    final bytes = await input.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return 0;

    var image = img.bakeOrientation(decoded);
    if (image.width > downsampleTo) {
      image = img.copyResize(image, width: downsampleTo);
    }
    image = img.grayscale(image);

    final w = image.width;
    final h = image.height;
    if (w < 3 || h < 3) return 0;

    // Laplacian kernel:
    //  0 -1  0
    // -1  4 -1
    //  0 -1  0
    double sum = 0;
    double sumSq = 0;
    int count = 0;

    for (int y = 1; y < h - 1; y++) {
      for (int x = 1; x < w - 1; x++) {
        final c = _luma(image, x, y);
        final l = _luma(image, x - 1, y);
        final r = _luma(image, x + 1, y);
        final u = _luma(image, x, y - 1);
        final d = _luma(image, x, y + 1);

        final lap = (4 * c) - l - r - u - d;
        sum += lap;
        sumSq += lap * lap;
        count++;
      }
    }

    final mean = sum / max(1, count);
    final variance = (sumSq / max(1, count)) - (mean * mean);
    return variance.isFinite ? variance : 0;
  }

  static int _luma(img.Image image, int x, int y) {
    final p = image.getPixel(x, y);
    return p.r.toInt();
  }

  static img.Image _contrastStretch(img.Image image) {
    int minV = 255;
    int maxV = 0;

    for (final p in image) {
      final v = (0.2126 * p.r + 0.7152 * p.g + 0.0722 * p.b).round();
      if (v < minV) minV = v;
      if (v > maxV) maxV = v;
    }

    if (maxV - minV < 16) return image;

    final scale = 255.0 / (maxV - minV);
    final out = image.clone();
    for (final p in out) {
      final r = ((p.r - minV) * scale).round().clamp(0, 255);
      final g = ((p.g - minV) * scale).round().clamp(0, 255);
      final b = ((p.b - minV) * scale).round().clamp(0, 255);
      p
        ..r = r
        ..g = g
        ..b = b;
    }
    return out;
  }
}

