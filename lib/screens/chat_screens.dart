import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

void openChat(BuildContext context, Chat chat) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(chat: chat)));

/// The conversation list as its own page, for owners and admins.
class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Messages', style: text(18, weight: semibold)),
    ),
    body: const ChatList(),
  );
}

/// Every conversation of the signed-in user, newest first.
class ChatList extends StatelessWidget {
  const ChatList({super.key, this.bottomPadding = 24});

  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final me = state.user?.id ?? '';
    final chats = state.chats;
    if (state.chatsFailed) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.cloud_off,
            title: 'Could not load messages',
            message: 'Check your connection and Firestore rules.',
            actionLabel: 'Try again',
            onAction: state.retry,
          ),
        ),
      );
    }
    if (chats == null) return const Center(child: CircularProgressIndicator());
    if (chats.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.forum_outlined,
            title: 'No messages yet',
            message: state.canManage
                ? 'When a customer messages you about a car, it appears here.'
                : 'Open a car and tap Message Owner to ask about it.',
          ),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPadding),
      itemCount: chats.length,
      separatorBuilder: (_, _) => const Divider(color: AppColors.border),
      itemBuilder: (_, i) {
        final chat = chats[i];
        final mine = chat.lastSenderId == me;
        final unread = chat.unreadBy == me;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => openChat(context, chat),
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 56,
              height: 56,
              child: AppImage(chat.carImage),
            ),
          ),
          title: Text(
            chat.otherName(me),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text(16, weight: unread ? semibold : medium),
          ),
          subtitle: Text(
            '${chat.carName}\n${mine ? 'You: ' : ''}${chat.lastMessage}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text(
              14,
              weight: unread ? semibold : FontWeight.w400,
              color: unread ? AppColors.navy : AppColors.grey,
              height: 1.35,
            ),
          ),
          trailing: chat.updatedAt == null
              ? null
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _when(chat.updatedAt!),
                      style: text(12, color: AppColors.grey),
                    ),
                    if (unread) ...[
                      const SizedBox(height: 6),
                      Semantics(
                        label: 'Unread',
                        child: const Badge(
                          smallSize: 10,
                          backgroundColor: AppColors.danger,
                        ),
                      ),
                    ],
                  ],
                ),
        );
      },
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chat});

  final Chat chat;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  late final _state = AppScope.read(context);
  late final _me = _state.user!.id;
  late Stream<List<ChatMessage>> _messages = _load();
  bool _sending = false;
  DateTime? _readUpTo;

  Stream<List<ChatMessage>> _load() => _state.backend.messages(widget.chat.id);

  // Runs on opening, and again when a message arrives while the chat is open.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final chat in AppScope.of(context).chats ?? const <Chat>[]) {
      // Tried once per message, so a failed write cannot repeat forever.
      if (chat.id == widget.chat.id &&
          chat.unreadBy == _me &&
          chat.updatedAt != _readUpTo) {
        _readUpTo = chat.updatedAt;
        unawaited(_markRead());
      }
    }
  }

  Future<void> _markRead() async {
    try {
      await _state.backend.markChatRead(widget.chat.id);
    } catch (e) {
      debugPrint('Could not mark the chat as read: $e');
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    final sent = await runAction(
      context,
      () => _state.backend.sendMessage(widget.chat, _me, body),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    // Keep the text when sending failed, or when more was typed meanwhile.
    if (sent && _input.text.trim() == body) _input.clear();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.chat.otherName(_me),
            overflow: TextOverflow.ellipsis,
            style: text(17, weight: semibold),
          ),
          Text(
            widget.chat.carName,
            overflow: TextOverflow.ellipsis,
            style: text(13, color: AppColors.grey),
          ),
        ],
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: _messages,
              builder: (_, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.cloud_off,
                        title: 'Could not load messages',
                        message: 'Check your connection and Firestore rules.',
                        actionLabel: 'Try again',
                        onAction: () => setState(() => _messages = _load()),
                      ),
                    ),
                  );
                }
                final messages = snapshot.data;
                if (messages == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (messages.isEmpty) {
                  return const Center(
                    child: SingleChildScrollView(
                      child: EmptyState(
                        icon: Icons.forum_outlined,
                        title: 'Say hello',
                        message: 'Send the first message about this car.',
                      ),
                    ),
                  );
                }
                // Newest first and reversed, so it stays at the bottom.
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (_, i) =>
                      _Bubble(messages[i], mine: messages[i].senderId == _me),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('message-input'),
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    keyboardType: TextInputType.text,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    // Keeps the keyboard open after sending.
                    onEditingComplete: () {},
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'Type a message',
                      counterText: '',
                      filled: true,
                      fillColor: AppColors.chip,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Send',
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.message, {required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 300),
      margin: EdgeInsets.only(
        top: 4,
        bottom: 4,
        left: mine ? 40 : 0,
        right: mine ? 0 : 40,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: mine ? AppColors.yellow : AppColors.chip,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(message.text, style: text(15, height: 1.3)),
          const SizedBox(height: 3),
          Text(
            _when(message.sentAt),
            style: text(11, color: mine ? AppColors.navy : AppColors.grey),
          ),
        ],
      ),
    ),
  );
}

/// The time for today, otherwise the date.
String _when(DateTime d) => DateUtils.isSameDay(d, DateTime.now())
    ? '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}'
    : shortDate(d);
