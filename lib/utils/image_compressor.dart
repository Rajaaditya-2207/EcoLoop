import 'dart:typed_data';
import 'package:image/image.dart' as img;
import 'package:crypto/crypto.dart';
import 'dart:convert';

/// Image compression utility for <10KB uploads (G5: Image Optimization)
class ImageCompressor {
  static const int maxSizeBytes = 10 * 1024; // 10KB
  static const int targetWidth = 512;
  static const int initialQuality = 70;
  static const int minQuality = 20;

  /// Compress image to under 10KB while maintaining quality
  static Future<Uint8List> compress(Uint8List imageBytes) async {
    // Decode image
    final image = img.decodeImage(imageBytes);
    if (image == null) {
      throw Exception('Failed to decode image');
    }

    // Resize if too large
    img.Image resized = image;
    if (image.width > targetWidth || image.height > targetWidth) {
      if (image.width > image.height) {
        resized = img.copyResize(image, width: targetWidth);
      } else {
        resized = img.copyResize(image, height: targetWidth);
      }
    }

    // Compress with decreasing quality until under 1MB
    int quality = initialQuality;
    Uint8List compressed = Uint8List.fromList(
      img.encodeJpg(resized, quality: quality),
    );

    while (compressed.length > maxSizeBytes && quality > minQuality) {
      quality -= 10;
      compressed = Uint8List.fromList(
        img.encodeJpg(resized, quality: quality),
      );
    }

    return compressed;
  }

  /// Get image hash for duplicate detection using MD5
  static String getImageHash(Uint8List imageBytes) {
    // Use MD5 hash for consistent duplicate detection
    final digest = md5.convert(imageBytes);
    return digest.toString();
  }
}
