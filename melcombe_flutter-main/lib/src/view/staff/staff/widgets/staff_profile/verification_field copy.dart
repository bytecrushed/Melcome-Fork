import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/service/app_service/app_endpoints.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';

class VerificationField extends ConsumerWidget {
  final String fieldName;
  final String displayName;
  final IconData icon;
  final String value;
  final int staffId;
  final bool? isVerified;
  final bool isRequired;
  final bool isDocument;

  const VerificationField({
    super.key,
    required this.fieldName,
    required this.displayName,
    required this.icon,
    required this.value,
    required this.staffId,
    required this.isVerified,
    this.isRequired = false,
    this.isDocument = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staffState = ref.watch(staffNotifierProvider);
    final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;

    final hasDocument = isDocument && value.isNotEmpty;
    final fullUrl = hasDocument ? "${AppEndpoints.baseUrl}$value" : '';

    // Determine state-based styling
    final stateConfig = _getStateConfig();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 20, color: MelColors.text1Color),
                    const SizedBox(width: 6),
                    Expanded(child: BodyText(displayName, maxLines: 2)),

                    // RichText(
                    //   text: TextSpan(
                    //     text: displayName,
                    //     style: TextStyle(
                    //       fontSize: 10,
                    //       color: MelColors.primaryColor,
                    //       fontWeight: FontWeight.bold,
                    //     ),
                    //     children:
                    //         isRequired
                    //             ? [
                    //               const TextSpan(
                    //                 text: ' *',
                    //                 style: TextStyle(
                    //                   color: Colors.red,
                    //                   fontSize: 14,
                    //                 ),
                    //               ),
                    //             ]
                    //             : [],
                    //   ),
                    // ),
                  ],
                ),
                const SizedBox(height: 8),
                hasDocument
                    ? _buildDocumentButton(
                      ref,
                      context,
                      fullUrl,
                      stateConfig.buttonColor ?? Colors.grey,
                    )
                    : HeaderText(
                      isDocument
                          ? 'No document provided'
                          : value.isEmpty
                          ? 'N/A'
                          : value,

                      fontSize: 14,
                      color: isVerified == false ? Colors.red : null,
                    ),
              ],
            ),
          ),

          PopupMenuButton<String>(
            enabled: !isLoading,
            padding: EdgeInsets.zero,
            menuPadding: EdgeInsets.zero,
            icon:
                isVerified != null
                    ? Icon(
                      stateConfig.statusIcon,
                      color: stateConfig.statusIconColor,
                      size: 20,
                    )
                    : Icon(
                      IconsaxPlusLinear.stop,
                      color: Colors.grey,
                      size: 20,
                    ),
            onSelected: (value) => _updateLocalState(ref, value == 'approve'),
            itemBuilder:
                (context) => [
                  const PopupMenuItem<String>(
                    value: 'approve',
                    child: Text('Approve'),
                  ),
                  const PopupMenuItem<String>(
                    value: 'reject',
                    child: Text('Reject'),
                  ),
                ],
          ),
        ],
      ),
    );
  }

  _StateConfig _getStateConfig() {
    if (isVerified == null) {
      return _StateConfig(
        backgroundColor: Colors.orange.withValues(alpha: 0.1),
        iconColor: Colors.orange,
        statusIcon: IconsaxPlusLinear.stop,
        statusIconColor: Colors.grey,
        buttonColor: Colors.orange,
      );
    } else if (isVerified == true) {
      return _StateConfig(
        backgroundColor: MelColors.primaryColor.withValues(alpha: 0.1),
        iconColor: MelColors.primaryColor,
        statusIcon: IconsaxPlusBold.tick_square,
        statusIconColor: Colors.green,
        buttonColor: MelColors.primaryColor,
      );
    } else {
      return _StateConfig(
        backgroundColor: Colors.red.withValues(alpha: 0.1),
        iconColor: Colors.red,
        statusIcon: IconsaxPlusBold.close_square,
        statusIconColor: Colors.red,
        buttonColor: Colors.red,
      );
    }
  }

  void _updateLocalState(WidgetRef ref, bool isAccepted) {
    ref
        .read(staffNotifierProvider.notifier)
        .updateFieldVerificationState(fieldName, isAccepted);
  }

  Widget _buildDocumentButton(
    WidgetRef ref,
    BuildContext context,
    String fullUrl,
    Color color,
  ) {
    return InkWell(
      onTap: () => _openDocument(ref, context, fullUrl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(IconsaxPlusLinear.document_download, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              'View Document',
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  void _openDocument(WidgetRef ref, BuildContext context, String url) {
    ref
        .read(staffNotifierProvider.notifier)
        .openFileForField(
          fieldName: fieldName,
          staffId: staffId,
          context: context,
        );
  }
}

// class VerificationDocumentRow extends ConsumerWidget {
//   final String fieldName;
//   final String displayName;
//   final IconData icon;
//   final String documentUrl;
//   final int staffId;
//   final bool? isVerified;
//   final bool isRequired;

//   const VerificationDocumentRow({
//     super.key,
//     required this.fieldName,
//     required this.displayName,
//     required this.icon,
//     required this.documentUrl,
//     required this.staffId,
//     required this.isVerified,
//     this.isRequired = false,
//   });

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;
//     final hasDocument = documentUrl.isNotEmpty;
//     final fullUrl = hasDocument ? "${AppEndpoints.baseUrl}$documentUrl" : '';
//     final showActions = isVerified != null && hasDocument;

//     // If no document exists and not verified/rejected, show minimal state
//     if (!hasDocument && isVerified == null) {
//       return _buildNoDocumentRow();
//     }

//     // Determine state-based styling
//     final stateConfig = _getStateConfig(hasDocument);

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // _buildIcon(stateConfig.backgroundColor, stateConfig.iconColor),
//           AppImage(AppIcons.image, size: 20),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   children: [
//                     Expanded(
//                       child: Text(
//                         displayName,
//                         style: TextStyle(
//                           color: Colors.grey.shade600,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ),
//                     if (isRequired)
//                       const Text(
//                         ' *',
//                         style: TextStyle(color: Colors.red, fontSize: 14),
//                       ),
//                     if (showActions || (isVerified == null && hasDocument)) ...[
//                       const SizedBox(width: 8),
//                       PopupMenuButton<String>(
//                         enabled: !isLoading,
//                         icon: Icon(
//                           stateConfig.statusIcon,
//                           color: stateConfig.statusIconColor,
//                           size: 24,
//                         ),
//                         onSelected:
//                             (value) =>
//                                 _updateDocumentState(ref, value == 'approve'),
//                         itemBuilder:
//                             (context) => [
//                               const PopupMenuItem<String>(
//                                 value: 'approve',
//                                 child: Text('Approve'),
//                               ),
//                               const PopupMenuItem<String>(
//                                 value: 'reject',
//                                 child: Text('Reject'),
//                               ),
//                             ],
//                       ),
//                     ] else if (isVerified == true) ...[
//                       const SizedBox(width: 8),
//                       const Icon(
//                         IconsaxPlusBold.tick_square,
//                         color: Colors.green,
//                         size: 24,
//                       ),
//                     ],
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 hasDocument
//                     ? _buildDocumentButton(
//                       ref,
//                       context,
//                       fullUrl,
//                       stateConfig.buttonColor ?? Colors.grey,
//                     )
//                     : _buildNoDocumentText(),
//                 if (isVerified == false && hasDocument) ...[
//                   const SizedBox(height: 8),
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 8,
//                       vertical: 4,
//                     ),
//                     decoration: BoxDecoration(
//                       color: Colors.red.withValues(alpha: 0.1),
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                     child: Text(
//                       'This document has been rejected and needs to be resubmitted',
//                       style: TextStyle(
//                         color: Colors.red.shade700,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ),
//                 ],
//                 if (isLoading && isVerified == null) ...[
//                   const SizedBox(height: 8),
//                   Row(
//                     children: [
//                       const SizedBox(
//                         width: 16,
//                         height: 16,
//                         child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           valueColor: AlwaysStoppedAnimation<Color>(
//                             Colors.orange,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       const Text(
//                         'Processing verification...',
//                         style: TextStyle(
//                           color: Colors.orange,
//                           fontSize: 12,
//                           fontStyle: FontStyle.italic,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   _StateConfig _getStateConfig(bool hasDocument) {
//     if (isVerified == null) {
//       return _StateConfig(
//         backgroundColor: Colors.orange.withValues(alpha: 0.1),
//         iconColor: Colors.orange,
//         statusIcon: IconsaxPlusLinear.stop,
//         statusIconColor: Colors.grey,
//         buttonColor: Colors.orange,
//       );
//     } else if (isVerified == true) {
//       return _StateConfig(
//         backgroundColor: MelColors.primaryColor.withValues(alpha: 0.1),
//         iconColor: MelColors.primaryColor,
//         statusIcon: IconsaxPlusBold.tick_square,
//         statusIconColor: Colors.green,
//         buttonColor: MelColors.primaryColor,
//       );
//     } else {
//       return _StateConfig(
//         backgroundColor: Colors.red.withValues(alpha: 0.1),
//         iconColor: Colors.red,
//         statusIcon: IconsaxPlusBold.close_square,
//         statusIconColor: Colors.red,
//         buttonColor: Colors.red,
//       );
//     }
//   }

//   Widget _buildNoDocumentRow() {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(Colors.grey.withValues(alpha: 0.1), Colors.grey),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Row(
//                   children: [
//                     Text(
//                       displayName,
//                       style: TextStyle(
//                         color: Colors.grey.shade600,
//                         fontSize: 14,
//                       ),
//                     ),
//                     if (isRequired)
//                       const Text(
//                         ' *',
//                         style: TextStyle(color: Colors.red, fontSize: 14),
//                       ),
//                   ],
//                 ),
//                 const SizedBox(height: 8),
//                 _buildNoDocumentText(),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildIcon(Color backgroundColor, Color iconColor) {
//     return Container(
//       padding: const EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: backgroundColor,
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Icon(icon, size: 20, color: iconColor),
//     );
//   }

//   Widget _buildDocumentButton(
//     WidgetRef ref,
//     BuildContext context,
//     String fullUrl,
//     Color color,
//   ) {
//     return InkWell(
//       onTap: () => _openDocument(ref, context, fullUrl),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.1),
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(color: color.withValues(alpha: 0.3)),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(IconsaxPlusLinear.document_download, color: color, size: 18),
//             const SizedBox(width: 8),
//             Text(
//               'View Document',
//               style: TextStyle(color: color, fontWeight: FontWeight.w500),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildNoDocumentText() {
//     return Text(
//       'No document provided',
//       style: TextStyle(
//         color: Colors.grey.shade500,
//         fontStyle: FontStyle.italic,
//       ),
//     );
//   }

//   void _openDocument(WidgetRef ref, BuildContext context, String url) {
//     ref
//         .read(staffNotifierProvider.notifier)
//         .openFileForField(
//           fieldName: fieldName,
//           staffId: staffId,
//           context: context,
//         );
//   }

//   void _updateDocumentState(WidgetRef ref, bool isAccepted) {
//     ref
//         .read(staffNotifierProvider.notifier)
//         .updateFieldVerificationState(fieldName, isAccepted);
//   }
// }

// Helper class to encapsulate state-based styling configuration
class _StateConfig {
  final Color backgroundColor;
  final Color iconColor;
  final IconData statusIcon;
  final Color statusIconColor;
  final Color? buttonColor;

  _StateConfig({
    required this.backgroundColor,
    required this.iconColor,
    required this.statusIcon,
    required this.statusIconColor,
    this.buttonColor,
  });
}
