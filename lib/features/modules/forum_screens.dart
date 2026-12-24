import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'shared.dart';

/// Öğrenciler Arası Toplu Forum — yalnızca doğrulanmış öğrencilere açık,
/// maksimum 3 gün yayında kalan öneri / tavsiye / tartışma alanı.
class ForumScreen extends ConsumerStatefulWidget {
  const ForumScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends ConsumerState<ForumScreen> {
  String? _category;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    if (me.isStaff) {
      final restricted = const EmptyState(
        message: 'Bu topluluk forumu yalnızca öğrencilere açıktır.',
        icon: Icons.lock_outline,
      );
      return widget.embedded ? restricted : Scaffold(appBar: AppBar(title: const Text('Toplu Forum')), body: restricted);
    }

    final topics = ref.watch(forumTopicsProvider);
    final dormMap = ref.watch(dormMapProvider);
    final now = DateTime.now();

    final body = Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: TextField(
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Forum başlıklarında ara...',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
        ),
      ),
      ChipBar<String?>(
        options: [null, ...forumCategories],
        selected: _category,
        onSelected: (v) => setState(() => _category = v),
        label: (v) => v ?? 'Tümü',
      ),
      Expanded(
        child: AsyncView<List<ForumTopic>>(
          value: topics,
          onRetry: () => ref.invalidate(forumTopicsProvider),
          builder: (all) {
            final list = all.where((t) {
              if (_category != null && t.category != _category) return false;
              if (_query.isNotEmpty) {
                return t.title.toLowerCase().contains(_query) || t.body.toLowerCase().contains(_query);
              }
              return true;
            }).toList();

            if (list.isEmpty) {
              return const EmptyState(
                message: 'Henüz aktif forum başlığı yok. İlk formu sen aç!',
                icon: Icons.forum_outlined,
              );
            }

            final profiles = ref.watch(profilesByIdsProvider(idsKey(list.map((e) => e.userId)))).value ?? {};
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(forumTopicsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final t = list[i];
                  final mine = t.userId == me.id;
                  return AuraCard(
                    tint: Theme.of(context).colorScheme.primary,
                    variant: i,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ForumDetailScreen(topic: t))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Pill(t.category, color: AppColors.community),
                            const SizedBox(width: 6),
                            Pill(t.remainingLabel(now), color: AppColors.apricot, icon: Icons.schedule),
                            const Spacer(),
                            if (mine)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Formu sil',
                                icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
                                onPressed: () async {
                                  if (!await confirm(context, 'Bu form ve tüm yorumları silinsin mi?', ok: 'Sil')) return;
                                  if (!context.mounted) return;
                                  if (await run(context, () => ref.read(communityRepoProvider).deleteForumTopic(t.id), success: 'Form silindi')) {
                                    ref.invalidate(forumTopicsProvider);
                                  }
                                },
                              ),
                          ]),
                          const SizedBox(height: 8),
                          Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                          const SizedBox(height: 4),
                          Text(
                            t.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.3),
                          ),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(child: PersonRow(profile: profiles[t.userId], dense: true)),
                            if (t.dormitoryId != null && dormMap[t.dormitoryId] != null) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  dormMap[t.dormitoryId]!.name.split(' ').take(2).join(' '),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.chat_bubble_outline, size: 15, color: AppColors.community),
                              const SizedBox(width: 4),
                              Text('${t.replyCount}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.community)),
                            ]),
                          ]),
                        ]),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    ]);

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Öğrenci Toplu Forumu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                Text('Sadece öğrenciler görebilir • Maks. 3 gün', style: TextStyle(fontSize: 11, color: Colors.black54)),
              ]),
            ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: widget.embedded ? 56 : 0),
        child: Material(
          color: Theme.of(context).colorScheme.primary,
          elevation: 3,
          shadowColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const ForumFormScreen()));
              if (created == true) ref.invalidate(forumTopicsProvider);
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add_rounded, size: 17, color: Colors.white),
                SizedBox(width: 5),
                Text(
                  'Yeni Form Aç',
                  style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ]),
            ),
          ),
        ),
      ),
      body: body,
    );
  }
}

class ForumFormScreen extends ConsumerStatefulWidget {
  const ForumFormScreen({super.key});
  @override
  ConsumerState<ForumFormScreen> createState() => _ForumFormScreenState();
}

class _ForumFormScreenState extends ConsumerState<ForumFormScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _category = forumCategories.first;
  int _durationDays = maxForumDurationDays;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final body = _body.text.trim();
    if (title.length < 3) return toast(context, 'Başlık en az 3 karakter olmalıdır.', error: true);
    if (body.length < 5) return toast(context, 'Açıklama en az 5 karakter olmalıdır.', error: true);

    setState(() => _busy = true);
    final ok = await run(
      context,
      () => ref.read(communityRepoProvider).createForumTopic(
            category: _category,
            title: title,
            body: body,
            durationDays: _durationDays,
            dormId: ref.read(meProvider).dormitoryId,
          ),
      success: 'Formun yayınlandı',
    );
    if (mounted) {
      setState(() => _busy = false);
      if (ok) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Yeni Forum Başlığı Aç')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [for (final c in forumCategories) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => _category = v ?? forumCategories.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Başlık',
              hintText: 'Örn. Final haftası çalışma alanı önerisi?',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            maxLength: 1500,
            minLines: 4,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Soru, öneri veya mesajın',
              hintText: 'Diğer öğrencilere sormak veya paylaşmak istediğini yaz...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          const Text('Yayında Kalma Süresi (maks. 3 gün)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('1 Gün')),
              ButtonSegment(value: 2, label: Text('2 Gün')),
              ButtonSegment(value: 3, label: Text('3 Gün (Maks.)')),
            ],
            selected: {_durationDays},
            onSelectionChanged: (s) => setState(() => _durationDays = s.first),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.community.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.lock_outline, size: 18, color: AppColors.community),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bu form yalnızca doğrulanmış öğrencilere görünür. Süre dolunca otomatik kaldırılır; istediğin zaman kendin de silebilirsin.',
                  style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.3),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.community),
            onPressed: _busy ? null : _submit,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send),
            label: const Text('Formu Yayınla'),
          ),
        ]),
      );
}

class ForumDetailScreen extends ConsumerStatefulWidget {
  const ForumDetailScreen({super.key, required this.topic});
  final ForumTopic topic;

  @override
  ConsumerState<ForumDetailScreen> createState() => _ForumDetailScreenState();
}

class _ForumDetailScreenState extends ConsumerState<ForumDetailScreen> {
  final _commentCtrl = TextEditingController();
  ForumComment? _replyTo;
  String? _replyToName;
  bool _sending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final t = widget.topic;
    final mine = t.userId == me.id;
    final now = DateTime.now();
    final expired = t.isExpired(now);
    final commentsAsync = ref.watch(forumCommentsProvider(t.id));
    final authorProfile = ref.watch(profilesByIdsProvider(idsKey([t.userId]))).value?[t.userId];
    final dorm = t.dormitoryId == null ? null : ref.watch(dormMapProvider)[t.dormitoryId];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Forum Detayı'),
        actions: [
          if (!mine)
            IconButton(
              tooltip: 'Şikayet et',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => reportDialog(context, ref, 'forum_topic', t.id),
            ),
          if (mine)
            IconButton(
              tooltip: 'Formu sil',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: () async {
                if (!await confirm(context, 'Bu form ve tüm yorumları silinsin mi?', ok: 'Sil')) return;
                if (!context.mounted) return;
                if (await run(context, () => ref.read(communityRepoProvider).deleteForumTopic(t.id), success: 'Form silindi')) {
                  ref.invalidate(forumTopicsProvider);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(forumCommentsProvider(t.id)),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              AuraCard(
                tint: Theme.of(context).colorScheme.primary,
                variant: t.id.hashCode.abs(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Pill(t.category, color: AppColors.community),
                      Pill(t.remainingLabel(now), color: expired ? AppColors.danger : AppColors.apricot, icon: Icons.schedule),
                      if (dorm != null) Pill(dorm.name.split(' ').take(2).join(' '), color: AppColors.primary),
                    ]),
                    const SizedBox(height: 10),
                    Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                    const SizedBox(height: 8),
                    SelectableText(t.body, style: const TextStyle(fontSize: 14.5, height: 1.4)),
                    const SizedBox(height: 12),
                    const Divider(height: 1),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: PersonRow(profile: authorProfile, dense: true)),
                      Text(timeAgo(t.createdAt), style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                    ]),
                  ]),
                ),
              ),
              const SectionTitle('Öneri, Yorum ve Cevaplar', padding: EdgeInsets.fromLTRB(0, 18, 0, 8)),
              AsyncView<List<ForumComment>>(
                value: commentsAsync,
                onRetry: () => ref.invalidate(forumCommentsProvider(t.id)),
                builder: (all) {
                  if (all.isEmpty) {
                    return AuraCard(
                      tint: Theme.of(context).colorScheme.primary,
                      variant: 1,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                        child: Text('Henüz yorum yok. İlk öneri veya cevabı sen yaz!', style: TextStyle(color: mutedTextColor(context))),
                      ),
                    );
                  }
                  final names = ref.watch(profilesByIdsProvider(idsKey(all.map((c) => c.userId)))).value ?? {};
                  final topLevel = all.where((c) => c.parentCommentId == null).toList();
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final parent in topLevel) ...[
                      _ForumCommentCard(
                        comment: parent,
                        authorName: names[parent.userId]?.name ?? 'Öğrenci',
                        isMine: parent.userId == me.id,
                        onReply: expired
                            ? null
                            : () => setState(() {
                                  _replyTo = parent;
                                  _replyToName = names[parent.userId]?.name ?? 'Öğrenci';
                                }),
                        onDelete: () async {
                          if (!await confirm(context, 'Yorumun silinsin mi?', ok: 'Sil')) return;
                          if (!context.mounted) return;
                          if (await run(
                            context,
                            () => ref.read(communityRepoProvider).deleteForumComment(topicId: t.id, commentId: parent.id),
                            success: 'Yorum silindi',
                          )) {
                            ref.invalidate(forumCommentsProvider(t.id));
                            ref.invalidate(forumTopicsProvider);
                          }
                        },
                      ),
                      for (final reply in all.where((c) => c.parentCommentId == parent.id))
                        Padding(
                          padding: const EdgeInsets.only(left: 26, top: 6),
                          child: _ForumCommentCard(
                            comment: reply,
                            authorName: names[reply.userId]?.name ?? 'Öğrenci',
                            isMine: reply.userId == me.id,
                            replyToLabel: names[parent.userId]?.name ?? 'Öğrenci',
                            onReply: null,
                            onDelete: () async {
                              if (!await confirm(context, 'Cevabın silinsin mi?', ok: 'Sil')) return;
                              if (!context.mounted) return;
                              if (await run(
                                context,
                                () => ref.read(communityRepoProvider).deleteForumComment(topicId: t.id, commentId: reply.id),
                                success: 'Cevap silindi',
                              )) {
                                ref.invalidate(forumCommentsProvider(t.id));
                                ref.invalidate(forumTopicsProvider);
                              }
                            },
                          ),
                        ),
                      const SizedBox(height: 10),
                    ],
                  ]);
                },
              ),
            ]),
          ),
        ),
        if (!expired)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(top: BorderSide(color: Colors.black.withValues(alpha: 0.08))),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (_replyTo != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(children: [
                      const Icon(Icons.reply, size: 16, color: AppColors.community),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '$_replyToName yorumuna cevap yazılıyor',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.community, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() {
                          _replyTo = null;
                          _replyToName = null;
                        }),
                        icon: const Icon(Icons.close, size: 16),
                      ),
                    ]),
                  ),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _commentCtrl,
                      maxLength: 600,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: _replyTo != null ? 'Cevabını yaz...' : 'Öneri, tavsiye veya yorum yaz...',
                        counterText: '',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: AppColors.community, foregroundColor: Colors.white),
                    onPressed: _sending
                        ? null
                        : () async {
                            final txt = _commentCtrl.text.trim();
                            if (txt.length < 2) {
                              return toast(context, 'Yorum en az 2 karakter olmalıdır.', error: true);
                            }
                            setState(() => _sending = true);
                            final ok = await run(
                              context,
                              () => ref.read(communityRepoProvider).addForumComment(
                                    topicId: t.id,
                                    body: txt,
                                    parentCommentId: _replyTo?.id,
                                  ),
                              success: _replyTo != null ? 'Cevabın eklendi' : 'Yorumun eklendi',
                            );
                            if (mounted) setState(() => _sending = false);
                            if (ok) {
                              _commentCtrl.clear();
                              setState(() {
                                _replyTo = null;
                                _replyToName = null;
                              });
                              ref.invalidate(forumCommentsProvider(t.id));
                              ref.invalidate(forumTopicsProvider);
                            }
                          },
                    icon: const Icon(Icons.send),
                  ),
                ]),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _ForumCommentCard extends StatelessWidget {
  const _ForumCommentCard({
    required this.comment,
    required this.authorName,
    required this.isMine,
    required this.onDelete,
    this.onReply,
    this.replyToLabel,
  });

  final ForumComment comment;
  final String authorName;
  final bool isMine;
  final VoidCallback onDelete;
  final VoidCallback? onReply;
  final String? replyToLabel;

  @override
  Widget build(BuildContext context) => AuraCard(
        tint: Theme.of(context).colorScheme.primary,
        variant: replyToLabel != null ? 2 : 0,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: AppColors.community.withValues(alpha: 0.14),
                child: Text(
                  authorName.isEmpty ? 'Ö' : authorName[0].toUpperCase(),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.community),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(authorName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              ),
              Text(timeAgo(comment.createdAt), style: const TextStyle(fontSize: 11, color: Colors.black54)),
              if (isMine)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Yorumu sil',
                  icon: const Icon(Icons.delete_outline, size: 17, color: AppColors.danger),
                  onPressed: onDelete,
                ),
            ]),
            if (replyToLabel != null) ...[
              const SizedBox(height: 4),
              Text('↳ @$replyToLabel', style: const TextStyle(fontSize: 11, color: AppColors.community, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 6),
            Text(comment.body, style: const TextStyle(fontSize: 13.5, height: 1.35)),
            if (onReply != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                    minimumSize: const Size(0, 28),
                  ),
                  onPressed: onReply,
                  icon: const Icon(Icons.reply, size: 15),
                  label: const Text('Cevapla', style: TextStyle(fontSize: 12)),
                ),
              ),
          ]),
        ),
      );
}
