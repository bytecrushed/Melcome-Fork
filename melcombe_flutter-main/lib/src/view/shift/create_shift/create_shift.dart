import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/place.dart';
import 'package:melcombe/src/view/shift/assign_shift_to_staff/assign_shift_to_staff.dart';
import 'package:melcombe/src/view/shift/create_shift/create_shift_notifier.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:melcombe/src/view/widgets/network_image.dart';
import 'package:oktoast/oktoast.dart';
import 'package:responsive_builder/responsive_builder.dart';

class CreateShiftScreen extends ConsumerStatefulWidget {
  final PlaceModel? selectedPlace;

  const CreateShiftScreen({super.key, this.selectedPlace});

  @override
  ConsumerState<CreateShiftScreen> createState() => CreateShiftScreenState();
}

class CreateShiftScreenState extends ConsumerState<CreateShiftScreen> {
  DateTime selectedStartDate = DateTime.now();
  DateTime selectedEndDate = DateTime.now();
  TimeOfDay selectedStartTime = TimeOfDay(hour: 10, minute: 0);
  TimeOfDay selectedEndTime = TimeOfDay(hour: 17, minute: 0);

  final TextEditingController placeNameController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController postcodeController = TextEditingController();
  final TextEditingController companyController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // If a place is provided, prefill the fields
    if (widget.selectedPlace != null) {
      final place = widget.selectedPlace!;
      placeNameController.text = place.placeName ?? '';
      postcodeController.text = place.postcode ?? '';
      companyController.text = place.company ?? '';
      addressController.text = place.address ?? '';

      // Update the notifier with place details
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(createShiftNotifierProvider.notifier)
            .setPlaceName(place.placeName ?? '');
        ref
            .read(createShiftNotifierProvider.notifier)
            .setAddress(place.address ?? '');
        ref
            .read(createShiftNotifierProvider.notifier)
            .setPostCode(place.postcode ?? '');
        ref
            .read(createShiftNotifierProvider.notifier)
            .setCompany(place.company ?? '');

        ref
            .read(createShiftNotifierProvider.notifier)
            .setPicture(place.picture ?? '');

        // If lat/long are available, set them
        if (place.latitude != null && place.longitude != null) {
          ref
              .read(createShiftNotifierProvider.notifier)
              .setLatLong(place.latitude!, place.longitude!);
        }
      });
    }
  }

  @override
  void dispose() {
    placeNameController.dispose();
    addressController.dispose();
    postcodeController.dispose();
    companyController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final createShiftNotifier = ref.watch(createShiftNotifierProvider);

    ref.listen(createShiftNotifierProvider, (previous, next) {
      if (previous?.status.isSuccess != true && next.status.isSuccess) {
        showToast(
          'Shift created successfully',
          position: ToastPosition.bottom,
          backgroundColor: colorScheme.primary,
          textStyle: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onPrimary,
          ),
        );
        Navigator.of(context).pop();
        Navigator.of(context).pop();

        if (next.createdShift == null) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) {
              return StaffToAssignShiftScreen(
                shift: next.createdShift!,
                isCreating: true,
              );
            },
          ),
        );
      } else if (next.status.isError) {
        showToast(
          next.errorMessage?.message ?? 'Failed to create shift',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
        );
      }
    });

    return PopScope(
      canPop:
          !createShiftNotifier.status.isLoading &&
          !createShiftNotifier.postCodeStatus.isLoading,
      child: Scaffold(
        backgroundColor: colorScheme.surfaceContainer,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    HeaderText("Create Shift", fontSize: 24),
                    const SizedBox(height: 8),
                    const BodyText(
                      'Provide accurate details for creating a shift',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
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
      ),
    );
  }

  Widget buildForm(BuildContext context, WidgetRef ref) {
    final createShiftNotifier = ref.watch(createShiftNotifierProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Form Section
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Location Information
              _buildSectionHeader(
                context,
                "Location Information",
                IconsaxPlusLinear.location,
              ),
              const SizedBox(height: 16),

              // Picture Display if available
              if (createShiftNotifier.picture != null &&
                  createShiftNotifier.picture!.isNotEmpty)
                Column(
                  children: [
                    AppCacheImage(
                      width: double.infinity,
                      borderRadius: 12.0,
                      height: 140,
                      imageUrl: createShiftNotifier.picture!,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),

              MelcombeTextField(
                label: "Place Name",
                hintText: "Enter place name",
                prefixIcon: const Icon(IconsaxPlusLinear.building, size: 18),
                controller: placeNameController,
                readOnly: widget.selectedPlace != null,
                enabled: widget.selectedPlace == null,
                onChanged: (value) {
                  ref
                      .read(createShiftNotifierProvider.notifier)
                      .setPlaceName(value);
                },
              ),
              const SizedBox(height: 16),

              MelcombeTextField(
                label: "Address",
                hintText: "Enter address",
                prefixIcon: const Icon(IconsaxPlusLinear.location, size: 18),
                controller: addressController,
                readOnly: widget.selectedPlace != null,
                enabled: widget.selectedPlace == null,
                onChanged: (value) {
                  ref
                      .read(createShiftNotifierProvider.notifier)
                      .setAddress(value);
                },
              ),
              const SizedBox(height: 16),

              MelcombeTextField(
                label: "Postcode",
                hintText: "Enter postcode",
                prefixIcon: const Icon(IconsaxPlusLinear.map, size: 18),
                controller: postcodeController,
                readOnly: widget.selectedPlace != null,
                enabled: widget.selectedPlace == null,
                onChanged: (value) {
                  ref
                      .read(createShiftNotifierProvider.notifier)
                      .setPostCode(value);
                },
              ),
              const SizedBox(height: 16),

              MelcombeTextField(
                label: "Company",
                hintText: "Enter company",
                prefixIcon: const Icon(IconsaxPlusLinear.buildings, size: 18),
                controller: companyController,
                readOnly: widget.selectedPlace != null,
                enabled: widget.selectedPlace == null,
                onChanged: (value) {
                  ref
                      .read(createShiftNotifierProvider.notifier)
                      .setCompany(value);
                },
              ),

              const SizedBox(height: 24),

              // Schedule Information
              _buildSectionHeader(
                context,
                "Schedule Information",
                IconsaxPlusLinear.calendar,
              ),
              const SizedBox(height: 16),

              buildDateTimePicker(context, true),
              const SizedBox(height: 16),
              buildDateTimePicker(context, false),
              const SizedBox(height: 24),

              // Additional Information
              _buildSectionHeader(
                context,
                "Shift Information",
                IconsaxPlusLinear.clipboard_text,
              ),
              const SizedBox(height: 16),

              MelcombeTextField(
                label: "Description (Optional)",
                hintText: "Enter shift description",
                prefixIcon: const Icon(IconsaxPlusLinear.note_text, size: 18),
                controller: descriptionController,
                maxLines: 3,
                onChanged: (value) {
                  ref
                      .read(createShiftNotifierProvider.notifier)
                      .setDescription(value);
                },
              ),

              const SizedBox(height: 32),

              MelButton(
                text: 'Create Shift',
                onTap: () {
                  if (widget.selectedPlace != null) {
                    // If place is already selected, create shift directly
                    ref
                        .read(createShiftNotifierProvider.notifier)
                        .createShift(
                          startTime: selectedStartTime,
                          endTime: selectedEndTime,
                          startDate: selectedStartDate,
                          endDate: selectedEndDate,
                        );
                  } else {
                    // Otherwise, validate postcode first
                    ref
                        .read(createShiftNotifierProvider.notifier)
                        .getLongLatFromPostCode(
                          startTime: selectedStartTime,
                          endTime: selectedEndTime,
                          startDate: selectedStartDate,
                          endDate: selectedEndDate,
                        );
                  }
                },
                isLoading:
                    createShiftNotifier.status.isLoading ||
                    createShiftNotifier.postCodeStatus.isLoading,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    return HeaderText(title, fontSize: 16);
  }

  Widget buildDateTimePicker(BuildContext context, bool isStartTime) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final selectedDate = isStartTime ? selectedStartDate : selectedEndDate;
    final selectedTime = isStartTime ? selectedStartTime : selectedEndTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isStartTime ? "Start DateTime" : "End DateTime",
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _pickDateTime(isStartTime),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outline),
            ),
            child: Row(
              children: [
                Icon(
                  IconsaxPlusLinear.calendar,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "${DateFormat('EEE, MMM d, yyyy').format(selectedDate)} - ${selectedTime.format(context)}",
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurface,
                      // fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  IconsaxPlusLinear.arrow_down_2,
                  color: colorScheme.onSurfaceVariant,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDateTime(bool isStartTime) async {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // 1. First, pick the Date
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedStartDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: isStartTime ? "Select Start Date" : "Select End Date",
      builder: (context, child) {
        return Theme(
          data: theme.copyWith(colorScheme: colorScheme),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      // 2. If date is picked, immediately pick the Time
      if (!mounted) return;
      TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: isStartTime ? selectedStartTime : selectedEndTime,
        helpText: isStartTime ? "Select Start Time" : "Select End Time",
        builder: (context, child) {
          return Theme(
            data: theme.copyWith(colorScheme: colorScheme),
            child: child!,
          );
        },
      );

      if (pickedTime != null) {
        setState(() {
          if (isStartTime) {
            selectedStartDate = pickedDate;
            selectedStartTime = pickedTime;
          } else {
            selectedEndDate = pickedDate;
            selectedEndTime = pickedTime;
          }
        });
      }
    }
  }
}
