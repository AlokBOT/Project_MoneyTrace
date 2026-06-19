/// MoneyTrace - Application Constants
///
/// Central location for UPI app identifiers, regex patterns,
/// Firestore collection names, and other configuration values.
library;

class AppConstants {
  AppConstants._(); // Prevent instantiation

  // ─── App Info ───────────────────────────────────────────────────
  static const String appName = 'MoneyTrace';
  static const String appVersion = '2.0.0';

  // ─── Firestore Collection Names ─────────────────────────────────
  static const String transactionsCollection = 'transactions';
  static const String whitelistCollection = 'whitelist';
  static const String usersCollection = 'users';

  // ─── UPI App Package Names (for notification filtering) ─────────
  static const List<String> upiAppPackages = [
    'com.phonepe.app',              // PhonePe
    'com.lendingkart.supermoney',   // Super Money
    'net.one97.paytm',              // Paytm
    'com.google.android.apps.nbu.paisa.user', // Google Pay
  ];

  // ─── Regex Patterns for Payment Notification Parsing ────────────
  /// Matches "Received ₹XXX from Name" style notifications
  static const String paymentReceivedPattern =
      r'(?:Received|received)\s*₹?\s*([\d,]+\.?\d*)\s*(?:from)\s*(.+)';

  /// Matches "Name sent you ₹XXX" style notifications
  static const String paymentSentPattern =
      r'(.+?)\s*(?:sent|paid)\s*(?:you)?\s*₹?\s*([\d,]+\.?\d*)';

  // ─── 24-Hour Ledger Window ──────────────────────────────────────
  static const Duration ledgerWindow = Duration(hours: 24);

  // ─── Split Engine ───────────────────────────────────────────────
  /// Maximum decimal places for currency rounding
  static const int currencyDecimalPlaces = 2;

  // ─── Export Defaults ────────────────────────────────────────────
  static const String csvFileName = 'moneytrace_export';
  static const String pdfFileName = 'moneytrace_report';
}
