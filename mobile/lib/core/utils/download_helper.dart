import 'dart:io';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

class DownloadHelper {
  static final Dio _dio = Dio();

  /// Download a single photo from a signed URL and save to device gallery.
  /// Returns true on success.
  static Future<bool> downloadPhoto(
    String signedUrl,
    String filename, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final localPath = '${tempDir.path}/$filename';

      await _dio.download(
        signedUrl,
        localPath,
        onReceiveProgress: (received, total) {
          if (total > 0 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );

      await Gal.putImage(localPath);
      await File(localPath).delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Download a zip file from a signed URL and save to the app's downloads folder.
  /// Returns the saved file path, or null on failure.
  static Future<String?> downloadZip(
    String signedUrl,
    String filename, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final localPath = '${dir.path}/$filename';

      await _dio.download(
        signedUrl,
        localPath,
        onReceiveProgress: (received, total) {
          if (total > 0 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );

      return localPath;
    } catch (_) {
      return null;
    }
  }
}
