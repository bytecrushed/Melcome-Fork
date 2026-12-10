import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/login.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/service/cache/sdk_shared_preferences.dart';
import 'package:melcombe/src/service/cache/sdk_shared_preferences_impl.dart';
import 'package:melcombe/src/service/fcm/fcm_service.dart';
import 'package:melcombe/src/utils/secure_storage_service.dart';
import 'package:melcombe/src/view/attendance/attendance_notifier.dart';
import 'package:melcombe/src/view/dashboard/dashboard_notifier.dart';
import 'package:melcombe/src/view/location/location_notifier.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';
import 'package:melcombe/src/view/shift/create_shift/create_shift_notifier.dart';
import 'package:melcombe/src/view/shift/edit_shift/edit_shift_notifier.dart';
import 'package:melcombe/src/view/shift/shift_notifier.dart';
import 'package:melcombe/src/view/signup/signup_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';
import 'package:melcombe/src/view/update_rejected_fields/update_rejected_fields_notifier.dart';
import 'package:melcombe/src/view/update_staff_information/update_staff_information_notifier.dart';

enum AuthStatus {
  authenticated,
  unAuthenticated;

  bool get isAuthenticated => this == AuthStatus.authenticated;
  bool get isUnAuthenticated => this == AuthStatus.unAuthenticated;
}

class AuthState {
  final LoginModel? loginModel;
  final AuthStatus authStatus;
  final AsyncStatus refreshStatus;

  AuthState({
    required this.loginModel,
    required this.authStatus,
    this.refreshStatus = AsyncStatus.initial,
  });

  factory AuthState.initial() {
    return AuthState(loginModel: null, authStatus: AuthStatus.unAuthenticated);
  }

  AuthState copyWith({
    LoginModel? loginModel,
    AuthStatus? authStatus,
    AsyncStatus? refreshStatus,
  }) {
    return AuthState(
      loginModel: loginModel ?? this.loginModel,
      authStatus: authStatus ?? this.authStatus,
      refreshStatus: refreshStatus ?? this.refreshStatus,
    );
  }

  @override
  String toString() =>
      'AuthState(loginModel: $loginModel, authStatus: $authStatus)';
}

class AuthController extends StateNotifier<AuthState> {
  final SecureStorageService secureStorageService;
  final AppService appService;
  final SDKSharedPreferences sharedPreferences;
  final Ref ref;

  AuthController({
    required this.secureStorageService,
    required this.appService,
    required this.sharedPreferences,
    required this.ref,
  }) : super(AuthState.initial());

  void initialize() {
    final storedLogin = sharedPreferences.getString('loginModel');
    if (storedLogin != null) {
      final loginModel = LoginModel.fromJson(storedLogin);
      state = AuthState(
        loginModel: loginModel,
        authStatus: AuthStatus.authenticated,
      );
    } else {
      state = AuthState.initial();
    }
  }

  void login(LoginModel loginModel) {
    state = AuthState(
      loginModel: loginModel,
      authStatus: AuthStatus.authenticated,
    );

    // Save the login model to shared preferences
    sharedPreferences.setString('loginModel', loginModel.toJson());
  }

  Future<void> refreshLogin() async {
    try {
      state = state.copyWith(refreshStatus: AsyncStatus.loading);

      final email = await secureStorageService.read(key: 'email');
      final password = await secureStorageService.read(key: 'password');

      // Attempt Auto-Login with Credentials (Get fresh token)
      if (email != null && password != null) {
        final fcmService = ref.read(fcmServiceProvider);
        await fcmService.requestPermission();
        final fcmToken = await fcmService.getToken();

        final result = await appService.login(
          email: email,
          password: password,
          fcmToken: fcmToken ?? '',
          platform: Platform.operatingSystem,
        );

        result.fold(
          (failure) {
            _loadFromSharedPrefs();
          },
          (loginModel) {
            login(loginModel);
          },
        );
      } else {
        _loadFromSharedPrefs();
      }

      state = state.copyWith(refreshStatus: AsyncStatus.success);
    } catch (e) {
      state = state.copyWith(authStatus: AuthStatus.unAuthenticated);
    }
  }

  void updateRefreshStatus(AsyncStatus status) {
    state = state.copyWith(refreshStatus: status);
  }

  void _loadFromSharedPrefs() {
    final storedLogin = sharedPreferences.getString('loginModel');
    if (storedLogin != null) {
      final loginModel = LoginModel.fromJson(storedLogin);
      state = AuthState(
        loginModel: loginModel,
        authStatus: AuthStatus.authenticated,
      );
    } else {
      state = state.copyWith(authStatus: AuthStatus.unAuthenticated);
    }
  }

  Future<void> logout() async {
    // Remove the login model from shared preferences
    await sharedPreferences.remove('loginModel');

    print('User logged out, clearing state notifiers.');
    // Reset all state notifiers
    ref.read(attendanceNotifierProvider.notifier).resetState();
    ref.read(dashboardNotifierProvider.notifier).resetState();
    ref.read(shiftNotifierProvider.notifier).resetState();
    ref.read(createShiftNotifierProvider.notifier).resetState();
    ref.read(editShiftNotifierProvider.notifier).resetState();
    ref.read(signupNotifierProvider.notifier).resetState();
    ref.read(locationNotifierProvider.notifier).resetState();
    ref.read(loginStateNotifierProvider.notifier).resetState();
    ref.read(staffNotifierProvider.notifier).resetDownloadState();
    ref.read(staffNotifierProvider.notifier).resetVerificationState();

    state = AuthState(loginModel: null, authStatus: AuthStatus.unAuthenticated);

    ref.read(staffNotifierProvider.notifier).resetState();
    ref.read(notificationProvider.notifier).resetState();
    ref.invalidate(updateStaffInformationProvider);
    ref.invalidate(updateRejectedFieldsProvider);
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(
    secureStorageService: ref.read(secureStorageProvider),
    appService: ref.read(appServiceProvider),
    sharedPreferences: SDKSharedPreferencesImpl(),
    ref: ref,
  ),
);
