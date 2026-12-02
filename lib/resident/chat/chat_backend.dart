import '../resident_data.dart';
import 'chat_engine.dart';

/// One earlier message, preserved for conversation history compatibility.
class ChatTurn {
  const ChatTurn({required this.fromUser, required this.text});
  final bool fromUser;
  final String text;

  Map<String, dynamic> toJson() => {'fromUser': fromUser, 'text': text};
}

/// Where the assistant gets its answers from.
abstract class ChatBackend {
  Future<ChatReply> reply(
    String message, {
    String? lastCertificate,
    List<ChatTurn> history = const [],
  });
}

/// Built-in assistant backed directly by `residentData.certificates()` (Supabase + defaults).
class LocalChatBackend implements ChatBackend {
  List<CertificateInfo>? _certs;
  DateTime? _loadedAt;

  Future<List<CertificateInfo>> _load() async {
    final at = _loadedAt;
    if (_certs == null ||
        at == null ||
        DateTime.now().difference(at) > const Duration(minutes: 10)) {
      _certs = await residentData.certificates();
      _loadedAt = DateTime.now();
    }
    return _certs!;
  }

  @override
  Future<ChatReply> reply(
    String message, {
    String? lastCertificate,
    List<ChatTurn> history = const [],
  }) async {
    final certs = await _load();
    return const ChatEngine()
        .reply(message, certs, lastCertificate: lastCertificate);
  }
}

final ChatBackend chatBackend = LocalChatBackend();