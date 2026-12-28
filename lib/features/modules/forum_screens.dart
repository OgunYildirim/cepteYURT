import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'shared.dart';

Color _forumCategoryColor(String category) => switch (category) {
      'Tavsiye' => AppColors.apricot,
      'Ders & Sınav' => AppColors.info,
      'Yurt Yaşamı' => AppColors.primary,
      'Etkinlik' => AppColors.community,
      _ => AppColors.community,
    };

/// Öğrenciler Arası Toplu Forum — doğrulama kısıtı olmadan tüm öğrencilere açık,
/// anonim veya açık kimlikle paylaşım ve yanıt desteği sunan tartışma alanı.
class ForumScreen extends ConsumerStatefulWidget {
  const ForumScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<ForumScreen> createState() => _ForumScreenState();
}

class _ForumScreenState extends ConsumerState<ForumScreen> {
  String? _category;
  String _sort = 'recent';
  String _scopeFilter = 'all';
  final _searchCtrl = TextEditingController();
  String _query = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateTopic() async {
    final createdVisibility = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ForumFormScreen(initialVisibility: _scopeFilter)),
    );
    if (createdVisibility != null && mounted) {
      ref.invalidate(forumTopicsProvider);
      setState(() => _scopeFilter = createdVisibility);
    }
  }

  Future<void> _openFilterSheet(String myDormName, String? myDormId, Dormitory? myDorm) async {
    var draftScope = _scopeFilter;
    var draftSort = _sort;
    var draftCategory = _category;
    final seedColor = ref.read(appearanceProvider).seedColor;
    final genderVal = genderDormScopeValue(myDorm);
    final genderLabel = genderDormScopeLabel(myDorm);

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Icon(Icons.tune_rounded, color: seedColor, size: 20),
                  const SizedBox(width: 8),
                  const Text('Forum Filtresi', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setSheet(() {
                      draftScope = 'all';
                      draftSort = 'recent';
                      draftCategory = null;
                    }),
                    child: const Text('Sıfırla'),
                  ),
                ]),
                const SizedBox(height: 10),
                const Text('Yurt Kapsamı', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.public_rounded, size: 16),
                    label: const Text('Tüm Yurtlar'),
                    showCheckmark: false,
                    selected: draftScope == 'all',
                    onSelected: (_) => setSheet(() => draftScope = 'all'),
                  ),
                  if (myDorm != null)
                    ChoiceChip(
                      avatar: Icon(myDorm.isFemale ? Icons.female_rounded : Icons.male_rounded, size: 16),
                      label: Text(genderLabel),
                      showCheckmark: false,
                      selected: draftScope == genderVal,
                      onSelected: (_) => setSheet(() => draftScope = genderVal),
                    ),
                  if (myDormId != null)
                    ChoiceChip(
                      avatar: const Icon(Icons.apartment_rounded, size: 16),
                      label: Text(myDormName),
                      showCheckmark: false,
                      selected: draftScope == 'dorm',
                      onSelected: (_) => setSheet(() => draftScope = 'dorm'),
                    ),
                ]),
                const SizedBox(height: 14),
                const Text('Sıralama', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.schedule_rounded, size: 16),
                    label: const Text('En Yeni'),
                    showCheckmark: false,
                    selected: draftSort == 'recent',
                    onSelected: (_) => setSheet(() => draftSort = 'recent'),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.local_fire_department_rounded, size: 16),
                    label: const Text('Popüler'),
                    showCheckmark: false,
                    selected: draftSort == 'popular',
                    onSelected: (_) => setSheet(() => draftSort = 'popular'),
                  ),
                ]),
                const SizedBox(height: 14),
                const Text('Kategori', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ChoiceChip(
                    label: const Text('Tüm Konular'),
                    showCheckmark: false,
                    selected: draftCategory == null,
                    onSelected: (_) => setSheet(() => draftCategory = null),
                  ),
                  for (final cat in forumCategories)
                    ChoiceChip(
                      label: Text(cat),
                      showCheckmark: false,
                      selected: draftCategory == cat,
                      onSelected: (_) => setSheet(() => draftCategory = cat),
                    ),
                ]),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Uygula'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (applied != true || !mounted) return;
    setState(() {
      _scopeFilter = draftScope;
      _sort = draftSort;
      _category = draftCategory;
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    if (me.isStaff) {
      const restricted = EmptyState(
        message: 'Bu topluluk forumu yalnızca öğrencilere açıktır.',
        icon: Icons.lock_outline,
      );
      return widget.embedded ? restricted : Scaffold(appBar: AppBar(title: const Text('Toplu Forum')), body: restricted);
    }

    final topics = ref.watch(forumTopicsProvider);
    final dormMap = ref.watch(dormMapProvider);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final myDorm = me.dormitoryId != null ? dormMap[me.dormitoryId!] : null;
    final myDormName = myDorm?.name ?? 'Benim Yurdum';
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);

    final activeFilterCount = (_scopeFilter != 'all' ? 1 : 0) + (_sort != 'recent' ? 1 : 0) + (_category != null ? 1 : 0);

    final body = Column(children: [
      if (!widget.embedded)
        AuraHeader(
          style: AuraStyle.centerArch,
          seedColor: seedColor,
          child: Row(children: [
            IconButton(
              tooltip: 'Geri',
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text(
                  'Öğrenci Toplu Forumu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.white),
                ),
                Text(
                  'Fikir paylaş, soru sor • Maks. 3 gün',
                  style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.82)),
                ),
              ]),
            ),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 280), () {
                  if (mounted) setState(() => _query = v.trim().toLowerCase());
                });
              },
              decoration: InputDecoration(
                hintText: 'Konu veya soru ara…',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openFilterSheet(myDormName, me.dormitoryId, myDorm),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: activeFilterCount > 0
                    ? LinearGradient(
                        colors: [seedColor, Color.lerp(seedColor, Colors.black, 0.14)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: activeFilterCount > 0 ? null : scheme.surface,
                border: Border.all(
                  color: activeFilterCount > 0 ? seedColor : border,
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  Icons.tune_rounded,
                  size: 17,
                  color: activeFilterCount > 0 ? Colors.white : muted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Filtre',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: activeFilterCount > 0 ? Colors.white : null,
                  ),
                ),
                if (activeFilterCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$activeFilterCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
        child: Row(children: [
          Icon(
            switch (_scopeFilter) {
              'dorm' => Icons.apartment_rounded,
              'female_dorms' => Icons.female_rounded,
              'male_dorms' => Icons.male_rounded,
              _ => Icons.public_rounded,
            },
            size: 13.5,
            color: seedColor,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              '${switch (_scopeFilter) {
                'dorm' => myDormName,
                'female_dorms' => 'Kız Yurtları',
                'male_dorms' => 'Erkek Yurtları',
                _ => 'Tüm Yurtlar',
              }} • ${_sort == 'popular' ? 'Popüler' : 'En Yeni'}${_category != null ? ' • $_category' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: muted),
            ),
          ),
        ]),
      ),
      Expanded(
        child: AsyncView<List<ForumTopic>>(
          value: topics,
          onRetry: () => ref.invalidate(forumTopicsProvider),
          builder: (all) {
            final list = all.where((t) {
              if (!canUserViewDormScope(
                visibility: t.visibility,
                targetDormId: t.dormitoryId,
                ownerId: t.userId,
                me: me,
                myDorm: myDorm,
              )) {
                return false;
              }
              if (_scopeFilter == 'dorm') {
                if (me.dormitoryId == null || t.visibility != 'dorm' || t.dormitoryId != me.dormitoryId) return false;
              } else if (_scopeFilter == 'female_dorms' || _scopeFilter == 'male_dorms') {
                if (t.visibility != _scopeFilter) return false;
              } else {
                if (t.visibility != 'all') return false;
              }
              if (_category != null && t.category != _category) return false;
              if (_query.isNotEmpty) {
                return t.title.toLowerCase().contains(_query) || t.body.toLowerCase().contains(_query);
              }
              return true;
            }).toList();

            if (_sort == 'popular') {
              list.sort((a, b) {
                final c = b.replyCount.compareTo(a.replyCount);
                return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
              });
            }

            if (list.isEmpty) {
              return EmptyState(
                message: activeFilterCount > 0 || _query.isNotEmpty
                    ? 'Bu filtre veya aramaya uygun forum başlığı bulunamadı.'
                    : 'Henüz aktif forum başlığı yok. İlk tartışmayı sen başlat!',
                icon: Icons.forum_outlined,
                action: activeFilterCount > 0 || _query.isNotEmpty
                    ? OutlinedButton.icon(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {
                            _scopeFilter = 'all';
                            _sort = 'recent';
                            _category = null;
                            _query = '';
                          });
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Filtreyi Sıfırla'),
                      )
                    : null,
              );
            }

            final visibleProfileIds = list.where((t) => !t.isAnonymous).map((e) => e.userId);
            final profiles = ref.watch(profilesByIdsProvider(idsKey(visibleProfileIds))).value ?? {};

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(forumTopicsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final t = list[i];
                  final mine = t.userId == me.id;
                  final accent = _forumCategoryColor(t.category);
                  return AuraCard(
                    tint: accent,
                    variant: i,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ForumDetailScreen(topic: t))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Pill(t.category, color: accent),
                          const SizedBox(width: 6),
                          Pill(t.remainingLabel(now), color: AppColors.apricot, icon: Icons.schedule),
                          if (t.isAnonymous) ...[
                            const SizedBox(width: 6),
                            const Pill('Anonim', color: AppColors.neutral, icon: Icons.visibility_off_outlined),
                          ],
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
                        Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, height: 1.25)),
                        const SizedBox(height: 5),
                        Text(
                          t.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, color: muted, height: 1.35),
                        ),
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(
                            child: t.isAnonymous
                                ? _AnonymousAuthorRow(isMine: mine, dense: true)
                                : PersonRow(profile: profiles[t.userId], dense: true),
                          ),
                          if (!t.isAnonymous && t.dormitoryId != null && dormMap[t.dormitoryId] != null) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                dormMap[t.dormitoryId]!.name.split(' ').take(2).join(' '),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.community.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.chat_bubble_outline_rounded, size: 13.5, color: AppColors.community),
                              const SizedBox(width: 4),
                              Text(
                                '${t.replyCount}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.community),
                              ),
                            ]),
                          ),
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
      floatingActionButton: CompactActionFab(
        label: 'Yeni Form Aç',
        onPressed: _openCreateTopic,
      ),
      body: body,
    );
  }
}

class _AnonymousAuthorRow extends StatelessWidget {
  const _AnonymousAuthorRow({this.isMine = false, this.dense = false});
  final bool isMine;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Row(children: [
      CircleAvatar(
        radius: dense ? 14 : 18,
        backgroundColor: AppColors.neutral.withValues(alpha: 0.14),
        child: Icon(Icons.visibility_off_outlined, size: dense ? 15 : 18, color: muted),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Row(children: [
          Flexible(
            child: Text(
              isMine ? 'Anonim Öğrenci (Sen)' : 'Anonim Öğrenci',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class ForumFormScreen extends ConsumerStatefulWidget {
  const ForumFormScreen({super.key, this.initialVisibility = 'all'});
  final String initialVisibility;
  @override
  ConsumerState<ForumFormScreen> createState() => _ForumFormScreenState();
}

class _ForumFormScreenState extends ConsumerState<ForumFormScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _category = forumCategories.first;
  int _durationDays = maxForumDurationDays;
  late String _visibility = widget.initialVisibility;
  bool _isAnonymous = false;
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

    final me = ref.read(meProvider);
    if (!guardTrustAction(context, me.trustScore, actionLabel: 'Yeni forum açma')) return;
    final myDormId = me.dormitoryId;
    if (_visibility != 'all' && myDormId == null) {
      return toast(context, 'Yurt bilgin bulunamadığı için Tüm Yurtlar seçilmeli.', error: true);
    }

    setState(() => _busy = true);
    final ok = await run(
      context,
      () => ref.read(communityRepoProvider).createForumTopic(
            category: _category,
            title: title,
            body: body,
            durationDays: _durationDays,
            dormId: _visibility == 'all' ? null : myDormId,
            visibility: _visibility,
            isAnonymous: _isAnonymous,
          ),
      success: _isAnonymous ? 'Anonim formun yayınlandı' : 'Formun yayınlandı',
    );
    if (mounted) {
      setState(() => _busy = false);
      if (ok) Navigator.pop(context, _visibility);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final dormMap = ref.watch(dormMapProvider);
    final myDorm = me.dormitoryId != null ? dormMap[me.dormitoryId!] : null;
    final myDormName = myDorm?.name ?? 'Benim Yurdum';
    final genderVal = genderDormScopeValue(myDorm);
    final genderLabel = genderDormScopeLabel(myDorm);
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final displayName = (me.fullName ?? '').trim().isNotEmpty ? me.fullName!.trim() : 'Öğrenci';

    return Scaffold(
      appBar: AppBar(title: const Text('Yeni Forum Başlığı Aç')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AuraCard(
          tint: scheme.primary,
          variant: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori', prefixIcon: Icon(Icons.category_outlined)),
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
              const SizedBox(height: 10),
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
            ]),
          ),
        ),
        const SizedBox(height: 12),
        AuraCard(
          tint: AppColors.community,
          variant: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Yayında Kalma Süresi (maks. 3 gün)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 1, label: Text('1 Gün')),
                  ButtonSegment(value: 2, label: Text('2 Gün')),
                  ButtonSegment(value: 3, label: Text('3 Gün (Maks.)')),
                ],
                selected: {_durationDays},
                onSelectionChanged: (s) => setState(() => _durationDays = s.first),
              ),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.schedule_outlined, size: 17, color: muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Konun seçtiğin süre sonunda otomatik kaldırılır; istediğin zaman kendin de silebilirsin.',
                    style: TextStyle(fontSize: 12, color: muted, height: 1.3),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        AuraCard(
          tint: AppColors.primary,
          variant: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Kimler Görebilsin?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    const ButtonSegment(
                      value: 'all',
                      icon: Icon(Icons.public_rounded, size: 15),
                      label: Text('Tümü', overflow: TextOverflow.ellipsis),
                    ),
                    ButtonSegment(
                      value: genderVal,
                      enabled: myDorm != null,
                      icon: Icon(myDorm?.isFemale == true ? Icons.female_rounded : Icons.male_rounded, size: 15),
                      label: Text(genderLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    ButtonSegment(
                      value: 'dorm',
                      enabled: me.dormitoryId != null,
                      icon: const Icon(Icons.apartment_rounded, size: 15),
                      label: const Text('Yurdum', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  selected: {_visibility},
                  onSelectionChanged: (s) => setState(() => _visibility = s.first),
                ),
              ),
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                  switch (_visibility) {
                    'dorm' => Icons.lock_outline_rounded,
                    'female_dorms' => Icons.female_rounded,
                    'male_dorms' => Icons.male_rounded,
                    _ => Icons.public_rounded,
                  },
                  size: 16,
                  color: muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    switch (_visibility) {
                      'dorm' => 'Bu form yalnızca $myDormName öğrencilerine görünür; diğer yurt akışlarında yer almaz.',
                      'female_dorms' => 'Bu form yalnızca Malatya’daki Kız Yurtları öğrencilerine görünür; erkek yurtlarında yer almaz.',
                      'male_dorms' => 'Bu form yalnızca Malatya’daki Erkek Yurtları öğrencilerine görünür; kız yurtlarında yer almaz.',
                      _ => 'Bu form Malatya’daki tüm yurtların ortak Tüm Yurtlar akışında yayınlanır.',
                    },
                    style: TextStyle(fontSize: 12, color: muted, height: 1.3),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        // Form açmaya özgü Anonim Yayınlama kartı (yorum içindeki butondan ayrı tasarım)
        AuraCard(
          tint: _isAnonymous ? AppColors.primary : scheme.outline,
          variant: 2,
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
            secondary: CircleAvatar(
              backgroundColor: (_isAnonymous ? AppColors.primary : muted).withValues(alpha: 0.14),
              child: Icon(
                _isAnonymous ? Icons.visibility_off_outlined : Icons.person_outline_rounded,
                color: _isAnonymous ? AppColors.primary : muted,
              ),
            ),
            title: const Text('Anonim Olarak Yayınla', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            subtitle: Text(
              _isAnonymous
                  ? 'Adın ve yurdun gizlenir; konu "Anonim Öğrenci" adıyla açılır.'
                  : 'Konu profil adınla ($displayName) yayınlanır.',
              style: TextStyle(fontSize: 12, color: muted, height: 1.3),
            ),
            value: _isAnonymous,
            onChanged: (v) => setState(() => _isAnonymous = v),
          ),
        ),
        const SizedBox(height: 12),
        const TrustScoreWarningBanner(),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.community,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _busy ? null : _submit,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.send_rounded),
          label: const Text('Formu Yayınla', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
      ]),
    );
  }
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
  bool _commentAnonymous = false;
  bool _sending = false;
  final Set<String> _expandedReplies = {};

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
    final authorProfile = t.isAnonymous
        ? null
        : ref.watch(profilesByIdsProvider(idsKey([t.userId]))).value?[t.userId];
    final dorm = (!t.isAnonymous && t.dormitoryId != null)
        ? ref.watch(dormMapProvider)[t.dormitoryId]
        : null;
    final accent = _forumCategoryColor(t.category);
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);
    final scheme = Theme.of(context).colorScheme;
    final myDisplayName = (me.fullName ?? '').trim().isNotEmpty ? me.fullName!.trim() : 'Ad Soyad';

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
                tint: accent,
                variant: t.id.hashCode.abs(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      Pill(t.category, color: accent),
                      Pill(t.remainingLabel(now), color: expired ? AppColors.danger : AppColors.apricot, icon: Icons.schedule),
                      if (t.isAnonymous)
                        const Pill('Anonim', color: AppColors.neutral, icon: Icons.visibility_off_outlined),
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
                      Expanded(
                        child: t.isAnonymous
                            ? _AnonymousAuthorRow(isMine: mine, dense: true)
                            : PersonRow(profile: authorProfile, dense: true),
                      ),
                      Text(timeAgo(t.createdAt), style: TextStyle(fontSize: 11.5, color: muted)),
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
                      tint: scheme.primary,
                      variant: 1,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                        child: Text('Henüz yorum yok. İlk öneri veya cevabı sen yaz!', style: TextStyle(color: muted)),
                      ),
                    );
                  }
                  final nonAnonUserIds = all.where((c) => !c.isAnonymous).map((c) => c.userId);
                  final names = ref.watch(profilesByIdsProvider(idsKey(nonAnonUserIds))).value ?? {};
                  String authorLabelOf(ForumComment c) {
                    if (c.isAnonymous) return 'Anonim Öğrenci';
                    return names[c.userId]?.name ?? 'Öğrenci';
                  }

                  final topLevel = all.where((c) => c.parentCommentId == null).toList();
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    for (final parent in topLevel) ...[
                      Builder(builder: (context) {
                        final replies = all.where((c) => c.parentCommentId == parent.id).toList();
                        final expanded = _expandedReplies.contains(parent.id);
                        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          _ForumCommentCard(
                            comment: parent,
                            authorName: authorLabelOf(parent),
                            isMine: parent.userId == me.id,
                            replyCount: replies.length,
                            repliesExpanded: expanded,
                            onToggleReplies: replies.isEmpty
                                ? null
                                : () => setState(() {
                                      if (expanded) {
                                        _expandedReplies.remove(parent.id);
                                      } else {
                                        _expandedReplies.add(parent.id);
                                      }
                                    }),
                            onReply: expired
                                ? null
                                : () => setState(() {
                                      _replyTo = parent;
                                      _replyToName = authorLabelOf(parent);
                                    }),
                            onReport: parent.userId == me.id
                                ? null
                                : () => reportDialog(context, ref, 'forum_comment', parent.id),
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
                            onToggleLike: () async {
                              if (await run(
                                context,
                                () => ref.read(communityRepoProvider).toggleForumCommentLike(parent.id),
                              )) {
                                ref.invalidate(forumCommentsProvider(t.id));
                              }
                            },
                          ),
                          if (expanded)
                            for (final reply in replies)
                              Padding(
                                padding: const EdgeInsets.only(left: 22, top: 4),
                                child: _ForumCommentCard(
                                  comment: reply,
                                  authorName: authorLabelOf(reply),
                                  isMine: reply.userId == me.id,
                                  replyToLabel: authorLabelOf(parent),
                                  onReply: expired
                                      ? null
                                      : () => setState(() {
                                            _replyTo = parent;
                                            _replyToName = authorLabelOf(parent);
                                          }),
                                  onReport: reply.userId == me.id
                                      ? null
                                      : () => reportDialog(context, ref, 'forum_comment', reply.id),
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
                                  onToggleLike: () async {
                                    if (await run(
                                      context,
                                      () => ref.read(communityRepoProvider).toggleForumCommentLike(reply.id),
                                    )) {
                                      ref.invalidate(forumCommentsProvider(t.id));
                                    }
                                  },
                                ),
                              ),
                          const SizedBox(height: 6),
                        ]);
                      }),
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
                border: Border(top: BorderSide(color: border)),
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
                // Kalıcı yorum anonim seçim butonu: işaretliyse tüm yorumlar anonim, kaldırılırsa ad soyadla gider
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => setState(() => _commentAnonymous = !_commentAnonymous),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            color: _commentAnonymous
                                ? AppColors.community.withValues(alpha: 0.14)
                                : scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                            border: Border.all(
                              color: _commentAnonymous ? AppColors.community : border,
                              width: _commentAnonymous ? 1.4 : 1,
                            ),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                              _commentAnonymous ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                              size: 17,
                              color: _commentAnonymous ? AppColors.community : muted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Anonim gönder',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _commentAnonymous ? AppColors.community : scheme.onSurface,
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _commentAnonymous ? 'Yorumların "Anonim Öğrenci" adıyla gider' : '$myDisplayName adıyla gider',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: _commentAnonymous ? FontWeight.w600 : FontWeight.w400,
                          color: _commentAnonymous ? AppColors.community : muted,
                        ),
                      ),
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
                        hintText: _commentAnonymous
                            ? (_replyTo != null ? 'Anonim cevabını yaz...' : 'Anonim yorum veya öneri yaz...')
                            : (_replyTo != null ? 'Cevabını yaz...' : 'Öneri, tavsiye veya yorum yaz...'),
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
                            final me = ref.read(meProvider);
                            if (!guardTrustAction(context, me.trustScore, actionLabel: 'Forum yorumu yazma')) return;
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
                                    isAnonymous: _commentAnonymous,
                                  ),
                              success: _replyTo != null ? 'Cevabın eklendi' : 'Yorumun eklendi',
                            );
                            if (mounted) setState(() => _sending = false);
                            if (ok) {
                              final parentId = _replyTo?.id;
                              _commentCtrl.clear();
                              setState(() {
                                if (parentId != null) _expandedReplies.add(parentId);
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
    required this.onToggleLike,
    this.onReply,
    this.onReport,
    this.replyToLabel,
    this.replyCount = 0,
    this.repliesExpanded = false,
    this.onToggleReplies,
  });

  final ForumComment comment;
  final String authorName;
  final bool isMine;
  final VoidCallback onDelete;
  final VoidCallback onToggleLike;
  final VoidCallback? onReply;
  final VoidCallback? onReport;
  final String? replyToLabel;
  final int replyCount;
  final bool repliesExpanded;
  final VoidCallback? onToggleReplies;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final anon = comment.isAnonymous;
    final isReply = replyToLabel != null;
    return AuraCard(
      tint: Theme.of(context).colorScheme.primary,
      variant: isReply ? 2 : 0,
      child: Padding(
        padding: EdgeInsets.fromLTRB(11, isReply ? 9 : 11, 10, isReply ? 6 : 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: isReply ? 10 : 11,
              backgroundColor: anon
                  ? AppColors.neutral.withValues(alpha: 0.14)
                  : AppColors.community.withValues(alpha: 0.14),
              child: anon
                  ? Icon(Icons.visibility_off_outlined, size: 12, color: muted)
                  : Text(
                      authorName.isEmpty ? 'Ö' : authorName[0].toUpperCase(),
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.community),
                    ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                anon && isMine ? 'Anonim Öğrenci (Sen)' : authorName,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: isReply ? 12 : 12.5),
              ),
            ),
            Text(timeAgo(comment.createdAt), style: TextStyle(fontSize: 10.5, color: muted)),
            if (isMine)
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.all(2),
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                tooltip: 'Yorumu sil',
                icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.danger),
                onPressed: onDelete,
              )
            else if (onReport != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.all(2),
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                tooltip: 'Yorumu şikayet et',
                icon: Icon(Icons.flag_outlined, size: 15, color: muted),
                onPressed: onReport,
              ),
          ]),
          if (isReply) ...[
            const SizedBox(height: 2),
            Text('↳ @$replyToLabel', style: const TextStyle(fontSize: 10.5, color: AppColors.community, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 4),
          Text(comment.body, style: TextStyle(fontSize: isReply ? 12.5 : 13, height: 1.3)),
          const SizedBox(height: 2),
          Row(children: [
            TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                minimumSize: const Size(0, 24),
                foregroundColor: comment.likedByMe ? AppColors.danger : muted,
              ),
              onPressed: onToggleLike,
              icon: Icon(
                comment.likedByMe ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 14,
              ),
              label: Text(
                comment.likeCount > 0 ? '${comment.likeCount}' : 'Beğen',
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
            ),
            if (onReply != null) ...[
              const SizedBox(width: 2),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                  minimumSize: const Size(0, 24),
                ),
                onPressed: onReply,
                icon: const Icon(Icons.reply, size: 14),
                label: const Text('Cevapla', style: TextStyle(fontSize: 11.5)),
              ),
            ],
            if (onToggleReplies != null && replyCount > 0) ...[
              const SizedBox(width: 2),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                  minimumSize: const Size(0, 24),
                  foregroundColor: repliesExpanded ? AppColors.community : muted,
                ),
                onPressed: onToggleReplies,
                icon: Icon(
                  repliesExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  size: 15,
                ),
                label: Text(
                  repliesExpanded ? 'Yanıtları gizle' : 'Yanıtları gör ($replyCount)',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ]),
        ]),
      ),
    );
  }
}
