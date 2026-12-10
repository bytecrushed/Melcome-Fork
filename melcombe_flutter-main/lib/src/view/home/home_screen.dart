import 'package:awesome_bottom_bar/awesome_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/models/login.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/dashboard/dashboard_view.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';
import 'package:melcombe/src/view/profile/profile_view.dart';
import 'package:melcombe/src/view/modules/modules.dart';

enum Roles {
  guard,
  admin;

  bool get isGuard => this == Roles.guard;
  bool get isAdmin => this == Roles.admin;
}

class Home extends ConsumerStatefulWidget {
  const Home({super.key});

  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> {
  int visit = 0;
  double height = 30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationProvider.notifier).fetchNotificationCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final AuthState authState = ref.watch(authControllerProvider);
    LoginModel loginModel = authState.loginModel ?? LoginModel();
    Roles role = loginModel.role == 'guard' ? Roles.guard : Roles.admin;

    List<TabItem> items = [
      if (role.isGuard) ...[
        TabItem(icon: IconsaxPlusBold.home_1, title: 'Dashboard'),
      ] else ...[
        TabItem(icon: IconsaxPlusBold.element_2, title: 'Modules'),
      ],
      TabItem(icon: IconsaxPlusBold.add_circle, title: 'More'),
    ];

    List<Widget> pages = [
      if (role.isGuard) ...[DashboardView()] else ...[ModulesScreen()],
      ProfileScreen(),
    ];

    return Scaffold(
      bottomNavigationBar: BottomBarFloating(
        items: items,
        backgroundColor: Color(0xffF9FAFB),
        color: MelColors.text1Color,
        colorSelected: MelColors.primaryColor,
        titleStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        indexSelected: visit,
        paddingVertical: 24,
        onTap:
            (int index) => setState(() {
              visit = index;
            }),
      ),

      body: IndexedStack(index: visit, children: pages),
    );
  }
}

// class EmployeeCard extends StatelessWidget {
//   final String name;
//   final String time;
//   final String role;
//   final String imagePath;

//   const EmployeeCard({
//     super.key,
//     required this.name,
//     required this.time,
//     required this.role,
//     required this.imagePath,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: const EdgeInsets.symmetric(vertical: 4),
//       padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
//       decoration: BoxDecoration(
//         color: Colors.blue.shade50,
//         borderRadius: BorderRadius.circular(8.0),
//       ),
//       child: Row(
//         children: [
//           Image.asset(imagePath),
//           const SizedBox(width: 12),
//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
//               Text("$time | $role"),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }

// class RequestCard extends StatelessWidget {
//   final String title;
//   final int count;
//   final Color backgroundColor;
//   final Color textColor;

//   const RequestCard({
//     super.key,
//     required this.title,
//     required this.count,
//     required this.backgroundColor,
//     required this.textColor,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       margin: EdgeInsets.only(bottom: 7),
//       width: double.infinity,
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: backgroundColor,
//         borderRadius: BorderRadius.circular(8.0),
//       ),
//       child: Row(
//         children: [
//           Text(
//             title,
//             style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
//           ),
//           const Spacer(),
//           CircleAvatar(
//             radius: 15,
//             backgroundColor: Colors.white,
//             child: Text(
//               count.toString(),
//               style: TextStyle(
//                 fontSize: 15,
//                 fontWeight: FontWeight.bold,
//                 color: textColor,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Container(
//                   padding: const EdgeInsets.all(10),
//                   decoration: BoxDecoration(
//                     color: MelColors.buttonColor, // Background color
//                     borderRadius: BorderRadius.circular(10), // Rounded corners
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [const HomeWidgte()],
//                   ),
//                 ),
//                 const SizedBox(height: 12),

//                 SizedBox(
//                   width: double.infinity,
//                   child: Card(
//                     color: Colors.white,
//                     child: Padding(
//                       padding: const EdgeInsets.all(10.0),
//                       child: Center(
//                         child: const Text(
//                           "15:00 PM - 23:00 PM",
//                           style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 5),
//                 CustomOutlinedButton(
//                   text: 'Clock In/Out',
//                   onTap: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(builder: (_) => ClockInScreen()),
//                     );
//                   },
//                 ),
//                 const SizedBox(height: 8),
//                 const Text(
//                   "All employees' schedule for today",
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//                 ),
//                 const SizedBox(height: 8),
//                 EmployeeCard(
//                   name: "Marius Franci",
//                   time: "08:00 AM - 15:00 PM",
//                   role: "Chef",
//                   imagePath: "images/c2.png",
//                 ),
//                 EmployeeCard(
//                   name: "Terry Kenter",
//                   time: "15:00 PM - 23:00 PM",
//                   role: "Bartender",
//                   imagePath: "images/c3.png",
//                 ),
//                 EmployeeCard(
//                   name: "Marius Franci",
//                   time: "08:00 AM - 15:00 PM",
//                   role: "Chef",
//                   imagePath: "images/c4.png",
//                 ),
//                 EmployeeCard(
//                   name: "Terry Kenter",
//                   time: "15:00 PM - 23:00 PM",
//                   role: "Bartender",
//                   imagePath: "images/c5.png",
//                 ),
//                 const SizedBox(height: 8),
//                 CustomButton(
//                   text: 'Manage Shedule',
//                   onTap: () {
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(builder: (_) => ManageScheduleScreen()),
//                     );
//                   },
//                 ),
//                 const SizedBox(height: 16),
//                 const Text(
//                   "Awaiting requests",
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
//                 ),
//                 const SizedBox(height: 8),
//                 RequestCard(
//                   title: "Time-off",
//                   count: 2,
//                   backgroundColor: Colors.red.shade100,
//                   textColor: Colors.red.shade700,
//                 ),
//                 RequestCard(
//                   title: "Shift Cover",
//                   count: 0,
//                   backgroundColor: Colors.red.shade100,
//                   textColor: Colors.red.shade700,
//                 ),
//                 RequestCard(
//                   title: "Time-off",
//                   count: 2,
//                   backgroundColor: Colors.red.shade100,
//                   textColor: Colors.red.shade700,
//                 ),
//                 RequestCard(
//                   title: "Shift Cover",
//                   count: 0,
//                   backgroundColor: Colors.red.shade100,
//                   textColor: Colors.red.shade700,
//                 ),
//               ],
//             ),
