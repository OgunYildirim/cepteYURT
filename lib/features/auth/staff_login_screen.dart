import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';
import 'auth_motion.dart';

/// Yurt Memuru ve Sistem Yöneticisi için öğrenciden tamamen ayrı kurumsal giriş ekranı.
/// Atanan kullanıcı adı (veya kurumsal e-posta) + şifre ile herhangi bir ağdan giriş yapılır;
/// GSB Wi-Fi veya `.edu.tr` kontrolü uygulanmaz.
class StaffLoginScreen extends ConsumerStatefulWidget {
  const StaffLoginScreen({super.key});
  @override
  ConsumerState<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends ConsumerState<StaffLoginScreen> with TickerProviderStateMixin {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _formError;

  late final AnimationController _entranceCtrl;
  late final AnimationController _idleCtrl;
  late final Animation<double> _headerCue;
  late final Animation<double> _formCue;
  late final Animation<double> _ctaCue;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _idleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 24));
    _headerCue = CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.0, 0.5, curve: Curves.easeOutQuart));
    _formCue = CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.25, 0.85, curve: Curves.easeOutCubic));
    _ctaCue = CurvedAnimation(parent: _entranceCtrl, curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic));
    _entranceCtrl.forward();
    if (!WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding')) {
      _idleCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _idleCtrl.dispose();
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final id = _identifier.text.trim();
    if (id.isEmpty) {
      setState(() => _formError = 'Kullanıcı adı veya kurumsal e-posta girin.');
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _formError = 'Şifrenizi girin.');
      return;
    }

    setState(() {
      _busy = true;
      _formError = null;
    });
    try {
      if (!AppConfig.isConfigured) {
        final role = DemoBackend.instance.signInStaffDemo(
          identifier: id,
          password: _password.text,
        );
        ref.read(demoModeProvider.notifier).enable(role);
        ref.read(demoRoleProvider.notifier).setRole(role);
        ref.invalidate(profileProvider);
        ref.invalidate(staffTicketsProvider);
        ref.invalidate(myTicketsProvider);
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        await ref.read(coreRepoProvider).staffSignIn(id, _password.text);
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (err) {
      if (mounted) setState(() => _formError = errorMessage(err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const staffSlate = Color(0xFF1E3A5F);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 174 + MediaQuery.of(context).padding.top,
            child: Stack(children: [
              Positioned.fill(
                child: SilkBackdrop(
                  seedColor: staffSlate,
                  idle: _idleCtrl,
                  turn: kAlwaysDismissedAnimation,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 8, 20, 38),
                    child: MotionReveal(
                      presence: _headerCue,
                      from: const Offset(0, 0.2),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          IconButton(
                            tooltip: 'Geri',
                            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Personel / Yönetici Girişi',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17),
                          ),
                        ]),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Row(children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.admin_panel_settings_outlined, color: Colors.white, size: 26),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  'cepteYURT Yönetim',
                                  style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                                ),
                                const Text(
                                  'Atanan kullanıcı adı veya kurumsal e-posta ile giriş',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white70, fontSize: 12),
                                ),
                              ]),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 36,
                child: ClipPath(
                  clipper: SilkSheetClipper(turn: kAlwaysDismissedAnimation, overhang: 20, lift: 10),
                  child: Container(color: theme.scaffoldBackgroundColor),
                ),
              ),
            ]),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  MotionReveal(
                    presence: _formCue,
                    from: const Offset(0, 0.18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TextField(
                        controller: _identifier,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        onChanged: (_) {
                          if (_formError != null) setState(() => _formError = null);
                        },
                        decoration: const InputDecoration(
                          labelText: 'Kullanıcı adı veya kurumsal e-posta',
                          hintText: 'memur.ilhanakinci veya yonetici',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _password,
                        obscureText: _obscure,
                        onChanged: (_) {
                          if (_formError != null) setState(() => _formError = null);
                        },
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Şifre',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  InlineFormNotice(message: _formError, isError: true),
                  MotionReveal(
                    presence: _ctaCue,
                    from: const Offset(0, 0.28),
                    child: MotionPrimaryButton(
                      tint: staffSlate,
                      state: _busy ? SubmitButtonState.busy : SubmitButtonState.idle,
                      onPressed: _busy ? null : _submit,
                      label: const Text('Kurumsal Giriş Yap'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Card(
                    color: Color(0x0F1E3A5F),
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.shield_outlined, size: 18, color: Color(0xFF1E3A5F)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Yönetici ve yurt memurları için GSB Wi-Fi veya .edu.tr kontrolü uygulanmaz. '
                            'Yurt memurları 3 sekmeli görev paneline, yöneticiler ise 4 sekmeli merkezi yönetim paneline yönlendirilir.',
                            style: TextStyle(fontSize: 12, height: 1.35),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
