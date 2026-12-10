import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/view/staff/add_staff/add_guard.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_profile_view.dart';
import 'package:melcombe/src/view/staff/staff/staff_state.dart';
import 'package:melcombe/src/view/staff/staff/widgets/all_staff_view.dart';
import 'package:melcombe/src/view/staff/staff/widgets/invited_staff_view.dart';
import 'package:melcombe/src/view/staff/staff/widgets/pending_staff_view.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_card.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_list_by_status_view.dart';

class StaffPage extends ConsumerStatefulWidget {
  const StaffPage({super.key});

  @override
  ConsumerState<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends ConsumerState<StaffPage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notifier = ref.read(staffNotifierProvider.notifier);
      final state = ref.read(staffNotifierProvider);

      if (state.allStaffStatus.isInitial ||
          state.allStaffStatus.isError ||
          (state.allStaff.isEmpty)) {
        notifier.fetchAllStaff();
      }
      if (state.pendingStaffStatus.isInitial ||
          state.pendingStaffStatus.isError ||
          (state.pendingStaff.isEmpty)) {
        notifier.fetchPendingStaff();
      }
      notifier.fetchInvitedStaff();
      notifier.fetchStaffByStatus('suspended');
      notifier.fetchStaffByStatus('closed');
    });

    // Listen to tab changes to refresh data when switching tabs
    // _tabController.addListener(() {
    //   if (_tabController.indexIsChanging) {
    //     if (_tabController.index == 0) {
    //       ref.read(staffNotifierProvider.notifier).fetchAllStaff();
    //     } else {
    //       ref.read(staffNotifierProvider.notifier).fetchPendingStaff();
    //     }
    //   }
    // });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final staffState = ref.watch(staffNotifierProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddGuardScreen()),
          );
        },
        backgroundColor: theme.colorScheme.primary,
        child: Icon(IconsaxPlusLinear.add, color: Colors.white),
      ),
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
                  onPressed: () {
                    Navigator.of(context).pop();
                    Future.delayed(const Duration(milliseconds: 300), () {
                      ref.read(staffNotifierProvider.notifier).searchStaff('');
                    });
                  },
                ),
                if (_isSearchVisible)
                  Expanded(
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            IconsaxPlusLinear.search_normal,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              autofocus: true,
                              autocorrect: false,
                              enableSuggestions: false,
                              style: TextStyle(color: colorScheme.onSurface),
                              decoration: InputDecoration(
                                hintText: 'Search staff by name...',
                                hintStyle: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                  fontFamily: "Inter",
                                  fontSize: 13,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                              onChanged: (val) {
                                setState(() {}); // To show/hide close button
                                ref
                                    .read(staffNotifierProvider.notifier)
                                    .searchStaff(val);
                              },
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            IconButton(
                              icon: Icon(
                                Icons.close,
                                size: 20,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                });
                                ref
                                    .read(staffNotifierProvider.notifier)
                                    .searchStaff('');
                              },
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (!_isSearchVisible) const Spacer(),
                IconButton(
                  icon: Icon(
                    _isSearchVisible
                        ? Icons.close
                        : IconsaxPlusLinear.search_normal,
                    color: colorScheme.onSurface,
                  ),
                  onPressed: () {
                    setState(() {
                      _isSearchVisible = !_isSearchVisible;
                      if (!_isSearchVisible) {
                        _searchController.clear();
                        ref
                            .read(staffNotifierProvider.notifier)
                            .searchStaff('');
                      }
                    });
                  },
                ),
              ],
            ),
          ),
          if (!_isSearchVisible)
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: HeaderText("Staff Management", fontSize: 24),
            ),
          if (!_isSearchVisible)
            Container(
              margin: const EdgeInsets.only(top: 16),
              decoration: BoxDecoration(
                color: MelColors.text1Color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(0),
                  topRight: Radius.circular(0),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                padding: EdgeInsets.only(right: 16),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Pending'),
                  Tab(text: 'Invited'),
                  Tab(text: 'Suspended'),
                  Tab(text: 'Closed'),
                ],
              ),
            ),
          Expanded(
            child:
                staffState.isSearching
                    ? _buildSearchResults(staffState)
                    : TabBarView(
                      controller: _tabController,
                      children: const [
                        AllStaffView(),
                        PendingStaffView(),
                        InvitedStaffView(),
                        StaffListByStatusView(status: 'suspended'),
                        StaffListByStatusView(status: 'closed'),
                      ],
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(StaffState staffState) {
    if (staffState.searchStatus.isLoading) {
      return Center(
        child: SpinKitThreeBounce(color: MelColors.primaryColor, size: 20),
      );
    }

    if (staffState.searchResults.isEmpty) {
      return const Center(child: Text("No staff found matching query"));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 80),
      itemCount: staffState.searchResults.length,
      itemBuilder: (context, index) {
        final staff = staffState.searchResults[index];
        return StaffCard(
          staff: staff,
          onTap: () {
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
          },
        );
      },
    );
  }
}
