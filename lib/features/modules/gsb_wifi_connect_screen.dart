import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';

/// Ana Sayfa ve Hizmetler için **Otomatik GSB Wi-Fi Bağlantı** kart widget’ı.
class GsbWifiConnectCard extends StatelessWidget {
  const GsbWifiConnectCard({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen())),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.wifi_tethering_rounded, color: AppColors.info),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Row(children: [
                    Flexible(
                      child: Text(
                        'Otomatik GSB Wi-Fi',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ),
                    SizedBox(width: 6),
                    Pill('Hızlı Bağlan', color: AppColors.info),
                  ]),
                  const SizedBox(height: 3),
                  Text(
                    'Tarayıcıya yönlendirmeden uygulama içinden tek tıkla bağlan.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: muted),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Otomatik GSB Wi-Fi Bağlantı Ekranı (tarayıcısız / sessiz uygulama içi bağlantı).
/// - Kullanıcıyı asla tarayıcıya veya ham portal sayfasına yönlendirmez.
/// - Üstteki canlı akış mesajı bağlantı sağlandığında **tek bir onay mesajına** dönüşür
///   ve algılanan yurt adını gösterir.
/// - Açık ve koyu temada yüksek kontrastlı, okunaklı renkler kullanır.
class GsbWifiConnectScreen extends StatefulWidget {
  const GsbWifiConnectScreen({
    super.key,
    this.initialHasCreds,
    this.initialConnected,
    this.initialDetectedDorm,
  });

  /// Testlerde başlangıç durumunu belirlemek için opsiyonel bayraklar.
  final bool? initialHasCreds;
  final bool? initialConnected;
  final String? initialDetectedDorm;

  @override
  State<GsbWifiConnectScreen> createState() => _GsbWifiConnectScreenState();
}

class _GsbWifiConnectScreenState extends State<GsbWifiConnectScreen> {
  static const List<String> _tickerMessages = [
    'GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin...',
    'Kimlik doğrulama işlemi uygulama içinde güvenle hazırlanıyor...',
    'Yalnızca ilk girişte bilgileriniz istenir; verileriniz tarafımızca görülmez.',
    'Bağlantı kurulduğunda yurt bilginiz otomatik olarak alınacaktır.',
  ];

  final _tc = TextEditingController();
  final _pwd = TextEditingController();
  bool _hasCreds = false;
  bool _loadingCreds = true;
  bool _obscure = true;
  bool _connecting = false;
  bool _connected = false;
  String? _detectedDorm;
  String? _errorMessage;
  int _tickerIndex = 0;
  Timer? _tickerTimer;

  @override
  void initState() {
    super.initState();
    _connected = widget.initialConnected ?? false;
    _detectedDorm = widget.initialDetectedDorm;
    _loadState();
    if (!_connected) {
      _startTicker();
    }
  }

  void _startTicker() {
    _tickerTimer?.cancel();
    _tickerTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted && !_connected && _errorMessage == null) {
        setState(() => _tickerIndex = (_tickerIndex + 1) % _tickerMessages.length);
      }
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
      if (widget.initialConnected == null) {
        await _checkExistingConnection();
      }
      return;
    }
    final exists = await GsbWifiService.hasPortalCreds();
    if (!mounted) return;
    setState(() {
      _hasCreds = exists;
      _loadingCreds = false;
    });
    if (widget.initialConnected == null) {
      await _checkExistingConnection();
    }
  }

  Future<void> _checkExistingConnection() async {
    try {
      final dorm = await GsbWifiService.checkLivePortalDorm();
      if (!mounted || dorm == null || dorm.isEmpty) return;
      _tickerTimer?.cancel();
      setState(() {
        _connected = true;
        _detectedDorm = dorm;
        _errorMessage = null;
      });
    } catch (_) {}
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

    setState(() {
      _connecting = true;
      _connected = false;
      _errorMessage = null;
    });
    _startTicker();

    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        final saved = await GsbWifiService.savePortalCreds(tc: tcClean, password: pwd);
        if (!saved) {
          if (mounted) {
            setState(() => _errorMessage = 'Bilgiler cihaz kasasına kaydedilemedi.');
          }
          return;
        }
        if (mounted) setState(() => _hasCreds = true);
      }

      final res = await GsbWifiService.connectPortalSilent(tc: tcClean, password: pwd);
      _tc.clear();
      _pwd.clear();
      if (!mounted) return;

      if (res.connected) {
        _tickerTimer?.cancel();
        setState(() {
          _connected = true;
          _detectedDorm = res.dormName ?? _detectedDorm;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _connected = false;
          _errorMessage = res.message;
        });
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _quickReconnect() async {
    setState(() {
      _connecting = true;
      _connected = false;
      _errorMessage = null;
    });
    _startTicker();
    try {
      final res = await GsbWifiService.connectPortalSilent();
      if (!mounted) return;
      if (res.connected) {
        _tickerTimer?.cancel();
        setState(() {
          _connected = true;
          _detectedDorm = res.dormName ?? _detectedDorm;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _connected = false;
          _errorMessage = res.message;
        });
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = mutedTextColor(context);

    final statusAccent = _connected
        ? (isDark ? const Color(0xFF5FC29A) : AppColors.success)
        : _errorMessage != null
            ? (isDark ? const Color(0xFFE08585) : AppColors.danger)
            : (isDark ? const Color(0xFF7CB6D9) : AppColors.info);

    final privacyAccent = isDark ? const Color(0xFF5FC29A) : AppColors.success;

    final bannerMessage = _connected
        ? 'GSB Wi-Fi bağlantısı sağlandı'
        : _errorMessage != null
            ? _errorMessage!
            : _connecting
                ? 'GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin...'
                : _tickerMessages[_tickerIndex];

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Otomatik GSB Wi-Fi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17.5)),
          Text(
            'Uygulama içi hızlı bağlantı',
            style: TextStyle(fontSize: 11, color: muted, fontWeight: FontWeight.w400),
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'Wi-Fi Ayarları',
            icon: const Icon(Icons.wifi_find_rounded),
            onPressed: GsbWifiService.openWifiSettings,
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Canlı akış şeridi — bağlantı sağlandığında tek onay mesajına döner
        Card(
          color: statusAccent.withValues(alpha: isDark ? 0.16 : 0.08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: statusAccent.withValues(alpha: isDark ? 0.42 : 0.28)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                if (_connected)
                  Icon(Icons.check_circle_rounded, color: statusAccent, size: 22)
                else if (_errorMessage != null)
                  Icon(Icons.info_outline_rounded, color: statusAccent, size: 22)
                else
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.3, color: statusAccent),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      bannerMessage,
                      key: ValueKey(_connected ? 'ok' : (_errorMessage ?? (_connecting ? 'conn' : 't-$_tickerIndex'))),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ]),
              if (_connected && _detectedDorm != null && _detectedDorm!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill('Algılanan yurt: $_detectedDorm', color: statusAccent, icon: Icons.apartment_rounded),
                ]),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // Gizlilik ve ilk giriş açıklaması (açık/koyu tema okunaklı)
        Card(
          color: privacyAccent.withValues(alpha: isDark ? 0.12 : 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: privacyAccent.withValues(alpha: isDark ? 0.35 : 0.24)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.verified_user_outlined, color: privacyAccent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Gizlilik Garantisi: T.C. Kimlik Numaranız ve GSB Wi-Fi şifreniz bizim tarafımızdan görülmez ve hiçbir sunucuya gönderilmez. '
                  'Yalnızca cihazınızda Android KeyStore ile şifrelenerek saklanır. Sadece ilk girişte istenir; sonrasında tek dokunuşla sessizce bağlanabilirsiniz.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: scheme.onSurface),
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
                Row(children: [
                  Icon(Icons.lock_clock_outlined, color: scheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Giriş bilgileriniz cihazınızda şifreli kayıtlı',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: scheme.onSurface),
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(
                  'Tarayıcı açılmadan uygulama içinden GSB Wi-Fi bağlantısını yenileyebilirsiniz.',
                  style: TextStyle(fontSize: 12.5, color: muted),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _connecting ? null : _quickReconnect,
                  icon: Icon(_connected ? Icons.refresh_rounded : Icons.bolt_rounded),
                  label: Text(_connected ? 'Bağlantıyı Yenile' : 'GSB Wi-Fi’ye Otomatik Bağlan'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: scheme.error),
                  onPressed: () async {
                    if (!await confirm(context, 'Cihazda şifreli saklanan GSB Wi-Fi bilgileri silinsin mi?', ok: 'Sil')) return;
                    await GsbWifiService.clearPortalCreds();
                    if (mounted) {
                      setState(() {
                        _hasCreds = false;
                        _connected = false;
                        _errorMessage = null;
                      });
                      _startTicker();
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
                Text('İlk Bağlantı Bilgileri', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: scheme.onSurface)),
                const SizedBox(height: 4),
                Text(
                  'Yalnızca ilk girişte doldurulur; sonraki bağlantılarda buradan otomatik bağlanır.',
                  style: TextStyle(fontSize: 12, color: muted),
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
                  onPressed: _connecting ? null : _saveAndConnect,
                  icon: const Icon(Icons.wifi_rounded),
                  label: const Text('Şifrele ve GSB Wi-Fi’ye Bağlan'),
                ),
              ]),
            ),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: GsbWifiService.openWifiSettings,
          icon: const Icon(Icons.settings_outlined, size: 17),
          label: const Text('Wi-Fi Ayarları'),
        ),
        const SizedBox(height: 10),
        Text(
          'İpucu: Giriş yanıt vermezse mobil veriyi geçici olarak kapatıp tekrar deneyebilirsiniz. '
          'Portal CAPTCHA isterse güvenlik nedeniyle işlem otomatik olarak durdurulur.',
          style: TextStyle(fontSize: 11.5, color: muted, height: 1.4),
        ),
      ]),
    );
  }
}
