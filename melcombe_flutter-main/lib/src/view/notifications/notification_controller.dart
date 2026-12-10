import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:melcombe/src/models/login.dart';
import 'package:melcombe/src/models/notification_model.dart';
import 'package:melcombe/src/service/app_service/app_service.dart';
import 'package:melcombe/src/view/authentication/auth_controller.dart';

// State definition
class NotificationState {
  final List<NotificationItem> items;
  final bool isLoading;
  final bool hasMore;
  final int currentPage;
  final int unreadCount;
  final String? error;

  NotificationState({
    this.items = const [],
    this.isLoading = false,
    this.hasMore = true,
    this.currentPage = 1,
    this.unreadCount = 0,
    this.error,
  });

  NotificationState copyWith({
    List<NotificationItem>? items,
    bool? isLoading,
    bool? hasMore,
    int? currentPage,
    int? unreadCount,
    String? error,
  }) {
    return NotificationState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      unreadCount: unreadCount ?? this.unreadCount,
      error: error ?? this.error,
    );
  }
}

final notificationProvider =
    NotifierProvider<NotificationNotifier, NotificationState>(
      NotificationNotifier.new,
    );

// Notifier
class NotificationNotifier extends Notifier<NotificationState> {
  late final AppService _service;

  @override
  NotificationState build() {
    _service = ref.read(appServiceProvider);
    // fetchNotifications();
    return NotificationState();
  }

  Future<void> fetchNotifications({bool isLoadMore = false}) async {
    if (state.isLoading) return;
    if (isLoadMore && !state.hasMore) return;

    if (!isLoadMore) {
      state = state.copyWith(isLoading: true, error: null);
    }

    final LoginModel? loginModel = ref.read(authControllerProvider).loginModel;
    if (loginModel == null) {
      return;
    }

    final nextPage = isLoadMore ? state.currentPage + 1 : 1;
    final response = await _service.fetchNotifications(
      page: nextPage,
      token: loginModel.accessToken ?? '',
    );

    response.fold(
      (e) {
        state = state.copyWith(isLoading: false, error: e.toString());
      },
      (response) {
        state = state.copyWith(
          items:
              isLoadMore
                  ? [...state.items, ...response.notifications]
                  : response.notifications,
          hasMore: response.hasMore,
          currentPage: response.page,
          unreadCount: response.unreadCount,
          isLoading: false,
        );
      },
    );
  }

  Future<void> fetchNotificationCount() async {
    final LoginModel? loginModel = ref.read(authControllerProvider).loginModel;
    if (loginModel == null) {
      return;
    }

    final response = await _service.fetchNotifications(
      page: 1,
      token: loginModel.accessToken ?? '',
      limit: 1,
    );

    response.fold(
      (e) {
        state = state.copyWith(isLoading: false, error: e.toString());
      },
      (response) {
        state = state.copyWith(unreadCount: response.unreadCount);
      },
    );
  }

  Future<void> markAsRead(int id) async {
    // Optimistic update (update UI immediately)
    final index = state.items.indexWhere((item) => item.id == id);
    if (index != -1 && !state.items[index].isRead) {
      final updatedItems = List<NotificationItem>.from(state.items);
      updatedItems[index] = updatedItems[index].copyWith(isRead: true);
      state = state.copyWith(items: updatedItems);

      final LoginModel? loginModel =
          ref.read(authControllerProvider).loginModel;
      if (loginModel == null) {
        return;
      }

      final response = await _service.markNotificationAsRead(
        notificationId: id,
        token: loginModel.accessToken ?? '',
      );

      response.fold(
        (e) {
          // revert optimistic update
          final revertedItems = List<NotificationItem>.from(state.items);
          revertedItems[index] = revertedItems[index].copyWith(isRead: false);
          state = state.copyWith(items: revertedItems);
        },
        (_) {
          state = state.copyWith(unreadCount: state.unreadCount - 1);
        },
      );
    }
  }

  void resetState() {
    state = NotificationState();
  }
}
