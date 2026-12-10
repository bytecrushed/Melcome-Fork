// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_spinkit/flutter_spinkit.dart';
// import 'package:intl/intl.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:melcombe/constants/mel_colors.dart';
// import 'package:melcombe/src/models/paginated_payslip_model.dart';
// import 'package:melcombe/src/service/app_service/app_endpoints.dart';
// import 'package:melcombe/src/view/payslip/payslip_notifier.dart';
// import 'package:melcombe/src/view/login/login_notifier.dart';

// class MyPayslipsView extends ConsumerStatefulWidget {
//   const MyPayslipsView({super.key});

//   @override
//   ConsumerState<MyPayslipsView> createState() => _MyPayslipsViewState();
// }

// class _MyPayslipsViewState extends ConsumerState<MyPayslipsView> {
//   final ScrollController _scrollController = ScrollController();
//   bool _isLoadingMore = false;

//   @override
//   void initState() {
//     super.initState();

//     // Initial load
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _loadInitialData();
//     });

//     // Setup scroll listener for pagination
//     _scrollController.addListener(_scrollListener);
//   }

//   void _scrollListener() {
//     if (_scrollController.position.pixels >=
//         _scrollController.position.maxScrollExtent * 0.9) {
//       _loadMoreData();
//     }
//   }

//   Future<void> _loadInitialData() async {
//     final payslipNotifier = ref.read(payslipStateNotifierProvider.notifier);
//     await payslipNotifier.fetchMyPayslips(isRefresh: true);
//   }

//   Future<void> _loadMoreData() async {
//     final state = ref.read(payslipStateNotifierProvider);

//     // Don't load more if already loading or no more data
//     if (_isLoadingMore ||
//         state.myPayslipsStatus == AsyncStatus.loading ||
//         !state.hasMorePayslips) {
//       return;
//     }

//     setState(() {
//       _isLoadingMore = true;
//     });

//     try {
//       await ref.read(payslipStateNotifierProvider.notifier).fetchMyPayslips();
//     } finally {
//       if (mounted) {
//         setState(() {
//           _isLoadingMore = false;
//         });
//       }
//     }
//   }

//   Future<void> _refreshData() async {
//     await ref
//         .read(payslipStateNotifierProvider.notifier)
//         .fetchMyPayslips(isRefresh: true);
//   }

//   @override
//   void dispose() {
//     _scrollController.removeListener(_scrollListener);
//     _scrollController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     final payslipState = ref.watch(payslipStateNotifierProvider);

//     final isInitialLoading =
//         payslipState.myPayslipsStatus == AsyncStatus.loading &&
//         payslipState.myPayslipItems.isEmpty;

//     final hasError = payslipState.myPayslipsStatus == AsyncStatus.error;
//     final payslips = payslipState.myPayslipItems;

//     return Scaffold(

//       appBar: AppBar(
//         title: const Text(
//           'My Payslips',
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         backgroundColor: MelColors.primaryColor,
//         leading: IconButton(
//           icon: const Icon(Icons.arrow_back, color: Colors.white),
//           onPressed: () => Navigator.of(context).pop(),
//         ),
//       ),
//       body:
//           isInitialLoading
//               ? Center(
//                 child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
//               )
//               : hasError && payslips.isEmpty
//               ? _buildErrorView(
//                 payslipState.myPayslipsFailure?.message ??
//                     'Failed to load payslips',
//               )
//               : payslips.isEmpty
//               ? _buildEmptyView()
//               : RefreshIndicator(
//                 onRefresh: _refreshData,
//                 child: ListView.builder(
//                   controller: _scrollController,
//                   padding: const EdgeInsets.all(16),
//                   itemCount: payslips.length + (_isLoadingMore ? 1 : 0),
//                   itemBuilder: (context, index) {
//                     if (index == payslips.length) {
//                       // Loading indicator at the bottom
//                       return Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 16.0),
//                         child: Center(
//                           child: SpinKitThreeBounce(
//                             color: MelColors.primaryColor,
//                             size: 30,
//                           ),
//                         ),
//                       );
//                     }

//                     return _buildPayslipCard(payslips[index]);
//                   },
//                 ),
//               ),
//     );
//   }

//   Widget _buildErrorView(String errorMessage) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const Icon(Icons.error_outline, color: Colors.red, size: 60),
//           const SizedBox(height: 16),
//           Text(
//             errorMessage,
//             style: const TextStyle(color: Colors.red),
//             textAlign: TextAlign.center,
//           ),
//           const SizedBox(height: 24),
//           ElevatedButton(
//             onPressed: _loadInitialData,
//             child: const Text('Retry'),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildEmptyView() {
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
//             'When payslips are issued, they will appear here',
//             style: TextStyle(fontSize: 14, color: Colors.grey[500]),
//             textAlign: TextAlign.center,
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildPayslipCard(Items payslip) {
//     final hasDocument = payslip.file != null && payslip.file!.isNotEmpty;
//     final String fullUrl =
//         hasDocument ? "${AppEndpoints.baseUrl}${payslip.file}" : '';

//     // Format dates for display
//     String formattedStartDate = 'N/A';
//     String formattedEndDate = 'N/A';

//     if (payslip.fullName != null && payslip.fullName!.isNotEmpty) {
//       try {
//         final startDate = DateTime.parse(payslip.fullName!);
//         formattedStartDate = DateFormat('dd MMM yyyy').format(startDate);
//       } catch (e) {
//         formattedStartDate = payslip.fullName!;
//       }
//     }

//     if (payslip.createdAt != null && payslip.createdAt!.isNotEmpty) {
//       try {
//         final endDate = DateTime.parse(payslip.createdAt!);
//         formattedEndDate = DateFormat('dd MMM yyyy').format(endDate);
//       } catch (e) {
//         formattedEndDate = payslip.createdAt!;
//       }
//     }

//     return Card(
//       margin: const EdgeInsets.only(bottom: 16),
//       elevation: 2,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             decoration: BoxDecoration(
//               color: MelColors.primaryColor.withValues(alpha: 0.1),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(12),
//                 topRight: Radius.circular(12),
//               ),
//             ),
//             child: Row(
//               children: [
//                 const Icon(Icons.receipt, color: MelColors.primaryColor),
//                 const SizedBox(width: 8),
//                 Expanded(
//                   child: Text(
//                     'Payslip: $formattedStartDate - $formattedEndDate',
//                     style: const TextStyle(
//                       fontWeight: FontWeight.bold,
//                       fontSize: 16,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const Divider(height: 1),
//           Padding(
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 if (hasDocument)
//                   InkWell(
//                     onTap: () => _openDocument(fullUrl),
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 12,
//                         vertical: 8,
//                       ),
//                       decoration: BoxDecoration(
//                         border: Border.all(color: MelColors.primaryColor),
//                         borderRadius: BorderRadius.circular(6),
//                       ),
//                       child: Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Icon(
//                             Icons.file_present_rounded,
//                             size: 20,
//                             color: MelColors.primaryColor,
//                           ),
//                           const SizedBox(width: 8),
//                           const Text(
//                             'View Payslip',
//                             style: TextStyle(
//                               color: MelColors.primaryColor,
//                               fontWeight: FontWeight.w500,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                   )
//                 else
//                   const Text(
//                     'No document available',
//                     style: TextStyle(color: Colors.grey),
//                   ),
//               ],
//             ),
//           ),
//         ],
//       ),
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
