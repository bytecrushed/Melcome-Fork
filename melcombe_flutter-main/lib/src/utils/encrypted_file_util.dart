import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:melcombe/src/service/app_service/app_endpoints.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EncryptedFileUtil {
  /// Prefix for SharedPreferences keys
  static const String _filePathPrefix = 'downloaded_file_';

  /// Get file path - checks cache first, downloads if needed
  ///
  /// [fileName]: The name of the file to download (e.g., 'profile_pic', 'cv')
  /// [staffId]: The staff ID
  /// [token]: Authentication token
  /// [onProgress]: Optional callback for download progress
  ///
  /// Returns the local file path if successful, null otherwise
  static Future<String?> getFilePath({
    required String fileName,
    required int staffId,
    required String token,
    bool isClockInFace = false,
    Function(int received, int total)? onProgress,
  }) async {
    try {
      // Create a unique key for this file
      final cacheKey = '$_filePathPrefix${fileName}_$staffId';

      // Check SharedPreferences for cached path
      final prefs = await SharedPreferences.getInstance();
      final cachedPath = prefs.getString(cacheKey);

      // If we have a cached path, verify the file still exists
      if (cachedPath != null && cachedPath.isNotEmpty) {
        final file = File(cachedPath);
        if (await file.exists()) {
          debugPrint('File found in cache: $cachedPath');
          // IMPORTANT: Return early here to prevent download
          return cachedPath;
        } else {
          debugPrint('Cached file no longer exists, re-downloading...');
          // Remove invalid cache entry
          await prefs.remove(cacheKey);
        }
      }

      // File not in cache or doesn't exist anymore, download it
      debugPrint('Downloading file: $fileName for staff $staffId');

      // // Clean up any old timestamp-based files for this fileName_staffId combination
      // await _cleanupOldFiles(fileName, staffId);

      final result = await _downloadFile(
        fileName: fileName,
        staffId: staffId,
        isClockInFace: isClockInFace,
        token: token,
        onProgress: onProgress,
      );

      return result.fold(
        (failure) {
          debugPrint('Download failed: ${failure.message}');
          return null;
        },
        (downloadResult) async {
          // Save the file path to SharedPreferences
          await prefs.setString(cacheKey, downloadResult.filePath);
          debugPrint('File path saved to cache: ${downloadResult.filePath}');
          return downloadResult.filePath;
        },
      );
    } catch (e, stackTrace) {
      debugPrint('Error in getFilePath: $e');
      debugPrint('Stack trace: $stackTrace');
      return null;
    }
  }

  // /// Clean up old timestamp-based files for a given fileName and staffId
  // static Future<void> _cleanupOldFiles(String fileName, int staffId) async {
  //   try {
  //     final Directory saveDir = await _getSaveDirectory();
  //     final cleanedName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');

  //     // Pattern to match old timestamp-based files: fileName_timestamp.ext
  //     final pattern = RegExp(
  //       r'^' + RegExp.escape(cleanedName) + r'_\d+(\.\w+)?$',
  //     );

  //     if (await saveDir.exists()) {
  //       final files = saveDir.listSync();
  //       for (final file in files) {
  //         if (file is File) {
  //           final basename = file.path.split(Platform.pathSeparator).last;
  //           if (pattern.hasMatch(basename)) {
  //             debugPrint('Deleting old file: ${file.path}');
  //             await file.delete();
  //           }
  //         }
  //       }
  //     }
  //   } catch (e) {
  //     debugPrint('Error cleaning up old files: $e');
  //   }
  // }

  /// Internal method to download the file
  static Future<Either<Failure, FileDownloadResult>> _downloadFile({
    required String fileName,
    required int staffId,
    bool isClockInFace = false,
    required String token,
    Function(int received, int total)? onProgress,
  }) async {
    final Dio dio = Dio();

    try {
      // Get the appropriate directory for saving files
      final Directory saveDir = await _getSaveDirectory();

      if (!await saveDir.exists()) {
        await saveDir.create(recursive: true);
      }

      final String downloadUrl =
          isClockInFace
              ? AppEndpoints.downloadClockInFace(attnId: staffId)
              : AppEndpoints.downloadFile(fileName: fileName, staffId: staffId);

      debugPrint('Download URL: $downloadUrl');

      // Try to get file extension from headers (skip HEAD if server doesn't support it)
      String? detectedExtension;

      final String cleanFileName = _cleanFileName(
        fileName,
        detectedExtension,
        staffId,
      );
      final String filePath = '${saveDir.path}/$cleanFileName';

      // Check if file already exists to avoid re-downloading
      final File existingFile = File(filePath);
      if (await existingFile.exists()) {
        debugPrint('File already exists at: $filePath');
        return Right(
          FileDownloadResult(
            filePath: filePath,
            message: 'File already exists',
          ),
        );
      }

      // Download the file
      final response = await dio.download(
        downloadUrl,
        filePath,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/octet-stream',
          },
          receiveTimeout: const Duration(minutes: 5),
        ),
        onReceiveProgress:
            onProgress ??
            (receivedBytes, totalBytes) {
              if (totalBytes != -1) {
                final progress = (receivedBytes / totalBytes * 100)
                    .toStringAsFixed(1);
                debugPrint(
                  "Download progress: $progress% ($receivedBytes/$totalBytes bytes)",
                );
              }
            },
      );

      final contentDisposition = response.headers.value('content-disposition');
      if (contentDisposition != null) {
        final actualFileName = _getFileNameFromContentDisposition(
          contentDisposition,
        );
        if (actualFileName != null && actualFileName.contains('.')) {
          final newExtension = actualFileName.substring(
            actualFileName.lastIndexOf('.'),
          );

          // Rename file with correct extension using staffId for consistency
          final baseFileName = fileName.replaceAll(
            RegExp(r'[<>:"/\\|?*]'),
            '_',
          );
          final newFilePath =
              '${saveDir.path}/${baseFileName}_$staffId$newExtension';
          await File(filePath).rename(newFilePath);
          debugPrint('Renamed file with extension: $newExtension');

          return Right(
            FileDownloadResult(
              filePath: newFilePath,
              message: 'File downloaded successfully',
            ),
          );
        }
      }

      final contentType = response.headers.value('content-type');
      final newExtension = _getExtensionFromContentType(contentType);
      if (newExtension != null && newExtension.isNotEmpty) {
        // Rename file with correct extension
        final newFilePath = filePath + newExtension;
        await File(filePath).rename(newFilePath);
        debugPrint('Added extension from Content-Type: $newExtension');

        return Right(
          FileDownloadResult(
            filePath: newFilePath,
            message: 'File downloaded successfully',
          ),
        );
      }

      // Verify the file was downloaded successfully
      final File downloadedFile = File(filePath);
      if (await downloadedFile.exists()) {
        final fileSize = await downloadedFile.length();
        debugPrint("File downloaded successfully!");
        debugPrint("Location: $filePath");
        debugPrint("Size: ${_formatFileSize(fileSize)}");

        return Right(
          FileDownloadResult(
            filePath: filePath,
            message: 'File downloaded successfully',
          ),
        );
      } else {
        return Left(
          Failure(message: 'Downloaded file not found at path: $filePath'),
        );
      }
    } on DioException catch (e) {
      final errorMessage = _handleDioError(e);
      debugPrint("Download error: $errorMessage");
      return Left(Failure(message: errorMessage));
    } catch (e, stackTrace) {
      debugPrint("Unexpected error: $e");
      debugPrint('Stack trace: $stackTrace');
      return Left(Failure(message: 'Unexpected error: ${e.toString()}'));
    }
  }

  /// Get the appropriate directory for saving files based on platform
  static Future<Directory> _getSaveDirectory() async {
    if (Platform.isIOS) {
      return await getApplicationDocumentsDirectory();
    } else if (Platform.isAndroid) {
      try {
        final directory = await getDownloadsDirectory();
        if (directory != null) {
          return directory;
        }
      } catch (e) {
        debugPrint('Could not access Downloads directory: $e');
      }
      return await getApplicationDocumentsDirectory();
    } else {
      return await getApplicationDocumentsDirectory();
    }
  }

  /// Clean file name - use staffId to ensure unique and consistent naming
  static String _cleanFileName(
    String fileName,
    String? extension,
    int staffId,
  ) {
    final cleanedName = fileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final ext = extension ?? '';
    return '${cleanedName}_$staffId$ext';
  }

  /// Extract filename from Content-Disposition header
  static String? _getFileNameFromContentDisposition(
    String? contentDisposition,
  ) {
    if (contentDisposition == null) return null;

    final filenameStarRegex = RegExp(
      r"filename\*=(?:UTF-8'')?([^;\r\n]+)",
      caseSensitive: false,
    );
    final filenameStarMatch = filenameStarRegex.firstMatch(contentDisposition);

    if (filenameStarMatch != null && filenameStarMatch.group(1) != null) {
      try {
        final encodedName = filenameStarMatch.group(1)!;
        return Uri.decodeComponent(encodedName);
      } catch (e) {
        debugPrint('Error decoding filename*: $e');
      }
    }

    final filenameRegex = RegExp(r'filename=([^;\r\n]+)', caseSensitive: false);
    final filenameMatch = filenameRegex.firstMatch(contentDisposition);

    if (filenameMatch != null && filenameMatch.group(1) != null) {
      var filename = filenameMatch.group(1)!.trim();
      if ((filename.startsWith('"') && filename.endsWith('"')) ||
          (filename.startsWith("'") && filename.endsWith("'"))) {
        filename = filename.substring(1, filename.length - 1);
      }
      return filename.trim();
    }

    return null;
  }

  /// Get file extension from Content-Type header
  static String? _getExtensionFromContentType(String? contentType) {
    if (contentType == null) return null;

    final mimeType = contentType.split(';').first.trim().toLowerCase();

    final mimeTypeMap = {
      // Documents
      'application/pdf': '.pdf',
      'application/msword': '.doc',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
          '.docx',
      'application/vnd.ms-excel': '.xls',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':
          '.xlsx',
      'application/vnd.ms-powerpoint': '.ppt',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation':
          '.pptx',
      'text/plain': '.txt',
      'text/csv': '.csv',
      'application/rtf': '.rtf',

      // Images
      'image/jpeg': '.jpg',
      'image/png': '.png',
      'image/gif': '.gif',
      'image/bmp': '.bmp',
      'image/webp': '.webp',
      'image/svg+xml': '.svg',
      'image/tiff': '.tiff',

      // Archives
      'application/zip': '.zip',
      'application/x-rar-compressed': '.rar',
      'application/x-7z-compressed': '.7z',
      'application/gzip': '.gz',
      'application/x-tar': '.tar',

      // Audio
      'audio/mpeg': '.mp3',
      'audio/wav': '.wav',
      'audio/ogg': '.ogg',

      // Video
      'video/mp4': '.mp4',
      'video/mpeg': '.mpeg',
      'video/quicktime': '.mov',
      'video/x-msvideo': '.avi',

      // Other
      'application/json': '.json',
      'application/xml': '.xml',
      'text/html': '.html',
    };

    return mimeTypeMap[mimeType];
  }

  /// Handle Dio errors
  static String _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timeout. Please check your internet connection.';
      case DioExceptionType.sendTimeout:
        return 'Send timeout. Please try again.';
      case DioExceptionType.receiveTimeout:
        return 'Receive timeout. The server took too long to respond.';
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        if (statusCode == 401) {
          return 'Unauthorized. Please login again.';
        } else if (statusCode == 404) {
          return 'File not found on server.';
        } else if (statusCode == 403) {
          return 'Access denied. You don\'t have permission to download this file.';
        } else if (statusCode == 405) {
          return 'Method not allowed by server.';
        }
        return 'Server error (${statusCode ?? 'unknown'}). Please try again later.';
      case DioExceptionType.cancel:
        return 'Download cancelled.';
      case DioExceptionType.connectionError:
        return 'Connection error. Please check your internet connection.';
      default:
        return 'An unexpected error occurred: ${e.message}';
    }
  }

  /// Format file size in human-readable format
  static String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(2)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Clear cached file path for a specific file
  static Future<bool> clearCachedFilePath({
    required String fileName,
    required int staffId,
  }) async {
    try {
      final cacheKey = '$_filePathPrefix${fileName}_$staffId';
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(cacheKey);
    } catch (e) {
      debugPrint('Error clearing cached file path: $e');
      return false;
    }
  }

  /// Clear all cached file paths
  static Future<bool> clearAllCachedFilePaths() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      final fileKeys = keys.where((key) => key.startsWith(_filePathPrefix));

      for (final key in fileKeys) {
        await prefs.remove(key);
      }

      debugPrint('Cleared ${fileKeys.length} cached file paths');
      return true;
    } catch (e) {
      debugPrint('Error clearing all cached file paths: $e');
      return false;
    }
  }

  /// Get cached file path without downloading (returns null if not cached)
  static Future<String?> getCachedFilePath({
    required String fileName,
    required int staffId,
  }) async {
    try {
      final cacheKey = '$_filePathPrefix${fileName}_$staffId';
      final prefs = await SharedPreferences.getInstance();
      final cachedPath = prefs.getString(cacheKey);

      if (cachedPath != null && cachedPath.isNotEmpty) {
        final file = File(cachedPath);
        if (await file.exists()) {
          return cachedPath;
        } else {
          // Remove invalid cache entry
          await prefs.remove(cacheKey);
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error getting cached file path: $e');
      return null;
    }
  }
}
