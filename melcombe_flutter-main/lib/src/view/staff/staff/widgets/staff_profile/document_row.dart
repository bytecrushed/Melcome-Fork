import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';

class DocumentRow extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String fieldName;
  final int staffId;
  final String? documentUrl;
  final bool isRequired;

  const DocumentRow({
    super.key,
    required this.icon,
    required this.title,
    required this.fieldName,
    required this.staffId,
    required this.documentUrl,
    this.isRequired = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool hasDocument = documentUrl != null && documentUrl!.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIcon(),
          SizedBox(width: 12),
          _buildContent(context, hasDocument, ref),
        ],
      ),
    );
  }

  Widget _buildIcon() {
    return Icon(icon, size: 20, color: MelColors.primaryColor);
    // Container(
    //   padding: EdgeInsets.all(8),
    //   decoration: BoxDecoration(
    //     color: MelColors.primaryColor.withValues(alpha: 0.1),
    //     borderRadius: BorderRadius.circular(8),
    //   ),
    //   child: Icon(icon, size: 20, color: MelColors.primaryColor),
    // );
  }

  Widget _buildContent(BuildContext context, bool hasDocument, WidgetRef ref) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(),
          SizedBox(height: 8),
          hasDocument
              ? _buildDocumentButton(context, ref)
              : _buildNoDocumentText(),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
        ),
        if (isRequired)
          Text(' *', style: TextStyle(color: Colors.red, fontSize: 14)),
      ],
    );
  }

  Widget _buildDocumentButton(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: () => _openDocument(ref, context, fieldName),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              IconsaxPlusLinear.document_download,
              color: Colors.blue,
              size: 18,
            ),
            SizedBox(width: 8),
            Text(
              'View Document',
              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoDocumentText() {
    return Text(
      'No document provided',
      style: TextStyle(
        color: Colors.grey.shade500,
        fontStyle: FontStyle.italic,
      ),
    );
  }

  // Future<void> _openDocument(BuildContext context, String url) async {
  //   final Uri uri = Uri.parse(url);
  //   try {
  //     if (await canLaunchUrl(uri)) {
  //       await launchUrl(uri, mode: LaunchMode.externalApplication);
  //     } else {
  //       _showErrorSnackbar(context, 'Could not open the document');
  //     }
  //   } catch (e) {
  //     _showErrorSnackbar(context, 'Error: ${e.toString()}');
  //   }
  // }

  void _openDocument(
    WidgetRef ref,
    BuildContext context,
    String fieldName,
  ) async {
    ref
        .read(staffNotifierProvider.notifier)
        .openFileForField(
          fieldName: fieldName,
          staffId: staffId,
          context: context,
        );
  }

  // void _showErrorSnackbar(BuildContext context, String message) {
  //   ScaffoldMessenger.of(context).showSnackBar(
  //     SnackBar(content: Text(message), backgroundColor: Colors.red),
  //   );
  // }
}
