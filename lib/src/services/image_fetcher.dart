import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'network_safety.dart';

/// Downloads article images and processes them for e-ink:
/// resized to a Kindle-friendly width, grayscale, JPEG.
class ImageFetcher {
  static const _maxSourceBytes = 8 * 1024 * 1024;
  static const _maxPixels = 16 * 1000 * 1000;
  static const _targetWidth = 600;
  final SafeHttpTransport _transport;

  ImageFetcher({SafeHttpTransport? transport})
    : _transport = transport ?? const SafeHttpTransport();

  /// Fetch and process one image. Returns null on any failure so callers
  /// can simply drop the image.
  Future<Uint8List?> fetchProcessed(String url) async {
    try {
      final response = await _transport.get(
        Uri.parse(url),
        maxBytes: _maxSourceBytes,
      );
      final bytes = response.bytes;
      if (bytes.isEmpty) {
        return null;
      }

      var decoded = img.decodeImage(Uint8List.fromList(bytes));
      if (decoded == null) return null;

      // Skip tracking pixels and tiny icons.
      if (decoded.width < 100 ||
          decoded.height < 100 ||
          decoded.width > _maxPixels ~/ decoded.height) {
        return null;
      }

      if (decoded.width > _targetWidth) {
        decoded = img.copyResize(decoded, width: _targetWidth);
      }
      decoded = img.grayscale(decoded);

      return Uint8List.fromList(img.encodeJpg(decoded, quality: 70));
    } catch (_) {
      return null;
    }
  }
}
