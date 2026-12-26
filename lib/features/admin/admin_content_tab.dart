import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/competitions_store.dart';
import '../modules/efootball_store.dart';
import '../modules/meals_screen.dart';
import '../modules/places_screen.dart';
import 'admin_efootball_panel.dart';

/// Admin İçerik Yönetimi: Uygulama güncellemesi gerektirmeden
/// yemek menüsü (tek gün veya toplu aylık) ve yarışma odası yönetimi.
class AdminContentTab extends ConsumerStatefulWidget {
  const AdminContentTab({super.key});

  @override
  ConsumerState<AdminContentTab> createState() => _AdminContentTabState();
}

class _AdminContentTabState extends ConsumerState<AdminContentTab> {
  // Yemek yönetimi durumu
  String _selectedDormId = 'all';
  DateTime _mealDate = DateTime.now();
  String _mealKind = 'aksam';
  final _mealItemsCtrl = TextEditingController();
  final _mealCalCtrl = TextEditingController();
  final _bulkMenuCtrl = TextEditingController();
  bool _savingMeal = false;

  // Yarışma yönetimi durumu
  late final TextEditingController _compTitleCtrl;
  late final TextEditingController _compDateCtrl;
  late final TextEditingController _compTimeCtrl;
  late final TextEditingController _compFeeCtrl;
  late final TextEditingController _compPrizeCtrl;
  late final TextEditingController _compMaxCtrl;
  late final TextEditingController _compIbanCtrl;
  late final TextEditingController _compPinCtrl;
  late bool _compIsFree;
  late bool _compRequiresTag;
  late bool _compPinVisible;

  @override
  void initState() {
    super.initState();
    final ev = ref.read(competitionsProvider).activeEvent;
    _compTitleCtrl = TextEditingController(text: ev.title);
    _compDateCtrl = TextEditingController(text: ev.dateLabel);
    _compTimeCtrl = TextEditingController(text: ev.timeLabel);
    _compFeeCtrl = TextEditingController(text: ev.entryFeeLabel);
    _compPrizeCtrl = TextEditingController(text: ev.prizeSummary);
    _compMaxCtrl = TextEditingController(text: '${ev.maxParticipants}');
    _compIbanCtrl = TextEditingController(text: ev.iban);
    _compPinCtrl = TextEditingController(text: ev.roomCode);
    _compIsFree = ev.isFree;
    _compRequiresTag = ev.requiresGamerTag;
    _compPinVisible = ev.roomCodeVisible;
  }

  @override
  void dispose() {
    _mealItemsCtrl.dispose();
    _mealCalCtrl.dispose();
    _bulkMenuCtrl.dispose();
    _compTitleCtrl.dispose();
    _compDateCtrl.dispose();
    _compTimeCtrl.dispose();
    _compFeeCtrl.dispose();
    _compPrizeCtrl.dispose();
    _compMaxCtrl.dispose();
    _compIbanCtrl.dispose();
    _compPinCtrl.dispose();
    super.dispose();
  }

  void _applyTemplate({required String kind}) {
    setState(() {
      if (kind == 'kahoot') {
        _compTitleCtrl.text = 'Kahoot Bilgi Yarışması';
        _compDateCtrl.text = 'Yakında';
        _compTimeCtrl.text = '21:00';
        _compFeeCtrl.text = 'Ücretsiz';
        _compPrizeCtrl.text = '1. 1.000 ₺  •  2. 500 ₺  •  3. 250 ₺';
        _compMaxCtrl.text = '100';
        _compIsFree = true;
        _compRequiresTag = false;
      } else if (kind == 'pes') {
        _compTitleCtrl.text = 'PES Mobile Turnuvası';
        _compDateCtrl.text = 'Yakında';
        _compTimeCtrl.text = '20:30';
        _compFeeCtrl.text = '40 ₺ Katılım';
        _compPrizeCtrl.text = '1. 1.500 ₺  •  2. 750 ₺  •  3. 350 ₺';
        _compMaxCtrl.text = '32';
        _compIsFree = false;
        _compRequiresTag = true;
      } else {
        _compTitleCtrl.text = 'Yurtlar Arası Satranç';
        _compDateCtrl.text = 'Yakında';
        _compTimeCtrl.text = '19:30';
        _compFeeCtrl.text = '25 ₺ Katılım';
        _compPrizeCtrl.text = '1. 750 ₺  •  2. 400 ₺  •  3. 200 ₺';
        _compMaxCtrl.text = '48';
        _compIsFree = false;
        _compRequiresTag = true;
      }
    });
  }

  Future<void> _saveCompetition() async {
    final prev = ref.read(competitionsProvider).activeEvent;
    final title = _compTitleCtrl.text.trim();
    if (title.isEmpty) {
      toast(context, 'Yarışma başlığı boş olamaz.', error: true);
      return;
    }
    final next = prev.copyWith(
      id: '${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-')}-${_compIsFree ? 'free' : 'paid'}',
      codePrefix: _compIsFree ? 'KHT' : 'TRN',
      title: title,
      isFree: _compIsFree,
      requiresGamerTag: _compRequiresTag,
      dateLabel: _compDateCtrl.text.trim().isEmpty ? 'Yakında' : _compDateCtrl.text.trim(),
      timeLabel: _compTimeCtrl.text.trim().isEmpty ? '21:00' : _compTimeCtrl.text.trim(),
      entryFeeLabel: _compIsFree
          ? 'Ücretsiz'
          : (_compFeeCtrl.text.trim().isEmpty ? '30 ₺ Katılım' : _compFeeCtrl.text.trim()),
      prizeSummary: _compPrizeCtrl.text.trim(),
      maxParticipants: int.tryParse(_compMaxCtrl.text.trim()) ?? 64,
      iban: _compIbanCtrl.text.trim(),
      roomCode: _compPinCtrl.text.trim(),
      roomCodeVisible: _compPinVisible,
      rules: _compIsFree
          ? const [
              'Her 3 haftada yalnızca tek bir ana yarışma/turnuva odası açılır.',
              'Bu etkinlik ücretsiz ve ödüllüdür; takma ad girmeden tek dokunuşla katılabilirsin.',
              'Saat geldiğinde Oda PIN’i doğrudan bu ekranda otomatik görünür.',
            ]
          : const [
              'Her 3 haftada yalnızca tek bir ana yarışma/turnuva odası açılır.',
              'Ön kayıt oluşturduktan sonra IBAN açıklamasına başvuru kodunu yazarak veya yurtta elden teslim ederek kaydını onaylat.',
              'Onaylanan katılımcılara Oda PIN’i veya rakip eşleşmesi doğrudan bu odada açılır.',
            ],
    );
    await ref.read(competitionsProvider.notifier).updateEvent(next);
    if (!mounted) return;
    toast(context, 'Yarışma odası güncellendi (öğrencilere anında yansır).');
  }

  Future<void> _saveSingleMeal() async {
    final items = _mealItemsCtrl.text
        .split(RegExp(r'[\n,]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (items.isEmpty) {
      toast(context, 'En az bir yemek kalemi girin.', error: true);
      return;
    }
    final dorms = ref.read(dormsProvider).value ?? [];
    final targetDorms = _selectedDormId == 'all'
        ? dorms.map((d) => d.id).toList()
        : [_selectedDormId];
    if (targetDorms.isEmpty) return;

    setState(() => _savingMeal = true);
    try {
      final repo = ref.read(coreRepoProvider);
      final cal = int.tryParse(_mealCalCtrl.text.trim());
      for (final dId in targetDorms) {
        await repo.saveMeal(
          dormId: dId,
          date: _mealDate,
          kind: _mealKind,
          items: items,
          calories: cal,
        );
        ref.invalidate(weekMealsProvider(dId));
      }
      if (!mounted) return;
      _mealItemsCtrl.clear();
      toast(context, '${targetDorms.length} yurt için menü canlı olarak yayınlandı!');
    } catch (e) {
      if (mounted) toast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _savingMeal = false);
    }
  }

  Future<void> _importBulkMenu() async {
    final raw = _bulkMenuCtrl.text.trim();
    if (raw.isEmpty) {
      toast(context, 'Lütfen aylık menü satırlarını yapıştırın.', error: true);
      return;
    }
    final dorms = ref.read(dormsProvider).value ?? [];
    final targetDorms = _selectedDormId == 'all'
        ? dorms.map((d) => d.id).toList()
        : [_selectedDormId];
    if (targetDorms.isEmpty) return;

    setState(() => _savingMeal = true);
    var savedCount = 0;
    try {
      final repo = ref.read(coreRepoProvider);
      for (final line in raw.split('\n')) {
        final parts = line.split('|').map((p) => p.trim()).toList();
        if (parts.length < 2) continue;
        final dateParts = parts[0].split('.');
        if (dateParts.length != 3) continue;
        final d = int.tryParse(dateParts[0]);
        final m = int.tryParse(dateParts[1]);
        final y = int.tryParse(dateParts[2]);
        if (d == null || m == null || y == null) continue;
        final date = DateTime(y, m, d);

        for (final seg in parts.skip(1)) {
          final lower = seg.toLowerCase();
          String? kind;
          String itemsRaw = seg;
          if (lower.startsWith('kahvalti:') || lower.startsWith('kahvaltı:')) {
            kind = 'kahvalti';
            itemsRaw = seg.substring(seg.indexOf(':') + 1);
          } else if (lower.startsWith('aksam:') || lower.startsWith('akşam:')) {
            kind = 'aksam';
            itemsRaw = seg.substring(seg.indexOf(':') + 1);
          }
          if (kind == null) continue;
          final items = itemsRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
          if (items.isEmpty) continue;
          for (final dId in targetDorms) {
            await repo.saveMeal(dormId: dId, date: date, kind: kind, items: items);
          }
          savedCount++;
        }
      }
      for (final dId in targetDorms) {
        ref.invalidate(weekMealsProvider(dId));
      }
      if (!mounted) return;
      if (savedCount == 0) {
        toast(context, 'Biçim eşleşmedi. Örn: 01.01.2027 | Kahvaltı: Çay, Peynir | Akşam: Çorba, Pilav', error: true);
      } else {
        _bulkMenuCtrl.clear();
        toast(context, '$savedCount öğün başarıyla yüklendi!');
      }
    } catch (e) {
      if (mounted) toast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _savingMeal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dorms = ref.watch(dormsProvider).value ?? [];
    final comp = ref.watch(competitionsProvider);
    final ef = ref.watch(efootballProvider);
    final allEfMatches = ef.rounds.expand((r) => r);
    final efDisputes = allEfMatches.where((m) => m.dispute && !m.decided).length;
    final efReports = allEfMatches.fold<int>(0, (s, m) => s + m.reports.length);
    final efAlertCount = efDisputes + efReports;
    final entries = comp.entries.where((e) => e.competitionId == comp.activeEvent.id).toList();
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final muted = mutedTextColor(context);

    final cards = <({
      IconData icon,
      Color tint,
      String badge,
      String title,
      String subtitle,
      Widget Function() page,
    })>[
      (
        icon: Icons.restaurant_menu_rounded,
        tint: AppColors.primary,
        badge: 'Canlı',
        title: 'Yemek Menüsü',
        subtitle: 'Günlük ve toplu aylık menü yükle',
        page: () => Scaffold(
              body: Column(children: [
                AuraModuleHeader(title: 'Yemek Menüsü Yönetimi', style: AuraStyle.diagonalGlow, seedColor: seedColor),
                Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [_buildMealsCard(dorms, muted)])),
              ]),
            ),
      ),
      (
        icon: Icons.sports_esports_rounded,
        tint: efAlertCount > 0 ? AppColors.danger : AppColors.primary,
        badge: efAlertCount > 0
            ? '$efAlertCount Bekleyen'
            : '${ef.players.length}/${ef.capacity}',
        title: 'eFootball Turnuvası',
        subtitle: 'Ödül, ücret, kontenjan, katılımcılar, zıt sonuç & şikayetler',
        page: () => const AdminEfootballScreen(),
      ),
      (
        icon: Icons.emoji_events_rounded,
        tint: AppColors.apricot,
        badge: '${entries.length} Kayıt',
        title: 'Yarışma Odası & Kazananlar',
        subtitle: 'Kahoot / turnuva ayarları, onaylar ve kazananlar',
        page: () => Scaffold(
              body: Column(children: [
                AuraModuleHeader(title: 'Ödüllü Yarışma Odası', style: AuraStyle.centerArch, seedColor: seedColor),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildCompetitionCard(comp),
                      const SizedBox(height: 14),
                      _buildApprovalsCard(entries, muted),
                      const SizedBox(height: 14),
                      _buildWinnersCard(comp, muted),
                    ],
                  ),
                ),
              ]),
            ),
      ),
      (
        icon: Icons.local_laundry_service_outlined,
        tint: AppColors.info,
        badge: '${dorms.length} Yurt',
        title: 'Çamaşır & Kurutma',
        subtitle: 'Yurt bazlı makine adedi & arıza kontrolü',
        page: () => Scaffold(
              body: Column(children: [
                AuraModuleHeader(title: 'Çamaşırhane Yönetimi', style: AuraStyle.leftSweep, seedColor: seedColor),
                Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [_AdminLaundryCard(dorms: dorms)])),
              ]),
            ),
      ),
      (
        icon: Icons.local_cafe_outlined,
        tint: AppColors.success,
        badge: 'Yurt Bazlı',
        title: 'Kantin Fiyat Listesi',
        subtitle: 'Yurda özel fiyatlar ve başka yurda kopyalama',
        page: () => Scaffold(
              body: Column(children: [
                AuraModuleHeader(title: 'Kantin Fiyat Yönetimi', style: AuraStyle.rightSwoop, seedColor: seedColor),
                Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [_AdminCanteenCard(dorms: dorms)])),
              ]),
            ),
      ),
      (
        icon: Icons.notifications_active_outlined,
        tint: AppColors.community,
        badge: 'Duyuru',
        title: 'Bildirim & Zamanlayıcı',
        subtitle: 'Tüm yurtlara, tek yurda veya tek kişiye anlık / zamanlı bildirim',
        page: () => Scaffold(
              body: Column(children: [
                AuraModuleHeader(title: 'Bildirim & Zamanlayıcı Merkezi', style: AuraStyle.diagonalGlow, seedColor: seedColor),
                Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [_AdminBroadcastWorkspace(dorms: dorms)])),
              ]),
            ),
      ),
      (
        icon: Icons.place_outlined,
        tint: AppColors.apricot,
        badge: 'Reklam & Mekan',
        title: 'Mekan & Reklam Yönetimi',
        subtitle: 'Sponsorlu kafe, kampanya ve Malatya mekan önerileri',
        page: () => Scaffold(
              body: Column(children: [
                AuraModuleHeader(title: 'Mekan & Reklam Yönetimi', style: AuraStyle.centerArch, seedColor: seedColor),
                const Expanded(child: SingleChildScrollView(padding: EdgeInsets.all(16), child: _AdminPlacesCard())),
              ]),
            ),
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final item = cards[i];
        return AuraCard(
          tint: item.tint,
          variant: i,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => item.page())),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 14, 16),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: item.tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: item.tint, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    ),
                    const SizedBox(width: 8),
                    Pill(item.badge, color: item.tint),
                  ]),
                  const SizedBox(height: 4),
                  Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.2, color: muted, height: 1.3),
                  ),
                ]),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: muted),
            ]),
          ),
        );
      },
    );
  }

  Widget _buildMealsCard(List<Dormitory> dorms, Color muted) => AuraCard(
          tint: AppColors.primary,
          variant: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Aylık / Günlük Yemek Menüsü Yönetimi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                ),
                const Pill('Canlı Güncelleme', color: AppColors.primary),
              ]),
              const SizedBox(height: 6),
              Text(
                'Buradan eklediğin menüler uygulama güncellemesi gerektirmeden öğrenci ekranına anında yansır.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedDormId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Hedef Yurt'),
                items: [
                  const DropdownMenuItem(value: 'all', child: Text('Tüm Yurtlar (7 Yurt)', overflow: TextOverflow.ellipsis)),
                  for (final d in dorms) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedDormId = v);
                },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _mealDate,
                    firstDate: DateTime(2026),
                    lastDate: DateTime(2028),
                  );
                  if (picked != null) setState(() => _mealDate = picked);
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(
                  'Tarih: ${_mealDate.day.toString().padLeft(2, '0')}.${_mealDate.month.toString().padLeft(2, '0')}.${_mealDate.year}',
                ),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'kahvalti', icon: Icon(Icons.free_breakfast_outlined, size: 17), label: Text('Kahvaltı')),
                  ButtonSegment(value: 'aksam', icon: Icon(Icons.dinner_dining_outlined, size: 17), label: Text('Akşam')),
                ],
                selected: {_mealKind},
                onSelectionChanged: (s) => setState(() => _mealKind = s.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _mealItemsCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Yemek Kalemleri (virgülle veya alt alta yazın)',
                  hintText: 'Örn. Mercimek Çorbası, Tavuk Sote, Pirinç Pilavı, Ayran',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _mealCalCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Kalori (opsiyonel)', hintText: 'Örn. 850'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _savingMeal ? null : _saveSingleMeal,
                icon: const Icon(Icons.publish_rounded),
                label: Text(_savingMeal ? 'Kaydediliyor...' : 'Günü Yayınla'),
              ),
              const Divider(height: 28),
              const Text('Toplu Aylık Menü Yükleme', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 4),
              Text(
                'Her satırı şu biçimde yapıştır:\n01.01.2027 | Kahvaltı: Çay, Peynir, Zeytin | Akşam: Mercimek Ç., Pilav, Tavuk',
                style: TextStyle(fontSize: 11.5, color: muted),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _bulkMenuCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText: '01.01.2027 | Kahvaltı: ... | Akşam: ...',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _savingMeal ? null : _importBulkMenu,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Aylık Menüyü Toplu Yükle'),
              ),
            ]),
          ),
        );

  Widget _buildCompetitionCard(CompetitionsState comp) => AuraCard(
          tint: AppColors.apricot,
          variant: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.emoji_events_rounded, color: AppColors.apricot),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Ödüllü Yarışma Odası Yönetimi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                ),
                Pill(_compIsFree ? 'Ücretsiz • Ödüllü' : 'Ücretli • Ödüllü', color: AppColors.apricot),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ActionChip(
                  avatar: const Icon(Icons.quiz_outlined, size: 16),
                  label: const Text('Kahoot (Ücretsiz)'),
                  onPressed: () => _applyTemplate(kind: 'kahoot'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.sports_soccer_outlined, size: 16),
                  label: const Text('PES Mobile (Ücretli)'),
                  onPressed: () => _applyTemplate(kind: 'pes'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.grid_on_outlined, size: 16),
                  label: const Text('Satranç (Ücretli)'),
                  onPressed: () => _applyTemplate(kind: 'chess'),
                ),
              ]),
              const SizedBox(height: 12),
              TextField(controller: _compTitleCtrl, decoration: const InputDecoration(labelText: 'Yarışma Adı')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: _compDateCtrl, decoration: const InputDecoration(labelText: 'Tarih (ör. Yakında)'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _compTimeCtrl, decoration: const InputDecoration(labelText: 'Saat (ör. 21:00)'))),
              ]),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ücretsiz • Ödüllü Etkinlik', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: const Text('Açıkken öğrenciler ödeme adımı olmadan katılır (ör. Kahoot).', style: TextStyle(fontSize: 11.5)),
                value: _compIsFree,
                onChanged: (v) => setState(() => _compIsFree = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Takma Ad / Oyun ID İste', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                subtitle: const Text('Kahoot için kapalı tutabilir, PES Mobile için açabilirsin.', style: TextStyle(fontSize: 11.5)),
                value: _compRequiresTag,
                onChanged: (v) => setState(() => _compRequiresTag = v),
              ),
              if (!_compIsFree) ...[
                TextField(controller: _compFeeCtrl, decoration: const InputDecoration(labelText: 'Katılım Ücreti Etiketi')),
                const SizedBox(height: 10),
                TextField(controller: _compIbanCtrl, decoration: const InputDecoration(labelText: 'Ödeme IBAN')),
                const SizedBox(height: 10),
              ],
              TextField(controller: _compPrizeCtrl, decoration: const InputDecoration(labelText: 'Ödül Dağılımı')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _compMaxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Kontenjan'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _compPinCtrl,
                    decoration: const InputDecoration(labelText: 'Oda PIN / Şifre'),
                  ),
                ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Oda PIN’ini Onaylı Öğrencilere Göster', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                value: _compPinVisible,
                onChanged: (v) => setState(() => _compPinVisible = v),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _saveCompetition,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Yarışma Odasını Yayınla'),
              ),
            ]),
          ),
        );

  Widget _buildApprovalsCard(List<CompetitionEntry> entries, Color muted) => AuraCard(
          tint: AppColors.info,
          variant: 2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.verified_user_outlined, color: AppColors.info),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Yarışma Başvuru & Ödeme Onayları', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                ),
                Pill('${entries.length} Kayıt', color: AppColors.info),
              ]),
              const SizedBox(height: 8),
              if (entries.isEmpty)
                Text('Aktif oda için henüz başvuru yok.', style: TextStyle(fontSize: 12.5, color: muted))
              else
                for (final e in entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${e.code} • ${e.userName}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(
                      '${e.method == PaymentMethod.iban ? 'IBAN' : 'Elden'}${e.gamerTag.isEmpty ? '' : ' • ID: ${e.gamerTag}'}${e.markedPaid ? ' • Ödedi işaretli' : ''}',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    trailing: e.status == EntryStatus.pending
                        ? Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                              tooltip: 'Onayla',
                              icon: const Icon(Icons.check_circle_rounded, color: AppColors.primary),
                              onPressed: () => ref.read(competitionsProvider.notifier).setEntryStatus(e.id, EntryStatus.approved),
                            ),
                            IconButton(
                              tooltip: 'Reddet',
                              icon: const Icon(Icons.cancel_rounded, color: AppColors.danger),
                              onPressed: () => ref.read(competitionsProvider.notifier).setEntryStatus(e.id, EntryStatus.rejected),
                            ),
                          ])
                        : Pill(
                            e.status == EntryStatus.approved ? 'Onaylı' : 'Reddedildi',
                            color: e.status == EntryStatus.approved ? AppColors.primary : AppColors.danger,
                          ),
                  ),
            ]),
          ),
        );

  Widget _buildWinnersCard(CompetitionsState comp, Color muted) => AuraCard(
        tint: AppColors.apricot,
        variant: 3,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.military_tech_outlined, color: AppColors.apricot),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Yarışma Kazananları', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(110, 34)),
                onPressed: () async {
                  final rankCtrl = TextEditingController(text: '${comp.winners.length + 1}');
                  final nameCtrl = TextEditingController();
                  final dormCtrl = TextEditingController();
                  final rewardCtrl = TextEditingController(text: '1.000 ₺');
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Kazanan Ekle'),
                      content: SingleChildScrollView(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          TextField(controller: rankCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sıra (1, 2, 3)')),
                          const SizedBox(height: 8),
                          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Kazanan Ad Soyad')),
                          const SizedBox(height: 8),
                          TextField(controller: dormCtrl, decoration: const InputDecoration(labelText: 'Yurdu')),
                          const SizedBox(height: 8),
                          TextField(controller: rewardCtrl, decoration: const InputDecoration(labelText: 'Ödül')),
                        ]),
                      ),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ekle')),
                      ],
                    ),
                  );
                  if (ok == true && nameCtrl.text.trim().isNotEmpty) {
                    final next = [
                      ...comp.winners,
                      CompetitionWinner(
                        rank: int.tryParse(rankCtrl.text.trim()) ?? (comp.winners.length + 1),
                        name: nameCtrl.text.trim(),
                        dormName: dormCtrl.text.trim(),
                        reward: rewardCtrl.text.trim(),
                      ),
                    ]..sort((a, b) => a.rank.compareTo(b.rank));
                    await ref.read(competitionsProvider.notifier).updateWinners(next);
                  }
                  rankCtrl.dispose();
                  nameCtrl.dispose();
                  dormCtrl.dispose();
                  rewardCtrl.dispose();
                },
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Kazanan Ekle', style: TextStyle(fontSize: 12)),
              ),
            ]),
            const SizedBox(height: 8),
            if (comp.winners.isEmpty)
              Text('Henüz kazanan açıklanmadı.', style: TextStyle(fontSize: 12.5, color: muted))
            else
              for (final w in comp.winners)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Pill('${w.rank}.', color: AppColors.apricot),
                  title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  subtitle: w.dormName.isEmpty ? null : Text(w.dormName, style: TextStyle(fontSize: 11.5, color: muted)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Pill(w.reward, color: AppColors.primary),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                      onPressed: () {
                        final next = comp.winners.where((x) => x != w).toList();
                        ref.read(competitionsProvider.notifier).updateWinners(next);
                      },
                    ),
                  ]),
                ),
          ]),
        ),
      );
}

class _AdminCanteenCard extends ConsumerStatefulWidget {
  const _AdminCanteenCard({required this.dorms});
  final List<Dormitory> dorms;

  @override
  ConsumerState<_AdminCanteenCard> createState() => _AdminCanteenCardState();
}

class _AdminCanteenCardState extends ConsumerState<_AdminCanteenCard> {
  String? _dormId; // null => tüm yurtlar (ortak)
  static const _categories = [
    'Ekstra Ana Yemekler',
    'Tost & Sandviç',
    'Sıcak / Soğuk İçecekler',
    'Atıştırmalıklar',
  ];

  Future<void> _itemDialog({CanteenItem? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? existing.price.toStringAsFixed(0) : '');
    var category = existing != null && _categories.contains(existing.category) ? existing.category : _categories.first;
    String? targetDorm = existing?.dormitoryId ?? _dormId;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(existing == null ? 'Kantin Ürünü Ekle' : 'Ürünü Düzenle'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String?>(
                initialValue: targetDorm,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Geçerli Olduğu Yurt'),
                items: [
                  const DropdownMenuItem<String?>(value: null, child: Text('Tüm Yurtlar (Ortak Liste)')),
                  for (final d in widget.dorms) DropdownMenuItem<String?>(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => setSt(() => targetDorm = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [for (final cat in _categories) DropdownMenuItem(value: cat, child: Text(cat))],
                onChanged: (v) => setSt(() => category = v ?? category),
              ),
              const SizedBox(height: 10),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Ürün Adı')),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Fiyat (₺)'),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      final price = double.tryParse(priceCtrl.text.replaceAll(',', '.').trim());
      if (nameCtrl.text.trim().isNotEmpty && price != null && price >= 0) {
        final done = await run(
          context,
          () => ref.read(coreRepoProvider).saveCanteenItem(
                id: existing?.id,
                dormId: targetDorm,
                category: category,
                name: nameCtrl.text.trim(),
                price: price,
              ),
          success: existing == null ? 'Kantin ürünü eklendi' : 'Fiyat güncellendi',
        );
        if (done) {
          for (final d in widget.dorms) {
            ref.invalidate(canteenProvider(d.id));
          }
        }
      }
    }
    nameCtrl.dispose();
    priceCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dorms.isEmpty) return const SizedBox.shrink();
    final previewDormId = _dormId ?? widget.dorms.first.id;
    final itemsAsync = ref.watch(canteenProvider(previewDormId));
    final muted = mutedTextColor(context);

    return AuraCard(
      tint: AppColors.success,
      variant: 4,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.local_cafe_outlined, color: AppColors.success),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Kantin Fiyat Listesi (Yurt Bazlı)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(110, 34)),
              onPressed: () => _itemDialog(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Ürün Ekle', style: TextStyle(fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            'Her yurt için farklı kantin fiyatları tanımlayabilir veya ortak fiyat ekleyebilirsin.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String?>(
            initialValue: _dormId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Yurt Filtresi'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Tüm Yurtlar (Ortak + Özel)')),
              for (final d in widget.dorms) DropdownMenuItem<String?>(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _dormId = v),
          ),
          if (widget.dorms.length >= 2) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final sourceItems = itemsAsync.value ?? [];
                  if (sourceItems.isEmpty) {
                    toast(context, 'Kopyalanacak ürün bulunamadı.', error: true);
                    return;
                  }
                  String targetDormId = widget.dorms.firstWhere((d) => d.id != previewDormId).id;
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => StatefulBuilder(
                      builder: (c, setSt) => AlertDialog(
                        title: const Text('Kantin Listesini Kopyala'),
                        content: DropdownButtonFormField<String>(
                          initialValue: targetDormId,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Hedef Yurt'),
                          items: [
                            for (final d in widget.dorms)
                              if (d.id != previewDormId)
                                DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => setSt(() => targetDormId = v ?? targetDormId),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
                          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kopyala')),
                        ],
                      ),
                    ),
                  );
                  if (ok == true && context.mounted) {
                    final repo = ref.read(coreRepoProvider);
                    final done = await run(
                      context,
                      () async {
                        for (final it in sourceItems) {
                          await repo.saveCanteenItem(
                            dormId: targetDormId,
                            category: it.category,
                            name: it.name,
                            price: it.price,
                          );
                        }
                      },
                      success: '${sourceItems.length} ürün seçilen yurda kopyalandı',
                    );
                    if (done) ref.invalidate(canteenProvider(targetDormId));
                  }
                },
                icon: const Icon(Icons.copy_all_outlined, size: 17),
                label: const Text('Listeyi Başka Yurda Kopyala', style: TextStyle(fontSize: 12)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          itemsAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
            error: (e, _) => Text(errorMessage(e), style: const TextStyle(color: AppColors.danger, fontSize: 12)),
            data: (items) {
              if (items.isEmpty) return Text('Bu yurt için kantin ürünü eklenmemiş.', style: TextStyle(fontSize: 12, color: muted));
              return Column(children: [
                for (final item in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    subtitle: Text(
                      '${item.category} • ${item.dormitoryId == null ? 'Tüm Yurtlar' : (widget.dorms.where((d) => d.id == item.dormitoryId).map((d) => d.name).firstOrNull ?? 'Yurt Özel')}',
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Pill('${item.price.toStringAsFixed(0)} ₺', color: AppColors.success),
                      IconButton(
                        tooltip: 'Düzenle',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _itemDialog(existing: item),
                      ),
                      IconButton(
                        tooltip: 'Sil',
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                        onPressed: () async {
                          final ok = await run(
                            context,
                            () => ref.read(coreRepoProvider).deleteCanteenItem(item.id),
                            success: 'Ürün silindi',
                          );
                          if (ok) {
                            for (final d in widget.dorms) {
                              ref.invalidate(canteenProvider(d.id));
                            }
                          }
                        },
                      ),
                    ]),
                  ),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

class _AdminLaundryCard extends ConsumerStatefulWidget {
  const _AdminLaundryCard({required this.dorms});
  final List<Dormitory> dorms;

  @override
  ConsumerState<_AdminLaundryCard> createState() => _AdminLaundryCardState();
}

class _AdminLaundryCardState extends ConsumerState<_AdminLaundryCard> {
  String? _dormId;
  final _washerCtrl = TextEditingController();
  final _dryerCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _washerCtrl.dispose();
    _dryerCtrl.dispose();
    super.dispose();
  }

  void _syncCounts(Dormitory d) {
    _washerCtrl.text = '${d.laundryCount}';
    _dryerCtrl.text = '${d.dryerCount}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dorms.isEmpty) return const SizedBox.shrink();
    final dorm = widget.dorms.where((d) => d.id == _dormId).firstOrNull ?? widget.dorms.first;
    if (_dormId != dorm.id) {
      _dormId = dorm.id;
      _syncCounts(dorm);
    }
    final machinesAsync = ref.watch(machinesProvider(dorm.id));
    final muted = mutedTextColor(context);

    return AuraCard(
      tint: AppColors.info,
      variant: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.local_laundry_service_outlined, color: AppColors.info),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Çamaşırhane & Kurutma Yönetimi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
            Pill('${dorm.laundryCount} Ç / ${dorm.dryerCount} K', color: AppColors.info),
          ]),
          const SizedBox(height: 6),
          Text(
            'Her yurdun çamaşır ve kurutma makinesi adedini ayrı ayrı belirle, bozuk makineleri yönet.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: dorm.id,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Yurt Seçin'),
            items: [for (final d in widget.dorms) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis))],
            onChanged: (v) {
              if (v == null) return;
              final next = widget.dorms.firstWhere((d) => d.id == v);
              setState(() {
                _dormId = v;
                _syncCounts(next);
              });
            },
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _washerCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Çamaşır Makinesi Adedi'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _dryerCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Kurutma Makinesi Adedi'),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _saving
                ? null
                : () async {
                    final wCount = (int.tryParse(_washerCtrl.text.trim()) ?? dorm.laundryCount).clamp(0, 60);
                    final dCount = (int.tryParse(_dryerCtrl.text.trim()) ?? dorm.dryerCount).clamp(0, 60);
                    setState(() => _saving = true);
                    final ok = await run(
                      context,
                      () => ref.read(coreRepoProvider).updateDormAdmin(
                            dorm.id,
                            name: dorm.name,
                            address: dorm.address,
                            phone: dorm.phone,
                            nearestStop: dorm.nearestStop,
                            lat: dorm.lat,
                            lng: dorm.lng,
                            laundryCount: wCount,
                            dryerCount: dCount,
                          ),
                      success: '${dorm.name}: $wCount çamaşır, $dCount kurutma kaydedildi',
                    );
                    if (ok) {
                      ref.invalidate(dormsProvider);
                      ref.invalidate(machinesProvider(dorm.id));
                    }
                    if (mounted) setState(() => _saving = false);
                  },
            icon: const Icon(Icons.save_rounded),
            label: Text(_saving ? 'Kaydediliyor...' : 'Makine Sayılarını Kaydet'),
          ),
          const SizedBox(height: 12),
          machinesAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator())),
            error: (e, _) => Text(errorMessage(e), style: const TextStyle(color: AppColors.danger, fontSize: 12)),
            data: (list) {
              if (list.isEmpty) return Text('Makine tanımlı değil.', style: TextStyle(fontSize: 12, color: muted));
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in list)
                    ActionChip(
                      avatar: Icon(
                        m.isBroken
                            ? Icons.build_outlined
                            : (m.isDryer ? Icons.air_rounded : Icons.local_laundry_service_outlined),
                        size: 15,
                        color: m.isBroken ? AppColors.danger : (m.isFree ? AppColors.success : AppColors.apricot),
                      ),
                      label: Text(
                        '${m.isDryer ? "K" : "Ç"}#${m.number}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                      onPressed: () async {
                        final nextStatus = m.isBroken ? 'bos' : 'arizali';
                        await run(
                          context,
                          () => ref.read(coreRepoProvider).studentSetMachineFault(m.id, broken: nextStatus == 'arizali'),
                          success: '${m.kindLabel} #${m.number} ${nextStatus == 'arizali' ? 'arızalı' : 'boş'} yapıldı',
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ]),
      ),
    );
  }
}

class _AdminBroadcastWorkspace extends StatefulWidget {
  const _AdminBroadcastWorkspace({required this.dorms});
  final List<Dormitory> dorms;

  @override
  State<_AdminBroadcastWorkspace> createState() => _AdminBroadcastWorkspaceState();
}

class _AdminBroadcastWorkspaceState extends State<_AdminBroadcastWorkspace> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  void _applySentTemplate(String title, String body) {
    _titleCtrl.text = title;
    _bodyCtrl.text = body;
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _AdminBroadcastCard(
        dorms: widget.dorms,
        titleController: _titleCtrl,
        bodyController: _bodyCtrl,
      ),
      const SizedBox(height: 14),
      _AdminSentNotificationsCard(
        dorms: widget.dorms,
        onUseTemplate: _applySentTemplate,
      ),
    ]);
  }
}

class _AdminBroadcastCard extends ConsumerStatefulWidget {
  const _AdminBroadcastCard({
    required this.dorms,
    this.titleController,
    this.bodyController,
  });
  final List<Dormitory> dorms;
  final TextEditingController? titleController;
  final TextEditingController? bodyController;

  @override
  ConsumerState<_AdminBroadcastCard> createState() => _AdminBroadcastCardState();
}

class _AdminBroadcastCardState extends ConsumerState<_AdminBroadcastCard> {
  String _targetMode = 'all'; // all | dorm | user
  String? _targetDormId;
  String? _targetUserId;
  bool _scheduled = false;
  int _delayMins = 15;
  TimeOfDay? _pickedTime;
  bool _isAlarm = true;
  TextEditingController? _ownedTitleCtrl;
  TextEditingController? _ownedBodyCtrl;
  bool _sending = false;

  TextEditingController get _titleCtrl => widget.titleController ?? (_ownedTitleCtrl ??= TextEditingController());
  TextEditingController get _bodyCtrl => widget.bodyController ?? (_ownedBodyCtrl ??= TextEditingController());

  @override
  void dispose() {
    _ownedTitleCtrl?.dispose();
    _ownedBodyCtrl?.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.length < 3 || body.length < 5) {
      toast(context, 'Lütfen başlık ve mesaj girin.', error: true);
      return;
    }
    if (_targetMode == 'user' && (_targetUserId == null || _targetUserId!.isEmpty)) {
      toast(context, 'Lütfen hedef öğrenci seçin.', error: true);
      return;
    }

    DateTime? scheduledAt;
    if (_scheduled) {
      final now = DateTime.now();
      if (_pickedTime != null) {
        scheduledAt = DateTime(now.year, now.month, now.day, _pickedTime!.hour, _pickedTime!.minute);
        if (!scheduledAt.isAfter(now)) scheduledAt = scheduledAt.add(const Duration(days: 1));
      } else {
        scheduledAt = now.add(Duration(minutes: _delayMins));
      }
    }

    setState(() => _sending = true);
    try {
      final count = await ref.read(coreRepoProvider).sendBroadcastNotification(
            dormId: _targetMode == 'dorm' ? _targetDormId : null,
            userId: _targetMode == 'user' ? _targetUserId : null,
            title: title,
            body: body,
            scheduledAt: scheduledAt,
            isAlarm: _scheduled && _isAlarm,
          );
      if (!mounted) return;
      ref.invalidate(adminSentNotificationsProvider);
      _titleCtrl.clear();
      _bodyCtrl.clear();
      toast(
        context,
        _scheduled
            ? '$count kişiye zamanlanmış hatırlatıcı/alarm kuruldu!'
            : '$count kişiye anlık bildirim gönderildi!',
      );
    } catch (e) {
      if (mounted) toast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final users = (ref.watch(adminProfilesProvider).value ?? []).where((u) => u.role == UserRole.student).toList();
    if (_targetMode == 'dorm' && _targetDormId == null && widget.dorms.isNotEmpty) {
      _targetDormId = widget.dorms.first.id;
    }
    if (_targetMode == 'user' && _targetUserId == null && users.isNotEmpty) {
      _targetUserId = users.first.id;
    }

    return AuraCard(
      tint: AppColors.community,
      variant: 5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.notifications_active_outlined, color: AppColors.community),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Bildirim & Zamanlayıcı Merkezi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
            Pill(_scheduled ? 'Zamanlı' : 'Anlık', color: AppColors.community),
          ]),
          const SizedBox(height: 6),
          Text(
            'Tüm yurtlara, tek bir yurda veya belirli bir öğrenciye anlık bildirim ya da zamanlanmış telefon alarmı/hatırlatıcısı gönder.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'all', label: Text('Tüm Yurtlar')),
              ButtonSegment(value: 'dorm', label: Text('Tek Yurt')),
              ButtonSegment(value: 'user', label: Text('Tek Kişi')),
            ],
            selected: {_targetMode},
            onSelectionChanged: (s) => setState(() => _targetMode = s.first),
          ),
          if (_targetMode == 'dorm') ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _targetDormId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Hedef Yurt'),
              items: [for (final d in widget.dorms) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis))],
              onChanged: (v) => setState(() => _targetDormId = v),
            ),
          ],
          if (_targetMode == 'user') ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: users.any((u) => u.id == _targetUserId) ? _targetUserId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Hedef Öğrenci'),
              items: [
                for (final u in users)
                  DropdownMenuItem(
                    value: u.id,
                    child: Text('${u.fullName ?? u.email} (${u.email})', overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _targetUserId = v),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Bildirim Başlığı', hintText: 'Örn. Kahoot Başlıyor!'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _bodyCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Mesaj İçeriği', hintText: 'Örn. 21:00 yarışması için Oda PIN’i açıldı.'),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Zamanlayıcı / Hatırlatıcı Olarak Gönder', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            subtitle: const Text('Seçilen saatte öğrencinin telefonunda alarm/bildirim çalar.', style: TextStyle(fontSize: 11.5)),
            value: _scheduled,
            onChanged: (v) => setState(() => _scheduled = v),
          ),
          if (_scheduled) ...[
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in [5, 15, 30, 60])
                ChoiceChip(
                  label: Text(m == 60 ? '1 saat sonra' : '$m dk sonra'),
                  selected: _pickedTime == null && _delayMins == m,
                  onSelected: (_) => setState(() {
                    _delayMins = m;
                    _pickedTime = null;
                  }),
                ),
              ActionChip(
                avatar: const Icon(Icons.schedule, size: 16),
                label: Text(_pickedTime == null ? 'Saat Seç' : _pickedTime!.format(context)),
                onPressed: () async {
                  final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 21, minute: 0));
                  if (t != null) setState(() => _pickedTime = t);
                },
              ),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Yüksek Öncelikli Alarm Sesi', style: TextStyle(fontSize: 13)),
              value: _isAlarm,
              onChanged: (v) => setState(() => _isAlarm = v),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _sending ? null : _send,
            icon: Icon(_scheduled ? Icons.alarm_add_rounded : Icons.send_rounded),
            label: Text(_sending ? 'Gönderiliyor...' : (_scheduled ? 'Zamanlayıcıyı Gönder' : 'Bildirimi Gönder')),
          ),
        ]),
      ),
    );
  }
}

class _SentNotificationGroup {
  _SentNotificationGroup(this.items);
  final List<AppNotification> items;

  AppNotification get latest => items.first;
  int get readCount => items.where((n) => n.isRead).length;
  String? get scope => latest.data['scope']?.toString();
  String? get dormId => latest.data['dorm_id']?.toString();
  bool get isAlarm => latest.data['is_alarm'] == true;
  DateTime? get scheduledAt {
    final raw = latest.data['scheduled_at']?.toString();
    return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  }
}

class _AdminSentNotificationsCard extends ConsumerStatefulWidget {
  const _AdminSentNotificationsCard({
    required this.dorms,
    required this.onUseTemplate,
  });

  final List<Dormitory> dorms;
  final void Function(String title, String body) onUseTemplate;

  @override
  ConsumerState<_AdminSentNotificationsCard> createState() => _AdminSentNotificationsCardState();
}

class _AdminSentNotificationsCardState extends ConsumerState<_AdminSentNotificationsCard> {
  String _typeFilter = 'all'; // all | admin_broadcast | reminder | admin_reply
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_SentNotificationGroup> _groupNotifications(List<AppNotification> rows) {
    final grouped = <String, List<AppNotification>>{};
    for (final n in rows) {
      final batchId = n.data['batch_id']?.toString();
      final key = (batchId != null && batchId.isNotEmpty)
          ? 'b:$batchId'
          : 'l:${n.type}|${n.title}|${n.body ?? ''}|${n.createdAt.year}-${n.createdAt.month}-${n.createdAt.day}-${n.createdAt.hour}-${n.createdAt.minute}';
      grouped.putIfAbsent(key, () => []).add(n);
    }
    final list = [for (final entry in grouped.values) _SentNotificationGroup(entry)];
    list.sort((a, b) => b.latest.createdAt.compareTo(a.latest.createdAt));
    return list;
  }

  String _targetLabel(
    _SentNotificationGroup group,
    Map<String, Profile> profileById,
    Map<String, Dormitory> dormById,
  ) {
    if (group.scope == 'all') {
      return 'Tüm Yurtlar • ${group.items.length} öğrenci';
    }
    if (group.scope == 'dorm') {
      final dormName = group.dormId != null ? dormById[group.dormId!]?.name : null;
      return '${dormName ?? 'Seçili Yurt'} • ${group.items.length} öğrenci';
    }
    if (group.items.length == 1) {
      final uid = group.latest.userId;
      final profile = uid == null ? null : profileById[uid];
      if (profile != null) {
        final name = (profile.fullName ?? '').trim();
        return name.isNotEmpty ? '$name (${profile.email})' : profile.email;
      }
      return '1 öğrenci';
    }
    return '${group.items.length} alıcı';
  }

  void _showRecipientsSheet(
    BuildContext context,
    _SentNotificationGroup group,
    Map<String, Profile> profileById,
    Map<String, Dormitory> dormById,
  ) {
    final targetLabel = _targetLabel(group, profileById, dormById);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        builder: (_, scrollCtrl) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group.latest.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                '$targetLabel • Okundu: ${group.readCount}/${group.items.length}',
                style: TextStyle(fontSize: 12.5, color: mutedTextColor(c)),
              ),
            ]),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              controller: scrollCtrl,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              itemCount: group.items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final item = group.items[i];
                final u = item.userId == null ? null : profileById[item.userId!];
                final dormName = u?.dormitoryId == null ? null : dormById[u!.dormitoryId!]?.name;
                final displayName = (u?.fullName ?? '').trim().isNotEmpty
                    ? u!.fullName!
                    : (u?.email ?? item.userId ?? 'Bilinmeyen Alıcı');
                final subtitleParts = [
                  if ((u?.email ?? '').isNotEmpty && displayName != u!.email) u.email,
                  if ((dormName ?? '').isNotEmpty) dormName!,
                ];
                return ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: (item.isRead ? AppColors.success : AppColors.primary).withValues(alpha: 0.14),
                    child: Icon(
                      item.isRead ? Icons.done_all_rounded : Icons.mark_email_unread_outlined,
                      size: 16,
                      color: item.isRead ? AppColors.success : AppColors.primary,
                    ),
                  ),
                  title: Text(displayName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                  subtitle: subtitleParts.isEmpty ? null : Text(subtitleParts.join(' • '), style: const TextStyle(fontSize: 11.5)),
                  trailing: Pill(
                    item.isRead ? 'Okundu' : 'Bekliyor',
                    color: item.isRead ? AppColors.success : mutedTextColor(c),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);
    final sentAsync = ref.watch(adminSentNotificationsProvider);
    final profiles = ref.watch(adminProfilesProvider).value ?? const <Profile>[];
    final profileById = {for (final p in profiles) p.id: p};
    final dormById = {for (final d in widget.dorms) d.id: d};
    final q = _searchCtrl.text.trim().toLowerCase();

    return AuraCard(
      tint: AppColors.primary,
      variant: 2,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.history_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Gönderilen Bildirimler', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
            if (sentAsync.value != null)
              Pill('${_groupNotifications(sentAsync.value!).length} kayıt', color: AppColors.primary),
            IconButton(
              tooltip: 'Listeyi Yenile',
              visualDensity: VisualDensity.compact,
              onPressed: () => ref.invalidate(adminSentNotificationsProvider),
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            'Hangi kullanıcıya veya yurda, ne zaman hangi mesajın gönderildiğini ve okunma durumunu buradan takip edebilirsin.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              hintText: 'Başlık, mesaj, yurt veya alıcı ara...',
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final f in const [
                ('all', 'Tümü'),
                ('admin_broadcast', 'Anlık'),
                ('reminder', 'Zamanlı'),
                ('admin_reply', 'Talep Yanıtı'),
              ]) ...[
                ChoiceChip(
                  label: Text(f.$2, style: const TextStyle(fontSize: 12)),
                  selected: _typeFilter == f.$1,
                  onSelected: (_) => setState(() => _typeFilter = f.$1),
                ),
                const SizedBox(width: 8),
              ],
            ]),
          ),
          const SizedBox(height: 12),
          sentAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => EmptyState(
              message: errorMessage(e),
              icon: Icons.error_outline_rounded,
            ),
            data: (rows) {
              final allGroups = _groupNotifications(rows);
              final filtered = allGroups.where((g) {
                if (_typeFilter != 'all' && g.latest.type != _typeFilter) return false;
                if (q.isEmpty) return true;
                final target = _targetLabel(g, profileById, dormById).toLowerCase();
                final recipientMatch = g.items.any((n) {
                  final u = n.userId == null ? null : profileById[n.userId!];
                  if (u == null) return false;
                  return (u.fullName ?? '').toLowerCase().contains(q) || u.email.toLowerCase().contains(q);
                });
                return g.latest.title.toLowerCase().contains(q) ||
                    (g.latest.body ?? '').toLowerCase().contains(q) ||
                    target.contains(q) ||
                    recipientMatch;
              }).toList();

              if (filtered.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: EmptyState(
                    message: q.isNotEmpty || _typeFilter != 'all'
                        ? 'Filtreye uygun gönderilmiş bildirim bulunamadı.'
                        : 'Henüz yönetici tarafından gönderilmiş bildirim görünmüyor.',
                    icon: Icons.notifications_none_rounded,
                  ),
                );
              }

              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = 0; i < filtered.length; i++) ...[
                  Builder(builder: (context) {
                    final g = filtered[i];
                    final n = g.latest;
                    final target = _targetLabel(g, profileById, dormById);
                    final isReply = n.type == 'admin_reply';
                    final isScheduled = n.type == 'reminder' || g.scheduledAt != null;
                    final typeLabel = isReply
                        ? 'Talep Yanıtı'
                        : (g.isAlarm ? 'Alarm' : (isScheduled ? 'Zamanlı' : 'Anlık'));
                    final typeColor = isReply
                        ? AppColors.info
                        : (g.isAlarm
                            ? AppColors.apricot
                            : (isScheduled ? AppColors.community : AppColors.primary));
                    final readLabel = g.items.length == 1
                        ? (n.isRead ? 'Okundu' : 'Okunmadı')
                        : 'Okundu: ${g.readCount}/${g.items.length}';
                    final readColor = g.readCount > 0 ? AppColors.success : muted;

                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: border),
                        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.65),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Pill(typeLabel, color: typeColor),
                          const SizedBox(width: 6),
                          Pill(readLabel, color: readColor),
                          const Spacer(),
                          Text(
                            fmtDateTime(n.createdAt),
                            style: TextStyle(fontSize: 11, color: muted, fontWeight: FontWeight.w600),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        if ((n.body ?? '').trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            n.body!.trim(),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(children: [
                          Icon(
                            g.scope == 'user' || g.items.length == 1 ? Icons.person_outline_rounded : Icons.groups_outlined,
                            size: 15,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Hedef: $target',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ]),
                        if (g.scheduledAt != null) ...[
                          const SizedBox(height: 4),
                          Row(children: [
                            Icon(Icons.alarm_on_rounded, size: 14, color: typeColor),
                            const SizedBox(width: 5),
                            Text(
                              'Zamanlanan saat: ${fmtDateTime(g.scheduledAt!)}${g.isAlarm ? ' • Alarm sesi' : ''}',
                              style: TextStyle(fontSize: 11.5, color: typeColor, fontWeight: FontWeight.w600),
                            ),
                          ]),
                        ],
                        const SizedBox(height: 6),
                        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: () => _showRecipientsSheet(context, g, profileById, dormById),
                            icon: const Icon(Icons.visibility_outlined, size: 16),
                            label: Text('Alıcılar (${g.items.length})', style: const TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 4),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: () {
                              widget.onUseTemplate(n.title, n.body ?? '');
                              toast(context, 'Başlık ve mesaj yukarıdaki forma aktarıldı.');
                            },
                            icon: const Icon(Icons.copy_outlined, size: 15),
                            label: const Text('Şablona Al', style: TextStyle(fontSize: 12)),
                          ),
                        ]),
                      ]),
                    );
                  }),
                  if (i != filtered.length - 1) const SizedBox(height: 10),
                ],
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

class _AdminPlacesCard extends ConsumerWidget {
  const _AdminPlacesCard();

  Future<void> _placeDialog(BuildContext context, WidgetRef ref, [Place? existing]) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final transCtrl = TextEditingController(text: existing?.transportNote ?? '');
    final campaignCtrl = TextEditingController(text: existing?.campaignText ?? '');
    final daysCtrl = TextEditingController(
      text: '${existing?.sponsorRemainingDays ?? 30}',
    );
    final tags = <String>{...?existing?.tags};
    bool discount = existing?.studentDiscount ?? false;
    bool sponsored = existing?.isSponsored ?? false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(existing == null ? 'Mekan / Reklam Ekle' : 'Mekanı Düzenle'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Mekan Adı')),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reklam / Sponsorlu Mekan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                subtitle: const Text('En üstte “Reklam” rozeti ve kampanya kutusuyla gösterilir.', style: TextStyle(fontSize: 11.5)),
                value: sponsored,
                onChanged: (v) => setSt(() => sponsored = v),
              ),
              if (sponsored) ...[
                TextField(
                  controller: campaignCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kampanya / Reklam Başlığı',
                    hintText: 'Örn. Öğrencilere %20 İndirim • Kahve + Tatlı 120 ₺',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: daysCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Reklam Süresi (Gün)',
                    hintText: 'Örn. 7, 15, 30',
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 6, children: [
                  for (final d in [7, 15, 30])
                    ActionChip(
                      label: Text('$d gün', style: const TextStyle(fontSize: 11.5)),
                      onPressed: () => setSt(() => daysCtrl.text = '$d'),
                    ),
                ]),
                const SizedBox(height: 10),
              ],
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final e in placeTags.entries)
                  FilterChip(
                    label: Text(e.value, style: const TextStyle(fontSize: 11.5)),
                    selected: tags.contains(e.key),
                    onSelected: (v) => setSt(() => v ? tags.add(e.key) : tags.remove(e.key)),
                  ),
              ]),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Açıklama')),
              const SizedBox(height: 8),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Adres')),
              const SizedBox(height: 8),
              TextField(controller: transCtrl, decoration: const InputDecoration(labelText: 'Ulaşım Notu')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Öğrenci İndirimi Var', style: TextStyle(fontSize: 13)),
                value: discount,
                onChanged: (v) => setSt(() => discount = v),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty && context.mounted) {
      final days = int.tryParse(daysCtrl.text.trim());
      final expiresAt = sponsored && days != null && days > 0 ? DateTime.now().add(Duration(days: days)) : null;
      final done = await run(
        context,
        () => ref.read(communityRepoProvider).savePlaceAdmin(
              id: existing?.id,
              name: nameCtrl.text.trim(),
              tags: tags.isEmpty ? ['sosyal'] : tags.toList(),
              description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
              address: addrCtrl.text.trim().isEmpty ? null : addrCtrl.text.trim(),
              transportNote: transCtrl.text.trim().isEmpty ? null : transCtrl.text.trim(),
              discount: discount,
              isSponsored: sponsored,
              campaignText: sponsored && campaignCtrl.text.trim().isNotEmpty ? campaignCtrl.text.trim() : null,
              sponsorExpiresAt: expiresAt,
            ),
        success: existing == null ? 'Mekan eklendi' : 'Mekan güncellendi',
      );
      if (done) ref.invalidate(placesProvider);
    }
    nameCtrl.dispose();
    descCtrl.dispose();
    addrCtrl.dispose();
    transCtrl.dispose();
    campaignCtrl.dispose();
    daysCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placesAsync = ref.watch(placesProvider);
    final muted = mutedTextColor(context);

    return AuraCard(
      tint: AppColors.apricot,
      variant: 6,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.place_outlined, color: AppColors.apricot),
            const SizedBox(width: 8),
            const Expanded(
              child: Text('Malatya Mekanları & Reklam', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(minimumSize: const Size(110, 34)),
              onPressed: () => _placeDialog(context, ref),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Mekan Ekle', style: TextStyle(fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            'Sponsorlu kafe/mekan ekleyip “Reklam” etiketi ve kampanya mesajıyla öğrencilerin en üstünde gösterebilirsin.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 12),
          placesAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
            error: (e, _) => Text(errorMessage(e), style: const TextStyle(color: AppColors.danger, fontSize: 12)),
            data: (list) {
              if (list.isEmpty) return Text('Henüz mekan eklenmemiş.', style: TextStyle(fontSize: 12.5, color: muted));
              return Column(children: [
                for (final p in list)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Row(children: [
                      Flexible(child: Text(p.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                      if (p.isSponsored) ...[
                        const SizedBox(width: 6),
                        Pill(
                          p.sponsorRemainingDays == null
                              ? 'Reklam'
                              : (p.sponsorRemainingDays == 0 ? 'Süresi Doldu' : 'Reklam • ${p.sponsorRemainingDays}g'),
                          color: p.sponsorRemainingDays == 0 ? AppColors.danger : AppColors.apricot,
                        ),
                      ],
                    ]),
                    subtitle: Text(
                      p.isSponsored && (p.campaignText ?? '').isNotEmpty
                          ? p.campaignText!
                          : (p.description ?? p.address ?? ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        tooltip: 'Düzenle',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => _placeDialog(context, ref, p),
                      ),
                      IconButton(
                        tooltip: 'Sil',
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                        onPressed: () async {
                          final ok = await run(
                            context,
                            () => ref.read(communityRepoProvider).deletePlace(p.id),
                            success: 'Mekan kaldırıldı',
                          );
                          if (ok) ref.invalidate(placesProvider);
                        },
                      ),
                    ]),
                  ),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}
