// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_spinkit/flutter_spinkit.dart';
// import 'package:intl/intl.dart';
// import 'package:melcombe/constants/mel_colors.dart';
// import 'package:melcombe/src/models/paginated_payslip_model.dart';
// import 'package:melcombe/src/service/app_service/app_endpoints.dart';
// import 'package:melcombe/src/view/payslip/payslip_notifier.dart';
// import 'package:melcombe/src/view/payslip/send_payslip_screen.dart';
// import 'package:url_launcher/url_launcher.dart';

// class AdminPayslipsView extends ConsumerStatefulWidget {
//   const AdminPayslipsView({super.key});

//   @override
//   ConsumerState<AdminPayslipsView> createState() => _AdminPayslipsViewState();
// }

// class _AdminPayslipsViewState extends ConsumerState<AdminPayslipsView> {
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       ref.read(payslipStateNotifierProvider.notifier).fetchPayslipsByDate();
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final payslipState = ref.watch(payslipStateNotifierProvider);
//     final isLoading = payslipState.payslipsByDateStatus.isLoading;
//     final hasError = payslipState.payslipsByDateStatus.isError;
//     final payslips = payslipState.payslipsByDate;
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//     return Scaffold(
//       floatingActionButton: FloatingActionButton(
//         backgroundColor: colorScheme.primary,
//         onPressed: () {
//           Navigator.of(context)
//               .push(
//                 MaterialPageRoute(builder: (_) => const SendPayslipScreen()),
//               )
//               .then((_) {
//                 // Refresh locations when returning from create page
//                 // ref.read(locationNotifierProvider.notifier).fetchAllLocations();
//               });
//         },
//         child: const Icon(Icons.add, color: Colors.white),
//       ),
//       appBar: AppBar(
//         title: const Text(
//           'Staff Payslips',
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         backgroundColor: MelColors.primaryColor,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.white),
//           onPressed: () => Navigator.of(context).pop(),
//         ),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.calendar_month, color: Colors.white),
//             onPressed: () => _selectMonthYear(context),
//             tooltip: 'Select Month and Year',
//           ),
//         ],
//       ),
//       body: Column(
//         children: [
//           Expanded(
//             child: RefreshIndicator(
//               onRefresh: () async {
//                 await ref
//                     .read(payslipStateNotifierProvider.notifier)
//                     .fetchPayslipsByDate();
//               },
//               child:
//                   isLoading
//                       ? Center(
//                         child: SpinKitCircle(
//                           color: MelColors.primaryColor,
//                           size: 50,
//                         ),
//                       )
//                       : hasError
//                       ? _buildErrorView(
//                         payslipState.payslipsByDateFailure?.message ??
//                             'Failed to load payslips',
//                       )
//                       : payslips.isEmpty
//                       ? _buildEmptyView()
//                       : _buildPayslipList(payslips),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> _selectMonthYear(BuildContext context) async {
//     final payslipNotifier = ref.read(payslipStateNotifierProvider.notifier);
//     final payslipState = ref.read(payslipStateNotifierProvider);

//     final result = await showDialog<Map<String, int>>(
//       context: context,
//       builder: (BuildContext context) {
//         return MonthYearPickerDialog(
//           initialYear: payslipState.year,
//           initialMonth: payslipState.month,
//         );
//       },
//     );

//     if (result != null) {
//       payslipNotifier.setMonthYear(result['month']!, result['year']!);
//       payslipNotifier.fetchPayslipsByDate();
//     }
//   }

//   Widget _buildErrorView(String errorMessage) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const Icon(Icons.error_outline, color: Colors.red, size: 60),
//           const SizedBox(height: 16),
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 24),
//             child: Text(
//               errorMessage,
//               style: const TextStyle(color: Colors.red),
//               textAlign: TextAlign.center,
//             ),
//           ),
//           const SizedBox(height: 24),
//           ElevatedButton(
//             onPressed: () {
//               ref
//                   .read(payslipStateNotifierProvider.notifier)
//                   .fetchPayslipsByDate();
//             },
//             child: const Text('Retry'),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEmptyView() {
//     final selectedMonth = ref.read(payslipStateNotifierProvider).month;
//     final selectedYear = ref.read(payslipStateNotifierProvider).year;
//     final selectedDate = DateTime(selectedYear, selectedMonth);
//     final formattedDate = DateFormat('MMMM yyyy').format(selectedDate);

//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Icons.receipt_long, size: 80, color: Colors.grey[400]),
//           const SizedBox(height: 16),
//           Text(
//             'No payslips available',
//             style: TextStyle(
//               fontSize: 18,
//               fontWeight: FontWeight.w500,
//               color: Colors.grey[600],
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'No payslips found for $formattedDate',
//             style: TextStyle(fontSize: 14, color: Colors.grey[500]),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPayslipList(List payslips) {
//     return ListView.builder(
//       physics: const AlwaysScrollableScrollPhysics(),
//       padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
//       itemCount: payslips.length,
//       itemBuilder: (context, index) {
//         final payslip = payslips[index];
//         return PayslipCard(payslip: payslip, onTap: _openDocument);
//       },
//     );
//   }

//   Future<void> _openDocument(String url) async {
//     final Uri uri = Uri.parse(url);
//     try {
//       if (await canLaunchUrl(uri)) {
//         await launchUrl(uri, mode: LaunchMode.externalApplication);
//       } else {
//         _showErrorSnackbar('Could not open the document');
//       }
//     } catch (e) {
//       _showErrorSnackbar('Error: ${e.toString()}');
//     }
//   }

//   void _showErrorSnackbar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text(message), backgroundColor: Colors.red),
//     );
//   }
// }

// class PayslipCard extends StatelessWidget {
//   final Items payslip;
//   final Function(String)? onTap;

//   const PayslipCard({super.key, required this.payslip, this.onTap});

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     final hasDocument = payslip.file != null && payslip.file!.isNotEmpty;
//     final String fullUrl =
//         hasDocument ? "${AppEndpoints.baseUrl}${payslip.file}" : '';

//     // Format date for display
//     String formattedDate = 'N/A';
//     if (payslip.createdAt != null && payslip.createdAt!.isNotEmpty) {
//       try {
//         final date = DateTime.parse(payslip.createdAt!);
//         formattedDate = DateFormat('dd MMM yyyy').format(date);
//       } catch (e) {
//         formattedDate = payslip.createdAt!;
//       }
//     }

//     final cardContent = Container(
//       margin: const EdgeInsets.only(bottom: 16),
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Color(0xFFA9EBF4),
//         borderRadius: BorderRadius.circular(10),
//         boxShadow: [
//           BoxShadow(
//             color: colorScheme.shadow.withValues(alpha: 0.1),
//             spreadRadius: 0,
//             blurRadius: 4,
//             offset: const Offset(0, 2),
//           ),
//           BoxShadow(
//             color: colorScheme.shadow.withValues(alpha: 0.05),
//             spreadRadius: 0,
//             blurRadius: 2,
//             offset: const Offset(0, -2),
//           ),
//         ],
//       ),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           // Staff name and date on the left
//           Expanded(
//             child: Row(
//               children: [
//                 Icon(
//                   Icons.receipt_long,
//                   color: MelColors.primaryColor,
//                   size: 24,
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Text(
//                         payslip.fullName ?? 'Staff Member',
//                         style: theme.textTheme.titleMedium?.copyWith(
//                           fontSize: 18,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                       const SizedBox(height: 4),
//                       Text(
//                         formattedDate,
//                         style: theme.textTheme.bodySmall?.copyWith(
//                           color: Colors.grey[600],
//                           fontSize: 14,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           // Document download button on the right
//           if (hasDocument)
//             InkWell(
//               onTap: () => onTap?.call(fullUrl),
//               child: Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 12,
//                   vertical: 8,
//                 ),
//                 decoration: BoxDecoration(
//                   border: Border.all(color: MelColors.primaryColor),
//                   borderRadius: BorderRadius.circular(6),
//                 ),
//                 child: Icon(
//                   Icons.file_open_rounded,
//                   size: 20,
//                   color: MelColors.primaryColor,
//                 ),
//               ),
//             )
//           else
//             Icon(Icons.close_outlined, size: 20, color: Colors.grey),
//         ],
//       ),
//     );

//     return cardContent;
//   }
// }

// class MonthYearPickerDialog extends StatefulWidget {
//   final int initialYear;
//   final int initialMonth;

//   const MonthYearPickerDialog({
//     super.key,
//     required this.initialYear,
//     required this.initialMonth,
//   });

//   @override
//   State<MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
// }

// class _MonthYearPickerDialogState extends State<MonthYearPickerDialog> {
//   late int selectedYear;
//   late int selectedMonth;

//   final List<String> months = [
//     'January',
//     'February',
//     'March',
//     'April',
//     'May',
//     'June',
//     'July',
//     'August',
//     'September',
//     'October',
//     'November',
//     'December',
//   ];

//   @override
//   void initState() {
//     super.initState();
//     selectedYear = widget.initialYear;
//     selectedMonth = widget.initialMonth;
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);

//     return Dialog(
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(24),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text(
//               'Select Month and Year',
//               style: theme.textTheme.titleLarge?.copyWith(
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//             const SizedBox(height: 24),
//             // Month Picker
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Month',
//                   style: theme.textTheme.bodySmall?.copyWith(
//                     fontWeight: FontWeight.w600,
//                     color: Colors.grey[700],
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 SizedBox(
//                   height: 150,
//                   child: GridView.count(
//                     physics: NeverScrollableScrollPhysics(),
//                     crossAxisCount: 4,
//                     childAspectRatio: 1.5,
//                     children: List.generate(12, (index) {
//                       final month = index + 1;
//                       final isSelected = month == selectedMonth;
//                       return GestureDetector(
//                         onTap: () {
//                           setState(() {
//                             selectedMonth = month;
//                           });
//                         },
//                         child: Container(
//                           margin: const EdgeInsets.all(4),
//                           decoration: BoxDecoration(
//                             color:
//                                 isSelected
//                                     ? MelColors.primaryColor
//                                     : Colors.grey[200],
//                             borderRadius: BorderRadius.circular(8),
//                             border: Border.all(
//                               color:
//                                   isSelected
//                                       ? MelColors.primaryColor
//                                       : Colors.transparent,
//                             ),
//                           ),
//                           child: Center(
//                             child: Text(
//                               months[index].substring(0, 3),
//                               style: TextStyle(
//                                 fontWeight: FontWeight.w600,
//                                 color: isSelected ? Colors.white : Colors.black,
//                               ),
//                             ),
//                           ),
//                         ),
//                       );
//                     }),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 24),
//             // Year Picker
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   'Year',
//                   style: theme.textTheme.bodySmall?.copyWith(
//                     fontWeight: FontWeight.w600,
//                     color: Colors.grey[700],
//                   ),
//                 ),
//                 const SizedBox(height: 8),
//                 SizedBox(
//                   height: 150,
//                   child: GridView.count(
//                     physics: NeverScrollableScrollPhysics(),
//                     crossAxisCount: 4,
//                     childAspectRatio: 1.5,
//                     children: List.generate(11, (index) {
//                       final year = 2020 + index;
//                       final isSelected = year == selectedYear;
//                       return GestureDetector(
//                         onTap: () {
//                           setState(() {
//                             selectedYear = year;
//                           });
//                         },
//                         child: Container(
//                           margin: const EdgeInsets.all(4),
//                           decoration: BoxDecoration(
//                             color:
//                                 isSelected
//                                     ? MelColors.primaryColor
//                                     : Colors.grey[200],
//                             borderRadius: BorderRadius.circular(8),
//                             border: Border.all(
//                               color:
//                                   isSelected
//                                       ? MelColors.primaryColor
//                                       : Colors.transparent,
//                             ),
//                           ),
//                           child: Center(
//                             child: Text(
//                               year.toString(),
//                               style: TextStyle(
//                                 fontWeight: FontWeight.w600,
//                                 color: isSelected ? Colors.white : Colors.black,
//                               ),
//                             ),
//                           ),
//                         ),
//                       );
//                     }),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 24),
//             // Action Buttons
//             Row(
//               mainAxisAlignment: MainAxisAlignment.end,
//               children: [
//                 TextButton(
//                   onPressed: () => Navigator.pop(context),
//                   child: const Text('Cancel'),
//                 ),
//                 const SizedBox(width: 8),
//                 TextButton(
//                   onPressed: () {
//                     Navigator.pop(context, {
//                       'month': selectedMonth,
//                       'year': selectedYear,
//                     });
//                   },
//                   child: const Text('OK'),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
