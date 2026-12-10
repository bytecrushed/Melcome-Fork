import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/models/place.dart';
import 'package:melcombe/src/view/location/location_notifier.dart';
import 'package:oktoast/oktoast.dart';
import 'package:responsive_builder/responsive_builder.dart';

class CreateLocationScreen extends ConsumerStatefulWidget {
  /// When non-null, the screen operates in edit mode.
  final PlaceModel? editingPlace;

  const CreateLocationScreen({super.key, this.editingPlace});

  @override
  ConsumerState<CreateLocationScreen> createState() =>
      CreateLocationScreenState();
}

class CreateLocationScreenState extends ConsumerState<CreateLocationScreen> {
  final TextEditingController placeNameController = TextEditingController();
  final TextEditingController postcodeController = TextEditingController();
  final TextEditingController companyController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  bool get _isEditMode => widget.editingPlace != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final place = widget.editingPlace!;
      placeNameController.text = place.placeName ?? '';
      postcodeController.text = place.postcode ?? '';
      companyController.text = place.company ?? '';
      addressController.text = place.address ?? '';
    }
  }

  @override
  void dispose() {
    placeNameController.dispose();
    postcodeController.dispose();
    companyController.dispose();
    addressController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source, WidgetRef ref) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        ref.read(locationNotifierProvider.notifier).setPicture(pickedFile.path);
      }
    } catch (e) {
      showToast(
        'Failed to pick image: $e',
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        textStyle: const TextStyle(color: Colors.white),
      );
    }
  }

  void _showImagePickerOptions(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Choose Picture Source',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(IconsaxPlusBold.camera),
                  title: const Text('Camera'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera, ref);
                  },
                ),
                ListTile(
                  leading: const Icon(IconsaxPlusBold.gallery),
                  title: const Text('Gallery'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery, ref);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final createShiftNotifier = ref.watch(locationNotifierProvider);

    ref.listen(locationNotifierProvider, (previous, next) {
      if (previous?.createLocationStatus.isSuccess != true &&
          next.createLocationStatus.isSuccess) {
        showToast(
          'Place created successfully',
          position: ToastPosition.bottom,
          backgroundColor: colorScheme.primary,
          textStyle: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onPrimary,
          ),
        );
        Navigator.of(context).pop();
      } else if (previous?.createLocationStatus.isLoading == true &&
          next.createLocationStatus.isError) {
        showToast(
          next.createFailure?.message ?? 'Failed to create place',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
        );
      } else if (previous?.editLocationStatus.isSuccess != true &&
          next.editLocationStatus.isSuccess) {
        showToast(
          'Location updated successfully',
          position: ToastPosition.bottom,
          backgroundColor: colorScheme.primary,
          textStyle: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onPrimary,
          ),
        );
        // Pop edit screen and detail page, back to location list
        Navigator.of(context)
          ..pop()
          ..pop();
      } else if (previous?.editLocationStatus.isLoading == true &&
          next.editLocationStatus.isError) {
        showToast(
          next.editFailure?.message ?? 'Failed to update location',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
        );
      } else if (previous?.postCodeStatus.isLoading == true &&
          next.postCodeStatus.isError) {
        showToast(
          next.postCodeFailure?.message ?? 'Failed to create place',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
        );
      }
    });

    return PopScope(
      canPop:
          !createShiftNotifier.createLocationStatus.isLoading &&
          !createShiftNotifier.editLocationStatus.isLoading &&
          !createShiftNotifier.postCodeStatus.isLoading,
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
                    icon: Icon(IconsaxPlusLinear.arrow_left),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeaderText(
                    _isEditMode ? "Edit Location" : "Add Location",
                    fontSize: 24,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: ScreenTypeLayout.builder(
                  mobile: (context) => buildForm(context, ref),
                  tablet:
                      (context) => Center(
                        child: SizedBox(
                          width: 600,
                          child: buildForm(context, ref),
                        ),
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildForm(BuildContext context, WidgetRef ref) {
    final createShiftNotifier = ref.watch(locationNotifierProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BodyText("Image of Place", color: Color(0xff475569)),
          SizedBox(height: 4),
          Center(
            child: Stack(
              children: [
                GestureDetector(
                  onTap: () => _showImagePickerOptions(context, ref),
                  child: Container(
                    width: double.infinity,
                    height: 140,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      // color: colorScheme.primary.withValues(alpha: 0.1),
                      border: Border.all(color: MelColors.text1Color, width: 1),
                    ),
                    child:
                        createShiftNotifier.picture != null
                            ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(createShiftNotifier.picture!),
                                fit: BoxFit.cover,
                                width: 120,
                                height: 120,
                              ),
                            )
                            : Icon(
                              IconsaxPlusLinear.gallery_add,
                              size: 32,
                              color: MelColors.text1Color,
                            ),
                  ),
                ),
                // Optional Badge
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Text(
                      'Optional',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                // Remove button if picture is selected
                if (createShiftNotifier.picture != null)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () {
                        ref
                            .read(locationNotifierProvider.notifier)
                            .setPicture(null);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Place Name",
            hintText: "Enter place name",
            controller: placeNameController,
            prefixIcon: Icon(
              IconsaxPlusLinear.building,
              color: MelColors.text1Color,
              size: 20,
            ),
            onChanged: (value) {
              ref.read(locationNotifierProvider.notifier).setPlaceName(value);
            },
          ),
          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Address",
            hintText: "Enter address",
            controller: addressController,
            prefixIcon: Icon(
              IconsaxPlusLinear.location,
              color: MelColors.text1Color,
              size: 20,
            ),
            onChanged: (value) {
              ref.read(locationNotifierProvider.notifier).setAddress(value);
            },
          ),
          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Postcode",
            hintText: "Enter postcode",
            controller: postcodeController,
            prefixIcon: Icon(
              IconsaxPlusLinear.map,
              color: MelColors.text1Color,
              size: 20,
            ),
            onChanged: (value) {
              ref.read(locationNotifierProvider.notifier).setPostCode(value);
            },
          ),
          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Company",
            hintText: "Enter company name",
            controller: companyController,
            prefixIcon: Icon(
              IconsaxPlusLinear.buildings,
              color: MelColors.text1Color,
              size: 20,
            ),
            onChanged: (value) {
              ref.read(locationNotifierProvider.notifier).setCompany(value);
            },
          ),

          const SizedBox(height: 24),

          MelButton(
            text: _isEditMode ? 'Save Changes' : 'Add Location',
            onTap: () {
              ref
                  .read(locationNotifierProvider.notifier)
                  .getLongLatFromPostCode();
            },
            isLoading:
                createShiftNotifier.createLocationStatus.isLoading ||
                createShiftNotifier.editLocationStatus.isLoading ||
                createShiftNotifier.postCodeStatus.isLoading,
          ),
        ],
      ),
    );
  }
}
