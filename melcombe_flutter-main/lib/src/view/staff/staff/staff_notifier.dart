import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/models/user_profile_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/utils/encrypted_file_util.dart';
import 'package:melcombe/src/utils/file_utils.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:melcombe/src/view/staff/staff/staff_state.dart';
import 'package:oktoast/oktoast.dart';

class StaffNotifier extends StateNotifier<StaffState> {
  final AppService appService;
  final Ref ref;

  Timer? _debounceTimer;

  StaffNotifier({required this.appService, required this.ref})
    : super(StaffState());

  Future<void> fetchAllStaff({int page = 1, bool isLoadMore = false}) async {
    if (!isLoadMore) {
      state = state.copyWith(
        allStaffStatus: AsyncStatus.loading,
        error: () => null,
      );
    } else {
      state = state.copyWith(isLoadingMore: true);
    }

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;

      if (token == null) {
        state = state.copyWith(
          allStaffStatus: AsyncStatus.error,
          error: () => Failure(message: 'Authentication token not found'),
        );
        return;
      }

      final result = await appService.fetchAllStaff(
        token: token,
        page: page,
        limit: 20,
      );

      result.fold(
        (failure) {
          state = state.copyWith(
            allStaffStatus: AsyncStatus.error,
            error: () => failure,
            isLoadingMore: false,
          );
        },
        (paginatedStaff) {
          final newStaffList = paginatedStaff.items ?? [];
          final updatedList =
              isLoadMore ? [...state.allStaff, ...newStaffList] : newStaffList;

          state = state.copyWith(
            allStaffStatus: AsyncStatus.success,
            error: () => null,

            allStaff: updatedList,
            totalStaff: paginatedStaff.total,
            currentStaffPage: paginatedStaff.page,
            isLoadingMore: false,
            totalStaffPages:
                paginatedStaff.total != null && paginatedStaff.pageSize != null
                    ? (paginatedStaff.total! / paginatedStaff.pageSize!).ceil()
                    : null,
            hasMoreStaff:
                paginatedStaff.page != null &&
                paginatedStaff.total != null &&
                paginatedStaff.pageSize != null &&
                (paginatedStaff.page! * paginatedStaff.pageSize!) <
                    paginatedStaff.total!,
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        allStaffStatus: AsyncStatus.error,
        error: () => Failure(message: 'An unexpected error occurred'),
      );
    }
  }

  Future<void> loadMoreStaff() async {
    if (state.hasMoreStaff && !state.isLoadingMore) {
      final nextPage = (state.currentStaffPage ?? 0) + 1;
      await fetchAllStaff(page: nextPage, isLoadMore: true);
    }
  }

  Future<void> fetchPendingStaff() async {
    state = state.copyWith(
      pendingStaffStatus: AsyncStatus.loading,
      error: () => null,
    );

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;

      if (token == null) {
        state = state.copyWith(
          pendingStaffStatus: AsyncStatus.error,
          error: () => Failure(message: 'Authentication token not found'),
        );
        return;
      }

      final result = await appService.fetchPendingUsers(token: token);

      result.fold(
        (failure) {
          state = state.copyWith(
            pendingStaffStatus: AsyncStatus.error,
            error: () => failure,
          );
        },
        (data) {
          state = state.copyWith(
            pendingStaffStatus: AsyncStatus.success,
            pendingStaff: data,
            error: () => null,
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        pendingStaffStatus: AsyncStatus.error,
        error: () => Failure(message: 'An unexpected error occurred'),
      );
    }
  }

  Future<void> fetchUserProfile(int staffId) async {
    state = state.copyWith(
      userProfileStatus: AsyncStatus.loading,
      profileError: () => null,
    );

    final authState = ref.read(authControllerProvider);
    final token = authState.loginModel?.accessToken;

    if (token == null) {
      state = state.copyWith(
        userProfileStatus: AsyncStatus.error,
        profileError: () => Failure(message: 'Authentication token not found'),
      );
      return;
    }

    final result = await appService.fetchUserProfile(
      staffId: staffId,
      token: token,
    );

    result.fold(
      (failure) {
        state = state.copyWith(
          userProfileStatus: AsyncStatus.error,
          profileError: () => failure,
        );
      },
      (data) async {
        final Map<String, bool?> initialVerificationState =
            _initializeVerificationState(data);

        // Set state first before downloading
        state = state.copyWith(
          userProfileStatus: AsyncStatus.success,
          userProfile: data,
          fieldVerificationState: initialVerificationState,
          profileError: () => null,
        );

        // Download profile picture after state is set
        await downloadFileOnly(fieldName: 'profilePic', staffId: staffId);
      },
    );
  }

  // Helper method to initialize the verification state from UserProfile
  Map<String, bool?> _initializeVerificationState(UserProfile profile) {
    final Map<String, bool?> verificationState = {};

    if (profile.verification?.checks != null) {
      final checks = profile.verification!.checks!;

      if (checks.badgePic?.submitted == true) {
        verificationState['badgePic'] =
            checks.badgePic?.verified == true ? true : null;
      }
      if (checks.profilePic?.submitted == true) {
        verificationState['profilePic'] =
            checks.profilePic?.verified == true ? true : null;
      }
      if (checks.cv?.submitted == true) {
        verificationState['cv'] = checks.cv?.verified == true ? true : null;
      }
      if (checks.address?.submitted == true) {
        verificationState['address'] =
            checks.address?.verified == true ? true : null;
      }
      if (checks.historyConfirmed?.submitted == true) {
        verificationState['historyConfirmed'] =
            checks.historyConfirmed?.verified == true ? true : null;
      }
      if (checks.niUtr?.submitted == true) {
        verificationState['niUtr'] =
            checks.niUtr?.verified == true ? true : null;
      }
      if (checks.identity?.submitted == true) {
        verificationState['identity'] =
            checks.identity?.verified == true ? true : null;
      }
      if (checks.rightToWrk?.submitted == true) {
        verificationState['rightToWrk'] =
            checks.rightToWrk?.verified == true ? true : null;
      }
      if (checks.britShareId?.submitted == true) {
        verificationState['britShareId'] =
            checks.britShareId?.verified == true ? true : null;
      }
      if (checks.ni?.submitted == true) {
        verificationState['ni'] = checks.ni?.verified == true ? true : null;
      }
      if (checks.drivingStatus?.submitted == true) {
        verificationState['drivingStatus'] =
            checks.drivingStatus?.verified == true ? true : null;
      }
      if (checks.workPreference?.submitted == true) {
        verificationState['workPreference'] =
            checks.workPreference?.verified == true ? true : null;
      }
      if (checks.qualityPolicy?.submitted == true) {
        verificationState['qualityPolicy'] =
            checks.qualityPolicy?.verified == true ? true : null;
      }
      if (checks.hasOtherJob?.submitted == true) {
        verificationState['hasOtherJob'] =
            checks.hasOtherJob?.verified == true ? true : null;
      }
      if (checks.emergencyContact?.submitted == true) {
        verificationState['emergencyContact'] =
            checks.emergencyContact?.verified == true ? true : null;
      }
      if (checks.emergencyNumber?.submitted == true) {
        verificationState['emergencyNumber'] =
            checks.emergencyNumber?.verified == true ? true : null;
      }
      if (checks.preferedName?.submitted == true) {
        verificationState['preferedName'] =
            checks.preferedName?.verified == true ? true : null;
      }
      if (checks.hSPolicy?.submitted == true) {
        verificationState['hSPolicy'] =
            checks.hSPolicy?.verified == true ? true : null;
      }
      if (checks.complaintsPolicy?.submitted == true) {
        verificationState['complaintsPolicy'] =
            checks.complaintsPolicy?.verified == true ? true : null;
      }
      if (checks.dob?.submitted == true) {
        verificationState['dob'] = checks.dob?.verified == true ? true : null;
      }
      if (checks.pensionPayment?.submitted == true) {
        verificationState['pensionPayment'] =
            checks.pensionPayment?.verified == true ? true : null;
      }
      if (checks.fullName?.submitted == true) {
        verificationState['fullName'] =
            checks.fullName?.verified == true ? true : null;
      }
      if (checks.relationshipWitCntat?.submitted == true) {
        verificationState['relationshipWitCntat'] =
            checks.relationshipWitCntat?.verified == true ? true : null;
      }
      if (checks.creditCheck?.submitted == true) {
        verificationState['creditCheck'] =
            checks.creditCheck?.verified == true ? true : null;
      }
      if (checks.badge?.submitted == true) {
        verificationState['badge'] =
            checks.badge?.verified == true ? true : null;
      }
      if (checks.phone?.submitted == true) {
        verificationState['phone'] =
            checks.phone?.verified == true ? true : null;
      }
      if (checks.utr?.submitted == true) {
        verificationState['utr'] = checks.utr?.verified == true ? true : null;
      }
      if (checks.jobCircumstance?.submitted == true) {
        verificationState['jobCircumstance'] =
            checks.jobCircumstance?.verified == true ? true : null;
      }
      if (checks.shareCode?.submitted == true) {
        verificationState['shareCode'] =
            checks.shareCode?.verified == true ? true : null;
      }
      if (checks.badgeExp?.submitted == true) {
        verificationState['badgeExp'] =
            checks.badgeExp?.verified == true ? true : null;
      }
      if (checks.licenceType?.submitted == true) {
        verificationState['licenseType'] =
            checks.licenceType?.verified == true ? true : null;
      }
      if (checks.declaration?.submitted == true) {
        verificationState['declaration'] =
            checks.declaration?.verified == true ? true : null;
      }
      if (checks.healthQuestionaire?.submitted == true) {
        verificationState['healthQuestionaire'] =
            checks.healthQuestionaire?.verified == true ? true : null;
      }

      // Infer license type from badge fields if not explicitly set
      // If badge fields are submitted, user has SIA license
      if (checks.badgePic?.submitted == true ||
          checks.badge?.submitted == true ||
          checks.badgeExp?.submitted == true) {
        if (!verificationState.containsKey('licenseType')) {
          // Mark as verified since it's inferred from other fields
          verificationState['licenseType'] = true;
        }
      }
    }

    // Email is always verified, doesn't need admin verification
    verificationState['email'] = true;

    return verificationState;
  }

  void resetVerificationState() {
    state = state.copyWith(fieldVerificationState: {});
  }

  // Method to update the verification state for a specific field
  Future<void> verifyField({
    required int staffId,
    required String? message,
    required String? subject,
  }) async {
    state = state.copyWith(
      verifyFieldStatus: AsyncStatus.loading,
      verifyError: () => null,
    );

    final authState = ref.read(authControllerProvider);
    final token = authState.loginModel?.accessToken;

    if (token == null) {
      state = state.copyWith(
        verifyFieldStatus: AsyncStatus.error,
        verifyError: () => Failure(message: 'Authentication token not found'),
      );
      return;
    }

    try {
      final Map<String, bool?> verificationData = state.fieldVerificationState;

      // Determine license type using the helper method
      final licenseType =
          state.userProfile?.user?.getActualLicenseType() ?? "steward";

      final result = await appService.verifyStaffInformation(
        staffID: staffId,
        badgePic: verificationData['badgePic'] ?? false,
        profilePic: true, // verificationData['profilePic'] ?? false,
        cv: verificationData['cv'] ?? false,
        address: verificationData['address'] ?? false,
        historyConfirmed: verificationData['historyConfirmed'] ?? false,
        niUtr: verificationData['niUtr'] ?? false,
        identity: verificationData['identity'] ?? false,
        rightWork: verificationData['rightToWrk'] ?? false,
        britShareId: verificationData['britShareId'] ?? true,
        ni: verificationData['ni'] ?? true,
        drivingStatus: verificationData['drivingStatus'] ?? false,
        workPreference: verificationData['workPreference'] ?? false,
        qualityPolicy: verificationData['qualityPolicy'] ?? false,
        hasOtherJob: verificationData['hasOtherJob'] ?? false,
        emergencyContact: verificationData['emergencyContact'] ?? false,
        emergencyNumber: verificationData['emergencyNumber'] ?? false,
        preferedName: verificationData['preferedName'] ?? false,
        hSPolicy: verificationData['hSPolicy'] ?? false,
        complaintsPolicy: verificationData['complaintsPolicy'] ?? false,
        dob: verificationData['dob'] ?? false,
        pensionPayment: verificationData['pensionPayment'] ?? false,
        fullName: verificationData['fullName'] ?? false,
        relationshipWitCntat: verificationData['relationshipWitCntat'] ?? false,
        creditCheck: verificationData['creditCheck'] ?? false,
        badge: verificationData['badge'] ?? false,
        phone: verificationData['phone'] ?? false,
        utr: verificationData['utr'] ?? true,
        jobCircumstance: verificationData['jobCircumstance'] ?? false,
        shareCode: verificationData['shareCode'] ?? true,
        badgeExp: verificationData['badgeExp'] ?? false,
        token: ref.read(authControllerProvider).loginModel!.accessToken!,
        licenseType: licenseType,
        status: state.isAnyFieldRejected ? "incomplete" : "confirmed",
        message: message,
        subject: subject,
        declaration: verificationData['declaration'] ?? false,
        healthQuestionaire: verificationData['healthQuestionaire'] ?? false,
      );

      result.fold(
        (failure) {
          state = state.copyWith(
            verifyFieldStatus: AsyncStatus.error,
            verifyError: () => failure,
          );
        },
        (_) {
          state = state.copyWith(
            verifyFieldStatus: AsyncStatus.success,
            verifyError: () => null,
          );
          fetchPendingStaff();
          // fetchUserProfile(staffId);
        },
      );
    } catch (e) {
      state = state.copyWith(
        verifyFieldStatus: AsyncStatus.error,
        verifyError:
            () => Failure(
              message: 'An unexpected error occurred: ${e.toString()}',
            ),
      );
    }
  }

  // Method to update local verification state (for UI responsiveness)
  void updateFieldVerificationState(String fieldName, bool? isVerified) {
    final Map<String, bool?> updatedState = Map<String, bool?>.from(
      state.fieldVerificationState,
    );
    updatedState[fieldName] = isVerified;

    state = state.copyWith(fieldVerificationState: updatedState);
  }

  // For downloading and opening (requires context)
  Future<void> downloadAndOpenFile({
    required String fieldName,
    required int staffId,
    required BuildContext context,
  }) async {
    state = state.copyWith(
      downloadStatus: AsyncStatus.loading,
      downloadProgress: 0.0,
      currentDownloadField: fieldName,
      downloadError: () => null,
    );

    _showDownloadProgressDialog(context, fieldName);

    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;

      if (token == null) {
        _showDownloadErrorToast('Authentication token not found');
        state = state.copyWith(
          downloadStatus: AsyncStatus.error,
          downloadError:
              () => Failure(message: 'Authentication token not found'),
        );
        if (context.mounted) _closeDownloadProgressDialog(context);
        return;
      }

      final filePath = await EncryptedFileUtil.getFilePath(
        fileName: _getFileNameForField(fieldName),
        staffId: staffId,
        token: token,
        onProgress: (received, total) {
          final progress = total != -1 ? (received / total) : 0.0;
          state = state.copyWith(downloadProgress: progress);
        },
      );

      if (context.mounted) _closeDownloadProgressDialog(context);

      if (filePath != null) {
        final updatedFilePaths = Map<String, String>.from(
          state.downloadedFilePaths,
        );
        final key = '$fieldName::$staffId';
        updatedFilePaths[key] = filePath;

        state = state.copyWith(
          downloadStatus: AsyncStatus.success,
          downloadProgress: 1.0,
          downloadedFilePaths: updatedFilePaths,
        );

        _showDownloadSuccessToast(fieldName);

        // Open the file automatically after download
        await _openDownloadedFile(filePath);
      } else {
        _showDownloadErrorToast('Failed to download file');
        state = state.copyWith(
          downloadStatus: AsyncStatus.error,
          downloadError: () => Failure(message: 'Failed to download file'),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Download error: $e');
      debugPrint('Stack trace: $stackTrace');

      if (context.mounted) {
        _closeDownloadProgressDialog(context);
      }

      _showDownloadErrorToast('Download failed: ${e.toString()}');
      state = state.copyWith(
        downloadStatus: AsyncStatus.error,
        downloadError:
            () => Failure(message: 'Download failed: ${e.toString()}'),
      );
    }
  }

  // For downloading only (no context needed)
  Future<void> downloadFileOnly({
    required String fieldName,
    required int staffId,
  }) async {
    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;

      if (token == null) {
        debugPrint('⚠️ Cannot download file: Missing token');
        return;
      }

      final filePath = await EncryptedFileUtil.getFilePath(
        fileName: _getFileNameForField(fieldName),
        staffId: staffId,
        token: token,
      );

      if (filePath != null) {
        final updatedFilePaths = Map<String, String>.from(
          state.downloadedFilePaths,
        );
        final key = '$fieldName::$staffId';
        updatedFilePaths[key] = filePath;

        state = state.copyWith(downloadedFilePaths: updatedFilePaths);

        debugPrint('✅ File downloaded and cached: $filePath');
      }
    } catch (e) {
      debugPrint('❌ Error downloading file: $e');
    }
  }

  /// Open a downloaded file
  Future<void> _openDownloadedFile(String filePath) async {
    try {
      final openResult = await FileUtils.openFile(filePath);

      if (!openResult.success) {
        debugPrint(
          '⚠️ File downloaded but could not be opened: ${openResult.message}',
        );

        state = state.copyWith(
          downloadStatus: AsyncStatus.error,
          downloadError:
              () => Failure(
                message:
                    'File downloaded but could not be opened: ${openResult.message}',
              ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error opening file: $e');
      state = state.copyWith(
        downloadStatus: AsyncStatus.error,
        downloadError: () => Failure(message: 'Error opening file: $e'),
      );
    }
  }

  /// Open a specific field's downloaded file
  Future<void> openFileForField({
    required String fieldName,
    required int staffId,
    required BuildContext context,
    bool open = true,
  }) async {
    // First check if file is already in our state
    final key = '$fieldName::$staffId';
    String? filePath = state.downloadedFilePaths[key];

    // If not in state, check EncryptedFileUtil cache
    if (filePath == null || filePath.isEmpty) {
      filePath = await EncryptedFileUtil.getCachedFilePath(
        fileName: _getFileNameForField(fieldName),
        staffId: staffId,
      );
    }

    // If still no file found, download it
    if (filePath == null || filePath.isEmpty) {
      await downloadAndOpenFile(
        fieldName: fieldName,
        staffId: staffId,
        context: context,
      );
      return;
    }

    // File exists, open it
    if (open) await _openDownloadedFile(filePath);
  }

  String _getFieldDisplayName(String fieldName) {
    switch (fieldName) {
      case 'badgePic':
        return 'SIA Badge Photo';
      case 'profilePic':
        return 'Profile Picture';
      case 'cv':
        return 'CV Document';
      case 'niUtr':
        return 'NI/UTR Document';
      case 'identity':
        return 'ID Document';
      case 'rightToWrk':
        return 'Right to Work Document';
      case 'britShareId':
        return 'British ID Document';
      case 'declaration':
        return 'Staff Declaration of Confidentiality Document';
      case 'healthQuestionaire':
        return 'Health Questionnaire Document';
      default:
        return fieldName;
    }
  }

  String _getFileNameForField(String fieldName) {
    final user = state.userProfile?.user;
    if (user == null) return fieldName;

    switch (fieldName) {
      case 'badgePic':
        return 'badge_pic';
      case 'profilePic':
        return 'profile_pic';
      case 'cv':
        return 'cv';
      case 'niUtr':
        return 'ni_utr';
      case 'identity':
        return 'identity';
      case 'rightToWrk':
        return 'right_to_wrk';
      case 'britShareId':
        return 'brit_share_id';
      default:
        return fieldName;
    }
  }

  /// Reset download state
  void resetDownloadState() {
    state = state.copyWith(
      downloadStatus: AsyncStatus.initial,
      downloadProgress: 0.0,
      currentDownloadField: null,
      downloadError: () => null,
      downloadedFilePaths: {'': ''},
    );
  }

  /// Open a previously downloaded file
  Future<void> openDownloadedFile(String filePath) async {
    state = state.copyWith(
      downloadStatus: AsyncStatus.loading,
      downloadError: () => null,
    );

    try {
      final result = await FileUtils.openFile(filePath);

      if (!result.success) {
        _showOpenFileErrorToast(result.message);
      }
    } catch (e) {
      _showOpenFileErrorToast(e.toString());
    }
  }

  void _showDownloadProgressDialog(BuildContext context, String fieldName) {
    final displayName = _getFieldDisplayName(fieldName);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => Consumer(
            builder: (context, ref, child) {
              final staffState = ref.watch(staffNotifierProvider);
              final progress = staffState.downloadProgress;
              final percentage = (progress * 100).round();

              return AlertDialog(
                title: Row(
                  children: [
                    Icon(Icons.download, color: MelColors.primaryColor),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Downloading $displayName',
                        maxLines: 2,
                        style: TextStyle(overflow: TextOverflow.clip),
                      ),
                    ),
                  ],
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        MelColors.primaryColor,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      '$percentage%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Please wait while we download the document...',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  void _closeDownloadProgressDialog(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pop();
  }

  // Toast Methods using okToast package
  void _showDownloadSuccessToast(String fieldName) {
    final displayName = fieldName;

    showToast(
      '✅ $displayName downloaded successfully!',
      position: ToastPosition.bottom,
      backgroundColor: Colors.green,
      textStyle: TextStyle(color: Colors.white),
      radius: 8.0,
      duration: Duration(seconds: 3),
    );
  }

  void _showDownloadErrorToast(String error) {
    showToast(
      '❌ Download failed: $error',
      position: ToastPosition.bottom,
      backgroundColor: Colors.red,
      textStyle: TextStyle(color: Colors.white),
      radius: 8.0,
      duration: Duration(seconds: 4),
    );
  }

  void _showOpenFileErrorToast(String error) {
    showToast(
      '⚠️ Cannot open file: $error',
      position: ToastPosition.bottom,
      backgroundColor: Colors.orange,
      textStyle: TextStyle(color: Colors.white),
      radius: 8.0,
      duration: Duration(seconds: 3),
    );
  }

  void resetState() {
    state = StaffState();
  }

  Future<void> fetchInvitedStaff() async {
    state = state.copyWith(invitedStaffStatus: AsyncStatus.loading);
    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;
      if (token == null) return;

      final result = await appService.fetchInvitedStaff(token: token);
      result.fold(
        (failure) =>
            state = state.copyWith(
              invitedStaffStatus: AsyncStatus.error,
              error: () => failure,
            ),
        (data) =>
            state = state.copyWith(
              invitedStaffStatus: AsyncStatus.success,
              invitedStaff: data,
              error: () => null,
            ),
      );
    } catch (e) {
      state = state.copyWith(
        invitedStaffStatus: AsyncStatus.error,
        error: () => Failure(message: e.toString()),
      );
    }
  }

  Future<void> fetchStaffByStatus(String status) async {
    // Determine which list to update based on status string
    final isSuspended = status == 'suspended';
    final isClosed = status == 'closed';

    if (isSuspended) {
      state = state.copyWith(suspendedStaffStatus: AsyncStatus.loading);
    } else if (isClosed) {
      state = state.copyWith(closedStaffStatus: AsyncStatus.loading);
    }

    final authState = ref.read(authControllerProvider);
    final token = authState.loginModel?.accessToken;
    if (token == null) return;

    final result = await appService.fetchUsersByStatus(
      status: status,
      token: token,
    );

    result.fold(
      (failure) {
        if (isSuspended) {
          state = state.copyWith(
            suspendedStaffStatus: AsyncStatus.error,
            error: () => failure,
          );
        } else if (isClosed) {
          state = state.copyWith(
            closedStaffStatus: AsyncStatus.error,
            error: () => failure,
          );
        }
      },
      (data) {
        if (isSuspended) {
          state = state.copyWith(
            suspendedStaffStatus: AsyncStatus.success,
            suspendedStaff: data,
            error: () => null,
          );
        } else if (isClosed) {
          state = state.copyWith(
            closedStaffStatus: AsyncStatus.success,
            closedStaff: data,
            error: () => null,
          );
        }
      },
    );
  }

  void searchStaff(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer?.cancel();

    if (query.isEmpty) {
      state = state.copyWith(isSearching: false, searchResults: []);
      return;
    }

    state = state.copyWith(
      isSearching: true,
      searchStatus: AsyncStatus.loading,
    );

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final authState = ref.read(authControllerProvider);
        final token = authState.loginModel?.accessToken;
        if (token == null) return;

        final result = await appService.searchUsersByName(
          name: query,
          token: token,
        );

        result.fold(
          (failure) =>
              state = state.copyWith(
                searchStatus: AsyncStatus.error,
                error: () => failure,
              ),
          (data) =>
              state = state.copyWith(
                searchStatus: AsyncStatus.success,
                searchResults: data.items ?? [],
                error: () => null,
              ),
        );
      } catch (e) {
        state = state.copyWith(
          searchStatus: AsyncStatus.error,
          error: () => Failure(message: e.toString()),
        );
      }
    });
  }

  Future<void> updateStaffStatus(
    int staffId,
    String status,
    String reason,
  ) async {
    state = state.copyWith(updateStatusStatus: AsyncStatus.loading);
    try {
      final authState = ref.read(authControllerProvider);
      final token = authState.loginModel?.accessToken;
      if (token == null) return;

      final result = await appService.updateStaffStatus(
        staffId: staffId,
        status: status,
        reason: reason,
        token: token,
      );

      result.fold(
        (failure) {
          showToast(
            failure.message,
            position: ToastPosition.bottom,
            backgroundColor: Colors.red,
            textStyle: const TextStyle(color: Colors.white),
          );
          state = state.copyWith(updateStatusStatus: AsyncStatus.error);
        },
        (_) {
          showToast(
            'Staff status updated successfully',
            position: ToastPosition.bottom,
            backgroundColor: Colors.green,
            textStyle: const TextStyle(color: Colors.white),
          );
          state = state.copyWith(updateStatusStatus: AsyncStatus.success);

          // Refresh lists
          fetchUserProfile(staffId);
          fetchAllStaff();
          fetchStaffByStatus('suspended');
          fetchStaffByStatus('closed');
        },
      );
    } catch (e) {
      state = state.copyWith(updateStatusStatus: AsyncStatus.error);
    }
  }
}

final staffNotifierProvider = StateNotifierProvider<StaffNotifier, StaffState>((
  ref,
) {
  return StaffNotifier(appService: ref.read(appServiceProvider), ref: ref);
});
