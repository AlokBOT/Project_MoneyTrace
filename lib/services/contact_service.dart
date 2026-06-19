/// MoneyTrace - Contact Service
///
/// Reads local device contacts using the flutter_contacts package.
/// Handles runtime permission requests for READ_CONTACTS.
library;

import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactService {
  /// Requests READ_CONTACTS permission from the user.
  ///
  /// Returns `true` if permission is granted, `false` otherwise.
  Future<bool> requestPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  /// Checks if READ_CONTACTS permission is currently granted.
  Future<bool> hasPermission() async {
    return await Permission.contacts.isGranted;
  }

  /// Retrieves all device contacts with their names and phone numbers.
  ///
  /// Returns an empty list if permission is not granted.
  /// Contacts are sorted alphabetically by display name.
  Future<List<Contact>> getDeviceContacts() async {
    final hasAccess = await hasPermission();
    if (!hasAccess) {
      return [];
    }

    final contacts = await FlutterContacts.getAll(
      properties: {ContactProperty.phone},
    );

    // Alphabetical sort
    contacts.sort(
      (a, b) => (a.displayName ?? '').toLowerCase().compareTo(
        (b.displayName ?? '').toLowerCase(),
      ),
    );

    return contacts;
  }

  /// Searches device contacts by name query.
  ///
  /// Performs a case-insensitive prefix match on display names.
  Future<List<Contact>> searchContacts(String query) async {
    if (query.isEmpty) return [];

    final allContacts = await getDeviceContacts();
    final lowerQuery = query.toLowerCase();

    return allContacts
        .where((c) => (c.displayName ?? '').toLowerCase().contains(lowerQuery))
        .toList();
  }
}
