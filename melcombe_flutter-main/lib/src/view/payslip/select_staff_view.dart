// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_spinkit/flutter_spinkit.dart';
// import 'package:iconsax_plus/iconsax_plus.dart';
// import 'package:melcombe/constants/mel_colors.dart';
// import 'package:melcombe/src/models/staff.dart';
// import 'package:melcombe/src/view/payslip/payslip_notifier.dart';
// import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
// import 'package:melcombe/src/view/staff/staff/staff_state.dart';
// import 'package:melcombe/src/view/widgets/user_avatar.dart';

// class SelectStaffScreen extends ConsumerStatefulWidget {
//   const SelectStaffScreen({super.key});

//   @override
//   ConsumerState<SelectStaffScreen> createState() => SelectStaffScreenState();
// }

// class SelectStaffScreenState extends ConsumerState<SelectStaffScreen> {
//   final ScrollController _scrollController = ScrollController();
//   final TextEditingController _searchController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _scrollController.addListener(_onScroll);
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       // Clear any previous search results
//       ref.read(staffNotifierProvider.notifier).searchStaff('');
//     });
//   }

//   @override
//   void dispose() {
//     _scrollController.removeListener(_onScroll);
//     _scrollController.dispose();
//     _searchController.dispose();
//     super.dispose();
//   }

//   void _onScroll() {
//     // Only trigger pagination for the default list, not when searching
//     if (_searchController.text.isEmpty) {
//       if (_scrollController.position.pixels >=
//           _scrollController.position.maxScrollExtent - 200) {
//         ref.read(staffNotifierProvider.notifier).loadMoreStaff();
//       }
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;
//     final staffState = ref.watch(staffNotifierProvider);

//     // Determine which list to show based on search status
//     final isSearching = _searchController.text.isNotEmpty;
//     final List<StaffModel> currentList =
//         isSearching ? staffState.searchResults : staffState.allStaff;

//     return Scaffold(
//       backgroundColor: colorScheme.surfaceContainer,
//       appBar: AppBar(
//         title: Text(
//           'Select Staff',
//           style: theme.textTheme.titleLarge?.copyWith(
//             color: colorScheme.onPrimary,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//         backgroundColor: colorScheme.primary,
//         foregroundColor: colorScheme.onPrimary,
//         elevation: 0,
//         leading: IconButton(
//           icon: Icon(
//             IconsaxPlusLinear.arrow_left,
//             color: colorScheme.onPrimary,
//           ),
//           onPressed: () => Navigator.of(context).pop(),
//         ),
//       ),

//       body: SafeArea(
//         child: Column(
//           children: [
//             // Search Bar
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               child: TextField(
//                 controller: _searchController,
//                 onTapOutside: (_) {
//                   FocusManager.instance.primaryFocus?.unfocus();
//                 },
//                 decoration: InputDecoration(
//                   hintText: 'Search staff by name...',
//                   hintStyle: TextStyle(color: Colors.grey.shade600),
//                   prefixIcon: const Icon(
//                     IconsaxPlusLinear.search_normal,
//                     color: Colors.grey,
//                   ),
//                   suffixIcon:
//                       isSearching
//                           ? IconButton(
//                             icon: const Icon(Icons.close),
//                             onPressed: () {
//                               _searchController.clear();
//                               // Clear search results in notifier
//                               ref
//                                   .read(staffNotifierProvider.notifier)
//                                   .searchStaff('');
//                               setState(() {}); // Rebuild to switch lists
//                             },
//                           )
//                           : null,
//                   filled: true,
//                   fillColor: Colors.grey.shade200,
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(12),
//                     borderSide: BorderSide.none,
//                   ),
//                   contentPadding: const EdgeInsets.symmetric(vertical: 0),
//                 ),
//                 onChanged: (val) {
//                   setState(() {}); // Rebuild to toggle list view
//                   ref.read(staffNotifierProvider.notifier).searchStaff(val);
//                 },
//               ),
//             ),

//             const SizedBox(height: 8),

//             // Staff List
//             Expanded(
//               child: _buildStaffList(
//                 staffState,
//                 theme,
//                 colorScheme,
//                 currentList,
//                 isSearching,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Widget _buildStaffList(
//     StaffState staffState,
//     ThemeData theme,
//     ColorScheme colorScheme,
//     List<StaffModel> currentList,
//     bool isSearching,
//   ) {
//     // 1. Loading State
//     // If searching, check search status. If default, check unassigned status.
//     final isLoading =
//         isSearching
//             ? staffState.searchStatus.isLoading
//             : (staffState.allStaffStatus.isLoading && currentList.isEmpty);

//     if (isLoading) {
//       return Center(
//         child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
//       );
//     }

//     // 2. Error State (Check failure based on mode)
//     final hasError =
//         isSearching
//             ? staffState.searchStatus.isError
//             : staffState.allStaffStatus.isError;
//     if (hasError && currentList.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               IconsaxPlusBold.info_circle,
//               size: 64,
//               color: colorScheme.error,
//             ),
//             const SizedBox(height: 16),
//             Text(
//               'Failed to load staff',
//               style: theme.textTheme.titleLarge?.copyWith(
//                 color: colorScheme.error,
//                 fontWeight: FontWeight.w600,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               staffState.error?.message ?? 'Failed to load staff',
//               style: theme.textTheme.bodyMedium?.copyWith(
//                 color: colorScheme.onSurfaceVariant,
//               ),
//             ),
//             const SizedBox(height: 24),
//             FilledButton.icon(
//               onPressed: () {
//                 if (isSearching) {
//                   ref
//                       .read(staffNotifierProvider.notifier)
//                       .searchStaff(_searchController.text);
//                 } else {
//                   ref.read(staffNotifierProvider.notifier).fetchAllStaff();
//                 }
//               },
//               icon: const Icon(IconsaxPlusLinear.refresh),
//               label: const Text('Retry'),
//             ),
//           ],
//         ),
//       );
//     }

//     // 3. Empty State
//     if (currentList.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               isSearching
//                   ? IconsaxPlusLinear.search_status
//                   : IconsaxPlusLinear.user_remove,
//               size: 48,
//               color: Colors.grey,
//             ),
//             const SizedBox(height: 16),
//             Text(
//               isSearching
//                   ? 'No staff found matching "${_searchController.text}"'
//                   : 'No staff available to assign.',
//               style: theme.textTheme.bodyMedium?.copyWith(
//                 color: colorScheme.onSurfaceVariant,
//               ),
//             ),
//           ],
//         ),
//       );
//     }

//     // 4. List View
//     return ListView.builder(
//       controller: _scrollController,
//       padding: const EdgeInsets.only(left: 16, right: 16, bottom: 100),
//       // Only show footer loader if NOT searching and has more data
//       itemCount:
//           currentList.length +
//           (!isSearching && staffState.hasMoreStaff ? 1 : 0),
//       itemBuilder: (context, index) {
//         // Loader at bottom for pagination (only for default list)
//         if (index == currentList.length) {
//           return Padding(
//             padding: const EdgeInsets.all(16.0),
//             child: Center(
//               child: CircularProgressIndicator(color: colorScheme.primary),
//             ),
//           );
//         }

//         final staff = currentList[index];

//         return SelectableStaffCard(staff: staff, onSelect: _onStaffSelected);
//       },
//     );
//   }

//   void _onStaffSelected(StaffModel staff) {
//     ref.read(payslipStateNotifierProvider.notifier).setSelectedStaff(staff);
//     Navigator.of(context).pop(staff.id);
//   }
// }

// class SelectableStaffCard extends StatelessWidget {
//   const SelectableStaffCard({
//     super.key,
//     required this.staff,
//     required this.onSelect,
//   });

//   final StaffModel staff;
//   final ValueChanged<StaffModel> onSelect;

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
//       decoration: BoxDecoration(
//         color: colorScheme.surface,
//         borderRadius: BorderRadius.circular(12),
//         border: Border.all(color: colorScheme.outline, width: 1),
//         boxShadow: [
//           BoxShadow(
//             color: colorScheme.shadow.withValues(alpha: 0.05),
//             blurRadius: 4,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Material(
//         color: Colors.transparent,
//         child: InkWell(
//           borderRadius: BorderRadius.circular(12),
//           onTap: () => onSelect(staff),
//           child: Padding(
//             padding: const EdgeInsets.all(16),
//             child: Row(
//               children: [
//                 // Profile Picture
//                 AppUserAvatar(
//                   userId: staff.id!,
//                   userName: staff.name,
//                   size: 50,
//                 ),

//                 const SizedBox(width: 16),

//                 // Staff Info
//                 Expanded(
//                   child: Text(
//                     staff.name == null || staff.name?.isEmpty == true
//                         ? 'Guard ${staff.id ?? 'N/A'}'
//                         : staff.name!,
//                     style: theme.textTheme.titleMedium?.copyWith(
//                       fontWeight: FontWeight.w600,
//                       color: colorScheme.onSurface,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
