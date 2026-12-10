import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

// Forgot Password State class
class ForgotPasswordState {
  final AsyncStatus status;
  final String email;
  final String? errorMessage;

  ForgotPasswordState({
    this.status = AsyncStatus.initial,
    this.email = '',
    this.errorMessage,
  });

  ForgotPasswordState copyWith({
    AsyncStatus? status,
    String? email,
    String? errorMessage,
  }) {
    return ForgotPasswordState(
      status: status ?? this.status,
      email: email ?? this.email,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ForgotPasswordState &&
        other.status == status &&
        other.email == email &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return status.hashCode ^ email.hashCode ^ errorMessage.hashCode;
  }
}

// StateNotifier for Forgot Password
class ForgotPasswordNotifier extends StateNotifier<ForgotPasswordState> {
  final AppService appService;

  ForgotPasswordNotifier({required this.appService})
    : super(ForgotPasswordState());

  void setEmail(String email) {
    state = state.copyWith(email: email);
  }

  Future<void> resetPassword() async {
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    final result = await appService.resetPassword(email: state.email);

    result.fold(
      (failure) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: failure.message,
        );
      },
      (_) {
        state = state.copyWith(status: AsyncStatus.success, errorMessage: null);
      },
    );
  }

  void resetState() {
    state = ForgotPasswordState();
  }
}

// Provider
final forgotPasswordNotifierProvider =
    StateNotifierProvider<ForgotPasswordNotifier, ForgotPasswordState>(
      (ref) => ForgotPasswordNotifier(appService: ref.read(appServiceProvider)),
    );
