import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:oktoast/oktoast.dart';

class FilePickerUtils {
  static final ImagePicker _imagePicker = ImagePicker();

  /// Pick an image from the gallery
  static Future<File?> pickImage({
    ImageSource source = ImageSource.gallery,
    int maxSizeInMB = 10,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
        preferredCameraDevice: CameraDevice.front,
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
      showToast(
        'Error picking image: $e',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        radius: 8.0,
      );
      return null;
    }
  }

  /// Pick a file with specified allowed extensions
  static Future<File?> pickFile({
    List<String>? allowedExtensions,
    int maxSizeInMB = 10,
  }) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: allowedExtensions != null ? FileType.custom : FileType.any,
        allowedExtensions: allowedExtensions,
      );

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
    } catch (e) {
      showToast(
        'Error picking file: $e',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        radius: 8.0,
      );
      return null;
    }
  }

  /// Pick multiple files
  static Future<List<File>> pickMultipleFiles({
    List<String>? allowedExtensions,
    int maxSizeInMB = 10,
    int maxFiles = 5,
  }) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: allowedExtensions != null ? FileType.custom : FileType.any,
        allowedExtensions: allowedExtensions,
        allowMultiple: true,
      );

      if (result == null || result.files.isEmpty) {
        return [];
      }

      if (result.files.length > maxFiles) {
        showToast(
          'You can only select up to $maxFiles files',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
        );
        // Only process the first maxFiles files
        result = FilePickerResult(result.files.sublist(0, maxFiles));
      }

      final List<File> files = [];
      final int maxSize = maxSizeInMB * 1024 * 1024; // Convert MB to bytes

      for (final file in result.files) {
        if (file.path == null) continue;

        if (file.size > maxSize) {
          showToast(
            'File ${file.name} exceeds $maxSizeInMB MB and was skipped.',
            position: ToastPosition.bottom,
            backgroundColor: Colors.red,
            radius: 8.0,
          );
          continue;
        }

        files.add(File(file.path!));
      }

      return files;
    } catch (e) {
      showToast(
        'Error picking files: $e',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        radius: 8.0,
      );
      return [];
    }
  }
}
