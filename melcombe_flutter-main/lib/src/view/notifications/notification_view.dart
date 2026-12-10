import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/components/header_text.dart';
import 'package:melcombe/src/models/notification_model.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';

import 'notification_card.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationProvider.notifier).fetchNotifications();
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref
          .read(notificationProvider.notifier)
          .fetchNotifications(isLoadMore: true);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Helper method to group notifications
  // Returns a List that contains Strings (Headers) and NotificationItems
  List<dynamic> _groupNotifications(List<NotificationItem> items) {
    if (items.isEmpty) return [];

    final List<dynamic> groupedList = [];
    String? lastHeader;

    for (var item in items) {
      final String header = _getDateHeader(item.createdAt);

      if (header != lastHeader) {
        groupedList.add(header); // Add the header string
        lastHeader = header;
      }
      groupedList.add(item); // Add the notification item
    }

    return groupedList;
  }

  String _getDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final itemDate = DateTime(date.year, date.month, date.day);

    if (itemDate == today) {
      return "TODAY";
    } else if (itemDate == yesterday) {
      return "YESTERDAY";
    } else {
      // Format like "DEC 20, 2025"
      return DateFormat('MMM dd, yyyy').format(date).toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationProvider);

    final groupedItems = _groupNotifications(state.items);

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: MediaQuery.of(context).padding.top + 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(IconsaxPlusLinear.arrow_left),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8),
            child: HeaderText("Notifications", fontSize: 24),
          ),
          const SizedBox(height: 16),
          Expanded(
            child:
                state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : state.items.isEmpty
                    ? const Center(
                      child: BodyText("No notifications available"),
                    )
                    : RefreshIndicator.adaptive(
                      onRefresh: () async {
                        await ref
                            .read(notificationProvider.notifier)
                            .fetchNotifications();
                      },
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        itemCount:
                            groupedItems.length + (state.hasMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == groupedItems.length && state.hasMore) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }

                          final item = groupedItems[index];

                          if (item is String) {
                            // Header
                            return Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 8),
                              child: BodyText(item, fontSize: 16),
                            );
                          } else if (item is NotificationItem) {
                            // Notification Card
                            return NotificationCard(item: item);
                          }

                          return const SizedBox.shrink();
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}
