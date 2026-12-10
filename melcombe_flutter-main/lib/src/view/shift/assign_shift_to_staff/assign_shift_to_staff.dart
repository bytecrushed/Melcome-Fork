import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/models/shift.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_state.dart';
import 'package:melcombe/src/view/widgets/user_avatar.dart';
import 'package:oktoast/oktoast.dart';

class StaffToAssignShiftScreen extends ConsumerStatefulWidget {
  final ShiftModel shift;
  final bool isCreating;

  const StaffToAssignShiftScreen({
    super.key,
    required this.shift,
    this.isCreating = false,
  });

  @override
  ConsumerState<StaffToAssignShiftScreen> createState() =>
      TeamMembersScreenState();
}

class TeamMembersScreenState extends ConsumerState<StaffToAssignShiftScreen> {
  Set<int> selectedStaffIds = <int>{};
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load initial unassigned staff (default view)
      ref
          .read(shiftNotifierProvider.notifier)
          .staffsToAssign(shiftId: widget.shift.id ?? 0);

      // Clear any previous search results
      ref.read(staffNotifierProvider.notifier).searchStaff('');
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Only trigger pagination for the default list, not when searching
    if (_searchController.text.isEmpty) {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        ref
            .read(shiftNotifierProvider.notifier)
            .loadMoreUnassignedStaff(widget.shift.id ?? 0);
      }
    }
  }

  void _toggleStaffSelection(int staffId) {
    setState(() {
      if (selectedStaffIds.contains(staffId)) {
        selectedStaffIds.remove(staffId);
      } else {
        selectedStaffIds.add(staffId);
      }
    });
  }

  /// Selects or Deselects all staff currently visible in the list
  void _selectAllStaff(List<StaffModel> visibleList) {
    setState(() {
      final visibleIds =
          visibleList.where((s) => s.id != null).map((s) => s.id!).toSet();

      // Check if all currently visible items are already selected
      final allVisibleSelected = visibleIds.every(
        (id) => selectedStaffIds.contains(id),
      );

      if (allVisibleSelected) {
        // Deselect only the visible ones (keep others selected)
        selectedStaffIds.removeAll(visibleIds);
      } else {
        // Select all visible ones
        selectedStaffIds.addAll(visibleIds);
      }
    });
  }

  void _assignSelectedStaff() {
    if (selectedStaffIds.isNotEmpty) {
      ref
          .read(shiftNotifierProvider.notifier)
          .assignShiftToStaff(
            shiftId: widget.shift.id ?? 0,
            staffIds: selectedStaffIds.toList(),
          );
    } else {
      showToast(
        'Please select at least one staff member to assign.',
        duration: const Duration(seconds: 2),
        position: ToastPosition.bottom,
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        textStyle: const TextStyle(color: Colors.white),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final shiftState = ref.watch(shiftNotifierProvider);
    final staffState = ref.watch(staffNotifierProvider);

    // Determine which list to show based on search status
    final isSearching = _searchController.text.isNotEmpty;
    final List<StaffModel> currentList =
        isSearching
            ? staffState.searchResults
            : shiftState.unAssignedStaffsToShift;

    // Listen for Assignment Success/Error
    ref.listen<ShiftState>(shiftNotifierProvider, (previous, next) {
      if (next.assignedShiftsStatus.isSuccess &&
          previous?.assignedShiftsStatus.isSuccess == false) {
        showToast(
          'Shift assigned successfully!',
          duration: const Duration(seconds: 2),
          position: ToastPosition.bottom,
          backgroundColor: colorScheme.primary.withValues(alpha: 0.8),
          textStyle: TextStyle(color: colorScheme.onPrimary),
        );

        if (!widget.isCreating) {
          // ref.read(shiftNotifierProvider.notifier).fetchAssignedShifts();
          // ref
          //     .read(shiftNotifierProvider.notifier)
          //     .fetchAssignedShiftDetail(
          //       widget.shift.id ?? 0,
          //       widget.shift.assignId ?? 0,
          //     );
        } else {
          Navigator.pop(context);
        }

        Navigator.pop(context);
      } else if (next.assignedShiftsStatus.isError &&
          previous?.assignedShiftsStatus.isError == false) {
        showToast(
          next.assignedFailure?.message ?? 'Failed to assign shift',
          duration: const Duration(seconds: 3),
          position: ToastPosition.bottom,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    });

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainer,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Assign Staff',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.shift.placeName != null)
              Text(
                widget.shift.placeName!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onPrimary.withValues(alpha: 0.8),
                ),
              ),
          ],
        ),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        leading:
            widget.isCreating
                ? null
                : IconButton(
                  icon: Icon(
                    IconsaxPlusLinear.arrow_left,
                    color: colorScheme.onPrimary,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
        actions: [
          // Select All Button
          if (currentList.isNotEmpty)
            IconButton(
              icon: Icon(
                // Show ticked if all VISIBLE items are selected
                currentList.every((s) => selectedStaffIds.contains(s.id))
                    ? IconsaxPlusBold.tick_square
                    : IconsaxPlusLinear.tick_square,
                color: colorScheme.onPrimary,
              ),
              onPressed: () => _selectAllStaff(currentList),
              tooltip: 'Select/Deselect All Visible',
            ),
        ],
      ),
      floatingActionButton:
          selectedStaffIds.isNotEmpty
              ? FloatingActionButton.extended(
                onPressed: _assignSelectedStaff,
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                icon: const Icon(IconsaxPlusBold.user_tick),
                label:
                    shiftState.assignedShiftsStatus.isLoading
                        ? Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: const CircularProgressIndicator.adaptive(),
                        )
                        : Text('Assign ${selectedStaffIds.length}'),
              )
              : null,
      body: SafeArea(
        child: Column(
          children: [
            // Shift Info Header
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.shadow.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      IconsaxPlusBold.calendar,
                      color: colorScheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.shift.company ?? 'No Company',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (widget.shift.postcode != null)
                          Text(
                            widget.shift.postcode!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (selectedStaffIds.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${selectedStaffIds.length} selected',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchController,
                autocorrect: false,
                enableSuggestions: false,
                onTapOutside: (_) {
                  FocusManager.instance.primaryFocus?.unfocus();
                },
                decoration: InputDecoration(
                  hintText: 'Search staff by name...',
                  hintStyle: TextStyle(color: Colors.grey.shade600),
                  prefixIcon: const Icon(
                    IconsaxPlusLinear.search_normal,
                    color: Colors.grey,
                  ),
                  suffixIcon:
                      isSearching
                          ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              // Clear search results in notifier
                              ref
                                  .read(staffNotifierProvider.notifier)
                                  .searchStaff('');
                              setState(() {}); // Rebuild to switch lists
                            },
                          )
                          : null,
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
                onChanged: (val) {
                  setState(() {}); // Rebuild to toggle list view
                  ref.read(staffNotifierProvider.notifier).searchStaff(val);
                },
              ),
            ),

            const SizedBox(height: 8),

            // Staff List
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                child: _buildStaffList(
                  shiftState,
                  staffState,
                  theme,
                  colorScheme,
                  currentList,
                  isSearching,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffList(
    ShiftState shiftState,
    StaffState staffState,
    ThemeData theme,
    ColorScheme colorScheme,
    List<StaffModel> currentList,
    bool isSearching,
  ) {
    // 1. Loading State
    // If searching, check search status. If default, check unassigned status.
    final isLoading =
        isSearching
            ? staffState.searchStatus.isLoading
            : (shiftState.unAssignedStaffsStatus.isLoading &&
                currentList.isEmpty);

    if (isLoading) {
      return Center(
        child: SpinKitCircle(color: MelColors.primaryColor, size: 50),
      );
    }

    // 2. Error State (Check failure based on mode)
    final error =
        isSearching ? staffState.error : shiftState.unAssignedStaffFailure;
    if (error != null && currentList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              IconsaxPlusBold.info_circle,
              size: 64,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load staff',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                if (isSearching) {
                  ref
                      .read(staffNotifierProvider.notifier)
                      .searchStaff(_searchController.text);
                } else {
                  ref
                      .read(shiftNotifierProvider.notifier)
                      .staffsToAssign(shiftId: widget.shift.id ?? 0);
                }
              },
              icon: const Icon(IconsaxPlusLinear.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    // 3. Empty State
    if (currentList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSearching
                  ? IconsaxPlusLinear.search_status
                  : IconsaxPlusLinear.user_remove,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              isSearching
                  ? 'No staff found matching "${_searchController.text}"'
                  : 'No staff available to assign.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    // 4. List View
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 0),
      child: Column(
        children: [
          ...currentList.map((staff) {
            final isSelected = selectedStaffIds.contains(staff.id);
            return AssignStaffCard(
              isSelected: isSelected,
              staff: staff,
              onSelect: _toggleStaffSelection,
            );
          }),
          // Loader at bottom for pagination (only for default list)
          if (!isSearching && shiftState.hasMoreUnassignedStaff)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: CircularProgressIndicator(color: colorScheme.primary),
              ),
            ),
        ],
      ),
    );
  }
}

class AssignStaffCard extends StatelessWidget {
  const AssignStaffCard({
    super.key,
    required this.isSelected,
    required this.staff,
    required this.onSelect,
  });

  final bool isSelected;
  final StaffModel staff;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border:
            isSelected
                ? Border.all(color: colorScheme.primary, width: 2)
                : Border.all(color: colorScheme.outline, width: 1),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onSelect(staff.id ?? 0),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Profile Picture
                AppUserAvatar(
                  userId: staff.id!,
                  userName: staff.name,
                  size: 50,
                ),

                const SizedBox(width: 16),

                // Staff Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        staff.name == null || staff.name?.isEmpty == true
                            ? 'Guard ${staff.id ?? 'N/A'}'
                            : staff.name!,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${staff.id ?? 'N/A'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                // Checkbox
                Checkbox(
                  value: isSelected,
                  onChanged: (bool? value) {
                    onSelect(staff.id ?? 0);
                  },
                  activeColor: colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
