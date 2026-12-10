import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/body_text.dart';
import 'package:melcombe/src/models/notification_model.dart';
import 'package:melcombe/src/view/notifications/notification_controller.dart';

class NotificationCard extends ConsumerStatefulWidget {
  final NotificationItem item;

  const NotificationCard({super.key, required this.item});

  @override
  ConsumerState<NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends ConsumerState<NotificationCard> {
  bool isExpanded = false;

  void _handleTap() {
    setState(() {
      isExpanded = !isExpanded;
    });

    // If expanding and currently unread, call API
    if (isExpanded && !widget.item.isRead) {
      ref.read(notificationProvider.notifier).markAsRead(widget.item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: MelColors.text1Color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(0),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon Circle
            Stack(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: Color(0xffE3FCFE),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    IconsaxPlusLinear.notification_1,
                    size: 24,
                    color: MelColors.primaryColor,
                  ),
                ),
                if (!widget.item.isRead) ...[
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      height: 8,
                      width: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(width: 12),
            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: BodyText(
                          widget.item.title,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color:
                              widget.item.isRead
                                  ? Color(0xff334155)
                                  : MelColors.text2Color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: AnimatedCrossFade(
                      firstChild: BodyText(
                        widget.item.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        color:
                            widget.item.isRead
                                ? Color(0xff334155)
                                : MelColors.text2Color,
                      ),
                      secondChild: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BodyText(
                            widget.item.body,
                            color:
                                widget.item.isRead
                                    ? Color(0xff334155)
                                    : MelColors.text2Color,
                          ),
                          const SizedBox(height: 8),
                          BodyText(widget.item.createdAtHuman),
                        ],
                      ),
                      crossFadeState:
                          isExpanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 200),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
