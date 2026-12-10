// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:melcombe/constants/icons.dart';
// import 'package:melcombe/src/models/place.dart';
// import 'package:melcombe/src/view/location/location_notifier.dart';
// import 'package:melcombe/src/view/location/location_view.dart';
// import 'package:melcombe/src/view/shift/create_shift/create_shift.dart';
// import 'package:melcombe/widgets/image.dart';

// class PlaceToCreateShiftScreen extends ConsumerStatefulWidget {
//   const PlaceToCreateShiftScreen({super.key});

//   @override
//   ConsumerState<PlaceToCreateShiftScreen> createState() =>
//       _PlaceToCreateShiftScreenState();
// }

// class _PlaceToCreateShiftScreenState
//     extends ConsumerState<PlaceToCreateShiftScreen> {
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if (ref.read(locationNotifierProvider).locationsStatus.isInitial ||
//           ref.read(locationNotifierProvider).locationsStatus.isError ||
//           ref.read(locationNotifierProvider).locations.isEmpty) {
//         ref.read(locationNotifierProvider.notifier).fetchAllLocations();
//       }
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final locationState = ref.watch(locationNotifierProvider);
//     final theme = Theme.of(context);
//     final colorScheme = theme.colorScheme;

//     return Scaffold(
//       appBar: AppBar(
//         title: const Text(
//           "Select Location",
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: 20,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         centerTitle: true,
//         backgroundColor: colorScheme.primary,
//         leading: IconButton(
//           icon: AppImage(AppIcons.back),
//           onPressed: () => Navigator.of(context).pop(),
//         ),
//       ),
//       body: _buildBody(locationState, theme),
//     );
//   }

//   Widget _buildBody(LocationState locationState, ThemeData theme) {
//     if (locationState.locationsStatus.isLoading) {
//       return const Center(child: CircularProgressIndicator());
//     }

//     if (locationState.locationsStatus.isError) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.error_outline, color: theme.colorScheme.error, size: 48),
//             const SizedBox(height: 16),
//             Text(
//               locationState.failure?.message ?? 'An error occurred',
//               style: theme.textTheme.bodyLarge?.copyWith(
//                 color: theme.colorScheme.error,
//               ),
//             ),
//             const SizedBox(height: 24),
//             ElevatedButton(
//               onPressed: () {
//                 ref.read(locationNotifierProvider.notifier).fetchAllLocations();
//               },
//               child: const Text('Retry'),
//             ),
//           ],
//         ),
//       );
//     }

//     if (locationState.locations.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.location_off,
//               color: theme.colorScheme.onSurfaceVariant,
//               size: 64,
//             ),
//             const SizedBox(height: 16),
//             Text('No locations found', style: theme.textTheme.titleLarge),
//             const SizedBox(height: 8),
//             Text(
//               'Add locations before creating shifts',
//               style: theme.textTheme.bodyMedium?.copyWith(
//                 color: theme.colorScheme.onSurfaceVariant,
//               ),
//             ),
//           ],
//         ),
//       );
//     }

//     return RefreshIndicator.adaptive(
//       onRefresh: () async {
//         await ref.read(locationNotifierProvider.notifier).fetchAllLocations();
//       },
//       child: ListView.builder(
//         padding: const EdgeInsets.all(16),
//         itemCount: locationState.locations.length,
//         itemBuilder: (context, index) {
//           final location = locationState.locations[index];
//           return GestureDetector(
//             onTap: () => _navigateToCreateShift(location),
//             child: PlaceCard(place: location),
//           );
//         },
//       ),
//     );
//   }

//   void _navigateToCreateShift(PlaceModel place) {
//     Navigator.of(context).push(
//       MaterialPageRoute(
//         builder: (_) => CreateShiftScreen(selectedPlace: place),
//       ),
//     );
//   }
// }

// // class SelectablePlaceCard extends StatelessWidget {
// //   final PlaceModel place;
// //   final VoidCallback onTap;

// //   const SelectablePlaceCard({
// //     super.key,
// //     required this.place,
// //     required this.onTap,
// //   });

// //   @override
// //   Widget build(BuildContext context) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;

// //     return GestureDetector(
// //       onTap: onTap,
// //       child: Container(
// //         margin: const EdgeInsets.only(bottom: 16),
// //         decoration: BoxDecoration(
// //           color: colorScheme.surface,
// //           borderRadius: BorderRadius.circular(16),
// //           boxShadow: [
// //             BoxShadow(
// //               color: colorScheme.shadow.withValues(alpha: 0.1),
// //               spreadRadius: 0,
// //               blurRadius: 4,
// //               offset: const Offset(0, 2),
// //             ),
// //             BoxShadow(
// //               color: colorScheme.shadow.withValues(alpha: 0.05),
// //               spreadRadius: 0,
// //               blurRadius: 2,
// //               offset: const Offset(0, -2),
// //             ),
// //           ],
// //         ),
// //         child: Column(
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             // Header Section - Place Name
// //             Container(
// //               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
// //               decoration: BoxDecoration(
// //                 color: colorScheme.primaryContainer.withValues(alpha: 0.3),
// //                 borderRadius: const BorderRadius.only(
// //                   topLeft: Radius.circular(16),
// //                   topRight: Radius.circular(16),
// //                 ),
// //               ),
// //               child: Row(
// //                 children: [
// //                   Icon(Icons.location_on, color: colorScheme.primary),
// //                   const SizedBox(width: 8),
// //                   Expanded(
// //                     child: Text(
// //                       place.placeName ?? 'Unknown Location',
// //                       style: theme.textTheme.titleMedium?.copyWith(
// //                         fontWeight: FontWeight.bold,
// //                         color: colorScheme.onPrimaryContainer,
// //                       ),
// //                     ),
// //                   ),
// //                 ],
// //               ),
// //             ),

// //             // Content Section
// //             Padding(
// //               padding: const EdgeInsets.all(16),
// //               child: Column(
// //                 crossAxisAlignment: CrossAxisAlignment.start,
// //                 children: [
// //                   _buildInfoRow(
// //                     context,
// //                     'Company',
// //                     place.company ?? 'N/A',
// //                     Icons.business,
// //                   ),
// //                   const SizedBox(height: 12),
// //                   _buildInfoRow(
// //                     context,
// //                     'Postcode',
// //                     place.postcode ?? 'N/A',
// //                     Icons.local_post_office,
// //                   ),
// //                 ],
// //               ),
// //             ),

// //             // Call to action
// //             Padding(
// //               padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
// //               child: Row(
// //                 mainAxisAlignment: MainAxisAlignment.end,
// //                 children: [
// //                   Text(
// //                     'Tap to create shift here',
// //                     style: theme.textTheme.labelMedium?.copyWith(
// //                       color: colorScheme.primary,
// //                       fontWeight: FontWeight.w500,
// //                     ),
// //                   ),
// //                   const SizedBox(width: 4),
// //                   Icon(
// //                     Icons.arrow_forward_ios,
// //                     size: 14,
// //                     color: colorScheme.primary,
// //                   ),
// //                 ],
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildInfoRow(
// //     BuildContext context,
// //     String label,
// //     String value,
// //     IconData icon,
// //   ) {
// //     final theme = Theme.of(context);
// //     final colorScheme = theme.colorScheme;

// //     return Row(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         Icon(icon, size: 18, color: colorScheme.primary.withValues(alpha: 0.7)),
// //         const SizedBox(width: 8),
// //         Column(
// //           crossAxisAlignment: CrossAxisAlignment.start,
// //           children: [
// //             Text(
// //               label,
// //               style: theme.textTheme.bodySmall?.copyWith(
// //                 color: colorScheme.onSurfaceVariant,
// //               ),
// //             ),
// //             Text(
// //               value,
// //               style: theme.textTheme.bodyMedium?.copyWith(
// //                 fontWeight: FontWeight.w500,
// //               ),
// //             ),
// //           ],
// //         ),
// //       ],
// //     );
// //   }
// // }
