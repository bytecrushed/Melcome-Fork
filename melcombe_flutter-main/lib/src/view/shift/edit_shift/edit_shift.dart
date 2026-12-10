import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/view/shift/edit_shift/edit_shift_notifier.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/components/mel_text_field.dart';
import 'package:oktoast/oktoast.dart';
import 'package:responsive_builder/responsive_builder.dart';

class EditShiftScreen extends ConsumerStatefulWidget {
  final ShiftModel shiftId;
  const EditShiftScreen({super.key, required this.shiftId});

  @override
  ConsumerState<EditShiftScreen> createState() => EditShiftScreenState();
}

class EditShiftScreenState extends ConsumerState<EditShiftScreen> {
  late DateTime selectedStartDate;
  late DateTime selectedEndDate;
  late TimeOfDay selectedStartTime;
  late TimeOfDay selectedEndTime;

  final TextEditingController placeNameController = TextEditingController();
  final TextEditingController postcodeController = TextEditingController();
  final TextEditingController companyController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initializeShiftData();
  }

  void _initializeShiftData() {
    final shift = widget.shiftId;

    // Initialize start date from shift
    if (shift.startTime != null && shift.startTime!.isNotEmpty) {
      try {
        selectedStartDate = DateTime.parse(shift.startTime!).toLocal();
      } catch (e) {
        selectedStartDate = DateTime.now();
      }
    } else {
      selectedStartDate = DateTime.now();
    }

    // Initialize end date from shift
    if (shift.endTime != null && shift.endTime!.isNotEmpty) {
      try {
        selectedEndDate = DateTime.parse(shift.endTime!).toLocal();
      } catch (e) {
        selectedEndDate = DateTime.now();
      }
    } else {
      selectedEndDate = DateTime.now();
    }

    // Initialize start time from shift
    if (shift.startTime != null && shift.startTime!.isNotEmpty) {
      try {
        DateTime dateTime = DateTime.parse(shift.startTime!).toLocal();
        selectedStartTime = TimeOfDay(
          hour: dateTime.hour,
          minute: dateTime.minute,
        );
      } catch (e) {
        selectedStartTime = TimeOfDay(hour: 10, minute: 0);
      }
    } else {
      selectedStartTime = TimeOfDay(hour: 10, minute: 0);
    }

    // Initialize end time from shift
    if (shift.endTime != null && shift.endTime!.isNotEmpty) {
      try {
        DateTime dateTime = DateTime.parse(shift.endTime!).toLocal();
        selectedEndTime = TimeOfDay(
          hour: dateTime.hour,
          minute: dateTime.minute,
        );
      } catch (e) {
        selectedEndTime = TimeOfDay(hour: 17, minute: 0);
      }
    } else {
      selectedEndTime = TimeOfDay(hour: 17, minute: 0);
    }

    // Initialize text controllers
    placeNameController.text = shift.placeName ?? '';
    postcodeController.text = shift.postcode ?? '';
    companyController.text = shift.company ?? '';
    descriptionController.text = shift.description ?? '';
  }

  @override
  void dispose() {
    placeNameController.dispose();
    postcodeController.dispose();
    companyController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final editShiftNotifier = ref.watch(editShiftNotifierProvider);

    ref.listen(editShiftNotifierProvider, (previous, next) {
      if (previous?.status.isSuccess != true && next.status.isSuccess) {
        showToast(
          'Shift edited successfully',
          position: ToastPosition.bottom,
          backgroundColor: colorScheme.primary,
          textStyle: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onPrimary,
          ),
        );
        Navigator.of(context).pop();
      } else if (next.status.isError) {
        showToast(
          next.errorMessage?.message ?? 'Failed to Edit shift',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          textStyle: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
        );
      }
    });

    return PopScope(
      canPop: !editShiftNotifier.status.isLoading,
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
                    HeaderText("Edit Shift", fontSize: 24),
                    const SizedBox(height: 8),
                    const BodyText('Update shift details and schedule'),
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
    final editShiftNotifier = ref.watch(editShiftNotifierProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Location Information
          _buildSectionHeader(
            context,
            "Location Information",
            IconsaxPlusLinear.location,
          ),
          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Place Name",
            hintText: "Enter place name",
            prefixIcon: const Icon(IconsaxPlusLinear.building, size: 18),
            controller: placeNameController,
            readOnly: true,
            enabled: false,
            onChanged: (value) {
              // Update if needed
            },
          ),
          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Postcode",
            hintText: "Enter postcode",
            prefixIcon: const Icon(IconsaxPlusLinear.map, size: 18),
            controller: postcodeController,
            readOnly: true,
            enabled: false,
            onChanged: (value) {
              // Update if needed
            },
          ),
          const SizedBox(height: 16),

          MelcombeTextField(
            label: "Company",
            hintText: "Enter company",
            prefixIcon: const Icon(IconsaxPlusLinear.buildings, size: 18),
            controller: companyController,
            readOnly: true,
            enabled: false,
            onChanged: (value) {
              // Update if needed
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

          // Shift Information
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
              // Update if needed
            },
          ),

          const SizedBox(height: 32),

          MelButton(
            text: 'Update Shift',
            onTap: () {
              ref
                  .read(editShiftNotifierProvider.notifier)
                  .editShift(
                    startTime: selectedStartTime,
                    endTime: selectedEndTime,
                    date: selectedStartDate,
                    endDate: selectedEndDate,
                    shiftId: widget.shiftId.id ?? 0,
                    description: descriptionController.text,
                  );
            },
            isLoading: editShiftNotifier.status.isLoading,
          ),

          const SizedBox(height: 32),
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
      initialDate: isStartTime ? selectedStartDate : selectedEndDate,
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
