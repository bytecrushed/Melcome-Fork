import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/mel_button.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_state.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_profile/confirmation_dialog.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_profile/profile_section.dart';
import 'package:melcombe/src/view/staff/staff/widgets/staff_profile/profile_section_admin.dart';
import 'package:oktoast/oktoast.dart';

class StaffProfileView extends ConsumerStatefulWidget {
  final String name;
  final bool underReview;
  final int staffId;
  final bool pendingAdminApproval;

  const StaffProfileView({
    super.key,
    required this.name,
    required this.staffId,
    required this.underReview,
    required this.pendingAdminApproval,
  });

  @override
  ConsumerState<StaffProfileView> createState() => _StaffProfileViewState();
}

class _StaffProfileViewState extends ConsumerState<StaffProfileView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(staffNotifierProvider.notifier).resetVerificationState();
      if (context.mounted) {
        ref
            .read(staffNotifierProvider.notifier)
            .fetchUserProfile(widget.staffId);
      }
    });
  }

  final subjectTextController = TextEditingController();
  final messageTextController = TextEditingController();

  void _showConfirmationDialog() {
    showDialog(
      context: context,
      builder:
          (context) => ConfirmationDialog(
            name: widget.name,
            subjectTextController: subjectTextController,
            messageTextController: messageTextController,
            staffId: widget.staffId,
            showMessageFields:
                ref.read(staffNotifierProvider).isAnyFieldRejected,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final staffState = ref.watch(staffNotifierProvider);
    final isLoading = staffState.userProfileStatus == AsyncStatus.loading;
    final hasError = staffState.userProfileStatus == AsyncStatus.error;
    final UserProfile? staff = staffState.userProfile;

    final authState = ref.read(authControllerProvider);
    final currentUserRole = authState.loginModel?.role;
    final bool isAdmin = currentUserRole == 'admin';

    ref.listen(staffNotifierProvider, (previous, current) {
      if (previous?.verifyFieldStatus == AsyncStatus.loading &&
          current.verifyFieldStatus == AsyncStatus.success) {
        Navigator.pop(context);
        showToast(
          'Staff confirmed successfully',
          position: ToastPosition.bottom,
          backgroundColor: Colors.green,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      } else if (previous?.verifyFieldStatus == AsyncStatus.loading &&
          current.verifyFieldStatus == AsyncStatus.error) {
        showToast(
          current.verifyError?.message ?? 'Failed to verify field',
          position: ToastPosition.bottom,
          backgroundColor: Colors.red,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      } else if (previous?.verifyFieldStatus != AsyncStatus.loading &&
          current.verifyFieldStatus == AsyncStatus.loading) {
        Navigator.pop(context);
        showToast(
          'Verifying field...',
          position: ToastPosition.bottom,
          backgroundColor: Colors.blue,
          radius: 8.0,
          textStyle: const TextStyle(color: Colors.white),
        );
      }
    });

    final profileStatus = staff?.user?.profileStatus;

    return Scaffold(
      backgroundColor: Color(0xffffffff),
      appBar: AppBar(
        // title: Text(
        //   staff?.user?.fullName ?? widget.name,
        //   style: TextStyle(
        //     // color: Colors.white,
        //     fontSize: 18,
        //   ),
        // ),
        // backgroundColor: MelColors.primaryColor,
        leading: IconButton(
          icon: Icon(IconsaxPlusLinear.arrow_left),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (isAdmin)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert),
              onSelected: (value) {
                if (value != 'confirmed') {
                  _showStatusChangeDialog(context, value);
                } else {
                  ref
                      .read(staffNotifierProvider.notifier)
                      .updateStaffStatus(widget.staffId, value, '');
                }
              },
              itemBuilder:
                  (BuildContext context) => <PopupMenuEntry<String>>[
                    if (profileStatus != 'confirmed')
                      const PopupMenuItem<String>(
                        value: 'confirmed',
                        child: Row(
                          children: [
                            Icon(Icons.check, color: Colors.green, size: 20),
                            SizedBox(width: 8),
                            Text('Activate'),
                          ],
                        ),
                      ),

                    if (profileStatus != 'suspended')
                      const PopupMenuItem<String>(
                        value: 'suspended',
                        child: Row(
                          children: [
                            Icon(Icons.block, color: Colors.orange, size: 20),
                            SizedBox(width: 8),
                            Text('Suspend'),
                          ],
                        ),
                      ),

                    if (profileStatus != 'closed')
                      const PopupMenuItem<String>(
                        value: 'closed',
                        child: Row(
                          children: [
                            Icon(Icons.close, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Text('Close Account'),
                          ],
                        ),
                      ),
                  ],
            ),
        ],
      ),
      body:
          isLoading
              ? _buildLoadingState()
              : hasError
              ? _buildErrorState(staffState)
              : staff == null
              ? _buildNotFoundState()
              : _buildContent(staff, staffState),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(color: MelColors.primaryColor),
    );
  }

  Widget _buildErrorState(StaffState staffState) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 56),
          SizedBox(height: 16),
          Text(
            staffState.profileError?.message ?? 'Failed to load staff profile',
            style: TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              ref
                  .read(staffNotifierProvider.notifier)
                  .fetchUserProfile(widget.staffId);
            },
            child: Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotFoundState() {
    return Center(child: Text('Staff not found'));
  }

  Widget _buildContent(UserProfile staff, StaffState staffState) {
    // Check if current user is admin
    final authState = ref.read(authControllerProvider);
    final currentUserRole = authState.loginModel?.role;
    final bool isAdmin = currentUserRole == 'admin';

    return Stack(
      children: [
        SingleChildScrollView(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.pendingAdminApproval) ...[
                  AdminProfileSections(
                    staff: staff,
                    isAdmin: isAdmin,
                    staffId: widget.staffId,
                    verificationState: staffState.fieldVerificationState,
                  ),
                  SizedBox(height: 24),
                  _buildConfirmButton(staffState),
                ] else
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: ProfileSections(staff: staff, isAdmin: isAdmin),
                  ),
                SizedBox(height: 40),
              ],
            ),
          ),
        ),
        if (staffState.verifyFieldStatus == AsyncStatus.loading)
          Container(
            height: MediaQuery.of(context).size.height * 0.9,
            width: double.infinity,
            color: Colors.black26,
            child: Center(
              child: CircularProgressIndicator(color: MelColors.primaryColor),
            ),
          ),
      ],
    );
  }

  Widget _buildConfirmButton(StaffState staffState) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: MelButton(
        text: "Submit",
        onTap:
            staffState.confirmStaffStatus.isLoading ||
                    staffState.isAnyFieldNotReviewed
                ? () {}
                : _showConfirmationDialog,
        isLoading: staffState.confirmStaffStatus.isLoading,
      ),
    );
  }

  void _showStatusChangeDialog(BuildContext context, String status) {
    final TextEditingController reasonController = TextEditingController();
    final bool isSuspended = status == 'suspended';
    final String actionLabel = isSuspended ? 'Suspend' : 'Close Account';
    final Color actionColor = isSuspended ? Colors.orange : Colors.red;

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              isSuspended ? 'Suspend Staff' : 'Close Staff Account',
              style: TextStyle(color: actionColor, fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Are you sure you want to ${isSuspended ? 'suspend' : 'close the account of'} this staff member?',
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reason',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    hintText: 'Enter the reason for this action...',
                    hintStyle: TextStyle(color: Colors.grey.shade400),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: actionColor),
                onPressed: () {
                  final reason = reasonController.text.trim();
                  if (reason.isEmpty) {
                    showToast(
                      'Please provide a reason',
                      position: ToastPosition.bottom,
                      backgroundColor: Colors.red,
                      textStyle: const TextStyle(color: Colors.white),
                    );
                    return;
                  }

                  Navigator.pop(context); // Close dialog
                  ref
                      .read(staffNotifierProvider.notifier)
                      .updateStaffStatus(widget.staffId, status, reason);
                },
                child: Text(actionLabel),
              ),
            ],
          ),
    );
  }
}
