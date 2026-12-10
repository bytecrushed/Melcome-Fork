import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/change_password/change_password_screen.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';
import 'package:melcombe/src/view/notifications/notification_view.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationCount = ref.watch(notificationProvider).unreadCount;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        // appBar: AppBar(
        //   title: Text(
        //     "More",
        //     style: TextStyle(
        //       color: Colors.white,
        //       fontSize: 20,
        //       fontWeight: FontWeight.bold,
        //     ),
        //   ),
        //   backgroundColor: theme.colorScheme.primary,
        // ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                HeaderText("More", fontSize: 24),
                const SizedBox(height: 20),
                // Notification Tile
                ProfileTile(
                  icon: IconsaxPlusBold.notification,
                  color: Colors.indigo,
                  title: "Notifications",
                  notificationCount: notificationCount,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NotificationScreen(),
                      ),
                    );
                  },
                ),

                // if (role == 'guard') ...[
                //   ProfileTile(
                //     icon: IconsaxPlusBold.profile,
                //     color: Colors.blue,
                //     title: "My Profile",
                //     onTap: () {
                //       Navigator.push(
                //         context,
                //         MaterialPageRoute(
                //           builder:
                //               (context) => StaffProfileView(
                //                 staffId:
                //                     ref
                //                         .read(authControllerProvider)
                //                         .loginModel!
                //                         .userId!,
                //                 underReview:
                //                     ref
                //                         .read(authControllerProvider)
                //                         .loginModel!
                //                         .profileStatus ==
                //                     'reviewing',

                //                 pendingAdminApproval: false,
                //                 name:
                //                     ref
                //                         .read(authControllerProvider)
                //                         .loginModel
                //                         ?.fullName ??
                //                     '',
                //               ),
                //         ),
                //       );
                //     },
                //   ),
                //   // ProfileTile(
                //   //   icon: IconsaxPlusBold.warning_2,
                //   //   color: Colors.orange,
                //   //   title: "Report Incident",
                //   //   onTap: () {
                //   //     Navigator.push(
                //   //       context,
                //   //       MaterialPageRoute(
                //   //         builder: (context) => const ReportIncidentScreen(),
                //   //       ),
                //   //     );
                //   //   },
                //   // ),
                //   // ProfileTile(
                //   //   icon: IconsaxPlusBold.document_upload,
                //   //   color: Colors.teal,
                //   //   title: "Send Document",
                //   //   onTap: () {
                //   //     Navigator.push(
                //   //       context,
                //   //       MaterialPageRoute(
                //   //         builder: (context) => const SendDocumentScreen(),
                //   //       ),
                //   //     );
                //   //   },
                //   // ),
                // ],
                ProfileTile(
                  icon: IconsaxPlusBold.lock,
                  color: Colors.green,
                  title: "Change Password",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => const ChangePasswordScreen(
                              isChangePasswordFromProfile: true,
                            ),
                      ),
                    );
                  },
                ),
                // if (role == 'guard') ...[
                //   ProfileTile(
                //     icon: IconsaxPlusBold.receipt_2,
                //     color: Colors.amber,
                //     title: "My Payslips",
                //     onTap: () {
                //       Navigator.push(
                //         context,
                //         MaterialPageRoute(
                //           builder: (context) => const MyPayslipsView(),
                //         ),
                //       );
                //     },
                //   ),
                // ],
                // if (role == 'guard' &&
                //     authState.loginModel?.profileStatus != 'reviewing') ...[
                //   ProfileTile(
                //     icon: IconsaxPlusBold.bank,
                //     color: Colors.blue,
                //     title: "Update Bank Details",
                //     onTap: () {
                //       Navigator.push(
                //         context,
                //         MaterialPageRoute(
                //           builder: (context) => const BankDetailsScreen(),
                //         ),
                //       );
                //     },
                //   ),
                // ],

                // ProfileTile(
                //   icon: IconsaxPlusBold.message_2,
                //   color: Colors.blue,
                //   title: "Inbox",
                //   onTap: () {
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (context) => const SendMessageScreen(),
                //       ),
                //     );
                //   },
                // ),
                // ProfileTile(
                //   icon: IconsaxPlusBold.message,
                //   color: Colors.green,
                //   title: "Send Message",
                //   onTap: () {
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (context) => const SendMessageScreen(),
                //       ),
                //     );
                //   },
                // ),
                // if (role == 'admin') ...[
                //   ProfileTile(
                //     icon: IconsaxPlusBold.receipt_1,
                //     color: Colors.purple,
                //     title: "Send Payslip",
                //     onTap: () {
                //       Navigator.push(
                //         context,
                //         MaterialPageRoute(
                //           builder: (context) => const SendPayslipScreen(),
                //         ),
                //       );
                //     },
                //   ),
                //   ProfileTile(
                //     icon: IconsaxPlusBold.receipt_2,
                //     color: Colors.teal,
                //     title: "View Staff Payslips",
                //     onTap: () {
                //       Navigator.push(
                //         context,
                //         MaterialPageRoute(
                //           builder: (context) => const AdminPayslipsView(),
                //         ),
                //       );
                //     },
                //   ),
                // ],
                // ProfileTile(
                //   icon: IconsaxPlusBold.notification,
                //   color: Colors.indigo,
                //   title: "Push Notification Settings",
                //   onTap: () {
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (context) => const FCMManagerScreen(),
                //       ),
                //     );
                //   },
                // ),
                ProfileTile(
                  icon: IconsaxPlusBold.logout,
                  title: "Logout",
                  onTap: () {
                    _showConfirmationDialog(context, ref: ref);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Show confirmation dialog
  void _showConfirmationDialog(BuildContext context, {required WidgetRef ref}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10.0,
                  offset: const Offset(0.0, 10.0),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon at the top
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),

                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    IconsaxPlusBold.logout,
                    color: Colors.red,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  'Log Out',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),

                // Message
                Text(
                  'Are you sure you want to log out?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.black54),
                ),
                const SizedBox(height: 24),

                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Cancel Button
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: Colors.red,

                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Confirm Button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.of(context).pop();
                          await ref
                              .read(authControllerProvider.notifier)
                              .logout();
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,

                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Confirm',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ProfileTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final Color color;
  final int? notificationCount;

  const ProfileTile({
    super.key,
    required this.icon,
    required this.title,
    this.onTap,
    this.color = Colors.red,
    this.notificationCount,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        margin: EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: MelColors.text1Color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        width: double.infinity,
        child: Row(
          children: [
            Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(width: 16),
            // Icon(icon, size: 24, color: color),
            // const SizedBox(width: 16),
            Expanded(
              child: BodyText(
                title,
                fontSize: 14,
                color: MelColors.text2Color,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (notificationCount != null)
              Badge.count(
                count: notificationCount!,
                padding: const EdgeInsets.all(5),
                textStyle: TextStyle(fontSize: 13, fontFamily: "Inter"),
              ),
          ],
        ),
      ),
    );
  }
}
