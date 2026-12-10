// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:iconsax_plus/iconsax_plus.dart';
// import 'package:melcombe/constants/mel_colors.dart';
// import 'package:melcombe/constants/icons.dart';
// import 'package:melcombe/src/service/app_service/app_endpoints.dart';
// import 'package:melcombe/src/view/login/login_notifier.dart';
// import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
// import 'package:melcombe/widgets/image.dart';

// class VerificationField extends ConsumerWidget {
//   final String fieldName;
//   final String displayName;
//   final IconData icon;
//   final String value;
//   final int staffId;
//   final bool? isVerified;
//   final bool isAdmin;

//   const VerificationField({
//     super.key,
//     required this.fieldName,
//     required this.displayName,
//     required this.icon,
//     required this.value,
//     required this.staffId,
//     required this.isVerified,
//     required this.isAdmin,
//   });

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     if (!isAdmin) {
//       return _buildReadOnlyRow(null, ref);
//     }

//     if (isVerified == null) {
//       return _buildVerificationRow(context, ref);
//     } else if (isVerified == true) {
//       return _buildReadOnlyRow(isVerified != null, ref);
//     } else {
//       return _buildRejectedRow(isVerified != null, ref);
//     }
//   }

//   Widget _buildReadOnlyRow(bool? allowActions, WidgetRef ref) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(
//             MelColors.primaryColor.withValues(alpha: 0.1),
//             MelColors.primaryColor,
//           ),
//           SizedBox(width: 12),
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
//                     // if (isVerified == true) ...[
//                     //   SizedBox(width: 12),
//                     //   Icon(
//                     //     IconsaxPlusBold.tick_square,
//                     //     color: Colors.green,
//                     //     size: 24,
//                     //   ),
//                     // ],
//                     if (allowActions == true) ...[
//                       PopupMenuButton<String>(
//                         enabled: !isLoading,
//                         icon: Icon(
//                           isVerified == true
//                               ? IconsaxPlusBold.tick_square
//                               : IconsaxPlusLinear.stop,
//                           color:
//                               isVerified == true ? Colors.green : Colors.grey,
//                           size: 24,
//                         ),
//                         onSelected: (value) {
//                           if (value == 'approve') {
//                             _updateLocalState(ref, true);
//                           } else if (value == 'reject') {
//                             _updateLocalState(ref, false);
//                           }
//                         },
//                         itemBuilder:
//                             (context) => [
//                               PopupMenuItem<String>(
//                                 value: 'approve',
//                                 child: Text('Approve'),
//                               ),
//                               PopupMenuItem<String>(
//                                 value: 'reject',
//                                 child: Text('Reject'),
//                               ),
//                             ],
//                       ),
//                     ] else if (isVerified == true) ...[
//                       SizedBox(width: 12),
//                       Icon(
//                         IconsaxPlusBold.tick_square, // Checkbox with tick
//                         color: Colors.green,
//                         size: 24,
//                       ),
//                     ],
//                   ],
//                 ),
//                 SizedBox(height: 4),
//                 Text(
//                   value,
//                   style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildVerificationRow(BuildContext context, WidgetRef ref) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 20.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // _buildIcon(Colors.orange.withValues(alpha: 0.1), Colors.orange),
//           AppImage(AppIcons.addFile),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   value.isEmpty ? 'N/A' : value,
//                   style: const TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 Text(
//                   displayName,
//                   style: TextStyle(
//                     fontSize: 10,
//                     color: MelColors.primaryColor,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 // Row(
//                 //   children: [
//                 //     Expanded(
//                 //       child: Text(
//                 //         displayName,
//                 //         style: TextStyle(
//                 //           color: Colors.grey.shade600,
//                 //           fontSize: 14,
//                 //         ),
//                 //       ),
//                 //     ),
//                 //     SizedBox(width: 12),
//                 //     ],
//                 // ),
//                 // SizedBox(height: 4),
//                 // value.isNotEmpty
//                 //     ? Text(
//                 //       value,
//                 //       style: TextStyle(
//                 //         fontWeight: FontWeight.w500,
//                 //         fontSize: 16,
//                 //       ),
//                 //     )
//                 //     : Text(
//                 //       'No information provided',
//                 //       style: TextStyle(
//                 //         fontStyle: FontStyle.italic,
//                 //         color: Colors.grey.shade500,
//                 //       ),
//                 //     ),
//                 // if (isLoading) ...[
//                 //   SizedBox(height: 8),
//                 //   Row(
//                 //     children: [
//                 //       SizedBox(
//                 //         width: 16,
//                 //         height: 16,
//                 //         child: CircularProgressIndicator(
//                 //           strokeWidth: 2,
//                 //           valueColor: AlwaysStoppedAnimation<Color>(
//                 //             Colors.orange,
//                 //           ),
//                 //         ),
//                 //       ),
//                 //       SizedBox(width: 8),
//                 //       Text(
//                 //         'Processing verification...',
//                 //         style: TextStyle(
//                 //           color: Colors.orange,
//                 //           fontSize: 12,
//                 //           fontStyle: FontStyle.italic,
//                 //         ),
//                 //       ),
//                 //     ],
//                 //   ),
//                 // ],
//               ],
//             ),
//           ),
//           PopupMenuButton<String>(
//                       enabled: !isLoading,
//                       icon: Icon(
//                         IconsaxPlusLinear.stop, // Empty checkbox icon
//                         color: Colors.grey,
//                         size: 24,
//                       ),
//                       onSelected: (value) {
//                         if (value == 'approve') {
//                           _updateLocalState(ref, true);
//                         } else if (value == 'reject') {
//                           _updateLocalState(ref, false);
//                         }
//                       },
//                       itemBuilder:
//                           (context) => [
//                             PopupMenuItem<String>(
//                               value: 'approve',
//                               child: Text('Approve'),
//                             ),
//                             PopupMenuItem<String>(
//                               value: 'reject',
//                               child: Text('Reject'),
//                             ),
//                           ],
//                     ),

//         ],
//       ),
//     );
//   }

//   Widget _buildRejectedRow(bool? allowActions, WidgetRef ref) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(Colors.red.withValues(alpha: 0.1), Colors.red),
//           SizedBox(width: 12),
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
//                     SizedBox(width: 12),
//                     // Icon(
//                     //   IconsaxPlusBold.close_square, // Checkbox with X
//                     //   color: Colors.red,
//                     //   size: 24,
//                     // ),
//                     if (allowActions == true) ...[
//                       PopupMenuButton<String>(
//                         enabled: !isLoading,
//                         icon: Icon(
//                           IconsaxPlusBold.close_square,
//                           color: Colors.red,
//                           size: 24,
//                         ),
//                         onSelected: (value) {
//                           if (value == 'approve') {
//                             _updateLocalState(ref, true);
//                           } else if (value == 'reject') {
//                             _updateLocalState(ref, false);
//                           }
//                         },
//                         itemBuilder:
//                             (context) => [
//                               PopupMenuItem<String>(
//                                 value: 'approve',
//                                 child: Text('Approve'),
//                               ),
//                               PopupMenuItem<String>(
//                                 value: 'reject',
//                                 child: Text('Reject'),
//                               ),
//                             ],
//                       ),
//                     ] else if (isVerified == true) ...[
//                       SizedBox(width: 12),
//                       Icon(
//                         IconsaxPlusBold.close_square,
//                         color: Colors.red,
//                         size: 24,
//                       ),
//                     ],
//                   ],
//                 ),
//                 SizedBox(height: 4),
//                 Text(
//                   value,
//                   style: TextStyle(
//                     fontWeight: FontWeight.w500,
//                     fontSize: 16,
//                     color: Colors.red.shade700,
//                   ),
//                 ),
//                 SizedBox(height: 8),
//                 Container(
//                   padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: Colors.red.withValues(alpha: 0.1),
//                     borderRadius: BorderRadius.circular(4),
//                   ),
//                   child: Text(
//                     'This information has been rejected and needs to be resubmitted',
//                     style: TextStyle(color: Colors.red.shade700, fontSize: 12),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildIcon(Color backgroundColor, Color iconColor) {
//     return Container(
//       padding: EdgeInsets.all(8),
//       decoration: BoxDecoration(
//         color: backgroundColor,
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Icon(icon, size: 20, color: iconColor),
//     );
//   }

//   void _updateLocalState(WidgetRef ref, bool isAccepted) {
//     ref
//         .read(staffNotifierProvider.notifier)
//         .updateFieldVerificationState(fieldName, isAccepted);
//   }
// }

// class VerificationDocumentRow extends ConsumerWidget {
//   final String fieldName;
//   final String displayName;
//   final IconData icon;
//   final String documentUrl;
//   final int staffId;
//   final bool?
//   isVerified; // null = unverified, true = verified, false = rejected
//   final bool isAdmin;
//   final bool isRequired;

//   const VerificationDocumentRow({
//     super.key,
//     required this.fieldName,
//     required this.displayName,
//     required this.icon,
//     required this.documentUrl,
//     required this.staffId,
//     required this.isVerified,
//     required this.isAdmin,
//     this.isRequired = false,
//   });

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final bool hasDocument = documentUrl.isNotEmpty;
//     final String fullUrl =
//         hasDocument ? "${AppEndpoints.baseUrl}$documentUrl" : '';

//     if (!isAdmin) {
//       return _buildReadOnlyRow(context, fullUrl, hasDocument, null, ref);
//     }

//     if (isVerified == null && hasDocument) {
//       return _buildVerificationRow(context, ref, fullUrl);
//     } else if (isVerified == true) {
//       return _buildReadOnlyRow(context, fullUrl, hasDocument, true, ref);
//     } else if (isVerified == false) {
//       return _buildRejectedRow(context, fullUrl, hasDocument, true, ref);
//     }

//     return _buildNoDocumentRow();
//   }

//   Widget _buildReadOnlyRow(
//     BuildContext context,
//     String fullUrl,
//     bool hasDocument,
//     bool? allowActions,
//     WidgetRef ref,
//   ) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(
//             MelColors.primaryColor.withValues(alpha: 0.1),
//             MelColors.primaryColor,
//           ),
//           SizedBox(width: 12),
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
//                       Text(
//                         ' *',
//                         style: TextStyle(color: Colors.red, fontSize: 14),
//                       ),
//                     if (allowActions == true) ...[
//                       SizedBox(width: 8),
//                       PopupMenuButton<String>(
//                         enabled: !isLoading,
//                         icon: Icon(
//                           isVerified == true
//                               ? IconsaxPlusBold.tick_square
//                               : IconsaxPlusLinear.stop,
//                           color:
//                               isVerified == true ? Colors.green : Colors.grey,
//                           size: 24,
//                         ),
//                         onSelected: (value) {
//                           if (value == 'approve') {
//                             _updateDocumentState(ref, true);
//                           } else if (value == 'reject') {
//                             _updateDocumentState(ref, false);
//                           }
//                         },
//                         itemBuilder:
//                             (context) => [
//                               PopupMenuItem<String>(
//                                 value: 'approve',
//                                 child: Text('Approve'),
//                               ),
//                               PopupMenuItem<String>(
//                                 value: 'reject',
//                                 child: Text('Reject'),
//                               ),
//                             ],
//                       ),
//                     ] else if (isVerified == true) ...[
//                       SizedBox(width: 8),
//                       Icon(
//                         IconsaxPlusBold.tick_square, // Checkbox with tick
//                         color: Colors.green,
//                         size: 24,
//                       ),
//                     ],
//                   ],
//                 ),
//                 SizedBox(height: 8),
//                 hasDocument
//                     ? _buildDocumentButton(
//                       ref,
//                       context,
//                       fieldName,
//                       fullUrl,
//                       MelColors.primaryColor,
//                     )
//                     : _buildNoDocumentText(),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildVerificationRow(
//     BuildContext context,
//     WidgetRef ref,
//     String fullUrl,
//   ) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(Colors.orange.withValues(alpha: 0.1), Colors.orange),
//           SizedBox(width: 12),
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
//                       Text(
//                         ' *',
//                         style: TextStyle(color: Colors.red, fontSize: 14),
//                       ),
//                     Spacer(),
//                     PopupMenuButton<String>(
//                       enabled: !isLoading,
//                       icon: Icon(
//                         IconsaxPlusLinear.stop, // Empty checkbox icon
//                         color: Colors.grey,
//                         size: 24,
//                       ),
//                       onSelected: (value) {
//                         if (value == 'approve') {
//                           _updateDocumentState(ref, true);
//                         } else if (value == 'reject') {
//                           _updateDocumentState(ref, false);
//                         }
//                       },
//                       itemBuilder:
//                           (context) => [
//                             PopupMenuItem<String>(
//                               value: 'approve',
//                               child: Text('Approve'),
//                             ),
//                             PopupMenuItem<String>(
//                               value: 'reject',
//                               child: Text('Reject'),
//                             ),
//                           ],
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: 8),
//                 _buildDocumentButton(
//                   ref,
//                   context,
//                   fieldName,
//                   fullUrl,
//                   Colors.orange,
//                 ),
//                 if (isLoading) ...[
//                   SizedBox(height: 8),
//                   Row(
//                     children: [
//                       SizedBox(
//                         width: 16,
//                         height: 16,
//                         child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           valueColor: AlwaysStoppedAnimation<Color>(
//                             Colors.orange,
//                           ),
//                         ),
//                       ),
//                       SizedBox(width: 8),
//                       Text(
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

//   Widget _buildRejectedRow(
//     BuildContext context,
//     String fullUrl,
//     bool hasDocument,
//     bool? allowActions,
//     WidgetRef ref,
//   ) {
//     final staffState = ref.watch(staffNotifierProvider);
//     final isLoading = staffState.verifyFieldStatus == AsyncStatus.loading;

//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(Colors.red.withValues(alpha: 0.1), Colors.red),
//           SizedBox(width: 12),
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
//                       Text(
//                         ' *',
//                         style: TextStyle(color: Colors.red, fontSize: 14),
//                       ),
//                     SizedBox(width: 8),
//                     if (allowActions == true) ...[
//                       PopupMenuButton<String>(
//                         enabled: !isLoading,
//                         icon: Icon(
//                           IconsaxPlusBold.close_square,
//                           color: Colors.red,
//                           size: 24,
//                         ),
//                         onSelected: (value) {
//                           if (value == 'approve') {
//                             _updateDocumentState(ref, true);
//                           } else if (value == 'reject') {
//                             _updateDocumentState(ref, false);
//                           }
//                         },
//                         itemBuilder:
//                             (context) => [
//                               PopupMenuItem<String>(
//                                 value: 'approve',
//                                 child: Text('Approve'),
//                               ),
//                               PopupMenuItem<String>(
//                                 value: 'reject',
//                                 child: Text('Reject'),
//                               ),
//                             ],
//                       ),
//                     ] else ...[
//                       Icon(
//                         IconsaxPlusBold.close_square, // Checkbox with X
//                         color: Colors.red,
//                         size: 24,
//                       ),
//                     ],
//                   ],
//                 ),
//                 SizedBox(height: 8),
//                 hasDocument
//                     ? _buildDocumentButton(
//                       ref,
//                       context,
//                       fullUrl,
//                       fieldName,
//                       Colors.red,
//                     )
//                     : _buildNoDocumentText(),
//                 SizedBox(height: 8),
//                 Container(
//                   padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//                   decoration: BoxDecoration(
//                     color: Colors.red.withValues(alpha: 0.1),
//                     borderRadius: BorderRadius.circular(4),
//                   ),
//                   child: Text(
//                     'This document has been rejected and needs to be resubmitted',
//                     style: TextStyle(color: Colors.red.shade700, fontSize: 12),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildNoDocumentRow() {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _buildIcon(Colors.grey.withValues(alpha: 0.1), Colors.grey),
//           SizedBox(width: 12),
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
//                       Text(
//                         ' *',
//                         style: TextStyle(color: Colors.red, fontSize: 14),
//                       ),
//                   ],
//                 ),
//                 SizedBox(height: 8),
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
//       padding: EdgeInsets.all(8),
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
//     String fieldName,
//     String fullUrl,
//     Color color,
//   ) {
//     if (fullUrl.isEmpty) {
//       _buildNoDocumentText();
//     }
//     return InkWell(
//       onTap: () => _openDocument(ref, context, fieldName, fullUrl),
//       child: Container(
//         padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
//         decoration: BoxDecoration(
//           color: color.withValues(alpha: 0.1),
//           borderRadius: BorderRadius.circular(8),
//           border: Border.all(color: color.withValues(alpha: 0.3)),
//         ),
//         child: Row(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(IconsaxPlusLinear.document_download, color: color, size: 18),
//             SizedBox(width: 8),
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

//   void _openDocument(
//     WidgetRef ref,
//     BuildContext context,
//     String fieldName,
//     String url,
//   ) async {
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
