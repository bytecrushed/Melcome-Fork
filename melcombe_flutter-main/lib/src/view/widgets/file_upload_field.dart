import 'dart:io';

import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/constants/icons.dart';
import 'package:melcombe/src/utils/file_utils.dart';
import 'package:melcombe/src/view/widgets/file_preview_dialog.dart';
import 'package:melcombe/src/view/widgets/image.dart';

class FileUploadField extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final VoidCallback onTap;
  final File? selectedFile;
  final VoidCallback? onRemove;
  final bool isLoading;
  final bool isRequired;
  final String? placeholderText;

  const FileUploadField({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.selectedFile,
    this.onRemove,
    this.isLoading = false,
    this.isRequired = false,
    this.placeholderText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null && title!.isNotEmpty) ...[
          FieldHearderText(title: title!, isRequired: isRequired),
          const SizedBox(height: 5),
        ],

        if (subtitle != null && subtitle!.isNotEmpty) ...[
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 10, color: MelColors.text2Color),
          ),
          const SizedBox(height: 15),
        ],

        InkWell(
          onTap: isLoading ? null : onTap,
          child: Container(
            width: double.infinity,
            height: 95,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: BoxDecoration(
              color: MelColors.text1Color.withValues(alpha: 0.1),
              border: Border.all(
                color: MelColors.text1Color.withValues(alpha: 0.3),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                _buildLeadingWidget(context),
                const SizedBox(width: 10),
                Expanded(child: _buildContentWidget()),
                if (selectedFile != null && !isLoading)
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: onRemove,
                  ),
              ],
            ),
          ),
        ),
        if (isRequired && selectedFile == null && !isLoading)
          const Padding(
            padding: EdgeInsets.only(top: 8.0, left: 12.0),
            child: Text(
              'This field is required',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  void _showFilePreviewDialog(BuildContext context, File file) {
    showDialog(
      context: context,
      builder: (context) => FilePreviewDialog(file: file),
    );
  }

  Widget _buildLeadingWidget(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(MelColors.primaryColor),
        ),
      );
    }

    if (selectedFile != null) {
      return Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: MelColors.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: MelColors.primaryColor.withValues(alpha: 0.3),
          ),
        ),
        child: GestureDetector(
          onTap: () => _showFilePreviewDialog(context, selectedFile!),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _getFilePreview(selectedFile!),
          ),
        ),
      );
    }

    // return const Icon(
    //   IconsaxPlusBold.document_upload,
    //   color: MelColors.primaryColor,
    // );
    return AppImage(AppIcons.addFile);
  }

  Widget _buildContentWidget() {
    if (isLoading) {
      return const Text(
        'Selecting file...',
        style: TextStyle(color: MelColors.text2Color),
      );
    }

    if (selectedFile != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            selectedFile!.path.split('/').last,
            style: const TextStyle(
              color: MelColors.text1Color,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            FileUtils.getFileSize(selectedFile!),
            style: const TextStyle(color: MelColors.text2Color, fontSize: 12),
          ),
        ],
      );
    }

    return Text(
      placeholderText ?? _getDefaultPlaceholder(),
      style: const TextStyle(color: MelColors.text2Color),
    );
  }

  String _getDefaultPlaceholder() {
    final lowerTitle = (title ?? '').toLowerCase();
    if (lowerTitle.contains('british')) {
      return 'Upload British ID document';
    } else if (lowerTitle.contains('sia')) {
      return 'Upload SIA License photo';
    } else if (lowerTitle.contains('right')) {
      return 'Upload right to work document';
    }
    return 'Upload ID document';
  }

  Widget _getFilePreview(File file) {
    // If it's an image, show the image
    if (FileUtils.isImage(file)) {
      return Image.file(file, fit: BoxFit.cover);
    }

    // For PDFs, show PDF icon
    if (FileUtils.isPdf(file)) {
      return const Center(
        child: Icon(Icons.picture_as_pdf, size: 32, color: Colors.red),
      );
    }

    // For ZIPs, show ZIP icon
    if (FileUtils.isZip(file)) {
      return const Center(
        child: Icon(Icons.folder_zip, size: 32, color: Colors.orange),
      );
    }

    // Default file icon
    return const Center(
      child: Icon(
        Icons.insert_drive_file,
        size: 32,
        color: MelColors.primaryColor,
      ),
    );
  }
}

class FieldHearderText extends StatelessWidget {
  const FieldHearderText({
    super.key,
    required this.title,
    this.isRequired = true,
  });

  final String title;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: Color(0xff475569),
          height: 20 / 14,
        ),
        children: [
          TextSpan(
            text: isRequired ? ' *' : '',
            style: const TextStyle(color: Colors.red),
          ),
        ],
      ),
    );
  }
}
