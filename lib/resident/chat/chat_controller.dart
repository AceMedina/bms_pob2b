import 'package:flutter/foundation.dart';

import 'chat_backend.dart';
import 'chat_engine.dart';

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.fromUser,
    this.suggestions = const [],
    this.contactCard = false,
  });

  final String text;
  final bool fromUser;
  final List<String> suggestions;

  /// Show the Barangay Secretary contact card under this message.
  final bool contactCard;
}

/// Holds the conversation so it survives closing and reopening the window.
class ChatController extends ChangeNotifier {
  ChatController(this.backend);
  final ChatBackend backend;

  late final List<ChatMessage> messages = [
    ChatMessage(
      fromUser: false,
      text: const ChatEngine().greeting().text,
      suggestions: const ChatEngine().greeting().suggestions,
    ),
  ];

  bool busy = false;
  String? _lastCertificate;

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || busy) return;
    // Recent turns before this question, for the AI's context.
    final history = [
      for (final m in messages.length > 8
          ? messages.sublist(messages.length - 8)
          : messages)
        ChatTurn(fromUser: m.fromUser, text: m.text),
    ];
    messages.add(ChatMessage(text: t, fromUser: true));
    busy = true;
    notifyListeners();

    ChatReply r;
    try {
      r = await backend.reply(t,
          lastCertificate: _lastCertificate, history: history);
    } catch (_) {
      r = ChatReply.unavailable();
    }
    _lastCertificate = r.certificateName ?? _lastCertificate;
    messages.add(ChatMessage(
      text: r.text,
      fromUser: false,
      suggestions: r.suggestions,
      contactCard: r.contactSecretary,
    ));
    busy = false;
    notifyListeners();
  }
}

final ChatController chat = ChatController(chatBackend);