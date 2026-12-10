import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/staff.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

// Message State class
class MessageState {
  final AsyncStatus status;
  final int receiverId;
  final String subject;
  final String body;
  final Failure? errorMessage;
  final List<StaffModel> staffList;
  final AsyncStatus staffLoadingStatus;
  final Failure? staffErrorMessage;
  final StaffModel? selectedStaff;

  MessageState({
    this.status = AsyncStatus.initial,
    this.receiverId = 0,
    this.subject = '',
    this.body = '',
    this.errorMessage,
    this.staffList = const [],
    this.staffLoadingStatus = AsyncStatus.initial,
    this.staffErrorMessage,
    this.selectedStaff,
  });

  MessageState copyWith({
    AsyncStatus? status,
    int? receiverId,
    String? subject,
    String? body,
    Failure? errorMessage,
    List<StaffModel>? staffList,
    AsyncStatus? staffLoadingStatus,
    Failure? staffErrorMessage,
    StaffModel? selectedStaff,
  }) {
    return MessageState(
      status: status ?? this.status,
      receiverId: receiverId ?? this.receiverId,
      subject: subject ?? this.subject,
      body: body ?? this.body,
      errorMessage: errorMessage ?? this.errorMessage,
      staffList: staffList ?? this.staffList,
      staffLoadingStatus: staffLoadingStatus ?? this.staffLoadingStatus,
      staffErrorMessage: staffErrorMessage ?? this.staffErrorMessage,
      selectedStaff: selectedStaff ?? this.selectedStaff,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MessageState &&
        other.status == status &&
        other.receiverId == receiverId &&
        other.subject == subject &&
        other.body == body &&
        other.errorMessage == errorMessage &&
        other.staffLoadingStatus == staffLoadingStatus &&
        other.staffErrorMessage == staffErrorMessage &&
        other.selectedStaff == selectedStaff;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        receiverId.hashCode ^
        subject.hashCode ^
        body.hashCode ^
        errorMessage.hashCode ^
        staffList.hashCode ^
        staffLoadingStatus.hashCode ^
        staffErrorMessage.hashCode ^
        selectedStaff.hashCode;
  }
}

// StateNotifier for Message
class MessageStateNotifier extends StateNotifier<MessageState> {
  final AppService appService;
  final Ref ref;

  MessageStateNotifier({required this.appService, required this.ref})
    : super(MessageState());

  void setReceiverId(int receiverId) {
    state = state.copyWith(receiverId: receiverId);
  }

  void setSubject(String subject) {
    state = state.copyWith(subject: subject);
  }

  void setBody(String body) {
    state = state.copyWith(body: body);
  }

  void selectStaff(StaffModel staff) {
    state = state.copyWith(selectedStaff: staff, receiverId: staff.id ?? 0);
  }

  Future<void> fetchAllStaff() async {
    state = state.copyWith(
      staffLoadingStatus: AsyncStatus.loading,
      staffErrorMessage: null,
    );

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;

      if (token == null) {
        state = state.copyWith(
          staffLoadingStatus: AsyncStatus.error,
          staffErrorMessage: Failure(message: 'Authentication token not found'),
        );
        return;
      }

      final result = await appService.fetchAllStaff(token: token);

      result.fold(
        (failure) {
          state = state.copyWith(
            staffLoadingStatus: AsyncStatus.error,
            staffErrorMessage: failure,
          );
        },
        (staffList) {
          state = state.copyWith(
            staffList: staffList.items,
            staffLoadingStatus: AsyncStatus.success,
            staffErrorMessage: null,
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        staffLoadingStatus: AsyncStatus.error,
        staffErrorMessage: Failure(
          message: 'An unexpected error occurred when fetching staff',
        ),
      );
    }
  }

  Future<void> sendMessage() async {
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

      final result = await appService.sendMessage(
        receiverId: state.receiverId,
        subject: state.subject,
        body: state.body,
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

  bool validateMessageDetails() {
    if (state.receiverId <= 0) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Please select a receiver'),
      );
      return false;
    }

    if (state.subject.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Subject cannot be empty'),
      );
      return false;
    }

    if (state.body.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Message body cannot be empty'),
      );
      return false;
    }

    return true;
  }

  void resetState() {
    state = MessageState();
  }
}

// Provider
final messageStateNotifierProvider =
    StateNotifierProvider<MessageStateNotifier, MessageState>(
      (ref) => MessageStateNotifier(
        appService: ref.read(appServiceProvider),
        ref: ref,
      ),
    );
