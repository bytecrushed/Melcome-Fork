import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/utils/toast_util.dart';
import 'package:path_provider/path_provider.dart';

class DocumentDownloadState {
  final bool isLoadingConfidentiality;
  final bool isLoadingHealthQuestionnaire;
  final bool hasViewedConfidentiality;
  final bool hasViewedHealthQuestionnaire;
  final String? error;

  DocumentDownloadState({
    this.isLoadingConfidentiality = false,
    this.isLoadingHealthQuestionnaire = false,
    this.hasViewedConfidentiality = false,
    this.hasViewedHealthQuestionnaire = false,
    this.error,
  });

  DocumentDownloadState copyWith({
    bool? isLoadingConfidentiality,
    bool? isLoadingHealthQuestionnaire,
    bool? hasViewedConfidentiality,
    bool? hasViewedHealthQuestionnaire,
    String? error,
  }) {
    return DocumentDownloadState(
      isLoadingConfidentiality:
          isLoadingConfidentiality ?? this.isLoadingConfidentiality,
      isLoadingHealthQuestionnaire:
          isLoadingHealthQuestionnaire ?? this.isLoadingHealthQuestionnaire,
      hasViewedConfidentiality:
          hasViewedConfidentiality ?? this.hasViewedConfidentiality,
      hasViewedHealthQuestionnaire:
          hasViewedHealthQuestionnaire ?? this.hasViewedHealthQuestionnaire,
      error: error,
    );
  }

  bool get canContinue =>
      hasViewedConfidentiality && hasViewedHealthQuestionnaire;
}

class DocumentDownloadNotifier extends StateNotifier<DocumentDownloadState> {
  DocumentDownloadNotifier() : super(DocumentDownloadState());

  Future<void> downloadAndOpenConfidentiality() async {
    state = state.copyWith(isLoadingConfidentiality: true, error: null);

    try {
      // Load PDF from assets
      final ByteData data = await rootBundle.load(
        'assets/docs/Staff Declaration of Confidentiality Form.pdf',
      );
      final bytes = data.buffer.asUint8List();

      // Get temporary directory
      final directory = await getTemporaryDirectory();
      final tempFile = File(
        '${directory.path}/Staff_Declaration_of_Confidentiality_Form.pdf',
      );

      // Write PDF to temporary tempFile
      await tempFile.writeAsBytes(bytes);

      final params = SaveFileDialogParams(sourceFilePath: tempFile.path);
      final filePath = await FlutterFileDialog.saveFile(params: params);

      // 4. Feedback
      if (filePath != null) {
        ToastUtil.showSuccess('File saved to your device');
      } else {
        ToastUtil.showWarning('File save cancelled');
      }

      // Open PDF with device's default PDF viewer
      // await OpenFile.open(file.path);

      state = state.copyWith(
        isLoadingConfidentiality: false,
        hasViewedConfidentiality: true,
      );
    } catch (e) {
      ToastUtil.showError('Failed to save document: $e');
      state = state.copyWith(
        isLoadingConfidentiality: false,
        error: 'Failed to save document: $e',
      );
    }
  }

  Future<void> downloadAndOpenHealthQuestionnaire() async {
    state = state.copyWith(isLoadingHealthQuestionnaire: true, error: null);

    try {
      // Load PDF from assets
      final ByteData data = await rootBundle.load(
        'assets/docs/MS Pre‐employment Health Questionnaire template.pdf',
      );
      final bytes = data.buffer.asUint8List();

      // Get temporary directory
      final directory = await getTemporaryDirectory();
      final tempFile = File(
        '${directory.path}/MS_Pre_employment_Health_Questionnaire_template.pdf',
      );

      // Write PDF to temporary tempFile
      await tempFile.writeAsBytes(bytes);

      final params = SaveFileDialogParams(sourceFilePath: tempFile.path);
      final filePath = await FlutterFileDialog.saveFile(params: params);

      // 4. Feedback
      if (filePath != null) {
        ToastUtil.showSuccess('File saved to your device');
      } else {
        ToastUtil.showWarning('File save cancelled');
      }

      // Open PDF with device's default PDF viewer
      // await OpenFile.open(file.path);

      state = state.copyWith(
        isLoadingHealthQuestionnaire: false,
        hasViewedHealthQuestionnaire: true,
      );
    } catch (e) {
      ToastUtil.showError('Failed to save document: $e');
      state = state.copyWith(
        isLoadingHealthQuestionnaire: false,
        error: 'Failed to save document: $e',
      );
    }
  }

  void clearError() {
    state = state.copyWith(error: null);
  }
}

final documentDownloadProvider =
    StateNotifierProvider<DocumentDownloadNotifier, DocumentDownloadState>(
      (ref) => DocumentDownloadNotifier(),
    );
