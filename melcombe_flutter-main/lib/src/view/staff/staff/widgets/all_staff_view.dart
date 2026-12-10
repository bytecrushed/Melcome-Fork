import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_profile_view.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_card.dart';

class AllStaffView extends ConsumerStatefulWidget {
  const AllStaffView({super.key});

  @override
  ConsumerState<AllStaffView> createState() => _AllStaffViewState();
}

class _AllStaffViewState extends ConsumerState<AllStaffView> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(staffNotifierProvider.notifier).loadMoreStaff();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staffState = ref.watch(staffNotifierProvider);
    final isLoading = staffState.allStaffStatus == AsyncStatus.loading;
    final hasError = staffState.allStaffStatus == AsyncStatus.error;

    return isLoading
        ? Center(child: SpinKitCircle(color: MelColors.primaryColor, size: 50))
        : hasError && staffState.error?.statusCode != 404
        ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(IconsaxPlusLinear.info_circle, color: Colors.red, size: 48),
              SizedBox(height: 16),
              Text(
                'Failed to load staff',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  ref.read(staffNotifierProvider.notifier).fetchAllStaff();
                },
                icon: Icon(IconsaxPlusLinear.refresh),
                label: Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MelColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        )
        : staffState.allStaff.isEmpty
        ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(IconsaxPlusLinear.user, size: 48, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No staff available',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  ref.read(staffNotifierProvider.notifier).fetchAllStaff();
                },
                icon: Icon(IconsaxPlusLinear.refresh),
                label: Text('Refresh'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: MelColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        )
        : RefreshIndicator.adaptive(
          onRefresh: () async {
            await ref.read(staffNotifierProvider.notifier).fetchAllStaff();
          },
          child: ListView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 12, bottom: 80),
            itemCount:
                staffState.allStaff.length + (staffState.isLoadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == staffState.allStaff.length) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SpinKitThreeBounce(
                      color: MelColors.primaryColor,
                      size: 24,
                    ),
                  ),
                );
              }

              final staff = staffState.allStaff[index];
              return StaffCard(
                staff: staff,
                onTap: () {
                  if (staff.id != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => StaffProfileView(
                              staffId: staff.id!,
                              pendingAdminApproval: false,
                              name: staff.name ?? 'Staff',
                              underReview: false,
                            ),
                      ),
                    );
                  }
                },
              );
            },
          ),
        );
  }
}
