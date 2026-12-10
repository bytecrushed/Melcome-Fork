import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

// Signup State class
class SignupState {
  final AsyncStatus status;
  final String email;
  final Failure? errorMessage;

  const SignupState({
    this.status = AsyncStatus.initial,
    this.email = '',
    this.errorMessage,
  });

  SignupState copyWith({
    AsyncStatus? status,
    String? email,
    Failure? errorMessage,
  }) {
    return SignupState(
      status: status ?? this.status,
      email: email ?? this.email,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SignupState &&
        other.status == status &&
        other.email == email &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return status.hashCode ^ email.hashCode ^ errorMessage.hashCode;
  }

  @override
  String toString() {
    return 'SignupState(status: $status, email: $email, errorMessage: $errorMessage)';
  }
}

// StateNotifier for Signup
class SignupNotifier extends StateNotifier<SignupState> {
  final AppService authService;

  SignupNotifier({required this.authService}) : super(const SignupState());

  void setEmail(String email) {
    state = state.copyWith(email: email);
  }

  Future<void> signup() async {
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    try {
      final result = await authService.register(email: state.email);

      result.fold(
        (failure) {
          state = state.copyWith(
            status: AsyncStatus.error,
            errorMessage: failure,
          );
        },
        (success) {
          state = state.copyWith(
            status: AsyncStatus.success,
            errorMessage: null,
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'An unexpected error occurred'),
      );
    }
  }

  // Method to reset state if needed
  void resetState() {
    state = const SignupState();
  }
}

// Updated Provider
final signupNotifierProvider =
    StateNotifierProvider<SignupNotifier, SignupState>(
      (ref) => SignupNotifier(authService: ref.watch(appServiceProvider)),
    );
