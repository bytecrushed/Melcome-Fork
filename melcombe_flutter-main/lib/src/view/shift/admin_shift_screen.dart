import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/view/location/location_view.dart';
import 'package:melcombe/src/view/shift/create_shift/create_shift.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/shift/widgets/all_shift_admin_view.dart';
import 'package:melcombe/src/view/shift/widgets/assigned_shift_admin_view.dart';

class AdminShiftScreen extends ConsumerStatefulWidget {
  const AdminShiftScreen({super.key});

  @override
  ConsumerState<AdminShiftScreen> createState() => _AdminShiftScreenState();
}

class _AdminShiftScreenState extends ConsumerState<AdminShiftScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Fetch all shifts on initial load
      ref.read(shiftNotifierProvider.notifier).fetchShifts();

      if (ref.read(shiftNotifierProvider).allAssignedShiftStatus.isInitial ||
          ref.read(shiftNotifierProvider).allAssignedShiftStatus.isError ||
          (ref.read(shiftNotifierProvider).assignedShifts.isEmpty)) {
        ref.read(shiftNotifierProvider.notifier).fetchAssignedShifts();
      }
    });
  }

  int index = 0;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      // appBar: AppBar(
      //   title: Text(
      //     'Shifts Management',
      //     style: const TextStyle(
      //       color: Colors.white,
      //       fontSize: 20,
      //       fontWeight: FontWeight.bold,
      //     ),
      //   ),
      //   centerTitle: true,
      //   backgroundColor: theme.colorScheme.primary,
      //   elevation: 0,
      //   leading: IconButton(
      //     icon: AppImage(AppIcons.back),
      //     onPressed: () => Navigator.of(context).pop(),
      //   ),
      // ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            IconButton(
              icon: Icon(IconsaxPlusLinear.arrow_left),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: const HeaderText("Manage Shifts", fontSize: 24),
            ),
            SizedBox(height: 16),
            Container(
              margin: EdgeInsets.symmetric(horizontal: 16),
              height: 44,
              padding: EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: MelColors.text1Color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          index = 0;
                        });
                      },
                      child: Container(
                        height: 36,
                        decoration: BoxDecoration(
                          color: index == 0 ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            'All Shifts',
                            style: TextStyle(
                              color:
                                  index == 0
                                      ? MelColors.text2Color
                                      : MelColors.text1Color,
                              fontWeight:
                                  index == 1
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          index = 1;
                        });
                      },
                      child: Container(
                        height: 36,
                        decoration: BoxDecoration(
                          color: index == 1 ? Colors.white : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            'Assigned Shifts',
                            style: TextStyle(
                              color:
                                  index == 1
                                      ? MelColors.text2Color
                                      : MelColors.text1Color,
                              fontWeight:
                                  index == 1
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),

            Expanded(
              child: IndexedStack(
                index: index,
                children: [AllShiftsAdminView(), AssignedShiftsAdminView()],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => LocationScreen(
                    isSelectionMode: true,
                    onLocationSelected: (place) {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder:
                              (_) => CreateShiftScreen(selectedPlace: place),
                        ),
                      );
                    },
                  ),
            ),
          );
        },
        backgroundColor: theme.colorScheme.primary,
        child: Icon(IconsaxPlusLinear.add, color: Colors.white),
      ),
    );
  }
}
