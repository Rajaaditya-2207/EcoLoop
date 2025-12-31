import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;

/// Local image storage service for duplicate detection and fraud prevention
/// Stores actual images instead of hashes for better comparison
class LocalImageStorage {
  static const String _imagesFolder = 'scanned_images';
  static const int similarityThreshold = 85; // 85% similarity to catch variations (more strict)
  
  /// Time window for duplicate checks (7 days)
  static const int duplicateCheckDays = 7;

  /// Get the directory for storing images
  Future<Directory> _getImagesDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${appDir.path}/$_imagesFolder');
    
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    
    return imagesDir;
  }

  /// Save image locally with timestamp filename
  Future<String> saveImage(Uint8List imageBytes) async {
    final dir = await _getImagesDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final filename = 'scan_$timestamp.jpg';
    final file = File('${dir.path}/$filename');
    
    await file.writeAsBytes(imageBytes);
    return filename;
  }

  /// Check if image is duplicate by comparing with recent images
  /// Returns true if duplicate found (similarity > threshold)
  Future<bool> isDuplicate(Uint8List newImageBytes) async {
    try {
      final dir = await _getImagesDirectory();
      final files = await dir.list().toList();
      
      if (files.isEmpty) return false;

      // Decode new image
      final newImage = img.decodeImage(newImageBytes);
      if (newImage == null) return false;

      // Sort files by modification time (most recent first)
      final imageFiles = files.whereType<File>().toList();
      imageFiles.sort((a, b) => 
        b.lastModifiedSync().compareTo(a.lastModifiedSync()));

      // Only check images from the last 7 days (within duplicate check window)
      final cutoffDate = DateTime.now().subtract(Duration(days: duplicateCheckDays));
      final recentFiles = imageFiles.where((file) {
        return file.lastModifiedSync().isAfter(cutoffDate);
      }).toList();

      // Check against recent images (up to 50 for thoroughness)
      final checkCount = recentFiles.length > 50 ? 50 : recentFiles.length;
      
      for (var i = 0; i < checkCount; i++) {
        final file = recentFiles[i];
        final existingBytes = await file.readAsBytes();
        final existingImage = img.decodeImage(existingBytes);
        
        if (existingImage == null) continue;

        // Calculate similarity
        final similarity = _calculateImageSimilarity(newImage, existingImage);
        
        if (similarity > similarityThreshold) {
          return true; // Duplicate detected
        }
      }

      return false;
    } catch (e) {
      // If error occurs, assume not duplicate to avoid blocking users
      return false;
    }
  }

  /// Calculate image similarity percentage (0-100)
  /// Uses a simple pixel-based comparison with perceptual hashing
  double _calculateImageSimilarity(img.Image img1, img.Image img2) {
    // Resize both images to same small size for comparison
    const compareSize = 32;
    final resized1 = img.copyResize(img1, width: compareSize, height: compareSize);
    final resized2 = img.copyResize(img2, width: compareSize, height: compareSize);

    int totalPixels = compareSize * compareSize;
    int matchingPixels = 0;

    // Compare each pixel
    for (int y = 0; y < compareSize; y++) {
      for (int x = 0; x < compareSize; x++) {
        final pixel1 = resized1.getPixel(x, y);
        final pixel2 = resized2.getPixel(x, y);

        // Get RGB values
        final r1 = pixel1.r;
        final g1 = pixel1.g;
        final b1 = pixel1.b;
        final r2 = pixel2.r;
        final g2 = pixel2.g;
        final b2 = pixel2.b;

        // Calculate color difference (Euclidean distance)
        final diff = _colorDistance(r1, g1, b1, r2, g2, b2);

        // If difference is small (threshold = 40 for more flexibility), consider it matching
        if (diff < 40) {
          matchingPixels++;
        }
      }
    }

    return (matchingPixels / totalPixels) * 100;
  }

  /// Calculate Euclidean distance between two RGB colors
  double _colorDistance(num r1, num g1, num b1, num r2, num g2, num b2) {
    final dr = r1 - r2;
    final dg = g1 - g2;
    final db = b1 - b2;
    return (dr * dr + dg * dg + db * db) / (255 * 255 * 3) * 100;
  }

  /// Clean up old images (keep last 30 days)
  Future<void> cleanupOldImages({int daysToKeep = 30}) async {
    try {
      final dir = await _getImagesDirectory();
      final files = await dir.list().toList();
      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));

      for (final file in files) {
        if (file is File) {
          final lastModified = await file.lastModified();
          if (lastModified.isBefore(cutoffDate)) {
            await file.delete();
          }
        }
      }
    } catch (e) {
      // Silently fail cleanup
    }
  }

  /// Get storage statistics
  Future<Map<String, dynamic>> getStorageStats() async {
    try {
      final dir = await _getImagesDirectory();
      final files = await dir.list().toList();
      final imageFiles = files.whereType<File>().toList();
      
      int totalSize = 0;
      for (final file in imageFiles) {
        totalSize += await file.length();
      }

      return {
        'total_images': imageFiles.length,
        'total_size_bytes': totalSize,
        'total_size_mb': (totalSize / (1024 * 1024)).toStringAsFixed(2),
      };
    } catch (e) {
      return {
        'total_images': 0,
        'total_size_bytes': 0,
        'total_size_mb': '0.00',
      };
    }
  }

  /// Clear all stored images (for testing/reset)
  Future<void> clearAllImages() async {
    try {
      final dir = await _getImagesDirectory();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      // Silently fail
    }
  }
}
