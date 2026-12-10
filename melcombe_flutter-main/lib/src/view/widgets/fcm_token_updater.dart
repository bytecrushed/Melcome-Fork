import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/fcm/fcm_service.dart';

class FCMTokenUpdater extends ConsumerStatefulWidget {
  final Widget child;

  const FCMTokenUpdater({super.key, required this.child});

  @override
  ConsumerState<FCMTokenUpdater> createState() => _FCMTokenUpdaterState();
}

class _FCMTokenUpdaterState extends ConsumerState<FCMTokenUpdater> {
  @override
  void initState() {
    super.initState();
    _initializeFCM();
  }

  Future<void> _initializeFCM() async {
    final fcmService = ref.read(fcmServiceProvider);

    // Request notification permissions
    await fcmService.requestPermission();

    // Configure message handling
    fcmService.configureMessageHandling();
    fcmService.setupInitialMessageHandling();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
