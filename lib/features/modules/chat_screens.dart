import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Sohbetlerim')),
        body: AsyncView<List<Conversation>>(
          value: ref.watch(conversationsProvider),
          onRetry: () => ref.invalidate(conversationsProvider),
          builder: (list) => list.isEmpty
              ? const EmptyState(message: 'Henüz sohbetin yok. Becayiş veya ilan taleplerin onaylanınca burada görünür.', icon: Icons.chat_bubble_outline)
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final c = list[i];
                    return ListTile(
                      leading: CircleAvatar(backgroundColor: AppColors.primary.withValues(alpha: 0.12), child: Icon(c.isGroup ? Icons.groups_outlined : Icons.person_outline, color: AppColors.primary)),
                      title: Text(c.title ?? 'Sohbet'),
                      subtitle: Text(switch (c.kind) { 'swap' => 'Becayiş', 'cargo' => 'Kargo', 'mezat' => 'Mezat', _ => 'İlan' }),
                      trailing: Text(timeAgo(c.createdAt), style: const TextStyle(fontSize: 11, color: Colors.black45)),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: c.id, title: c.title))),
                    );
                  },
                ),
        ),
      );
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.title});
  final String conversationId;
  final String? title;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _c = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    await run(context, () => ref.read(communityRepoProvider).sendMessage(widget.conversationId, t));
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider).id;
    final msgs = ref.watch(_messagesProvider(widget.conversationId));
    final people = ref.watch(profilesByIdsProvider(idsKey(msgs.value?.map((m) => m.senderId) ?? []))).value ?? {};

    return Scaffold(
      appBar: AppBar(title: Text(widget.title ?? 'Sohbet')),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: AppColors.apricot.withValues(alpha: 0.12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: const Text('Güvenliğin için kişisel bilgilerini (telefon, adres) yalnızca güvendiğin kişilerle paylaş.', style: TextStyle(fontSize: 12)),
        ),
        Expanded(
          child: AsyncView<List<ChatMessage>>(
            value: msgs,
            builder: (list) {
              if (list.isEmpty) return const EmptyState(message: 'İlk mesajı sen yaz.', icon: Icons.chat_outlined);
              return ListView.builder(
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[list.length - 1 - i];
                  final mine = m.senderId == me;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                      decoration: BoxDecoration(color: mine ? AppColors.primary : Colors.white, borderRadius: BorderRadius.circular(16), border: mine ? null : Border.all(color: Colors.black12)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine) Text(people[m.senderId]?.name ?? 'Öğrenci', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        Text(m.body, style: TextStyle(color: mine ? Colors.white : Colors.black87)),
                        Text(fmtTime(m.createdAt), style: TextStyle(fontSize: 10, color: mine ? Colors.white70 : Colors.black45)),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              Expanded(child: TextField(controller: _c, textInputAction: TextInputAction.send, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Mesaj yaz…', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10)))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}

final _messagesProvider = StreamProvider.autoDispose.family<List<ChatMessage>, String>((ref, id) => ref.watch(communityRepoProvider).messages(id));
