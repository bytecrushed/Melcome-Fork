import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/firebase_options.dart';
import 'package:melcombe/src/service/cache/sdk_shared_preferences_impl.dart';
import 'package:melcombe/src/view/splash/splash_screen.dart';
import 'package:melcombe/src/view/widgets/fcm_token_updater.dart';
import 'package:oktoast/oktoast.dart';
import 'package:talker/talker.dart';

late Talker talker;

// Background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you need to ensure Firebase is initialized for background handlers
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  print("Handling a background message: ${message.messageId}");
  // You can perform additional background tasks here
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Set up background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  talker = Talker(
    settings: TalkerSettings(
      colors: {
        TalkerLogType.info.key: AnsiPen()..magenta(),
        // YourCustomLog.logKey: AnsiPen()..green(),
      },
      titles: {
        TalkerLogType.exception.key: 'Whatever you want',
        TalkerLogType.error.key: 'E',
        TalkerLogType.info.key: 'i',
      },
    ),
  );
  await SDKSharedPreferencesImpl().init();

  runApp(ProviderScope(child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return OKToast(
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Timesheet App',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: Colors.grey[50],
          fontFamily: 'Inter',
          colorScheme: ColorScheme.light(
            primary: MelColors.primaryColor,
            surface: Colors.white,
            onPrimary: Colors.white,
          ),
        ),
        home: FCMTokenUpdater(child: SplashScreen()),
      ),
    );
  }
}
