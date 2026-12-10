import 'package:flutter/material.dart';

enum ConfirmationDialogType { success, destructive }

class ConfirmationDialog extends StatefulWidget {
  final String title;
  final String message;
  final String confirmButtonText;
  final String cancelButtonText;
  final ConfirmationDialogType type;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
  final bool isLoading;

  const ConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmButtonText,
    this.cancelButtonText = 'Cancel',
    required this.type,
    required this.onConfirm,
    this.onCancel,
    this.isLoading = false,
  });

  @override
  State<ConfirmationDialog> createState() => _ConfirmationDialogState();
}

class _ConfirmationDialogState extends State<ConfirmationDialog> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Color primaryColor;
    Color onPrimaryColor;
    IconData dialogIcon;

    switch (widget.type) {
      case ConfirmationDialogType.success:
        primaryColor = colorScheme.primary;
        onPrimaryColor = colorScheme.onPrimary;
        dialogIcon = Icons.check_circle_outline;
        break;
      case ConfirmationDialogType.destructive:
        primaryColor = colorScheme.error;
        onPrimaryColor = colorScheme.onError;
        dialogIcon = Icons.warning_amber_outlined;
        break;
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon and Title
            Row(
              children: [
                Icon(dialogIcon, color: primaryColor, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Message
            Text(
              widget.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            // Buttons stacked vertically
            Column(
              children: [
                // Confirm Button (Primary action on top)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: widget.isLoading ? null : widget.onConfirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: onPrimaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child:
                        widget.isLoading
                            ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  onPrimaryColor,
                                ),
                              ),
                            )
                            : Text(
                              widget.confirmButtonText,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: onPrimaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                  ),
                ),
                const SizedBox(height: 12),

                // Cancel Button (Secondary action on bottom)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed:
                        widget.isLoading
                            ? null
                            : (widget.onCancel ??
                                () => Navigator.of(context).pop()),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colorScheme.onSurfaceVariant,
                      side: BorderSide(color: colorScheme.outline),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      widget.cancelButtonText,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Helper function to show confirmation dialog
Future<bool?> showConfirmationDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmButtonText,
  String cancelButtonText = 'Cancel',
  required ConfirmationDialogType type,
  required Future<void> Function() onConfirm,
}) async {
  bool isLoading = false;

  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return ConfirmationDialog(
            title: title,
            message: message,
            confirmButtonText: confirmButtonText,
            cancelButtonText: cancelButtonText,
            type: type,
            isLoading: isLoading,
            onConfirm: () async {
              setState(() {
                isLoading = true;
              });

              try {
                await onConfirm();
                if (context.mounted) {
                  Navigator.of(context).pop(true);
                }
              } catch (e) {
                setState(() {
                  isLoading = false;
                });
                // Error handling can be done by the caller
                rethrow;
              }
            },
            onCancel: isLoading ? null : () => Navigator.of(context).pop(false),
          );
        },
      );
    },
  );
}
