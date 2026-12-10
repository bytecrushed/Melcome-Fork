import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

// Incident State class
class IncidentState {
  final AsyncStatus status;
  final String subject;
  final String details;
  final File? incidentFile;
  final Failure? errorMessage;

  IncidentState({
    this.status = AsyncStatus.initial,
    this.subject = '',
    this.details = '',
    this.incidentFile,
    this.errorMessage,
  });

  IncidentState copyWith({
    AsyncStatus? status,
    String? subject,
    String? details,
    File? incidentFile,
    bool clearIncidentFile = false,
    Failure? errorMessage,
  }) {
    return IncidentState(
      status: status ?? this.status,
      subject: subject ?? this.subject,
      details: details ?? this.details,
      incidentFile:
          clearIncidentFile ? null : incidentFile ?? this.incidentFile,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IncidentState &&
        other.status == status &&
        other.subject == subject &&
        other.details == details &&
        other.incidentFile == incidentFile &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        subject.hashCode ^
        details.hashCode ^
        incidentFile.hashCode ^
        errorMessage.hashCode;
  }
}

// StateNotifier for Incident Report
class IncidentStateNotifier extends StateNotifier<IncidentState> {
  final AppService appService;
  final Ref ref;

  IncidentStateNotifier({required this.appService, required this.ref})
    : super(IncidentState());

  void setSubject(String subject) {
    state = state.copyWith(subject: subject);
  }

  void setDetails(String details) {
    state = state.copyWith(details: details);
  }

  void setIncidentFile(File? file) {
    state = state.copyWith(incidentFile: file);
  }

  void clearIncidentFile() {
    state = state.copyWith(clearIncidentFile: true);
  }

  Future<void> reportIncident() async {
    state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;
      final staffID = authState.loginModel?.userId;

      if (token == null) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: Failure(message: 'Authentication token not found'),
        );
        return;
      }

      if (staffID == null) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: Failure(message: 'Staff ID not found'),
        );
        return;
      }

      if (state.incidentFile == null) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: Failure(message: 'Please attach a file'),
        );
        return;
      }

      final result = await appService.reportIncidence(
        shiftId: staffID,
        details: state.details,
        subject: state.subject,
        filePath: state.incidentFile!.path,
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

  bool validateIncidentDetails() {
    if (state.subject.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Subject cannot be empty'),
      );
      return false;
    }

    if (state.details.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Details cannot be empty'),
      );
      return false;
    }

    if (state.incidentFile == null) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Please attach a file'),
      );
      return false;
    }

    return true;
  }

  void resetState() {
    state = IncidentState();
  }
}

// Provider
final incidentStateNotifierProvider =
    StateNotifierProvider.autoDispose<IncidentStateNotifier, IncidentState>(
      (ref) => IncidentStateNotifier(
        appService: ref.read(appServiceProvider),
        ref: ref,
      ),
    );
