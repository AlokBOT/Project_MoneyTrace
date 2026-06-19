/// MoneyTrace - Notification Listener Service
///
/// Background service that intercepts push notifications from UPI apps.
/// Extracts sender name and amount via regex, then delegates to
/// ReconciliationService for matching.
///
/// Requires BIND_NOTIFICATION_LISTENER_SERVICE permission and
/// user must enable Notification Access in Android Settings.
library;

import '../config/constants/app_constants.dart';

class NotificationListenerServiceWrapper {
  /// Whether the notification listener is currently active.
  bool _isListening = false;

  bool get isListening => _isListening;

  /// Starts the background notification listener.
  ///
  /// Implementation will use the `notification_listener_service` package.
  /// For now, this is a stub that establishes the API contract.
  Future<void> startListening({
    required Function(String senderName, double amount) onPaymentDetected,
  }) async {
    _isListening = true;
    // TODO: Wire up notification_listener_service package
    // NotificationListenerService.notificationsStream.listen((event) {
    //   final parsed = _parseNotification(event);
    //   if (parsed != null) onPaymentDetected(parsed.sender, parsed.amount);
    // });
  }

  /// Stops the background notification listener.
  Future<void> stopListening() async {
    _isListening = false;
  }

  /// Checks if notification access permission is granted.
  Future<bool> isPermissionGranted() async {
    // TODO: Check via notification_listener_service
    throw UnimplementedError(
      'Will check NotificationListenerService.isPermissionGranted()',
    );
  }

  /// Opens Android Settings for the user to grant Notification Access.
  Future<void> openPermissionSettings() async {
    // TODO: Open notification access settings
    throw UnimplementedError(
      'Will open Android Notification Access settings',
    );
  }

  /// Parses a UPI notification to extract sender name and amount.
  ///
  /// Tries multiple regex patterns defined in AppConstants.
  ({String sender, double amount})? parseNotification(
    String packageName,
    String title,
    String text,
  ) {
    // Only process notifications from known UPI apps
    if (!AppConstants.upiAppPackages.contains(packageName)) return null;

    final fullText = '$title $text';

    // Try "Received ₹X from Name" pattern
    final receivedMatch =
        RegExp(AppConstants.paymentReceivedPattern).firstMatch(fullText);
    if (receivedMatch != null) {
      final amount = _parseAmount(receivedMatch.group(1) ?? '');
      final sender = receivedMatch.group(2)?.trim() ?? '';
      if (amount != null && sender.isNotEmpty) {
        return (sender: sender, amount: amount);
      }
    }

    // Try "Name sent you ₹X" pattern
    final sentMatch =
        RegExp(AppConstants.paymentSentPattern).firstMatch(fullText);
    if (sentMatch != null) {
      final sender = sentMatch.group(1)?.trim() ?? '';
      final amount = _parseAmount(sentMatch.group(2) ?? '');
      if (amount != null && sender.isNotEmpty) {
        return (sender: sender, amount: amount);
      }
    }

    return null;
  }

  /// Parses amount string (e.g., "1,000.50") to double.
  double? _parseAmount(String raw) {
    try {
      return double.parse(raw.replaceAll(',', ''));
    } catch (_) {
      return null;
    }
  }
}
