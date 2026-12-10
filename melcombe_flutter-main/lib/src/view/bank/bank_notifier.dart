import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart'; // Import for AsyncStatus

// Bank State class
class BankState {
  final AsyncStatus status;
  final String accountName;
  final String accountNumber;
  final String sortCode;
  final String bankName;
  final Failure? errorMessage;

  BankState({
    this.status = AsyncStatus.initial,
    this.accountName = '',
    this.accountNumber = '',
    this.sortCode = '',
    this.bankName = '',
    this.errorMessage,
  });

  BankState copyWith({
    AsyncStatus? status,
    String? accountName,
    String? accountNumber,
    String? sortCode,
    String? bankName,
    Failure? errorMessage,
  }) {
    return BankState(
      status: status ?? this.status,
      accountName: accountName ?? this.accountName,
      accountNumber: accountNumber ?? this.accountNumber,
      sortCode: sortCode ?? this.sortCode,
      bankName: bankName ?? this.bankName,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BankState &&
        other.status == status &&
        other.accountName == accountName &&
        other.accountNumber == accountNumber &&
        other.sortCode == sortCode &&
        other.bankName == bankName &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        accountName.hashCode ^
        accountNumber.hashCode ^
        sortCode.hashCode ^
        bankName.hashCode ^
        errorMessage.hashCode;
  }
}

// StateNotifier for Bank Details
class BankStateNotifier extends StateNotifier<BankState> {
  final AppService appService;
  final Ref ref;

  BankStateNotifier({required this.appService, required this.ref})
    : super(BankState());

  void setAccountName(String accountName) {
    state = state.copyWith(accountName: accountName);
  }

  void setAccountNumber(String accountNumber) {
    state = state.copyWith(accountNumber: accountNumber);
  }

  void setSortCode(String sortCode) {
    state = state.copyWith(sortCode: sortCode);
  }

  void setBankName(String bankName) {
    state = state.copyWith(bankName: bankName);
  }

  Future<void> uploadBankDetails() async {
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;

      if (token == null) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: Failure(message: 'Authentication token not found'),
        );
        return;
      }

      final result = await appService.uploadBankDetails(
        accountName: state.accountName,
        accountNumber: state.accountNumber,
        sortCode: state.sortCode,
        bankName: state.bankName,
        token: token,
      );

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

  bool validateBankDetails() {
    // Basic validation for bank details
    if (state.accountName.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Account name cannot be empty'),
      );
      return false;
    }

    if (state.accountNumber.isEmpty || state.accountNumber.length < 8) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Please enter a valid account number'),
      );
      return false;
    }

    if (state.sortCode.isEmpty || state.sortCode.length < 6) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Please enter a valid sort code'),
      );
      return false;
    }

    if (state.bankName.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Bank name cannot be empty'),
      );
      return false;
    }

    return true;
  }

  void resetState() {
    state = BankState();
  }
}

// Provider
final bankStateNotifierProvider =
    StateNotifierProvider<BankStateNotifier, BankState>(
      (ref) =>
          BankStateNotifier(appService: ref.read(appServiceProvider), ref: ref),
    );
