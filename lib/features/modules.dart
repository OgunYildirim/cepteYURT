import 'package:flutter/material.dart';

import '../models/models.dart';
import 'modules/announcements_screen.dart';
import 'modules/canteen_screen.dart';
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
import 'modules/tickets_screens.dart';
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

  void open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => builder()));
}

const _teal = Color(0xFF0F766E);
const _violet = Color(0xFF7C3AED);

/// Doküman bölüm 3: Hizmetler ekranı kart kataloğu
final List<ModuleDef> allModules = [
  // ---- Resmi Yurt İşlemleri
  ModuleDef(id: 'dorm_locations', title: 'Yurt Konum & Adresler', subtitle: 'Adres kopyala, haritada aç', icon: Icons.location_on_outlined, color: _teal, group: ModuleGroup.official, builder: () => const DormLocationsScreen()),
  ModuleDef(id: 'meals', title: 'Yemek Menüsü & Talep', subtitle: 'Menü, puanlama, istekler', icon: Icons.restaurant_menu, color: const Color(0xFFEA580C), group: ModuleGroup.official, builder: () => const MealsScreen()),
  ModuleDef(id: 'fault', title: 'Arıza & Bakım Bildir', subtitle: 'Fotoğraflı talep oluştur', icon: Icons.build_circle_outlined, color: const Color(0xFFDC2626), group: ModuleGroup.official, builder: () => const TicketFormScreen(kind: 'ariza')),
  ModuleDef(id: 'complaint', title: 'Şikayet & Öneri', subtitle: 'Doğrudan memura ilet', icon: Icons.campaign_outlined, color: const Color(0xFFD97706), group: ModuleGroup.official, builder: () => const TicketFormScreen(kind: 'sikayet')),
  ModuleDef(id: 'announcements', title: 'Resmi Duyurular', subtitle: 'Yurt müdürlüğü duyuruları', icon: Icons.notifications_active_outlined, color: const Color(0xFF2563EB), group: ModuleGroup.official, builder: () => const AnnouncementsScreen()),
  ModuleDef(id: 'transport', title: 'Ulaşım & Ring Saatleri', subtitle: 'Sonraki sefere kalan süre', icon: Icons.directions_bus_outlined, color: const Color(0xFF0891B2), group: ModuleGroup.official, builder: () => const TransportScreen()),
  ModuleDef(id: 'canteen', title: 'Kantin Fiyat Listesi', subtitle: 'Güncel fiyatlar', icon: Icons.local_cafe_outlined, color: const Color(0xFF65A30D), group: ModuleGroup.official, builder: () => const CanteenScreen()),
  ModuleDef(id: 'duty_pharmacy', title: 'Malatya Nöbetçi Eczane', subtitle: 'Canlı liste, ara & konum aç', icon: Icons.local_pharmacy_outlined, color: const Color(0xFFDC2626), group: ModuleGroup.official, builder: () => const DutyPharmaciesScreen()),
  ModuleDef(id: 'gsb_wifi_connect', title: 'Otomatik GSB Wi-Fi', subtitle: 'wifi.gsb.gov.tr hızlı bağlantı', icon: Icons.wifi_tethering, color: const Color(0xFF0284C7), group: ModuleGroup.official, builder: () => const GsbWifiConnectScreen()),

  // ---- Öğrenci Meydanı
  ModuleDef(id: 'forum', title: 'Toplu Forum', subtitle: '3 günlük öğrenci tartışma alanı', icon: Icons.forum_outlined, color: _violet, group: ModuleGroup.square, builder: () => const ForumScreen()),
  ModuleDef(id: 'mezat', title: 'Mezat (Sat & Kirala)', subtitle: 'Satılık / kiralık eşya & sohbet', icon: Icons.storefront_outlined, color: Color(0xFFB45309), group: ModuleGroup.square, builder: () => const MezatScreen()),
  ModuleDef(id: 'swap', title: 'Becayiş (Nakil)', subtitle: 'Yurtlar arası yer değişimi', icon: Icons.swap_horiz_rounded, color: _violet, group: ModuleGroup.square, builder: () => const SwapScreen()),
  ModuleDef(id: 'second_hand', title: 'İkinci El & Eşya Devri', subtitle: 'Sat, devret, bul', icon: Icons.sell_outlined, color: const Color(0xFFDB2777), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.secondHand)),
  ModuleDef(id: 'ride', title: 'Yol Arkadaşı', subtitle: 'Taksi ücretini böl', icon: Icons.local_taxi_outlined, color: const Color(0xFFCA8A04), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.ride)),
  ModuleDef(id: 'group_order', title: 'Ortak Sipariş', subtitle: 'Teslimat ücretini paylaş', icon: Icons.shopping_bag_outlined, color: const Color(0xFFEA580C), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.groupOrder)),
  ModuleDef(id: 'borrow', title: 'Ödünç & Acil İhtiyaç', subtitle: '24 saatlik yardımlaşma', icon: Icons.handshake_outlined, color: const Color(0xFF0D9488), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.borrow)),
  ModuleDef(id: 'cargo', title: 'Kargo Yardımlaşma', subtitle: 'Kargonu teslim aldır', icon: Icons.inventory_2_outlined, color: const Color(0xFF4F46E5), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.cargo)),
  ModuleDef(id: 'laundry', title: 'Çamaşırhane Takibi', subtitle: 'Canlı makine durumu', icon: Icons.local_laundry_service_outlined, color: const Color(0xFF0284C7), group: ModuleGroup.square, builder: () => const LaundryScreen()),
  ModuleDef(id: 'game', title: 'Oyun & Spor', subtitle: '4. aranıyor!', icon: Icons.sports_soccer_outlined, color: const Color(0xFF16A34A), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.game)),
  ModuleDef(id: 'skill', title: 'Yurt İçi Yetenek & Destek', subtitle: 'Tıraş, format, ders desteği', icon: Icons.volunteer_activism_outlined, color: const Color(0xFF9333EA), group: ModuleGroup.square, builder: () => const PostsScreen(kind: PostKind.skill)),
  ModuleDef(id: 'places', title: 'Malatya Mekan Önerileri', subtitle: 'Öğrenci gözüyle mekanlar', icon: Icons.place_outlined, color: const Color(0xFFE11D48), group: ModuleGroup.square, builder: () => const PlacesScreen()),

  // ---- Kişisel
  ModuleDef(id: 'leave', title: 'İzin Sayacı & Notlarım', subtitle: 'Kişisel takip aracı', icon: Icons.event_available_outlined, color: const Color(0xFF475569), group: ModuleGroup.personal, builder: () => const LeaveScreen()),
];

ModuleDef? moduleById(String id) {
  for (final m in allModules) {
    if (m.id == id) return m;
  }
  return null;
}
