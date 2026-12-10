import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/place.dart';
import 'package:melcombe/src/view/location/create_location.dart';
import 'package:melcombe/src/view/location/location_notifier.dart';
import 'package:melcombe/src/view/widgets/confirmation_dialog.dart';
import 'package:melcombe/src/view/widgets/network_image.dart';
import 'package:oktoast/oktoast.dart';

class LocationDetailPage extends ConsumerStatefulWidget {
  final PlaceModel place;

  const LocationDetailPage({super.key, required this.place});

  @override
  ConsumerState<LocationDetailPage> createState() => _LocationDetailPageState();
}

class _LocationDetailPageState extends ConsumerState<LocationDetailPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locationState = ref.watch(locationNotifierProvider);

    return PopScope(
      canPop: !locationState.deleteLocationStatus.isLoading,
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(IconsaxPlusLinear.arrow_left),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: HeaderText('Location Details', fontSize: 24),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Location image
                    if (widget.place.picture != null &&
                        widget.place.picture!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AppCacheImage(
                          imageUrl: widget.place.picture!,
                          height: 200,
                          width: double.infinity,
                          borderRadius: 12,
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        height: 160,
                        decoration: BoxDecoration(
                          color: MelColors.primaryColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: MelColors.text1Color.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          IconsaxPlusLinear.buildings,
                          size: 56,
                          color: MelColors.primaryColor.withValues(alpha: 0.4),
                        ),
                      ),

                    const SizedBox(height: 20),

                    // Place name
                    HeaderText(widget.place.placeName ?? 'N/A', fontSize: 22),
                    const SizedBox(height: 4),

                    Row(
                      children: [
                        Icon(
                          IconsaxPlusLinear.building,
                          size: 16,
                          color: MelColors.text1Color,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: BodyText(
                            widget.place.company ?? 'N/A',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Details card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: MelColors.text1Color.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _InfoRow(
                            icon: IconsaxPlusLinear.location,
                            label: 'Address',
                            value: widget.place.address ?? 'N/A',
                          ),
                          const SizedBox(height: 16),
                          _InfoRow(
                            icon: IconsaxPlusLinear.map,
                            label: 'Postcode',
                            value: widget.place.postcode ?? 'N/A',
                          ),
                          // const SizedBox(height: 16),
                          // _InfoRow(
                          //   icon: IconsaxPlusLinear.global,
                          //   label: 'Coordinates',
                          //   value:
                          //       (widget.place.latitude != null &&
                          //               widget.place.longitude != null)
                          //           ? '${widget.place.latitude!.toStringAsFixed(5)}, ${widget.place.longitude!.toStringAsFixed(5)}'
                          //           : 'N/A',
                          // ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Edit button
                    SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openEditScreen(context),
                        icon: const Icon(IconsaxPlusBold.edit_2, size: 18),
                        label: const Text('Edit Location'),
                        style: FilledButton.styleFrom(
                          backgroundColor: MelColors.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Delete button
                    SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                            locationState.deleteLocationStatus.isLoading
                                ? null
                                : () => _handleDelete(context),
                        icon:
                            locationState.deleteLocationStatus.isLoading
                                ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.red,
                                  ),
                                )
                                : const Icon(
                                  IconsaxPlusBold.trash,
                                  size: 18,
                                  color: Colors.red,
                                ),
                        label: Text(
                          locationState.deleteLocationStatus.isLoading
                              ? 'Deleting...'
                              : 'Delete Location',
                          style: const TextStyle(color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditScreen(BuildContext context) {
    ref.read(locationNotifierProvider.notifier).prepareForEdit(widget.place);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateLocationScreen(editingPlace: widget.place),
      ),
    );
  }

  Future<void> _handleDelete(BuildContext context) async {
    if (widget.place.id == null) {
      showToast(
        'Cannot delete: location ID is missing',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        textStyle: const TextStyle(color: Colors.white),
      );
      return;
    }

    await showConfirmationDialog(
      context: context,
      title: 'Delete Location',
      message:
          'Are you sure you want to delete "${widget.place.placeName ?? 'this location'}"? This action cannot be undone.',
      confirmButtonText: 'Delete',
      type: ConfirmationDialogType.destructive,
      onConfirm: () async {
        await ref
            .read(locationNotifierProvider.notifier)
            .deleteLocation(widget.place.id!);
      },
    );

    if (!mounted) return;

    final notifierState = ref.read(locationNotifierProvider);
    if (notifierState.deleteLocationStatus.isSuccess) {
      showToast(
        'Location deleted successfully',
        position: ToastPosition.bottom,
        backgroundColor: Colors.green,
        textStyle: const TextStyle(color: Colors.white),
      );
      Navigator.of(context).pop();
    } else if (notifierState.deleteLocationStatus.isError) {
      showToast(
        notifierState.deleteFailure?.message ?? 'Failed to delete location',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        textStyle: const TextStyle(color: Colors.white),
      );
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: MelColors.primaryColor),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BodyText(label, fontSize: 11, color: MelColors.text1Color),
              const SizedBox(height: 2),
              BodyText(value, fontSize: 14, fontWeight: FontWeight.w600),
            ],
          ),
        ),
      ],
    );
  }
}
