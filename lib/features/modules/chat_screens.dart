import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'mezat_screens.dart';
import 'posts_screens.dart';
import 'shared.dart';
import 'swap_screens.dart';

final _postRefProvider = FutureProvider.autoDispose.family<Post?, String>(
  (ref, postId) => ref.watch(communityRepoProvider).postById(postId),
);

({String label, IconData icon, Color color}) _kindMeta(
  BuildContext context,
  String kind, {
  PostKind? postKind,
}) {
  if (postKind != null) {
    return switch (postKind) {
      PostKind.cargo => (label: 'Kargo', icon: Icons.inventory_2_outlined, color: AppColors.info),
      PostKind.ride => (label: 'Yol Arkadaşı', icon: Icons.local_taxi_outlined, color: AppColors.apricot),
      PostKind.groupOrder => (label: 'Ortak Sipariş', icon: Icons.shopping_bag_outlined, color: AppColors.apricot),
      PostKind.borrow => (label: 'Ödünç & Acil', icon: Icons.handshake_outlined, color: AppColors.primary),
      PostKind.game => (label: 'Oyun & Spor', icon: Icons.sports_soccer_outlined, color: AppColors.success),
      PostKind.secondHand => (label: 'Mezat', icon: Icons.storefront_outlined, color: AppColors.apricot),
      PostKind.skill => (label: 'Topluluk', icon: Icons.forum_outlined, color: Theme.of(context).colorScheme.primary),
    };
  }
  return switch (kind) {
    'mezat' => (label: 'Mezat', icon: Icons.storefront_outlined, color: AppColors.apricot),
    'swap' => (label: 'Becayiş', icon: Icons.swap_horiz_rounded, color: AppColors.community),
    'cargo' => (label: 'Kargo', icon: Icons.inventory_2_outlined, color: AppColors.info),
    'ride' => (label: 'Yol Arkadaşı', icon: Icons.local_taxi_outlined, color: AppColors.apricot),
    'group_order' => (label: 'Ortak Sipariş', icon: Icons.shopping_bag_outlined, color: AppColors.apricot),
    'borrow' => (label: 'Ödünç & Acil', icon: Icons.handshake_outlined, color: AppColors.primary),
    'game' => (label: 'Oyun & Spor', icon: Icons.sports_soccer_outlined, color: AppColors.success),
    _ => (label: 'Topluluk İlanı', icon: Icons.forum_outlined, color: Theme.of(context).colorScheme.primary),
  };
}

String _cleanConversationTitle(String? raw, String fallback) {
  final t = (raw ?? '').trim();
  if (t.isEmpty) return fallback;
  if (t.toLowerCase().startsWith('mezat:')) {
    final rest = t.substring(6).trim();
    if (rest.isNotEmpty) return rest;
  }
  return t;
}

Future<void> _openListingByRef(BuildContext context, WidgetRef ref, String kind, String refId) async {
  final repo = ref.read(communityRepoProvider);
  try {
    if (kind == 'mezat') {
      final item = await repo.mezatItemById(refId);
      if (!context.mounted) return;
      if (item == null) return toast(context, 'Bu mezat ilanı artık yayında değil.', error: true);
      Navigator.push(context, MaterialPageRoute(builder: (_) => MezatDetailScreen(item: item)));
      return;
    }
    if (kind == 'swap') {
      final l = await repo.swapListingById(refId);
      if (!context.mounted) return;
      if (l == null) return toast(context, 'Bu becayiş ilanı artık yayında değil.', error: true);
      Navigator.push(context, MaterialPageRoute(builder: (_) => SwapDetailScreen(l: l, owner: null)));
      return;
    }
    final p = await repo.postById(refId);
    if (!context.mounted) return;
    if (p == null) return toast(context, 'Bu ilan artık yayında değil.', error: true);
    Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(p: p)));
  } catch (e) {
    if (context.mounted) toast(context, errorMessage(e), error: true);
  }
}

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final muted = mutedTextColor(context);

    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: 'Sohbetlerim',
          subtitle: 'Mezat, becayiş ve ilan görüşmelerin',
          style: AuraStyle.leftSweep,
          seedColor: seedColor,
        ),
        Expanded(
          child: AsyncView<List<Conversation>>(
            value: ref.watch(conversationsProvider),
            onRetry: () => ref.invalidate(conversationsProvider),
            builder: (list) => list.isEmpty
                ? const EmptyState(
                    message: 'Henüz sohbetin yok. Mezat, becayiş veya ilanlardan mesaj attığında burada görünür.',
                    icon: Icons.chat_bubble_outline,
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(conversationsProvider);
                      ref.invalidate(chatSummariesProvider);
                    },
                    child: Builder(builder: (context) {
                      final summaries = ref.watch(chatSummariesProvider).value ?? const <String, ChatSummary>{};
                      final sorted = List<Conversation>.from(list)
                        ..sort((a, b) {
                          final aUnread = (summaries[a.id]?.unreadCount ?? 0) > 0;
                          final bUnread = (summaries[b.id]?.unreadCount ?? 0) > 0;
                          if (aUnread != bUnread) return aUnread ? -1 : 1;
                          final aAt = summaries[a.id]?.lastMessageAt ?? a.createdAt;
                          final bAt = summaries[b.id]?.lastMessageAt ?? b.createdAt;
                          return bAt.compareTo(aAt);
                        });
                      return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      itemCount: sorted.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final c = sorted[i];
                        final summary = summaries[c.id];
                        final unread = summary?.unreadCount ?? 0;
                        final isUnread = unread > 0;
                        final resolvedPost = (c.kind == 'post' && c.refId != null)
                            ? ref.watch(_postRefProvider(c.refId!)).value
                            : null;
                        final meta = _kindMeta(context, c.kind, postKind: resolvedPost?.kind);
                        final title = _cleanConversationTitle(c.title, meta.label);
                        final isDark = Theme.of(context).brightness == Brightness.dark;
                        final accentText = isDark ? Color.lerp(meta.color, Colors.white, 0.52)! : meta.color;
                        final lastAt = summary?.lastMessageAt ?? c.createdAt;
                        return AuraCard(
                          tint: isUnread ? AppColors.danger : meta.color,
                          variant: i,
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  conversationId: c.id,
                                  title: c.title,
                                  kind: c.kind,
                                  refId: c.refId,
                                ),
                              ),
                            );
                            ref.invalidate(chatSummariesProvider);
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: (isUnread ? AppColors.danger : meta.color).withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Icon(c.isGroup ? Icons.groups_outlined : meta.icon, color: isUnread ? AppColors.danger : accentText, size: 20),
                                    ),
                                    if (isUnread)
                                      Positioned(
                                        top: -4,
                                        right: -4,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: AppColors.danger,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            unread > 9 ? '9+' : '$unread',
                                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      Pill(meta.label, color: meta.color),
                                      if (isUnread) ...[
                                        const SizedBox(width: 6),
                                        Pill('$unread yeni', color: AppColors.danger),
                                      ],
                                      const Spacer(),
                                      if (!isUnread) ...[
                                        Icon(Icons.done_all_rounded, size: 14, color: muted),
                                        const SizedBox(width: 3),
                                      ],
                                      Text(
                                        timeAgo(lastAt),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: isUnread ? FontWeight.w700 : FontWeight.w400,
                                          color: isUnread ? AppColors.danger : muted,
                                        ),
                                      ),
                                    ]),
                                    const SizedBox(height: 5),
                                    Text(
                                      title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: isUnread ? FontWeight.w900 : FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                    if ((summary?.lastMessage ?? '').isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        summary!.lastMessage!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isUnread ? FontWeight.w600 : FontWeight.w400,
                                          color: isUnread ? Theme.of(context).colorScheme.onSurface : muted,
                                        ),
                                      ),
                                    ],
                                  ]),
                                ),
                              ]),
                              if (c.refId != null) ...[
                                const SizedBox(height: 10),
                                Row(children: [
                                  Text(
                                    isUnread ? 'Okunmamış mesajın var' : 'Okundu • Sohbeti aç',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: isUnread ? FontWeight.w700 : FontWeight.w400,
                                      color: isUnread ? AppColors.danger : muted,
                                    ),
                                  ),
                                  const Spacer(),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap: () => _openListingByRef(context, ref, c.kind, c.refId!),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: meta.color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        Icon(Icons.open_in_new_rounded, size: 13, color: accentText),
                                        const SizedBox(width: 4),
                                        Text(
                                          'İlanı Gör',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accentText),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ]),
                              ],
                            ]),
                          ),
                        );
                      },
                    );
                    }),
                  ),
          ),
        ),
      ]),
    );
  }
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.title, this.kind, this.refId});
  final String conversationId;
  final String? title;
  final String? kind;
  final String? refId;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  int _lastMsgCount = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(chatReadMapProvider.notifier).markRead(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final target = _scroll.position.maxScrollExtent;
      if (target <= 0) return;
      if (animated) {
        _scroll.animateTo(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      } else {
        _scroll.jumpTo(target);
      }
    });
  }

  Future<void> _send() async {
    final me = ref.read(meProvider);
    if (!guardTrustAction(context, me.trustScore, actionLabel: 'Mesaj gönderme')) return;
    final t = _c.text.trim();
    if (t.isEmpty) return;
    _c.clear();
    if (await run(context, () => ref.read(communityRepoProvider).sendMessage(widget.conversationId, t))) {
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider).id;
    final msgs = ref.watch(_messagesProvider(widget.conversationId));
    final blocked = ref.watch(blockedUserIdsProvider).value ?? const <String>{};
    final people = ref.watch(profilesByIdsProvider(idsKey(msgs.value?.map((m) => m.senderId) ?? []))).value ?? {};
    final conv = ref.watch(conversationsProvider).value?.where((e) => e.id == widget.conversationId).firstOrNull;
    final otherSenderId = msgs.value?.map((m) => m.senderId).where((id) => id != me).firstOrNull;
    final kind = widget.kind ?? conv?.kind ?? 'post';
    final refId = widget.refId ?? conv?.refId;
    final resolvedPost = (kind == 'post' && refId != null)
        ? ref.watch(_postRefProvider(refId)).value
        : null;
    final meta = _kindMeta(context, kind, postKind: resolvedPost?.kind);
    final displayTitle = _cleanConversationTitle(widget.title ?? conv?.title, meta.label);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);

    return Scaffold(
      body: Column(children: [
        AuraHeader(
          style: AuraStyle.diagonalGlow,
          seedColor: seedColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const BackButton(color: Colors.white),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(meta.icon, size: 13, color: Colors.white),
                    const SizedBox(width: 4),
                    Text(
                      meta.label,
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16.5,
                    ),
                  ),
                ),
                if (refId != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openListingByRef(context, ref, kind, refId),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                        ),
                        child: const Text(
                          'İlana Git →',
                          style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                PopupMenuButton<String>(
                  tooltip: 'Güvenlik ve şikayet',
                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                  onSelected: (v) async {
                    if (v == 'report_listing' && refId != null) {
                      final targetType = switch (kind) {
                        'mezat' => 'mezat_item',
                        'swap' => 'swap_listing',
                        _ => 'community_post',
                      };
                      await reportDialog(context, ref, targetType, refId);
                    } else if (v == 'report_conv') {
                      await reportDialog(
                        context,
                        ref,
                        otherSenderId != null ? 'user' : 'message',
                        otherSenderId ?? widget.conversationId,
                      );
                    } else if (v == 'block_user' && otherSenderId != null) {
                      final blockedNow = await blockUserDialog(
                        context,
                        ref,
                        userId: otherSenderId,
                        displayName: people[otherSenderId]?.name,
                      );
                      if (blockedNow && context.mounted) Navigator.pop(context);
                    }
                  },
                  itemBuilder: (_) => [
                    if (refId != null)
                      const PopupMenuItem(
                        value: 'report_listing',
                        child: Row(children: [
                          Icon(Icons.report_gmailerrorred_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('İlanı Şikayet Et'),
                        ]),
                      ),
                    const PopupMenuItem(
                      value: 'report_conv',
                      child: Row(children: [
                        Icon(Icons.flag_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Kullanıcıyı / Sohbeti Şikayet Et'),
                      ]),
                    ),
                    if (otherSenderId != null) ...[
                      const PopupMenuDivider(),
                      const PopupMenuItem(
                        value: 'block_user',
                        child: Row(children: [
                          Icon(Icons.block_outlined, size: 18, color: AppColors.danger),
                          SizedBox(width: 8),
                          Text('Kullanıcıyı Engelle', style: TextStyle(color: AppColors.danger)),
                        ]),
                      ),
                    ],
                  ],
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(left: 14, right: 10),
                child: Text(
                  'Güvenliğin için kişisel bilgilerini yalnızca güvendiğin kişilerle paylaş.',
                  style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.78)),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncView<List<ChatMessage>>(
            value: msgs,
            builder: (rawList) {
              final list = rawList.where((m) => m.senderId == me || !blocked.contains(m.senderId)).toList();
              if (list.length != _lastMsgCount) {
                final initial = _lastMsgCount == 0;
                _lastMsgCount = list.length;
                if (list.isNotEmpty) {
                  _scrollToBottom(animated: !initial);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) ref.read(chatReadMapProvider.notifier).markRead(widget.conversationId);
                  });
                }
              }
              if (list.isEmpty) return const EmptyState(message: 'İlk mesajı sen yaz.', icon: Icons.chat_outlined);
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[i];
                  final mine = m.senderId == me;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                      decoration: BoxDecoration(
                        color: mine ? scheme.primary : scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: mine ? null : Border.all(color: subtleBorderColor(context)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine)
                          Text(
                            people[m.senderId]?.name ?? 'Öğrenci',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: scheme.primary),
                          ),
                        Text(m.body, style: TextStyle(color: mine ? scheme.onPrimary : scheme.onSurface)),
                        const SizedBox(height: 2),
                        Text(
                          fmtTime(m.createdAt),
                          style: TextStyle(fontSize: 10, color: mine ? scheme.onPrimary.withValues(alpha: 0.72) : muted),
                        ),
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
              Expanded(
                child: TextField(
                  controller: _c,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  decoration: const InputDecoration(
                    hintText: 'Mesaj yaz…',
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  ),
                ),
              ),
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
