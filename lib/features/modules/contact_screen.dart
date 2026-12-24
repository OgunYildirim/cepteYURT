import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';

const _kContactStorageKey = 'contact_requests_v1';
const _kSupportEmail = 'destek@cepteyurt.com';

class ContactRequest {
  const ContactRequest({
    required this.id,
    required this.userId,
    required this.userName,
    required this.dormName,
    required this.channel,
    required this.subject,
    required this.message,
    required this.contactInfo,
    required this.status,
    required this.createdAtIso,
    this.adminReply = '',
  });

  final String id;
  final String userId;
  final String userName;
  final String dormName;
  final String channel; // form | email
  final String subject;
  final String message;
  final String contactInfo;
  final String status; // open | resolved
  final String createdAtIso;
  final String adminReply;

  bool get isResolved => status == 'resolved';

  ContactRequest copyWith({String? status, String? adminReply}) => ContactRequest(
        id: id,
        userId: userId,
        userName: userName,
        dormName: dormName,
        channel: channel,
        subject: subject,
        message: message,
        contactInfo: contactInfo,
        status: status ?? this.status,
        createdAtIso: createdAtIso,
        adminReply: adminReply ?? this.adminReply,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'user_name': userName,
        'dorm_name': dormName,
        'channel': channel,
        'subject': subject,
        'message': message,
        'contact_info': contactInfo,
        'status': status,
        'created_at': createdAtIso,
        if (adminReply.isNotEmpty) 'admin_reply': adminReply,
      };

  factory ContactRequest.fromJson(Map<String, dynamic> m) => ContactRequest(
        id: m['id'] as String,
        userId: (m['user_id'] as String?) ?? '',
        userName: (m['user_name'] as String?) ?? 'Öğrenci',
        dormName: (m['dorm_name'] as String?) ?? '',
        channel: (m['channel'] as String?) ?? 'form',
        subject: (m['subject'] as String?) ?? 'Genel',
        message: (m['message'] as String?) ?? '',
        contactInfo: (m['contact_info'] as String?) ?? '',
        status: (m['status'] as String?) ?? 'open',
        createdAtIso: (m['created_at'] as String?) ?? DateTime.now().toIso8601String(),
        adminReply: (m['admin_reply'] as String?) ?? '',
      );
}

class ContactRequestsNotifier extends Notifier<List<ContactRequest>> {
  SupabaseClient? get _supa => AppConfig.isConfigured ? Supabase.instance.client : null;

  @override
  List<ContactRequest> build() {
    _load();
    return const [];
  }

  Future<void> _load() async {
    var items = <ContactRequest>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kContactStorageKey);
      if (raw != null && raw.isNotEmpty) {
        items = (jsonDecode(raw) as List)
            .cast<Map<String, dynamic>>()
            .map(ContactRequest.fromJson)
            .toList();
      }
    } catch (_) {}

    final c = _supa;
    if (c != null) {
      try {
        final rows = await c.from('contact_requests').select().order('created_at', ascending: false);
        items = [for (final r in rows) ContactRequest.fromJson(r)];
      } catch (_) {}
    }
    state = items;
  }

  Future<void> _persistLocal(List<ContactRequest> list) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kContactStorageKey, jsonEncode([for (final r in list) r.toJson()]));
    } catch (_) {}
  }

  Future<void> submit({
    required String userId,
    required String userName,
    required String dormName,
    required String channel,
    required String subject,
    required String message,
    String contactInfo = '',
  }) async {
    final req = ContactRequest(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      userId: userId,
      userName: userName.trim().isEmpty ? 'Öğrenci' : userName.trim(),
      dormName: dormName,
      channel: channel,
      subject: subject,
      message: message.trim(),
      contactInfo: contactInfo.trim(),
      status: 'open',
      createdAtIso: DateTime.now().toIso8601String(),
    );
    final next = [req, ...state];
    state = next;
    await _persistLocal(next);

    final c = _supa;
    if (c != null) {
      try {
        await c.from('contact_requests').insert(req.toJson());
      } catch (_) {}
    }
  }

  Future<void> resolve(String id, {String? reply}) async {
    final cleanReply = (reply ?? '').trim();
    final next = [
      for (final r in state)
        if (r.id == id) r.copyWith(status: 'resolved', adminReply: cleanReply) else r,
    ];
    state = next;
    await _persistLocal(next);
    final c = _supa;
    if (c != null) {
      try {
        await c.from('contact_requests').update({'status': 'resolved'}).eq('id', id);
      } catch (_) {}
    }
  }
}

final contactRequestsProvider = NotifierProvider<ContactRequestsNotifier, List<ContactRequest>>(
  ContactRequestsNotifier.new,
);

/// Öğrenci İletişim & Destek Ekranı — Form veya E-posta seçimi doğrudan Admin "Gelen Talepler" paneline düşer.
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  static const _subjects = ['Öneri & Görüş', 'Teknik Sorun', 'İş Birliği / Sponsorluk', 'Diğer'];
  String _channel = 'form'; // form | email
  String _subject = _subjects.first;
  final _msgCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    _contactCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final msg = _msgCtrl.text.trim();
    if (msg.length < 5) {
      toast(context, 'Lütfen en az 5 karakterlik mesaj yaz.', error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final me = ref.read(meProvider);
      final dorm = ref.read(dormMapProvider)[me.dormitoryId];
      await ref.read(contactRequestsProvider.notifier).submit(
            userId: me.id,
            userName: me.fullName ?? me.email,
            dormName: dorm?.name ?? '',
            channel: _channel,
            subject: _subject,
            message: msg,
            contactInfo: _contactCtrl.text.trim().isEmpty ? me.email : _contactCtrl.text.trim(),
          );
      if (_channel == 'email') {
        final uri = Uri(
          scheme: 'mailto',
          path: _kSupportEmail,
          queryParameters: {
            'subject': '[cepteYURT] $_subject',
            'body': msg,
          },
        );
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      if (!mounted) return;
      _msgCtrl.clear();
      _contactCtrl.clear();
      toast(context, 'Talebin yönetici paneline iletildi!');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final muted = mutedTextColor(context);

    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: 'İletişim & Destek',
          style: AuraStyle.centerArch,
          seedColor: seedColor,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AuraCard(
                tint: AppColors.primary,
                variant: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('İletişim Yöntemi Seç', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      'Form üzerinden gönderebilir veya e-posta seçeneğiyle doğrudan destek adresimize ulaşabilirsin. Her iki seçim de yönetici taleplerine düşer.',
                      style: TextStyle(fontSize: 12, color: muted, height: 1.35),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'form', icon: Icon(Icons.edit_note_rounded, size: 18), label: Text('İletişim Formu')),
                        ButtonSegment(value: 'email', icon: Icon(Icons.mail_outline_rounded, size: 18), label: Text('E-posta Gönder')),
                      ],
                      selected: {_channel},
                      onSelectionChanged: (s) => setState(() => _channel = s.first),
                    ),
                    if (_channel == 'email') ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.info.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
                        ),
                        child: Row(children: [
                          const Icon(Icons.alternate_email_rounded, color: AppColors.info, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(_kSupportEmail, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                          TextButton(
                            onPressed: () {
                              Clipboard.setData(const ClipboardData(text: _kSupportEmail));
                              toast(context, 'E-posta adresi kopyalandı.');
                            },
                            child: const Text('Kopyala'),
                          ),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _subject,
                      decoration: const InputDecoration(labelText: 'Konu'),
                      items: [for (final s in _subjects) DropdownMenuItem(value: s, child: Text(s))],
                      onChanged: (v) => setState(() => _subject = v ?? _subject),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _contactCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Geri Dönüş E-postası / Telefon (opsiyonel)',
                        hintText: 'Boş bırakırsan hesap e-postan kullanılır',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _msgCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Mesajın',
                        hintText: 'Görüşünü, önerini veya yaşadığın sorunu yaz…',
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _busy ? null : _send,
                      icon: Icon(_channel == 'email' ? Icons.mail_rounded : Icons.send_rounded),
                      label: Text(_busy ? 'Gönderiliyor...' : (_channel == 'email' ? 'E-posta ile Gönder & Kaydet' : 'Formu Gönder')),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}
