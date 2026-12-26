import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'modules/canteen_screen.dart';
import 'modules/competitions_hub.dart';
import 'modules/contact_screen.dart';
import 'modules/dorm_locations_screen.dart';
import 'modules/duty_pharmacies_screen.dart';
import 'modules/forum_screens.dart';
import 'modules/gsb_wifi_connect_screen.dart';
import 'modules/laundry_screen.dart';
import 'modules/mezat_screens.dart';
import 'modules/leave_screen.dart';
import 'modules/meals_screen.dart';
import 'modules/places_screen.dart';
import 'modules/posts_screens.dart';
import 'modules/swap_screens.dart';
import 'modules/transport_screen.dart';

enum ModuleGroup { official, square, personal }

class ModuleDef {
  const ModuleDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.group,
    required this.builder,
  });

  final String id, title, subtitle;
  final IconData icon;
  final Color color;
  final ModuleGroup group;
  final Widget Function() builder;

  void open(BuildContext context) {
    RecentModulesTracker.record(id);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => builder()));
  }
}

const _teal = Color(0xFF1F5E63); // Resmi ana ton (sakin teal-slate)
const _slateBlue = Color(0xFF3B6B8C); // Bilgi & ağ & ulaşım
const _sage = Color(0xFF2E6F56); // Yaşam & kantin & spor
const _sand = Color(0xFF9F6F36); // Yemek & mezat & öneri (yumuşak kayısı)
const _brick = Color(0xFF9E4747); // Acil / arıza / nöbetçi eczane
const _indigo = Color(0xFF525B84); // Topluluk & öğrenci meydanı
const _plum = Color(0xFF6B5B7B); // Yardımlaşma & destek
const _graphite = Color(0xFF52606D); // Kişisel araçlar

/// Hizmetler ekranı kart kataloğu — sakin ve uyumlu 4 ton ailesiyle gruplanmıştır.
final List<ModuleDef> allModules = [
  // ---- Resmi Yurt İşlemleri
  ModuleDef(id: 'dorm_locations', title: 'Yurt Konum & Adresler', subtitle: 'Adres kopyala, haritada aç', icon: Icons.location_on_outlined, color: _teal, group: ModuleGroup.official, builder: () => const DormLocationsScreen()),
  ModuleDef(id: 'meals', title: 'Yemek Menüsü', subtitle: 'Günlük menü, puanlama & yorumlar', icon: Icons.restaurant_menu, color: _sand, group: ModuleGroup.official, builder: () => const MealsScreen()),
  ModuleDef(id: 'transport', title: 'Ulaşım Saatleri', subtitle: 'Sonraki sefere kalan süre', icon: Icons.directions_bus_outlined, color: _slateBlue, group: ModuleGroup.official, builder: () => const TransportScreen()),
  ModuleDef(id: 'canteen', title: 'Kantin Fiyat Listesi', subtitle: 'Güncel fiyatlar', icon: Icons.local_cafe_outlined, color: _sage, group: ModuleGroup.official, builder: () => const CanteenScreen()),
  ModuleDef(id: 'duty_pharmacy', title: 'Malatya Nöbetçi Eczane', subtitle: 'Canlı liste, ara & konum aç', icon: Icons.local_pharmacy_outlined, color: _brick, group: ModuleGroup.official, builder: () => const DutyPharmaciesScreen()),
  ModuleDef(id: 'gsb_wifi_connect', title: 'Otomatik GSB Wi-Fi', subtitle: 'wifi.gsb.gov.tr hızlı bağlantı', icon: Icons.wifi_tethering, color: _slateBlue, group: ModuleGroup.official, builder: () => const GsbWifiConnectScreen()),
  ModuleDef(id: 'contact', title: 'İletişim & Destek', subtitle: 'Form veya e-posta gönder', icon: Icons.support_agent_outlined, color: _teal, group: ModuleGroup.official, builder: () => const ContactScreen()),

  // ---- Öğrenci Meydanı
  ModuleDef(id: 'forum', title: 'Toplu Forum', subtitle: '3 günlük öğrenci tartışma alanı', icon: Icons.forum_outlined, color: _indigo, group: ModuleGroup.square, builder: () => const ForumScreen()),
  ModuleDef(id: 'mezat', title: 'Mezat (Sat & Kirala)', subtitle: 'Satılık / kiralık eşya & sohbet', icon: Icons.storefront_outlined, color: _sand, group: ModuleGroup.square, builder: () => const MezatScreen()),
  ModuleDef(id: 'swap', title: 'Becayiş (Nakil)', subtitle: 'Yurtlar arası yer değişimi', icon: Icons.swap_horiz_rounded, color: _indigo, group: ModuleGroup.square, builder: () => const SwapScreen()),
  ModuleDef(id: 'ride', title: 'Yol Arkadaşı', subtitle: 'Taksi ücretini böl', icon: Icons.local_taxi_outlined, color: _sand, group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.ride)),
  ModuleDef(id: 'group_order', title: 'Ortak Sipariş', subtitle: 'Teslimat ücretini paylaş', icon: Icons.shopping_bag_outlined, color: _sand, group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.groupOrder)),
  ModuleDef(id: 'borrow', title: 'Ödünç & Acil İhtiyaç', subtitle: '24 saatlik yardımlaşma', icon: Icons.handshake_outlined, color: _teal, group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.borrow)),
  ModuleDef(id: 'cargo', title: 'Kargo Yardımlaşma', subtitle: 'Kargonu teslim aldır', icon: Icons.inventory_2_outlined, color: _indigo, group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.cargo)),
  ModuleDef(id: 'laundry', title: 'Çamaşırhane Takibi', subtitle: 'Canlı makine durumu', icon: Icons.local_laundry_service_outlined, color: _slateBlue, group: ModuleGroup.square, builder: () => const LaundryScreen()),
  ModuleDef(id: 'game', title: 'Oyun & Spor', subtitle: '4. aranıyor!', icon: Icons.sports_soccer_outlined, color: _sage, group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.game)),
  ModuleDef(id: 'skill', title: 'Yurt İçi Yetenek & Destek', subtitle: 'Tıraş, format, ders desteği', icon: Icons.volunteer_activism_outlined, color: _plum, group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.skill)),
  ModuleDef(id: 'places', title: 'Malatya Mekan Önerileri', subtitle: 'Öğrenci gözüyle mekanlar', icon: Icons.place_outlined, color: _brick, group: ModuleGroup.square, builder: () => const PlacesScreen()),
  ModuleDef(id: 'competitions', title: 'Yarışmalar', subtitle: 'Turnuva & ödüllü yarışmalar', icon: Icons.emoji_events_outlined, color: _sand, group: ModuleGroup.square, builder: () => const CompetitionsScreen()),

  // ---- Kişisel
  ModuleDef(id: 'leave', title: 'İzin Sayacı & Notlarım', subtitle: 'Kişisel takip aracı', icon: Icons.event_available_outlined, color: _graphite, group: ModuleGroup.personal, builder: () => const LeaveScreen()),
];

ModuleDef? moduleById(String id) {
  for (final m in allModules) {
    if (m.id == id) return m;
  }
  return null;
}

/// Kullanıcının son girdiği 5 modülü kalıcı olarak takip eder.
/// Ana sayfada üstte zaten sabit gösterilen modüller (`laundry`, `transport`, `meals`, `competitions`) hariç tutulur.
class RecentModulesTracker {
  RecentModulesTracker._();

  static const String _prefsKey = 'recent_modules_v1';
  static const Set<String> excludedIds = {
    'laundry',
    'transport',
    'meals',
    'competitions',
  };
  static const List<String> defaultIds = [
    'forum',
    'mezat',
    'duty_pharmacy',
    'gsb_wifi_connect',
    'canteen',
  ];

  static final ValueNotifier<List<String>> notifier =
      ValueNotifier<List<String>>(List<String>.from(defaultIds));

  static bool _loaded = false;

  static bool _allowed(String id) =>
      !excludedIds.contains(id) && moduleById(id) != null;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefsKey);
      if (saved == null || saved.isEmpty) return;
      final next = <String>[
        for (final id in saved)
          if (_allowed(id)) id,
        for (final id in defaultIds)
          if (!saved.contains(id) && _allowed(id)) id,
      ].take(5).toList();
      if (next.isNotEmpty) notifier.value = next;
    } catch (_) {}
  }

  static Future<void> record(String id) async {
    if (!_allowed(id)) return;
    if (notifier.value.contains(id)) return;
    final current = List<String>.from(notifier.value)..removeWhere((e) => !_allowed(e));
    current.insert(0, id);
    for (final fallback in defaultIds) {
      if (current.length >= 5) break;
      if (!current.contains(fallback)) current.add(fallback);
    }
    final next = current.take(5).toList();
    notifier.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, next);
    } catch (_) {}
  }
}
