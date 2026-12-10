import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/location/location_view.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';
import 'package:melcombe/src/view/notifications/notification_view.dart';
import 'package:melcombe/src/view/shift/admin_shift_screen.dart';
import 'package:melcombe/src/view/staff/staff/staff_page.dart';

class ModulesScreen extends ConsumerStatefulWidget {
  const ModulesScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ModulesScreenState();
}

class _ModulesScreenState extends ConsumerState<ModulesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(authControllerProvider).refreshStatus.isInitial) {
        ref.read(authControllerProvider.notifier).refreshLogin();
      } else {
        ref
            .read(authControllerProvider.notifier)
            .updateRefreshStatus(AsyncStatus.initial);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> modules = [
      {
        "name": "Manage Staffs",
        'iconPath': IconsaxPlusLinear.people,
        "page": StaffPage(),
      },
      {
        "name": "Shifts",
        'iconPath': IconsaxPlusBroken.clock,
        "page": AdminShiftScreen(),
      },
      {
        "name": "Locations",
        'iconPath': IconsaxPlusLinear.location,
        "page": LocationScreen(),
      },

      {
        "name": "Notifications",
        'iconPath': IconsaxPlusLinear.notification,
        "page": NotificationScreen(),
      },
    ];

    final notificationCount = ref.watch(notificationProvider).unreadCount;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  HeaderText("Modules"),
                  IconButton(
                    icon: Badge.count(
                      count: notificationCount,
                      child: Icon(
                        IconsaxPlusLinear.notification,
                        color: MelColors.text1Color,
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const NotificationScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const BodyText('Welcome to Melcombe Security'),
              SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  itemCount: modules.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 20,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.3,
                  ),
                  itemBuilder: (context, index) {
                    final module = modules[index];
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (module['page'] == null) {
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => module['page'],
                          ),
                        );
                      },
                      child: Container(
                        height: 120,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: MelColors.secondaryColor.withValues(
                              alpha: 0.4,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 8,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: 48,
                                width: 48,
                                decoration: BoxDecoration(
                                  color: Color(0xffE3FCFE),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  module['iconPath'],
                                  size: 24,
                                  color: MelColors.primaryColor,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                module['name'],
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xff222222),
                                  letterSpacing: -0.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void navigateTo(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => page));
  }
}
