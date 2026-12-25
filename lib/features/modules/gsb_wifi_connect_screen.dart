import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';
import '../auth/auth_motion.dart';

/// Ana Sayfa ve Hizmetler için **Otomatik GSB Wi-Fi Bağlantı** kart widget’ı.
class GsbWifiConnectCard extends StatelessWidget {
  const GsbWifiConnectCard({super.key});

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AuraCard(
        tint: Theme.of(context).colorScheme.primary,
        variant: 0,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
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
    );
  }
}

/// Otomatik GSB Wi-Fi Bağlantı Ekranı (tarayıcısız / sessiz uygulama içi bağlantı).
/// - Kullanıcıyı asla tarayıcıya veya ham portal sayfasına yönlendirmez.
/// - Kullanıcı bağlan düğmesine bastığında arka planda bağlantı kurulurken uygulama ikonu döner;
///   bağlantı sağlandığında onay mesajı ve algılanan yurt adı gösterilir.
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

class _GsbWifiConnectScreenState extends State<GsbWifiConnectScreen>
    with SingleTickerProviderStateMixin {
  final _tc = TextEditingController();
  final _pwd = TextEditingController();
  late final AnimationController _spinController;
  bool _hasCreds = false;
  bool _loadingCreds = true;
  bool _obscure = true;
  bool _connecting = false;
  bool _connected = false;
  String? _detectedDorm;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _connected = widget.initialConnected ?? false;
    _detectedDorm = widget.initialDetectedDorm;
    _loadState();
  }

  void _setConnecting(bool value) {
    if (value) {
      if (!_spinController.isAnimating) {
        _spinController.repeat();
      }
    } else {
      _spinController
        ..stop()
        ..reset();
    }
    _connecting = value;
  }

  @override
  void dispose() {
    _spinController.dispose();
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
      _setConnecting(true);
      _connected = false;
      _errorMessage = null;
    });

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
      if (mounted) setState(() => _setConnecting(false));
    }
  }

  Future<void> _quickReconnect() async {
    setState(() {
      _setConnecting(true);
      _connected = false;
      _errorMessage = null;
    });
    try {
      final res = await GsbWifiService.connectPortalSilent();
      if (!mounted) return;
      if (res.connected) {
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
      if (mounted) setState(() => _setConnecting(false));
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
                : _hasCreds
                    ? 'Otomatik bağlantı hazır. Tek dokunuşla bağlanabilirsin.'
                    : 'İlk bağlantı için T.C. Kimlik Numaran ve GSB Wi-Fi şifreni gir.';

    return Scaffold(
      body: Stack(children: [
        Column(children: [
          AuraModuleHeader(
            title: 'Otomatik GSB Wi-Fi',
            subtitle: 'Uygulama içi hızlı bağlantı',
            style: AuraStyle.diagonalGlow,
            seedColor: Theme.of(context).colorScheme.primary,
            actions: [
              IconButton(
                tooltip: 'Wi-Fi Ayarları',
                icon: const Icon(Icons.wifi_find_rounded, color: Colors.white),
                onPressed: GsbWifiService.openWifiSettings,
              ),
            ],
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.all(16), children: [
          // Sabit durum şeridi — yalnızca bağlandı / hata / bağlanıyor durumunu gösterir
          AuraCard(
            tint: statusAccent,
            variant: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (_connected)
                    Icon(Icons.check_circle_rounded, color: statusAccent, size: 22)
                  else if (_errorMessage != null)
                    Icon(Icons.info_outline_rounded, color: statusAccent, size: 22)
                  else if (_connecting)
                    RotationTransition(
                      turns: _spinController,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 24,
                          height: 24,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(Icons.wifi_rounded, color: statusAccent, size: 22),
                        ),
                      ),
                    )
                  else
                    Icon(Icons.wifi_tethering_rounded, color: statusAccent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      bannerMessage,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.3,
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
        AuraCard(
          tint: privacyAccent,
          variant: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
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
          AuraCard(
            tint: scheme.primary,
            variant: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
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
                MotionPrimaryButton(
                  state: _connecting ? SubmitButtonState.busy : SubmitButtonState.idle,
                  onPressed: _connecting ? null : _quickReconnect,
                  label: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(_connected ? Icons.refresh_rounded : Icons.bolt_rounded),
                    const SizedBox(width: 8),
                    Text(_connected ? 'Bağlantıyı Yenile' : 'GSB Wi-Fi’ye Otomatik Bağlan'),
                  ]),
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
          AuraCard(
            tint: scheme.primary,
            variant: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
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
                MotionPrimaryButton(
                  state: _connecting ? SubmitButtonState.busy : SubmitButtonState.idle,
                  onPressed: _connecting ? null : _saveAndConnect,
                  label: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.wifi_rounded),
                    SizedBox(width: 8),
                    Text('Şifrele ve GSB Wi-Fi’ye Bağlan'),
                  ]),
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
        ),
      ]),
        if (_connecting)
          Positioned.fill(
            child: AbsorbPointer(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.42),
                child: Center(
                  child: Material(
                    color: scheme.surface,
                    elevation: 10,
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        RotationTransition(
                          turns: _spinController,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset(
                              'assets/images/logo.png',
                              width: 62,
                              height: 62,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(Icons.wifi_rounded, color: scheme.primary, size: 52),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'GSB Wi-Fi’ye Bağlanılıyor',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lütfen bekleyin...',
                          style: TextStyle(fontSize: 12.5, color: muted),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
