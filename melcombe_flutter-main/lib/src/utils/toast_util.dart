import 'package:flutter/material.dart';
import 'package:oktoast/oktoast.dart';

/// A utility class for displaying toast messages throughout the app
class ToastUtil {
  ToastUtil._();

  /// Show a success toast message
  static void showSuccess(
    String message, {
    Duration duration = const Duration(seconds: 2),
    ToastPosition position = ToastPosition.bottom,
  }) {
    showToastWidget(
      _buildToast(
        message: message,
        icon: Icons.check_circle,
        color: Colors.green,
      ),
      duration: duration,
      position: position,
    );
  }

  /// Show an error toast message
  static void showError(
    String message, {
    Duration duration = const Duration(seconds: 3),
    ToastPosition position = ToastPosition.bottom,
  }) {
    showToastWidget(
      _buildToast(message: message, icon: Icons.error, color: Colors.red),
      duration: duration,
      position: position,
    );
  }

  /// Show a warning toast message
  static void showWarning(
    String message, {
    Duration duration = const Duration(seconds: 2),
    ToastPosition position = ToastPosition.bottom,
  }) {
    showToastWidget(
      _buildToast(message: message, icon: Icons.warning, color: Colors.orange),
      duration: duration,
      position: position,
    );
  }

  /// Show an info toast message
  static void showInfo(
    String message, {
    Duration duration = const Duration(seconds: 2),
    ToastPosition position = ToastPosition.bottom,
  }) {
    showToastWidget(
      _buildToast(message: message, icon: Icons.info, color: Colors.blue),
      duration: duration,
      position: position,
    );
  }

  /// Show a custom toast message
  static void showCustom(
    String message, {
    IconData? icon,
    Color? color,
    Duration duration = const Duration(seconds: 2),
    ToastPosition position = ToastPosition.bottom,
  }) {
    showToastWidget(
      _buildToast(message: message, icon: icon, color: color ?? Colors.grey),
      duration: duration,
      position: position,
    );
  }

  /// Show a simple text toast without icon
  static void showSimple(
    String message, {
    Duration duration = const Duration(seconds: 2),
    ToastPosition position = ToastPosition.bottom,
  }) {
    showToast(
      message,
      duration: duration,
      position: position,
      backgroundColor: Colors.black87,
      textStyle: const TextStyle(color: Colors.white, fontSize: 14),
      radius: 8,
    );
  }

  /// Build a custom toast widget
  static Widget _buildToast({
    required String message,
    IconData? icon,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Dismiss all active toasts
  static void dismissAll() {
    dismissAllToast();
  }

  /// Show a loading toast that can be dismissed manually
  static ToastFuture showLoading({
    String message = 'Loading...',
    ToastPosition position = ToastPosition.center,
  }) {
    return showToastWidget(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ],
        ),
      ),
      duration: const Duration(days: 1), // Long duration for manual dismissal
      position: position,
    );
  }
}
