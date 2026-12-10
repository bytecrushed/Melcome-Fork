// import 'dart:io';

// import 'package:file_picker/file_picker.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:iconsax_plus/iconsax_plus.dart';
// import 'package:melcombe/constants/mel_colors.dart';
// import 'package:melcombe/src/view/payslip/payslip_notifier.dart';
// import 'package:melcombe/src/view/payslip/select_staff_view.dart';
// import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
// import 'package:melcombe/src/view/widgets/custombtn.dart';
// import 'package:oktoast/oktoast.dart';

// class SendPayslipScreen extends ConsumerStatefulWidget {
//   const SendPayslipScreen({super.key});

//   @override
//   ConsumerState<SendPayslipScreen> createState() => _SendPayslipScreenState();
// }

// class _SendPayslipScreenState extends ConsumerState<SendPayslipScreen> {
//   final TextEditingController _startDateController = TextEditingController();
//   final TextEditingController _endDateController = TextEditingController();
//   final TextEditingController _staffSearchController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       ref.read(payslipStateNotifierProvider.notifier).resetFields();
//       ref.read(staffNotifierProvider.notifier).fetchAllStaff();
//       final state = ref.read(payslipStateNotifierProvider);

//       _startDateController.text = state.startDate;
//       _endDateController.text = state.endDate;

//       if (state.selectedStaff != null) {
//         _staffSearchController.text = state.selectedStaff!.name ?? '';
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _startDateController.dispose();
//     _endDateController.dispose();
//     _staffSearchController.dispose();
//     super.dispose();
//   }

//   Future<void> _pickFile() async {
//     final result = await FilePicker.platform.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
//       allowMultiple: false,
//     );

//     if (result != null && result.files.isNotEmpty) {
//       final file = File(result.files.first.path!);
//       ref.read(payslipStateNotifierProvider.notifier).setPayslipFile(file);
//     }
//   }

//   // Future<void> _selectStartDate() async {
//   //   final picked = await showDatePicker(
//   //     context: context,
//   //     initialDate: DateTime.now(),
//   //     firstDate: DateTime(2020),
//   //     lastDate: DateTime(2030),
//   //   );

//   //   if (picked != null) {
//   //     final formattedDate = DateFormat('yyyy-MM-dd').format(picked);
//   //     _startDateController.text = formattedDate;
//   //     ref
//   //         .read(payslipStateNotifierProvider.notifier)
//   //         .setStartDate(formattedDate);
//   //   }
//   // }

//   // Future<void> _selectEndDate() async {
//   //   final picked = await showDatePicker(
//   //     context: context,
//   //     initialDate: DateTime.now(),
//   //     firstDate: DateTime(2020),
//   //     lastDate: DateTime(2030),
//   //   );

//   //   if (picked != null) {
//   //     final formattedDate = DateFormat('yyyy-MM-dd').format(picked);
//   //     _endDateController.text = formattedDate;
//   //     ref.read(payslipStateNotifierProvider.notifier).setEndDate(formattedDate);
//   //   }
//   // }

//   Widget _getFilePreview(File file) {
//     final fileName = file.path.split('/').last;
//     return Container(
//       margin: const EdgeInsets.only(top: 8),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: Colors.grey[100],
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(color: Colors.grey[300]!),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 50,
//             height: 50,
//             decoration: BoxDecoration(
//               color: MelColors.primaryColor.withValues(alpha: 0.1),
//               borderRadius: BorderRadius.circular(8),
//             ),
//             child: Icon(
//               IconsaxPlusBold.document,
//               color: MelColors.primaryColor,
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   fileName,
//                   style: const TextStyle(
//                     fontWeight: FontWeight.w500,
//                     fontSize: 14,
//                   ),
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                 ),
//                 const SizedBox(height: 4),
//                 const Text(
//                   'Tap to change file',
//                   style: TextStyle(color: Colors.grey, fontSize: 12),
//                 ),
//               ],
//             ),
//           ),
//           IconButton(
//             icon: const Icon(Icons.close, size: 20),
//             onPressed: () {
//               ref
//                   .read(payslipStateNotifierProvider.notifier)
//                   .clearPayslipFile();
//             },
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final notifier = ref.read(payslipStateNotifierProvider.notifier);
//     final state = ref.watch(payslipStateNotifierProvider);

//     ref.listen(payslipStateNotifierProvider, (previous, next) {
//       if (previous?.status.isLoading == true && next.status.isSuccess) {
//         showToast(
//           'Payslip sent successfully',
//           position: ToastPosition.bottom,
//           backgroundColor: MelColors.primaryColor,
//           radius: 8.0,
//           textStyle: const TextStyle(color: Colors.white),
//         );
//         Navigator.pop(context);
//       } else if (previous?.status.isError == false && next.status.isError) {
//         showToast(
//           "${next.errorMessage?.message}",
//           position: ToastPosition.bottom,
//           backgroundColor: Colors.red,
//           radius: 8.0,
//           textStyle: const TextStyle(color: Colors.white),
//         );
//       }
//     });

//     final colorScheme = Theme.of(context).colorScheme;
//     final theme = Theme.of(context);

//     return Scaffold(
//       appBar: AppBar(
//         title: Text(
//           'Send Payslip',
//           style: theme.textTheme.titleLarge?.copyWith(
//             color: colorScheme.onPrimary,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         backgroundColor: colorScheme.primary,
//         foregroundColor: Colors.white,
//         leading: IconButton(
//           icon: const Icon(IconsaxPlusLinear.arrow_left),
//           onPressed: () {
//             Navigator.pop(context);
//           },
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             const SizedBox(height: 20),
//             // Header Section
//             Container(
//               padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
//               decoration: BoxDecoration(
//                 color: MelColors.primaryColor.withValues(alpha: 0.1),
//                 borderRadius: BorderRadius.circular(8),
//                 border: Border.all(
//                   color: MelColors.primaryColor.withValues(alpha: 0.2),
//                 ),
//               ),
//               child: Row(
//                 children: [
//                   const Icon(
//                     IconsaxPlusBold.receipt,
//                     color: MelColors.primaryColor,
//                   ),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           'Send Payslip',
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.bold,
//                             color: MelColors.primaryColor,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           'Send a payslip to a staff member for a specific pay period',
//                           style: TextStyle(
//                             fontSize: 14,
//                             color: MelColors.text2Color,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 32),

//             // Form Fields
//             const Text(
//               'Payslip Details',
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//                 color: MelColors.text1Color,
//               ),
//             ),
//             const SizedBox(height: 16),

//             // Staff Selection
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Staff Member *',
//                   style: TextStyle(
//                     color: MelColors.text1Color.withValues(alpha: 1),
//                     fontSize: 14,
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 GestureDetector(
//                   onTap:
//                       () => Navigator.push(
//                         context,
//                         MaterialPageRoute(
//                           builder: (_) => const SelectStaffScreen(),
//                         ),
//                       ),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 16,
//                       vertical: 12,
//                     ),
//                     decoration: BoxDecoration(
//                       border: Border.all(
//                         color: MelColors.text1Color.withValues(alpha: 0.5),
//                       ),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           IconsaxPlusBold.profile,
//                           size: 20,
//                           color: Colors.black54,
//                         ),
//                         const SizedBox(width: 12),
//                         Expanded(
//                           child: Text(
//                             state.selectedStaff?.name ??
//                                 'Select a staff member',
//                             style: TextStyle(
//                               color:
//                                   state.selectedStaff != null
//                                       ? Colors.black54
//                                       : Colors.grey,
//                               fontSize: 16,
//                             ),
//                           ),
//                         ),
//                         Icon(Icons.arrow_drop_down, color: Colors.black54),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 16),

//             // Date Range
//             // Row(
//             //   children: [
//             //     Expanded(
//             //       child: Column(
//             //         crossAxisAlignment: CrossAxisAlignment.start,
//             //         children: [
//             //           Text(
//             //             'Start Date *',
//             //             style: TextStyle(
//             //               color: MelColors.text1Color.withValues(alpha: 1),
//             //               fontSize: 14,
//             //             ),
//             //           ),
//             //           const SizedBox(height: 4),
//             //           GestureDetector(
//             //             onTap: _selectStartDate,
//             //             child: AbsorbPointer(
//             //               child: CustomTextField(
//             //                 label: 'Start Date *',
//             //                 icon: IconsaxPlusBold.calendar,
//             //                 controller: _startDateController,
//             //                 validator: (value) {
//             //                   if (value == null || value.isEmpty) {
//             //                     return 'Start date is required';
//             //                   }
//             //                   return null;
//             //                 },
//             //               ),
//             //             ),
//             //           ),
//             //         ],
//             //       ),
//             //     ),
//             //     const SizedBox(width: 8),
//             //     Expanded(
//             //       child: Column(
//             //         crossAxisAlignment: CrossAxisAlignment.start,
//             //         children: [
//             //           Text(
//             //             'End Date *',
//             //             style: TextStyle(
//             //               color: MelColors.text1Color.withValues(alpha: 1),
//             //               fontSize: 14,
//             //             ),
//             //           ),
//             //           const SizedBox(height: 4),

//             //           GestureDetector(
//             //             onTap: _selectEndDate,
//             //             child: AbsorbPointer(
//             //               child: CustomTextField(
//             //                 label: 'End Date *',
//             //                 icon: IconsaxPlusBold.calendar,
//             //                 controller: _endDateController,
//             //                 validator: (value) {
//             //                   if (value == null || value.isEmpty) {
//             //                     return 'End date is required';
//             //                   }
//             //                   return null;
//             //                 },
//             //               ),
//             //             ),
//             //           ),
//             //         ],
//             //       ),
//             //     ),
//             //   ],
//             // ),
//             // const SizedBox(height: 20),

//             // File Attachment Section
//             const Text(
//               'Payslip File *',
//               style: TextStyle(
//                 fontSize: 18,
//                 fontWeight: FontWeight.bold,
//                 color: MelColors.text1Color,
//               ),
//             ),
//             const SizedBox(height: 8),

//             // File Picker Button
//             state.payslipFile == null
//                 ? GestureDetector(
//                   onTap: _pickFile,
//                   child: Container(
//                     width: double.infinity,
//                     padding: const EdgeInsets.all(16),
//                     decoration: BoxDecoration(
//                       color: Colors.grey[100],
//                       borderRadius: BorderRadius.circular(8),
//                       border: Border.all(color: Colors.grey[300]!),
//                     ),
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(
//                           IconsaxPlusBold.document_upload,
//                           size: 36,
//                           color: MelColors.primaryColor,
//                         ),
//                         const SizedBox(height: 12),
//                         Text(
//                           'Tap to select a payslip file',
//                           style: TextStyle(
//                             color: MelColors.primaryColor,
//                             fontWeight: FontWeight.w500,
//                           ),
//                         ),
//                         const SizedBox(height: 4),
//                         Text(
//                           'Supported formats: PDF, JPEG, PNG, DOC',
//                           style: TextStyle(
//                             color: Colors.grey[600],
//                             fontSize: 12,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 )
//                 : GestureDetector(
//                   onTap: _pickFile,
//                   child: _getFilePreview(state.payslipFile!),
//                 ),

//             const SizedBox(height: 32),

//             // Submit Button
//             CustomButton(
//               text: 'Send Payslip',
//               onTap: () {
//                 // Hide keyboard
//                 FocusScope.of(context).unfocus();

//                 // Validate and submit
//                 notifier.sendPayslip();
//                 // if (notifier.validatePayslipDetails()) {
//                 // }
//               },
//               isLoading: state.status.isLoading,
//             ),
//             const SizedBox(height: 40),
//           ],
//         ),
//       ),
//     );
//   }
// }
