import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Persists conversations. Implement this to save to your own database or
/// backend (Firebase, Supabase, Drift, ...).
abstract class ChatStore {
  /// Loads all saved conversations.
  Future<List<Conversation>> load();

  /// Saves all [conversations], replacing what was stored.
  Future<void> save(List<Conversation> conversations);
}

/// Keeps conversations in memory only; nothing survives a restart.
class InMemoryChatStore implements ChatStore {
  List<Map<String, dynamic>> _data = [];

  @override
  Future<List<Conversation>> load() async => [
    for (final c in _data) Conversation.fromJson(c),
  ];

  @override
  Future<void> save(List<Conversation> conversations) async =>
      _data = [for (final c in conversations) c.toJson()];
}

/// Saves conversations on the device with `shared_preferences`.
/// Works on Android, iOS, web, macOS, Windows and Linux.
class LocalChatStore implements ChatStore {
  /// Creates a store. Use different [key]s to keep separate chat histories.
  LocalChatStore({
    this.key = 'omnichat.conversations',
    this.maxConversations = 200,
  });

  /// The storage key.
  final String key;

  /// How many chats to keep. When there are more, the ones updated longest
  /// ago are dropped on save, so storage can't grow without limit.
  final int maxConversations;

  @override
  Future<List<Conversation>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(key);
    if (raw == null) return [];
    try {
      return [
        for (final c in jsonDecode(raw) as List)
          Conversation.fromJson((c as Map).cast<String, dynamic>()),
      ];
    } on Object {
      return []; // Corrupt data shouldn't break the app.
    }
  }

  @override
  Future<void> save(List<Conversation> conversations) async {
    final prefs = await SharedPreferences.getInstance();
    final kept = conversations.length <= maxConversations
        ? conversations
        : ([...conversations]
                ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)))
              .take(maxConversations);
    await prefs.setString(key, jsonEncode([for (final c in kept) c.toJson()]));
  }
}
