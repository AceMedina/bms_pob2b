import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/portal_widgets.dart';
import '../resident_shell.dart';
import 'chat_config.dart';
import 'chat_controller.dart';

/// Opens the assistant. A floating window on wide screens, nearly
/// full-screen on phones.
Future<void> showChatAssistant(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const ChatPanel());

class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key});

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    chat.addListener(_toEnd);
    _toEnd();
  }

  @override
  void dispose() {
    chat.removeListener(_toEnd);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    final t = _input.text;
    if (t.trim().isEmpty) return;
    _input.clear();
    chat.send(t);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compact = isCompact(context);
    final pad = compact ? 8.0 : 16.0;
    final width = min(420.0, size.width - pad * 2);

    return Dialog(
      alignment: compact ? Alignment.center : Alignment.bottomRight,
      insetPadding: EdgeInsets.all(pad),
      backgroundColor: panel,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: width,
        height: min(640.0, size.height * (compact ? 0.92 : 0.85)),
        child: Column(
          children: [
            _Header(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: ListenableBuilder(
                listenable: chat,
                builder: (context, _) {
                  final msgs = chat.messages;
                  return ListView.separated(
                    controller: _scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: msgs.length + (chat.busy ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      if (i == msgs.length) return const _Typing();
                      return _MessageView(
                        message: msgs[i],
                        maxWidth: width * 0.82,
                        panelWidth: width - 28,
                        showChips: i == msgs.length - 1 && !chat.busy,
                      );
                    },
                  );
                },
              ),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                children: [
                  const Text(
                    'I answer from the list of certificates. For anything else, '
                    'please contact the $secretaryName.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: Colors.white,
                            hintText: 'Ask about a certificate…',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: line),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ListenableBuilder(
                        listenable: chat,
                        builder: (context, _) => IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: navy,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: chat.busy ? null : _send,
                          icon: const Icon(Icons.send, size: 20),
                          tooltip: 'Send',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: navy, width: 3)),
      ),
      child: Row(
        children: [
          const Seal(size: 34),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BARANGAY ASSISTANT',
                  style: TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
                Text('Questions about certificates',
                    style: TextStyle(color: Colors.black54, fontSize: 11.5)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.message,
    required this.maxWidth,
    required this.panelWidth,
    required this.showChips,
  });
  final ChatMessage message;
  final double maxWidth, panelWidth;
  final bool showChips;

  @override
  Widget build(BuildContext context) {
    final user = message.fromUser;
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: maxWidth),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: user ? navy : Colors.white,
              border: user ? null : Border.all(color: line),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(user ? 16 : 4),
                bottomRight: Radius.circular(user ? 4 : 16),
              ),
            ),
            child: SelectableText(
              message.text,
              style: TextStyle(
                color: user ? Colors.white : Colors.black87,
                fontSize: 14,
                height: 1.35,
              ),
            ),
          ),
          if (message.contactCard) ...[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: const _ContactCard(),
            ),
          ],
          if (showChips && message.suggestions.isNotEmpty) ...[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: panelWidth),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in message.suggestions)
                    ActionChip(
                      label: Text(s),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: navy),
                      labelStyle:
                          const TextStyle(color: navy, fontSize: 12.5),
                      onPressed: () => chat.send(s),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ContactCard extends StatefulWidget {
  const _ContactCard();

  @override
  State<_ContactCard> createState() => _ContactCardState();
}

class _ContactCardState extends State<_ContactCard> {
  bool copied = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4DC),
        border: Border.all(color: const Color(0xFFE8C77A)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.support_agent, size: 18, color: navy),
              SizedBox(width: 8),
              Text(secretaryName,
                  style: TextStyle(color: navy, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              Icon(Icons.phone, size: 16, color: navy),
              SizedBox(width: 8),
              Flexible(
                child: SelectableText(secretaryPhone,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: navy)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(const ClipboardData(text: secretaryPhone));
              if (mounted) setState(() => copied = true);
            },
            icon: Icon(copied ? Icons.check : Icons.content_copy, size: 16),
            label: Text(copied ? 'Copied' : 'Copy number'),
          ),
        ],
      ),
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => const Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text('Typing…',
              style: TextStyle(color: Colors.black54, fontSize: 12)),
        ),
      );
}