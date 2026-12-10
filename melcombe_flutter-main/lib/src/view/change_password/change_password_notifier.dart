import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/utils/secure_storage_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

// Login State class
class ChangePasswordState {
  final AsyncStatus status;
  final String confirmPassword;
  final String password;
  final bool passwordVisible;
  final bool confirmPasswordVisible;
  final Failure? failure;

  ChangePasswordState({
    this.status = AsyncStatus.initial,
    this.confirmPassword = '',
    this.password = '',

    this.passwordVisible = false,
    this.confirmPasswordVisible = false,
    this.failure,
  });

  ChangePasswordState copyWith({
    AsyncStatus? status,
    String? confirmPassword,
    String? password,
    bool? passwordVisible,
    bool? confirmPasswordVisible,
    ValueGetter<Failure?>? failure,
  }) {
    return ChangePasswordState(
      status: status ?? this.status,
      confirmPassword: confirmPassword ?? this.confirmPassword,
      password: password ?? this.password,
      passwordVisible: passwordVisible ?? this.passwordVisible,
      confirmPasswordVisible:
          confirmPasswordVisible ?? this.confirmPasswordVisible,
      failure: failure != null ? failure() : this.failure,
    );
  }
}

// StateNotifier for Login
class ChangePasswordNotifier extends StateNotifier<ChangePasswordState> {
  final AppService authService;
  final SecureStorageService secureStorageService;
  final Ref ref;

  ChangePasswordNotifier({
    required this.authService,
    required this.secureStorageService,
    required this.ref,
  }) : super(ChangePasswordState());

  void setConfirmPassword(String confirmPassword) {
    state = state.copyWith(confirmPassword: confirmPassword.trim());
  }

  void setPassword(String password) {
    state = state.copyWith(password: password.trim());
  }

  void togglePasswordVisibility() {
    state = state.copyWith(passwordVisible: !state.passwordVisible);
  }

  void toggleConfirmPasswordVisibility() {
    state = state.copyWith(
      confirmPasswordVisible: !state.confirmPasswordVisible,
    );
  }

  Future<void> changePassword() async {
    state = state.copyWith(status: AsyncStatus.loading, failure: () => null);

    final AuthState authState = ref.read(authControllerProvider);

    final result = await authService.changePassword(
      staffID: authState.loginModel!.userId!,
      newPassword: state.password,
      token: authState.loginModel!.accessToken!,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          status: AsyncStatus.error,
          failure: () => failure,
        );
      },
      (success) async {
        final AuthState updatedAuthState = authState.copyWith(
          loginModel: authState.loginModel!.copyWith(
            updatedPassword: true,
            onboardingStep: 'documents_download',
          ),
        );

        await secureStorageService.write(
          key: 'password',
          value: state.password,
        );

        ref
            .read(authControllerProvider.notifier)
            .login(updatedAuthState.loginModel!);
        state = state.copyWith(
          status: AsyncStatus.success,
          failure: () => null,
        );
      },
    );
  }

  void resetState() {
    state = ChangePasswordState();
  }
}

// Provider
final changePasswordNotifierProvider =
    StateNotifierProvider<ChangePasswordNotifier, ChangePasswordState>(
      (ref) => ChangePasswordNotifier(
        authService: ref.read(appServiceProvider),
        secureStorageService: ref.read(secureStorageProvider),
        ref: ref,
      ),
    );
