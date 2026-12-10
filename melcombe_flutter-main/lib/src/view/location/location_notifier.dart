import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/place.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';
import 'package:melcombe/src/view/login/login_notifier.dart';
import 'package:oktoast/oktoast.dart';

class LocationState {
  final AsyncStatus locationsStatus;
  final AsyncStatus createLocationStatus;
  final AsyncStatus editLocationStatus;
  final AsyncStatus deleteLocationStatus;
  final AsyncStatus postCodeStatus;

  final List<PlaceModel> searchedLocations;
  final PaginatedPlaceModel? paginatedLocations;
  final Failure? failure;
  final Failure? createFailure;
  final Failure? editFailure;
  final Failure? deleteFailure;
  final Failure? postCodeFailure;
  final String placeName;
  final String address;
  final String postCode;
  final double? latitude;
  final double? longitude;
  final String company;
  final String? picture;

  // The place being edited (null = create mode)
  final PlaceModel? editingPlace;

  // Search
  final bool isSearching;
  final AsyncStatus searchStatus;

  LocationState({
    required this.locationsStatus,
    required this.createLocationStatus,
    this.editLocationStatus = AsyncStatus.initial,
    this.deleteLocationStatus = AsyncStatus.initial,
    this.searchedLocations = const [],
    this.postCodeStatus = AsyncStatus.initial,
    this.failure,
    this.paginatedLocations,
    this.createFailure,
    this.editFailure,
    this.deleteFailure,
    this.placeName = '',
    this.address = '',
    this.postCode = '',
    this.latitude,
    this.longitude,
    this.company = '',
    this.postCodeFailure,
    this.isSearching = false,
    this.searchStatus = AsyncStatus.initial,
    this.picture,
    this.editingPlace,
  });

  List<PlaceModel> get locations => paginatedLocations?.data ?? [];

  factory LocationState.initial() {
    return LocationState(
      locationsStatus: AsyncStatus.initial,
      createLocationStatus: AsyncStatus.initial,
      editLocationStatus: AsyncStatus.initial,
      deleteLocationStatus: AsyncStatus.initial,
      searchedLocations: [],
      failure: null,
      createFailure: null,
      editFailure: null,
      deleteFailure: null,
      placeName: '',
      address: '',
      postCode: '',
      latitude: null,
      longitude: null,
      company: '',
      postCodeStatus: AsyncStatus.initial,
      postCodeFailure: null,
      picture: null,
      editingPlace: null,
    );
  }

  LocationState copyWith({
    AsyncStatus? locationsStatus,
    AsyncStatus? createLocationStatus,
    AsyncStatus? editLocationStatus,
    AsyncStatus? deleteLocationStatus,
    AsyncStatus? postCodeStatus,
    List<PlaceModel>? searchedLocations,
    PaginatedPlaceModel? paginatedLocations,
    ValueGetter<Failure?>? failure,
    ValueGetter<Failure?>? createFailure,
    ValueGetter<Failure?>? editFailure,
    ValueGetter<Failure?>? deleteFailure,
    ValueGetter<Failure?>? postCodeFailure,
    String? placeName,
    String? address,
    String? postCode,
    double? latitude,
    double? longitude,
    String? company,
    bool? isSearching,
    AsyncStatus? searchStatus,
    ValueGetter<String?>? picture,
    ValueGetter<PlaceModel?>? editingPlace,
  }) {
    return LocationState(
      locationsStatus: locationsStatus ?? this.locationsStatus,
      createLocationStatus: createLocationStatus ?? this.createLocationStatus,
      editLocationStatus: editLocationStatus ?? this.editLocationStatus,
      deleteLocationStatus: deleteLocationStatus ?? this.deleteLocationStatus,
      searchedLocations: searchedLocations ?? this.searchedLocations,
      failure: failure != null ? failure() : this.failure,
      createFailure:
          createFailure != null ? createFailure() : this.createFailure,
      editFailure: editFailure != null ? editFailure() : this.editFailure,
      deleteFailure:
          deleteFailure != null ? deleteFailure() : this.deleteFailure,
      placeName: placeName ?? this.placeName,
      paginatedLocations: paginatedLocations ?? this.paginatedLocations,
      address: address ?? this.address,
      postCode: postCode ?? this.postCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      company: company ?? this.company,
      postCodeStatus: postCodeStatus ?? this.postCodeStatus,
      isSearching: isSearching ?? this.isSearching,
      searchStatus: searchStatus ?? this.searchStatus,
      postCodeFailure:
          postCodeFailure != null ? postCodeFailure() : this.postCodeFailure,
      picture: picture != null ? picture() : this.picture,
      editingPlace: editingPlace != null ? editingPlace() : this.editingPlace,
    );
  }
}

class LocationNotifier extends StateNotifier<LocationState> {
  final AppService authService;
  final Ref ref;
  Timer? _debounceTimer;

  LocationNotifier({required this.authService, required this.ref})
    : super(LocationState.initial());

  void setPlaceName(String placeName) {
    state = state.copyWith(placeName: placeName);
  }

  void setAddress(String address) {
    state = state.copyWith(address: address);
  }

  void setPostCode(String postCode) {
    state = state.copyWith(postCode: postCode);
  }

  void setCompany(String company) {
    state = state.copyWith(company: company);
  }

  void setPicture(String? picture) {
    state = state.copyWith(picture: () => picture);
  }

  Future<void> fetchAllLocations({bool isLoadMore = false}) async {
    if (isLoadMore &&
        (state.paginatedLocations == null ||
            state.paginatedLocations!.hasNext == false)) {
      return;
    }

    if (!isLoadMore) {
      state = state.copyWith(locationsStatus: AsyncStatus.loading);
    }

    int page = 1;
    if (isLoadMore && state.paginatedLocations != null) {
      page = state.paginatedLocations!.page ?? 0 + 1;
    }

    final result = await authService.fetchAllLocations(
      page: page,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
    );

    result.fold(
      (failure) =>
          state = state.copyWith(
            locationsStatus: AsyncStatus.error,
            failure: () => failure,
          ),
      (data) =>
          state = state.copyWith(
            locationsStatus: AsyncStatus.success,
            paginatedLocations: data,
          ),
    );
  }

  void searchLocations(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer?.cancel();

    if (query.isEmpty) {
      state = state.copyWith(isSearching: false, searchedLocations: []);
      // fetchAllLocations(); // Reload default list
      return;
    }

    state = state.copyWith(
      isSearching: true,
      searchStatus: AsyncStatus.loading,
    );

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final token =
            ref.read(authControllerProvider).loginModel?.accessToken ?? '';
        if (token.isEmpty) return;

        final result = await authService.searchLocations(
          query: query,
          token: token,
        );

        result.fold(
          (failure) {
            showToast(
              'Error searching locations: ${failure.message}',
              position: ToastPosition.bottom,
              backgroundColor: Colors.red,
              textStyle: const TextStyle(color: Colors.white),
              radius: 8.0,
              duration: const Duration(seconds: 3),
            );
            state = state.copyWith(
              searchStatus: AsyncStatus.error,
              // failure: () => failure,
            );
          },
          (locations) {
            state = state.copyWith(
              searchStatus: AsyncStatus.success,
              searchedLocations: locations,
            );
          },
        );
      } catch (e) {
        state = state.copyWith(
          searchStatus: AsyncStatus.error,
          // failure: () => Failure(message: e.toString()),
        );
      }
    });
  }

  Future<void> getLongLatFromPostCode() async {
    final validationError = _validateFields();

    if (validationError != null) {
      showToast(
        validationError,
        position: ToastPosition.bottom,
        backgroundColor: Colors.red,
        textStyle: const TextStyle(color: Colors.white),
        radius: 8.0,
        duration: const Duration(seconds: 3),
      );
      return;
    }

    state = state.copyWith(
      postCodeStatus: AsyncStatus.loading,
      postCodeFailure: null,
    );
    final result = await authService.checkPostCode(postCode: state.postCode);
    result.fold(
      (failure) {
        state = state.copyWith(
          postCodeStatus: AsyncStatus.error,
          postCodeFailure: () => failure,
        );
      },
      (postCodeCheckModel) {
        state = state.copyWith(
          postCodeStatus: AsyncStatus.success,
          latitude: postCodeCheckModel.result?.latitude,
          longitude: postCodeCheckModel.result?.longitude,
        );
        if (state.editingPlace != null) {
          updateLocation();
        } else {
          createLocation();
        }
      },
    );
  }

  Future<void> createLocation() async {
    state = state.copyWith(createLocationStatus: AsyncStatus.loading);

    final result = await authService.createLocation(
      placeName: state.placeName,
      address: state.address,
      postcode: state.postCode,
      company: state.company,
      latitude: state.latitude ?? 0.0,
      longitude: state.longitude ?? 0.0,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      picture: state.picture,
    );

    result.fold(
      (failure) =>
          state = state.copyWith(
            createLocationStatus: AsyncStatus.error,
            createFailure: () => failure,
          ),
      (_) {
        state = state.copyWith(createLocationStatus: AsyncStatus.success);
        fetchAllLocations();
      },
    );
  }

  /// Pre-fills state with an existing place for editing.
  void prepareForEdit(PlaceModel place) {
    state = state.copyWith(
      editingPlace: () => place,
      placeName: place.placeName ?? '',
      address: place.address ?? '',
      postCode: place.postcode ?? '',
      company: place.company ?? '',
      latitude: place.latitude,
      longitude: place.longitude,
      picture: () => null, // picture stays null until user picks a new one
      createLocationStatus: AsyncStatus.initial,
      editLocationStatus: AsyncStatus.initial,
      postCodeStatus: AsyncStatus.initial,
      editFailure: null,
      postCodeFailure: null,
    );
  }

  /// Clears edit context so the form is in create mode.
  void clearEditMode() {
    state = state.copyWith(editingPlace: () => null);
  }

  Future<void> updateLocation() async {
    final place = state.editingPlace;
    if (place?.id == null) return;

    state = state.copyWith(editLocationStatus: AsyncStatus.loading);

    final result = await authService.editLocation(
      placeId: place!.id!,
      placeName: state.placeName,
      address: state.address,
      postcode: state.postCode,
      company: state.company,
      latitude: state.latitude ?? 0.0,
      longitude: state.longitude ?? 0.0,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
      picture: state.picture,
    );

    result.fold(
      (failure) =>
          state = state.copyWith(
            editLocationStatus: AsyncStatus.error,
            editFailure: () => failure,
          ),
      (_) {
        state = state.copyWith(editLocationStatus: AsyncStatus.success);
        fetchAllLocations();
      },
    );
  }

  Future<void> deleteLocation(int placeId) async {
    state = state.copyWith(deleteLocationStatus: AsyncStatus.loading);

    final result = await authService.deleteLocation(
      placeId: placeId,
      token: ref.read(authControllerProvider).loginModel?.accessToken ?? '',
    );

    result.fold(
      (failure) =>
          state = state.copyWith(
            deleteLocationStatus: AsyncStatus.error,
            deleteFailure: () => failure,
          ),
      (_) {
        state = state.copyWith(deleteLocationStatus: AsyncStatus.success);
        fetchAllLocations();
      },
    );
  }

  String? _validateFields() {
    // Validate place name
    if (state.placeName.trim().isEmpty) {
      return "Please enter a place name";
    }

    // Validate postcode
    if (state.postCode.trim().isEmpty) {
      return "Please enter a postcode";
    }

    // Validate address
    if (state.address.trim().isEmpty) {
      return "Please enter an address";
    }

    // Validate postcode format (basic UK postcode validation)
    final postcodeRegex = RegExp(r'^[A-Z]{1,2}[0-9R][0-9A-Z]? [0-9][A-Z]{2}$');
    if (!postcodeRegex.hasMatch(state.postCode.trim().toUpperCase())) {
      return "Please enter a valid UK postcode (e.g., SW4 7SQ)";
    }

    // Validate company
    if (state.company.trim().isEmpty) {
      return "Please enter a company name";
    }

    return null;
  }

  void resetState() {
    state = LocationState.initial();
  }
}

final locationNotifierProvider =
    StateNotifierProvider<LocationNotifier, LocationState>(
      (ref) =>
          LocationNotifier(authService: ref.read(appServiceProvider), ref: ref),
    );
