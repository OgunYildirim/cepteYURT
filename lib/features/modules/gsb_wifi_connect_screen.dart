import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';

/// Ana Sayfa için **Otomatik GSB Wi-Fi Bağlantı** kart widget’ı.
/// Dokunulduğunda resmi `https://wifi.gsb.gov.tr/` giriş ekranını mobil veriye
/// takılmadan açar; ilk girişte bilgiler yalnızca cihaz içinde şifreli saklanır.
class GsbWifiConnectCard extends StatelessWidget {
  const GsbWifiConnectCard({super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          color: const Color(0xFF0284C7).withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: const Color(0xFF0284C7).withValues(alpha: 0.28)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen())),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.wifi_tethering, color: Color(0xFF0284C7)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(
                        child: Text(
                          'Otomatik GSB Wi-Fi',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                      ),
                      SizedBox(width: 6),
                      Pill('Hızlı Bağlan', color: Color(0xFF0284C7)),
                    ]),
                    SizedBox(height: 3),
                    Text(
                      'Giriş ekranını beklemeden wifi.gsb.gov.tr’ye tek tıkla bağlan.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF0284C7)),
              ]),
            ),
          ),
        ),
      );
}

/// Otomatik GSB Wi-Fi Bağlantı Ekranı.
/// - İlk girişte T.C. Kimlik No ve GSB Wi-Fi şifresi istenir; bilgiler yalnızca cihazda
///   **Android KeyStore (`AES/GCM`)** ile şifrelenerek saklanır, hiçbir sunucuya gönderilmez.
/// - Sonraki girişlerde tek dokunuşla resmi `https://wifi.gsb.gov.tr/` portalı açılır.
class GsbWifiConnectScreen extends StatefulWidget {
  const GsbWifiConnectScreen({super.key, this.initialHasCreds});

  /// Testlerde başlangıç durumunu kontrol etmek için opsiyonel bayrak.
  final bool? initialHasCreds;

  @override
  State<GsbWifiConnectScreen> createState() => _GsbWifiConnectScreenState();
}

class _GsbWifiConnectScreenState extends State<GsbWifiConnectScreen> {
  static const List<String> _tickerMessages = [
    'GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin...',
    'Yetkilendirme sayfası hazırlanıyor (wifi.gsb.gov.tr)...',
    'Yalnızca ilk girişte bilgileriniz istenir; verileriniz tarafımızca görülmez.',
    'Sayfa açılmazsa mobil veriyi geçici olarak kapatıp tekrar deneyin.',
  ];

  final _tc = TextEditingController();
  final _pwd = TextEditingController();
  bool _hasCreds = false;
  bool _loadingCreds = true;
  bool _obscure = true;
  bool _connecting = false;
  int _tickerIndex = 0;
  Timer? _tickerTimer;

  @override
  void initState() {
    super.initState();
    _loadState();
    _tickerTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() => _tickerIndex = (_tickerIndex + 1) % _tickerMessages.length);
    });
  }

  @override
  void dispose() {
    _tickerTimer?.cancel();
    _tc.dispose();
    _pwd.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    if (widget.initialHasCreds != null) {
      setState(() {
        _hasCreds = widget.initialHasCreds!;
        _loadingCreds = false;
      });
      return;
    }
    final exists = await GsbWifiService.hasPortalCreds();
    if (mounted) {
      setState(() {
        _hasCreds = exists;
        _loadingCreds = false;
      });
    }
  }

  Future<void> _openBrowserFallback() async {
    try {
      final ok = await launchUrl(Uri.parse(gsbPortalUrl), mode: LaunchMode.externalApplication);
      if (!ok && mounted) toast(context, 'wifi.gsb.gov.tr açılamadı.', error: true);
    } catch (_) {
      if (mounted) toast(context, 'wifi.gsb.gov.tr açılamadı.', error: true);
    }
  }

  Future<void> _saveAndConnect() async {
    final tcClean = _tc.text.replaceAll(RegExp(r'[^0-9]'), '');
    final pwd = _pwd.text;
    if (!GsbWifiService.isValidTcKimlikNo(tcClean)) {
      return toast(context, 'Lütfen 11 haneli geçerli T.C. Kimlik Numaranızı girin.', error: true);
    }
    if (pwd.isEmpty) {
      return toast(context, 'GSB Wi-Fi şifrenizi girin.', error: true);
    }

    setState(() => _connecting = true);
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final saved = await GsbWifiService.savePortalCreds(tc: tcClean, password: pwd);
        if (!saved) {
          if (mounted) toast(context, 'Bilgiler cihaz kasasına kaydedilemedi.', error: true);
          return;
        }
        _tc.clear();
        _pwd.clear();
        if (mounted) {
          setState(() => _hasCreds = true);
          toast(context, 'GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin...');
        }
        await GsbWifiService.openGsbPortal(autoFill: true);
      } else {
        await _openBrowserFallback();
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _quickReconnect() async {
    setState(() => _connecting = true);
    try {
      toast(context, 'GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin...');
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final opened = await GsbWifiService.openGsbPortal(autoFill: true);
        if (!opened) await _openBrowserFallback();
      } else {
        await _openBrowserFallback();
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final msg = _tickerMessages[_tickerIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Otomatik GSB Wi-Fi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          Text('Hızlı giriş • wifi.gsb.gov.tr', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Wi-Fi Ayarları',
            icon: const Icon(Icons.wifi_find),
            onPressed: GsbWifiService.openWifiSettings,
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Akan bilgilendirici durum şeridi
        Card(
          color: const Color(0xFF0284C7).withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: Color(0xFF0284C7)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(
                    _connecting ? 'GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin...' : msg,
                    key: ValueKey(_connecting ? 'conn' : _tickerIndex),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0C4A6E), height: 1.3),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // Gizlilik ve ilk giriş açıklaması
        Card(
          color: AppColors.success.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: AppColors.success.withValues(alpha: 0.25)),
          ),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.verified_user_outlined, color: AppColors.success, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Gizlilik Garantisi: T.C. Kimlik Numaranız ve GSB Wi-Fi şifreniz bizim tarafımızdan görülmez ve hiçbir sunucuya gönderilmez. '
                  'Yalnızca cihazınızda Android KeyStore ile şifrelenerek saklanır. Sadece ilk girişte istenir; sonrasında tek dokunuşla bağlanabilirsiniz.',
                  style: TextStyle(fontSize: 12.5, height: 1.38, color: Colors.black87),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        if (_loadingCreds)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else if (_hasCreds) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Row(children: [
                  Icon(Icons.lock_clock_outlined, color: AppColors.primary),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Giriş bilgileriniz cihazınızda şifreli kayıtlı',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                const Text(
                  'Tekrar T.C. ve şifre yazmadan resmi GSB Wi-Fi ekranını açıp otomatik doldurabilirsiniz.',
                  style: TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
                  onPressed: _connecting ? null : _quickReconnect,
                  icon: const Icon(Icons.bolt),
                  label: const Text('GSB Wi-Fi’ye Otomatik Bağlan'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () async {
                    if (!await confirm(context, 'Cihazda şifreli saklanan GSB Wi-Fi bilgileri silinsin mi?', ok: 'Sil')) return;
                    await GsbWifiService.clearPortalCreds();
                    if (mounted) {
                      setState(() => _hasCreds = false);
                      if (context.mounted) toast(context, 'Kayıtlı bilgiler cihazdan silindi.');
                    }
                  },
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Kayıtlı Bilgileri Sil'),
                ),
              ]),
            ),
          ),
        ] else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('İlk Bağlantı Bilgileri', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 4),
                const Text(
                  'Yalnızca ilk girişte doldurulur; sonraki bağlantılarda buradan otomatik açılır.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _tc,
                  keyboardType: TextInputType.number,
                  maxLength: 11,
                  decoration: const InputDecoration(
                    labelText: 'T.C. Kimlik Numarası',
                    hintText: '11 haneli T.C. Kimlik No',
                    prefixIcon: Icon(Icons.badge_outlined),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _pwd,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'GSB Wi-Fi Şifresi',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0284C7)),
                  onPressed: _connecting ? null : _saveAndConnect,
                  icon: const Icon(Icons.wifi),
                  label: const Text('Şifrele ve GSB Wi-Fi’ye Bağlan'),
                ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: _openBrowserFallback,
            icon: const Icon(Icons.open_in_new, size: 17),
            label: const Text('wifi.gsb.gov.tr Aç'),
          ),
          OutlinedButton.icon(
            onPressed: GsbWifiService.openWifiSettings,
            icon: const Icon(Icons.settings_outlined, size: 17),
            label: const Text('Wi-Fi Ayarları'),
          ),
        ]),
        const SizedBox(height: 12),
        const Text(
          'İpucu: Giriş sayfası uzun sürerse mobil veriyi geçici olarak kapatıp "Otomatik Bağlan" butonuna dokunabilirsiniz. '
          'Portal CAPTCHA sorarsa doğrulamayı ekrandan kendiniz tamamlamanız gerekir.',
          style: TextStyle(fontSize: 11.5, color: Colors.black54, height: 1.4),
        ),
      ]),
    );
  }
}
