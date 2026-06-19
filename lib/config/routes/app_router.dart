/// MoneyTrace - Route Definitions
///
/// Named routes for navigation. Screen widgets will be wired up
/// in a later phase — this establishes the routing contract.
library;

class AppRoutes {
  AppRoutes._(); // Prevent instantiation

  // ─── Auth ───────────────────────────────────────────────────────
  static const String login = '/login';

  // ─── Main ───────────────────────────────────────────────────────
  static const String dashboard = '/dashboard';

  // ─── Transaction Flow ───────────────────────────────────────────
  static const String addTransaction = '/add-transaction';
  static const String adjustSplit = '/adjust-split';

  // ─── Settings & Management ──────────────────────────────────────
  static const String whitelistManager = '/whitelist';
  static const String history = '/history';
  static const String settings = '/settings';
}
