import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:melcombe/src/service/remote_config/remote_config_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/change_password/change_password_screen.dart';
import 'package:melcombe/src/view/widgets/app_update_dialog.dart';
import 'package:melcombe/src/view/widgets/confirmation_dialog.dart';
import 'package:melcombe/src/view/home/home_screen.dart';
import 'package:melcombe/src/view/login/login_screen.dart';
import 'package:melcombe/src/view/onboarding/document_download_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => SplashScreenState();
}

class SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.repeat(reverse: true);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _requestLocationPermission();
      await _checkForUpdate();
      ref.read(authControllerProvider.notifier).initialize();
      final authState = ref.read(authControllerProvider);
      if (authState.authStatus.isAuthenticated &&
          authState.loginModel != null) {
        await Future.delayed(const Duration(seconds: 3));
        if (mounted) {
          if (authState.loginModel?.updatedPassword == false) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder:
                    (context) => const ChangePasswordScreen(
                      isChangePasswordFromProfile: false,
                    ),
              ),
            );
          } else if (authState.loginModel?.onboardingStep ==
              'documents_download') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          } else if (authState.loginModel?.onboardingStep == 'privacy_policy') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          } else if (authState.loginModel?.onboardingStep == 'staff_info') {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          } else if (authState.loginModel?.profileStatus == "pending" &&
              authState.loginModel?.role == "guard") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Home()),
            );
          } else if (authState.loginModel?.profileStatus == "reviewing" &&
              authState.loginModel?.role == "guard") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Home()),
            );
          } else if (authState.loginModel?.profileStatus == "confirmed" ||
              authState.loginModel?.role == "admin") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Home()),
            );
          } else if (authState.loginModel?.profileStatus == "incomplete" &&
              authState.loginModel?.role == "guard") {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const Home()),
            );
          }
        }
      } else {
        _navigateToLogin();
      }
    });
  }

  Future<void> _checkForUpdate() async {
    try {
      final service = await RemoteConfigService.init();
      final info = await service.checkForUpdate();
      if (info.hasNewVersion && mounted) {
        await showAppUpdateDialog(context, info);
      }
    } catch (_) {
      // Remote config failure should not block the app
    }
  }

  Future<void> _requestLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    } else if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        showConfirmationDialog(
          context: context,
          title: 'Location Required',
          message:
              'Location access is needed for clock-in and other actions. Please enable it in your device settings.',
          confirmButtonText: 'Open Settings',
          cancelButtonText: 'Cancel',
          type: ConfirmationDialogType.success,
          onConfirm: () async => Geolocator.openAppSettings(),
        );
      }
    }
  }

  void _navigateToLogin() async {
    await Future.delayed(const Duration(seconds: 3));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          Theme.of(context).colorScheme.surface, // Dark professional background
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Image.asset("images/melcombe.png"),
          ),
        ),
      ),
    );
  }
}
