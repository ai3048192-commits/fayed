import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../domain/validators.dart';
import '../../state/app_config.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';

/// Sign in (or sign up) with the mobile number and an SMS code — no password.
/// The router moves on by itself once the session starts.
class PhoneLoginScreen extends ConsumerStatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  ConsumerState<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends ConsumerState<PhoneLoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _e164;
  bool _busy = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    final l = context.l10n;
    final e164 = _e164 ?? Validators.egyptianMobileE164(_phone.text);
    if (e164 == null) return showToast(context, l.otpPhoneInvalid, error: true);
    setState(() => _busy = true);
    try {
      await ref.read(authRepoProvider).sendLoginOtp(e164, allowSignup: ref.read(appConfigProvider).registrationEnabled);
      if (!mounted) return;
      setState(() => _e164 = e164);
      _startCooldown();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final e164 = _e164;
    if (e164 == null || _code.text.trim().length != 6 || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(authRepoProvider).verifyLoginOtp(e164, _code.text);
      // The router redirects to onboarding / home when the session arrives.
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sent = _e164 != null;
    return Scaffold(
      appBar: AppBar(title: Text(l.phoneLoginTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            const Center(child: IconTile(icon: AppIcons.phone, size: 72)),
            const SizedBox(height: Space.x5),
            Text(l.phoneLoginSubtitle,
                style: context.text.bodyLarge?.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
            const SizedBox(height: Space.x6),
            AnimatedSwitcher(
              duration: Motion.of(context, Motion.base),
              child: !sent
                  ? Column(key: const ValueKey('phone'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      AppTextField(
                        label: l.otpPhone,
                        hint: l.otpPhoneHint,
                        controller: _phone,
                        icon: AppIcons.phone,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _send(),
                      ),
                      const SizedBox(height: Space.x5),
                      PrimaryButton(label: l.otpSend, loading: _busy, onPressed: _send),
                    ])
                  : Column(key: const ValueKey('code'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(l.otpSentTo(_e164!), style: context.text.bodyMedium, textAlign: TextAlign.center),
                      const SizedBox(height: Space.x4),
                      AppTextField(
                        label: l.otpCode,
                        controller: _code,
                        icon: AppIcons.lock,
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        maxLength: 6,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        textInputAction: TextInputAction.done,
                        onChanged: (v) {
                          setState(() {});
                          if (v.length == 6) _verify();
                        },
                      ),
                      const SizedBox(height: Space.x5),
                      PrimaryButton(label: l.authLogin, loading: _busy, onPressed: _code.text.length == 6 ? _verify : null),
                      const SizedBox(height: Space.x2),
                      TextButton(
                        onPressed: _cooldown > 0 || _busy ? null : _send,
                        child: Text(_cooldown > 0 ? l.otpResendIn(_cooldown) : l.otpResend),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _e164 = null;
                                  _code.clear();
                                }),
                        child: Text(l.phoneLoginChangeNumber),
                      ),
                    ]),
            ),
            const SizedBox(height: Space.section),
            InfoBanner(text: l.phoneLoginNote, tone: Tone.neutral, icon: AppIcons.shieldCheck),
            const SizedBox(height: Space.x2),
            TextButton(onPressed: () => context.pop(), child: Text(l.phoneLoginUseEmail)),
          ],
        ),
      ),
    );
  }
}
