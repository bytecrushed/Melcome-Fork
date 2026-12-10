import 'dart:io';
import 'dart:math';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:oktoast/oktoast.dart';
import 'package:open_file/open_file.dart';

class FileUtils {
  FileUtils._();

  static final ImagePicker _imagePicker = ImagePicker();

  /// Pick a file (image or PDF) with user choice via bottom sheet
  static Future<File?> pick(
    BuildContext context, {
    int maxSizeInMB = 10,
  }) async {
    final SelectedFileType? fileType = await _showFileTypeBottomSheet(context);

    if (fileType == null) return null;

    if (!context.mounted) return null;

    switch (fileType) {
      case SelectedFileType.image:
        return await pickImage(context, maxSizeInMB: maxSizeInMB);
      case SelectedFileType.pdf:
        return await _pickPdf(maxSizeInMB: maxSizeInMB);
      case SelectedFileType.zip:
        return null;
    }
  }

  /// Show bottom sheet for file type selection
  static Future<SelectedFileType?> _showFileTypeBottomSheet(
    BuildContext context,
  ) async {
    return await showModalBottomSheet<SelectedFileType>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select File Type',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                _buildFileTypeOption(
                  context: context,
                  icon: Icons.image,
                  title: 'Image',
                  subtitle: 'Pick from gallery or camera',
                  color: Colors.blue,
                  onTap: () => Navigator.pop(context, SelectedFileType.image),
                ),
                _buildFileTypeOption(
                  context: context,
                  icon: Icons.picture_as_pdf,
                  title: 'PDF Document',
                  subtitle: 'Pick a PDF file',
                  color: Colors.red,
                  onTap: () => Navigator.pop(context, SelectedFileType.pdf),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Build file type option tile
  static Widget _buildFileTypeOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.1),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }

  /// Pick image with source selection (camera or gallery)
  static Future<File?> pickImage(
    BuildContext context, {
    int maxSizeInMB = 10,
  }) async {
    final ImageSource? source = await _showImageSourceBottomSheet(context);

    if (source == null) return null;

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (pickedFile == null) {
        return null;
      }

      final File file = File(pickedFile.path);

      // Check file size
      final int fileSize = await file.length();
      final int maxSize = maxSizeInMB * 1024 * 1024; // Convert MB to bytes

      if (fileSize > maxSize) {
        showToast(
          'Image size exceeds $maxSizeInMB MB. Please select a smaller image.',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
        );
        return null;
      }

      return file;
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
    return null;
  }

  /// Show bottom sheet for image source selection
  static Future<ImageSource?> _showImageSourceBottomSheet(
    BuildContext context,
  ) async {
    return await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Image Source',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE3F2FD),
                    child: Icon(Icons.camera_alt, color: Colors.blue),
                  ),
                  title: const Text('Camera'),
                  subtitle: const Text('Take a new photo'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF3E5F5),
                    child: Icon(Icons.photo_library, color: Colors.purple),
                  ),
                  title: const Text('Gallery'),
                  subtitle: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Pick PDF file
  static Future<File?> _pickPdf({int maxSizeInMB = 10}) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: false,
      );

      return _validateAndProcessFile(result: result, maxSizeInMB: maxSizeInMB);
    } catch (e) {
      debugPrint('Error picking PDF: $e');
    }
    return null;
  }

  /// Validates and processes the file picker result
  static File? _validateAndProcessFile({
    required FilePickerResult? result,
    required int maxSizeInMB,
  }) {
    if (result == null || result.files.isEmpty) {
      return null;
    }

    final PlatformFile platformFile = result.files.first;

    // Check file size
    final int maxSize = maxSizeInMB * 1024 * 1024; // Convert MB to bytes
    if (platformFile.size > maxSize) {
      showToast(
        'File size exceeds $maxSizeInMB MB. Please select a smaller file.',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        radius: 8.0,
      );
      return null;
    }

    if (platformFile.path == null) {
      showToast(
        'Could not get file path',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        radius: 8.0,
      );
      return null;
    }

    return File(platformFile.path!);
  }

  /// Get file size in human-readable format
  static String getFileSize(File file) {
    final int bytes = file.lengthSync();
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Get file extension
  static String getFileExtension(File file) {
    return file.path.split('.').last.toUpperCase();
  }

  /// Check if file is an image
  static bool isImage(File file) {
    final String extension = file.path.split('.').last.toLowerCase();
    return ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(extension);
  }

  /// Check if file is a PDF
  static bool isPdf(File file) {
    return file.path.toLowerCase().endsWith('.pdf');
  }

  /// Check if file is a ZIP
  static bool isZip(File file) {
    return file.path.toLowerCase().endsWith('.zip');
  }

  static Future<OpenResult> openFile(String filePath) async {
    try {
      final File file = File(filePath);

      // Check if file exists
      if (!await file.exists()) {
        return OpenResult(
          success: false,
          message: 'File not found at path: $filePath',
        );
      }

      // Check file size to ensure it's not empty/corrupted
      final fileSize = await file.length();
      if (fileSize == 0) {
        return OpenResult(
          success: false,
          message: 'File is empty or corrupted',
        );
      }

      // Open the file with the default application
      final result = await OpenFile.open(filePath);

      switch (result.type) {
        case ResultType.done:
          return OpenResult(success: true, message: 'File opened successfully');
        case ResultType.noAppToOpen:
          return OpenResult(
            success: false,
            message: 'No application found to open this file type',
          );
        case ResultType.fileNotFound:
          return OpenResult(success: false, message: 'File not found');
        case ResultType.permissionDenied:
          return OpenResult(
            success: false,
            message: 'Permission denied to open the file',
          );
        case ResultType.error:
          return OpenResult(
            success: false,
            message: 'Failed to open file: ${result.message}',
          );
      }
    } catch (e) {
      return OpenResult(
        success: false,
        message: 'Error opening file: ${e.toString()}',
      );
    }
  }

  /// Format file size in human readable format
  static String formatFileSize(int bytes) {
    if (bytes <= 0) return "0 B";
    const suffixes = ["B", "KB", "MB", "GB", "TB"];
    final i = (log(bytes) / log(1024)).floor();
    return '${(bytes / pow(1024, i)).toStringAsFixed(2)} ${suffixes[i]}';
  }
}

enum SelectedFileType { image, pdf, zip }

class OpenResult {
  final bool success;
  final String message;

  OpenResult({required this.success, required this.message});

  @override
  String toString() {
    return 'OpenResult(success: $success, message: $message)';
  }
}
