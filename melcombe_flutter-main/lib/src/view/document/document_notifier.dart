import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';

// Document State class
class DocumentState {
  final AsyncStatus status;
  final String subject;
  final File? documentFile;
  final Failure? errorMessage;

  DocumentState({
    this.status = AsyncStatus.initial,
    this.subject = '',
    this.documentFile,
    this.errorMessage,
  });

  DocumentState copyWith({
    AsyncStatus? status,
    String? subject,
    File? documentFile,
    bool clearDocumentFile = false,
    Failure? errorMessage,
  }) {
    return DocumentState(
      status: status ?? this.status,
      subject: subject ?? this.subject,
      documentFile:
          clearDocumentFile ? null : documentFile ?? this.documentFile,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DocumentState &&
        other.status == status &&
        other.subject == subject &&
        other.documentFile == documentFile &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode {
    return status.hashCode ^
        subject.hashCode ^
        documentFile.hashCode ^
        errorMessage.hashCode;
  }
}

// StateNotifier for Document
class DocumentStateNotifier extends StateNotifier<DocumentState> {
  final AppService appService;
  final Ref ref;

  DocumentStateNotifier({required this.appService, required this.ref})
    : super(DocumentState());

  void setSubject(String subject) {
    state = state.copyWith(subject: subject);
  }

  void setDocumentFile(File? file) {
    state = state.copyWith(documentFile: file);
  }

  void clearDocumentFile() {
    state = state.copyWith(clearDocumentFile: true);
  }

  Future<void> sendDocument() async {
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

      if (state.documentFile == null) {
        state = state.copyWith(
          status: AsyncStatus.error,
          errorMessage: Failure(message: 'Please attach a document'),
        );
        return;
      }

      final result = await appService.sendDocument(
        doc: state.documentFile!.path,
        subject: state.subject,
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

  bool validateDocumentDetails() {
    if (state.subject.isEmpty) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Subject cannot be empty'),
      );
      return false;
    }

    if (state.documentFile == null) {
      state = state.copyWith(
        status: AsyncStatus.error,
        errorMessage: Failure(message: 'Please attach a document'),
      );
      return false;
    }

    return true;
  }

  void resetState() {
    state = DocumentState();
  }
}

// Provider
final documentStateNotifierProvider =
    StateNotifierProvider.autoDispose<DocumentStateNotifier, DocumentState>(
      (ref) => DocumentStateNotifier(
        appService: ref.read(appServiceProvider),
        ref: ref,
      ),
    );
