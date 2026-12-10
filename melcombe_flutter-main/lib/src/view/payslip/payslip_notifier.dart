// import 'dart:io';

// import 'package:flutter/foundation.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:melcombe/src/models/paginated_payslip_model.dart';
// import 'package:melcombe/src/models/staff.dart';
// import 'package:melcombe/src/service/app_service/app_service.dart';
// import 'package:melcombe/src/view/authentication/auth_controller.dart';
// import 'package:melcombe/src/view/login/login_notifier.dart';
// import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';

// // Payslip State class
// class PayslipState {
//   final AsyncStatus status;
//   final AsyncStatus staffLoadingStatus;
//   final AsyncStatus myPayslipsStatus;
//   final AsyncStatus payslipsByDateStatus;
//   final List<StaffModel> staffList;

//   // Paginated payslips data
//   final PaginatedPayslipModel? paginatedPayslips;
//   final List<Items> myPayslipItems;
//   final bool hasMorePayslips;
//   final int month;
//   final int year;

//   final List<Items> payslipsByDate;
//   final StaffModel? selectedStaff;
//   final String startDate;
//   final String endDate;
//   final File? payslipFile;
//   final Failure? errorMessage;
//   final Failure? myPayslipsFailure;
//   final Failure? payslipsByDateFailure;
//   final DateTime selectedFilterDate;

//   PayslipState({
//     this.status = AsyncStatus.initial,
//     this.staffLoadingStatus = AsyncStatus.initial,
//     this.myPayslipsStatus = AsyncStatus.initial,
//     this.payslipsByDateStatus = AsyncStatus.initial,
//     this.staffList = const [],
//     this.paginatedPayslips,
//     this.myPayslipItems = const [],
//     this.hasMorePayslips = false,
//     required this.month,
//     required this.year,
//     this.payslipsByDate = const [],
//     this.selectedStaff,
//     this.startDate = '',
//     this.endDate = '',
//     this.payslipFile,
//     this.errorMessage,
//     this.myPayslipsFailure,
//     this.payslipsByDateFailure,
//     DateTime? selectedFilterDate,
//   }) : selectedFilterDate = selectedFilterDate ?? DateTime.now();

//   PayslipState copyWith({
//     AsyncStatus? status,
//     AsyncStatus? staffLoadingStatus,
//     AsyncStatus? myPayslipsStatus,
//     AsyncStatus? payslipsByDateStatus,
//     List<StaffModel>? staffList,
//     PaginatedPayslipModel? paginatedPayslips,
//     List<Items>? myPayslipItems,
//     bool? hasMorePayslips,
//     int? month,
//     int? year,
//     List<Items>? payslipsByDate,
//     StaffModel? selectedStaff,
//     bool clearSelectedStaff = false,
//     String? startDate,
//     String? endDate,
//     File? payslipFile,
//     bool clearPayslipFile = false,
//     Failure? errorMessage,
//     ValueGetter<Failure?>? myPayslipsFailure,
//     ValueGetter<Failure?>? payslipsByDateFailure,
//     DateTime? selectedFilterDate,
//   }) {
//     return PayslipState(
//       status: status ?? this.status,
//       staffLoadingStatus: staffLoadingStatus ?? this.staffLoadingStatus,
//       myPayslipsStatus: myPayslipsStatus ?? this.myPayslipsStatus,
//       payslipsByDateStatus: payslipsByDateStatus ?? this.payslipsByDateStatus,
//       staffList: staffList ?? this.staffList,
//       paginatedPayslips: paginatedPayslips ?? this.paginatedPayslips,
//       myPayslipItems: myPayslipItems ?? this.myPayslipItems,
//       hasMorePayslips: hasMorePayslips ?? this.hasMorePayslips,
//       month: month ?? this.month,
//       year: year ?? this.year,
//       payslipsByDate: payslipsByDate ?? this.payslipsByDate,
//       selectedStaff:
//           clearSelectedStaff ? null : selectedStaff ?? this.selectedStaff,
//       startDate: startDate ?? this.startDate,
//       endDate: endDate ?? this.endDate,
//       payslipFile: clearPayslipFile ? null : payslipFile ?? this.payslipFile,
//       errorMessage: errorMessage ?? this.errorMessage,
//       myPayslipsFailure:
//           myPayslipsFailure != null
//               ? myPayslipsFailure()
//               : this.myPayslipsFailure,
//       payslipsByDateFailure:
//           payslipsByDateFailure != null
//               ? payslipsByDateFailure()
//               : this.payslipsByDateFailure,
//       selectedFilterDate: selectedFilterDate ?? this.selectedFilterDate,
//     );
//   }

//   @override
//   bool operator ==(Object other) {
//     if (identical(this, other)) return true;
//     return other is PayslipState &&
//         other.status == status &&
//         other.staffLoadingStatus == staffLoadingStatus &&
//         other.myPayslipsStatus == myPayslipsStatus &&
//         other.payslipsByDateStatus == payslipsByDateStatus &&
//         other.staffList == staffList &&
//         other.paginatedPayslips == paginatedPayslips &&
//         other.myPayslipItems == myPayslipItems &&
//         other.hasMorePayslips == hasMorePayslips &&
//         other.month == month &&
//         other.year == year &&
//         other.payslipsByDate == payslipsByDate &&
//         other.selectedStaff == selectedStaff &&
//         other.startDate == startDate &&
//         other.endDate == endDate &&
//         other.payslipFile == payslipFile &&
//         other.errorMessage == errorMessage &&
//         other.myPayslipsFailure == myPayslipsFailure &&
//         other.payslipsByDateFailure == payslipsByDateFailure &&
//         other.selectedFilterDate == selectedFilterDate;
//   }

//   @override
//   int get hashCode {
//     return status.hashCode ^
//         staffLoadingStatus.hashCode ^
//         myPayslipsStatus.hashCode ^
//         payslipsByDateStatus.hashCode ^
//         staffList.hashCode ^
//         paginatedPayslips.hashCode ^
//         myPayslipItems.hashCode ^
//         hasMorePayslips.hashCode ^
//         month.hashCode ^
//         year.hashCode ^
//         payslipsByDate.hashCode ^
//         selectedStaff.hashCode ^
//         startDate.hashCode ^
//         endDate.hashCode ^
//         payslipFile.hashCode ^
//         errorMessage.hashCode ^
//         myPayslipsFailure.hashCode ^
//         payslipsByDateFailure.hashCode ^
//         selectedFilterDate.hashCode;
//   }
// }

// // StateNotifier for Payslip
// class PayslipStateNotifier extends StateNotifier<PayslipState> {
//   final AppService appService;
//   final Ref ref;

//   PayslipStateNotifier({required this.appService, required this.ref})
//     : super(
//         PayslipState(month: DateTime.now().month, year: DateTime.now().year),
//       ) {
//     // Load staff list when notifier is created
//     // fetchAllStaff();
//     ref.read(staffNotifierProvider.notifier).fetchAllStaff();
//   }

//   void setSelectedStaff(StaffModel staff) {
//     state = state.copyWith(selectedStaff: staff);
//   }

//   void clearSelectedStaff() {
//     state = state.copyWith(clearSelectedStaff: true);
//   }

//   void setSelectedFilterDate(DateTime date) {
//     state = state.copyWith(selectedFilterDate: date);
//   }

//   void setMonthYear(int month, int year) {
//     state = state.copyWith(month: month, year: year);
//   }

//   void setStartDate(String startDate) {
//     state = state.copyWith(startDate: startDate);
//   }

//   void setEndDate(String endDate) {
//     state = state.copyWith(endDate: endDate);
//   }

//   void setPayslipFile(File? file) {
//     state = state.copyWith(payslipFile: file);
//   }

//   void clearPayslipFile() {
//     state = state.copyWith(clearPayslipFile: true);
//   }

//   // Fetch all staff from the API
//   Future<void> fetchAllStaff() async {
//     state = state.copyWith(
//       staffLoadingStatus: AsyncStatus.loading,
//       errorMessage: null,
//     );

//     try {
//       final authState = ref.read(authControllerProvider);
//       final token = authState.loginModel?.accessToken;

//       if (token == null) {
//         state = state.copyWith(
//           staffLoadingStatus: AsyncStatus.error,
//           errorMessage: Failure(message: 'Authentication token not found'),
//         );
//         return;
//       }

//       final result = await appService.fetchAllStaff(token: token);

//       result.fold(
//         (failure) {
//           state = state.copyWith(
//             staffLoadingStatus: AsyncStatus.error,
//             errorMessage: failure,
//           );
//         },
//         (staffList) {
//           state = state.copyWith(
//             staffLoadingStatus: AsyncStatus.success,
//             staffList: staffList.items,
//             errorMessage: null,
//           );
//         },
//       );
//     } catch (e) {
//       state = state.copyWith(
//         staffLoadingStatus: AsyncStatus.error,
//         errorMessage: Failure(
//           message: 'An unexpected error occurred while loading staff list',
//         ),
//       );
//     }
//   }

//   // Send payslip to the selected staff member
//   Future<void> sendPayslip() async {
//     state = state.copyWith(status: AsyncStatus.loading, errorMessage: null);

//     try {
//       final authState = ref.read(authControllerProvider);
//       final token = authState.loginModel?.accessToken;

//       if (token == null) {
//         state = state.copyWith(
//           status: AsyncStatus.error,
//           errorMessage: Failure(message: 'Authentication token not found'),
//         );
//         return;
//       }

//       if (state.selectedStaff == null) {
//         state = state.copyWith(
//           status: AsyncStatus.error,
//           errorMessage: Failure(message: 'Please select a staff member'),
//         );
//         return;
//       }

//       if (state.selectedStaff?.id == null) {
//         state = state.copyWith(
//           status: AsyncStatus.error,
//           errorMessage: Failure(message: 'Selected staff has no valid ID'),
//         );
//         return;
//       }

//       if (state.payslipFile == null) {
//         state = state.copyWith(
//           status: AsyncStatus.error,
//           errorMessage: Failure(message: 'Please attach a payslip file'),
//         );
//         return;
//       }

//       final result = await appService.sendPayslip(
//         staffId: state.selectedStaff!.id!,
//         filePath: state.payslipFile!.path,
//         fullName: state.selectedStaff?.name ?? '',
//         token: token,
//       );

//       result.fold(
//         (failure) {
//           state = state.copyWith(
//             status: AsyncStatus.error,
//             errorMessage: failure,
//           );
//         },
//         (success) {
//           state = state.copyWith(
//             status: AsyncStatus.success,
//             errorMessage: null,
//           );

//           fetchPayslipsByDate();
//         },
//       );
//     } catch (e) {
//       state = state.copyWith(
//         status: AsyncStatus.error,
//         errorMessage: Failure(
//           message: 'An unexpected error occurred while sending payslip',
//         ),
//       );
//     }
//   }

//   bool validatePayslipDetails() {
//     if (state.selectedStaff == null) {
//       state = state.copyWith(
//         status: AsyncStatus.error,
//         errorMessage: Failure(message: 'Please select a staff member'),
//       );
//       return false;
//     }

//     if (state.selectedStaff?.id == null) {
//       state = state.copyWith(
//         status: AsyncStatus.error,
//         errorMessage: Failure(message: 'Selected staff has no valid ID'),
//       );
//       return false;
//     }

//     if (state.startDate.isEmpty) {
//       state = state.copyWith(
//         status: AsyncStatus.error,
//         errorMessage: Failure(message: 'Please select a start date'),
//       );
//       return false;
//     }

//     if (state.endDate.isEmpty) {
//       state = state.copyWith(
//         status: AsyncStatus.error,
//         errorMessage: Failure(message: 'Please select an end date'),
//       );
//       return false;
//     }

//     if (state.payslipFile == null) {
//       state = state.copyWith(
//         status: AsyncStatus.error,
//         errorMessage: Failure(message: 'Please attach a payslip file'),
//       );
//       return false;
//     }

//     return true;
//   }

//   void resetState() {
//     state = PayslipState(
//       month: DateTime.now().month,
//       year: DateTime.now().year,
//     );
//     fetchAllStaff(); // Refetch staff list
//   }

//   // Fetch my payslips (for guards)
//   Future<void> fetchMyPayslips({bool isRefresh = false}) async {
//     if (isRefresh) {
//       state = state.copyWith(
//         myPayslipsStatus: AsyncStatus.loading,
//         myPayslipsFailure: () => null,
//         month: 1,
//         myPayslipItems: [],
//       );
//     } else if (state.myPayslipsStatus == AsyncStatus.loading) {
//       // Skip if already loading
//       return;
//     } else {
//       state = state.copyWith(
//         myPayslipsStatus: AsyncStatus.loading,
//         myPayslipsFailure: () => null,
//       );
//     }

//     final authState = ref.read(authControllerProvider);
//     final token = authState.loginModel?.accessToken;

//     if (token == null) {
//       state = state.copyWith(
//         myPayslipsStatus: AsyncStatus.error,
//         myPayslipsFailure:
//             () => Failure(message: 'Authentication token not found'),
//       );
//       return;
//     }

//     final result = await appService.fetchMyPayslips(
//       token: token,
//       month: state.month,
//       year: state.year,
//       staffId: authState.loginModel?.userId ?? 0,
//     );

//     result.fold(
//       (failure) {
//         state = state.copyWith(
//           myPayslipsStatus: AsyncStatus.error,
//           myPayslipsFailure: () => failure,
//         );
//       },
//       (paginatedData) {
//         final newItems = paginatedData.items ?? [];
//         final allItems =
//             isRefresh ? newItems : [...state.myPayslipItems, ...newItems];

//         state = state.copyWith(
//           myPayslipsStatus: AsyncStatus.success,
//           paginatedPayslips: paginatedData,
//           myPayslipItems: allItems,
//           month: (state.month) + (newItems.isEmpty ? 0 : 1),
//         );
//       },
//     );
//   }

//   // Fetch payslips by date (for admin)
//   Future<void> fetchPayslipsByDate({bool isRefresh = false}) async {
//     state = state.copyWith(
//       payslipsByDateStatus: AsyncStatus.loading,
//       payslipsByDateFailure: () => null,
//     );
//     final authState = ref.read(authControllerProvider);
//     final token = authState.loginModel?.accessToken;
//     final result = await appService.fetchAllPayslips(
//       month: state.month,
//       year: state.year,
//       token: token ?? "",
//     );

//     result.fold(
//       (failure) {
//         state = state.copyWith(
//           payslipsByDateStatus: AsyncStatus.error,
//           payslipsByDateFailure: () => failure,
//         );
//       },
//       (payslips) {
//         final payslipItems = payslips.items ?? [];
//         state = state.copyWith(
//           payslipsByDateStatus: AsyncStatus.success,
//           payslipsByDate: payslipItems,
//           payslipsByDateFailure: () => null,
//         );
//       },
//     );
//   }

//   void resetFields() {
//     state = state.copyWith(
//       selectedStaff: null,
//       startDate: '',
//       endDate: '',
//       payslipFile: null,
//       errorMessage: null,
//       status: AsyncStatus.initial,
//     );
//   }
// }

// // Provider
// final payslipStateNotifierProvider =
//     StateNotifierProvider<PayslipStateNotifier, PayslipState>(
//       (ref) => PayslipStateNotifier(
//         appService: ref.read(appServiceProvider),
//         ref: ref,
//       ),
//     );
