import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/service/fcm/fcm_service.dart';
import 'package:melcombe/src/utils/secure_storage_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';

// Login State class
class LoginState {
  final AsyncStatus status;
  final String email;
  final String password;
  final bool passwordVisible;
  final String? errorMessage;

  LoginState({
    this.status = AsyncStatus.initial,
    this.email = '',
    this.password = '',
    this.passwordVisible = false,
    this.errorMessage,
  });

  LoginState copyWith({
    AsyncStatus? status,
    String? email,
    String? password,
    bool? passwordVisible,
    String? errorMessage,
  }) {
    return LoginState(
      status: status ?? this.status,
      email: email ?? this.email,
      password: password ?? this.password,
      passwordVisible: passwordVisible ?? this.passwordVisible,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LoginState &&
        other.status == status &&
        other.email == email &&
        other.password == password &&
        other.passwordVisible == passwordVisible &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        email.hashCode ^
        password.hashCode ^
        passwordVisible.hashCode ^
        errorMessage.hashCode;
  }
}

// StateNotifier for Login
class LoginStateNotifier extends StateNotifier<LoginState> {
  final AppService authService;
  final SecureStorageService secureStorageService;
  final Ref ref;

  LoginStateNotifier({
    required this.authService,
    required this.secureStorageService,
    required this.ref,
  }) : super(LoginState());

  void setEmail(String email) {
    state = state.copyWith(email: email);
  }

  void setPassword(String password) {
    state = state.copyWith(password: password.trim());
  }

  void togglePasswordVisibility() {
    state = state.copyWith(passwordVisible: !state.passwordVisible);
  }

  Future<void> login() async {
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    // Reset all state notifiers
    // ref.read(attendanceNotifierProvider.notifier).resetState();
    // ref.read(dashboardNotifierProvider.notifier).resetState();
    // ref.read(shiftNotifierProvider.notifier).resetState();
    // ref.read(createShiftNotifierProvider.notifier).resetState();
    // ref.read(editShiftNotifierProvider.notifier).resetState();
    // ref.read(signupNotifierProvider.notifier).resetState();
    // ref.read(locationNotifierProvider.notifier).resetState();
    final fcmService = ref.read(fcmServiceProvider);
    await fcmService.requestPermission();
    final fcmToken = await fcmService.getToken();

    final result = await authService.login(
      email: state.email,
      password: state.password,
      fcmToken: fcmToken ?? '',
      platform: Platform.operatingSystem,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: failure.message,
        );
      },
      (loginModel) async {
        // Save login credentials in secure storage
        await secureStorageService.write(key: 'email', value: state.email);
        await secureStorageService.write(
          key: 'password',
          value: state.password,
        );

        ref
            .read(authControllerProvider.notifier)
            .updateRefreshStatus(AsyncStatus.success);

        // Get FCM token after successful login

        if (Platform.isIOS) {}

        // If we got a valid FCM token, update the login model
        if (fcmToken != null) {
          loginModel = loginModel.copyWith(fcmToken: fcmToken);

          // You can add code here to send the FCM token to your backend
          // if your API supports updating it separately
        }

        // Configure FCM message handling
        fcmService.configureMessageHandling();
        fcmService.setupInitialMessageHandling();

        // Save the updated login model
        ref.read(authControllerProvider.notifier).login(loginModel);
        state = state.copyWith(status: AsyncStatus.success, errorMessage: null);
      },
    );
  }

  void resetState() {
    state = LoginState();
  }
}

// Provider
final loginStateNotifierProvider =
    StateNotifierProvider<LoginStateNotifier, LoginState>(
      (ref) => LoginStateNotifier(
        authService: ref.read(appServiceProvider),
        secureStorageService: ref.read(secureStorageProvider),
        ref: ref,
      ),
    );

enum AsyncStatus {
  initial,
  loading,
  success,
  error;

  bool get isLoading => this == AsyncStatus.loading;
  bool get isSuccess => this == AsyncStatus.success;
  bool get isError => this == AsyncStatus.error;
  bool get isInitial => this == AsyncStatus.initial;
}
