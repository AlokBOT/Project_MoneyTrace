import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/split_user.dart';
import '../providers/split_provider.dart';
import '../services/contact_service.dart';

class AddParticipantSheet extends ConsumerStatefulWidget {
  const AddParticipantSheet({super.key});

  @override
  ConsumerState<AddParticipantSheet> createState() =>
      _AddParticipantSheetState();
}

class _AddParticipantSheetState extends ConsumerState<AddParticipantSheet> {
  final ContactService _contactService = ContactService();

  List<Contact> _allContacts = [];
  List<Contact> _searchResults = [];
  bool _isLoading = false;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _loadContacts();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);

    final hasAccess = await _contactService.hasPermission();
    if (!hasAccess) {
      await _contactService.requestPermission();
    }

    final contacts = await _contactService.getDeviceContacts();
    if (!mounted) return;

    setState(() {
      _allContacts = contacts;
      _searchResults = contacts;
      _isLoading = false;
    });
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = _allContacts;
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    final results = await _contactService.searchContacts(query);
    if (!mounted) return;

    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  bool get _showAddCustomRow {
    final query = _controller.text.trim();
    if (query.isEmpty) return false;

    final lower = query.toLowerCase();
    final hasExactMatch = _allContacts.any(
      (c) => (c.displayName ?? '').trim().toLowerCase() == lower,
    );
    return !hasExactMatch;
  }

  void _addParticipantAndClose({required String id, required String name}) {
    ref.read(splitProvider.notifier).addUser(SplitUser(id: id, name: name));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: const BoxDecoration(
        color: Colors.black, // Pure black background
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The Search Bar
          TextField(
            controller: _controller,
            onChanged: (q) {
              setState(() {});
              _search(q);
            },
            style: GoogleFonts.outfit(color: Colors.white),
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search friends by name...',
              hintStyle: GoogleFonts.outfit(color: Colors.grey),
              prefixIcon: const Icon(
                Icons.search,
                color: Color(0xFF39FF14),
              ), // Neon green
              filled: true,
              fillColor: Colors.grey[900],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // The Results List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF39FF14)),
                  )
                : ListView.builder(
                    itemCount:
                        _searchResults.length + (_showAddCustomRow ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_showAddCustomRow && index == 0) {
                        final name = _controller.text.trim();
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(
                              0xFF39FF14,
                            ).withOpacity(0.2),
                            child: const Icon(
                              Icons.person_add_alt_1_rounded,
                              color: Color(0xFF39FF14),
                            ),
                          ),
                          title: Text(
                            'Add "$name"',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            'Add Custom Name',
                            style: GoogleFonts.outfit(color: Colors.white38),
                          ),
                          onTap: () {
                            _addParticipantAndClose(
                              id: DateTime.now().microsecondsSinceEpoch
                                  .toString(),
                              name: name,
                            );
                          },
                        );
                      }

                      final contactIndex = index - (_showAddCustomRow ? 1 : 0);
                      final contact = _searchResults[contactIndex];
                      final displayName = (contact.displayName ?? '').trim();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(
                            0xFF39FF14,
                          ).withOpacity(0.2),
                          child: Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : '?',
                            style: GoogleFonts.outfit(
                              color: const Color(0xFF39FF14),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          displayName.isNotEmpty ? displayName : '(No name)',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () {
                          _addParticipantAndClose(
                            id:
                                (contact.id ??
                                DateTime.now().microsecondsSinceEpoch
                                    .toString()),
                            name: displayName.isNotEmpty
                                ? displayName
                                : 'Unknown',
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
