import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/validators.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';

/// Links an OTP-verified phone number to the signed-in account. Returns
/// `true` via `context.pop` once verified.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _verificationId;
  String _e164 = '';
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
    final e164 = Validators.egyptianMobileE164(_phone.text);
    if (e164 == null) {
      showToast(context, l.otpPhoneInvalid, error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      final id = await ref.read(authRepoProvider).sendOtp(e164);
      if (!mounted) return;
      if (id == 'auto') {
        _done();
        return;
      }
      setState(() {
        _verificationId = id;
        _e164 = e164;
      });
      _startCooldown();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_code.text.trim().length != 6) return;
    setState(() => _busy = true);
    try {
      await ref.read(authRepoProvider).confirmOtp(_verificationId ?? '', _code.text);
      if (mounted) _done();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _done() {
    showToast(context, context.l10n.otpVerified);
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sent = _verificationId != null;
    return Scaffold(
      appBar: AppBar(title: Text(l.otpTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(Space.screen),
          children: [
            const Center(child: IconTile(icon: AppIcons.phone, size: 72)),
            const SizedBox(height: Space.x5),
            Text(l.otpSubtitle,
                style: context.text.bodyLarge?.copyWith(color: context.colors.textSecondary),
                textAlign: TextAlign.center),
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
                      Text(l.otpSentTo(_e164), style: context.text.bodyMedium, textAlign: TextAlign.center),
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
                      PrimaryButton(
                        label: l.otpVerify,
                        loading: _busy,
                        onPressed: _code.text.length == 6 ? _verify : null,
                      ),
                      const SizedBox(height: Space.x2),
                      TextButton(
                        onPressed: _cooldown > 0 || _busy ? null : _send,
                        child: Text(_cooldown > 0 ? l.otpResendIn(_cooldown) : l.otpResend),
                      ),
                    ]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ensures the user has a verified phone before a sensitive action.
/// Returns the E.164 number, or null if the user backed out.
Future<String?> ensureVerifiedPhone(BuildContext context, WidgetRef ref) async {
  final existing = ref.read(verifiedPhoneProvider);
  if (existing != null) return existing;
  final l = context.l10n;
  final go = await confirmDialog(context, title: l.otpRequiredTitle, body: l.otpRequiredBody, confirmLabel: l.profileVerifyPhone);
  if (!go || !context.mounted) return null;
  final ok = await context.push<bool>('/otp');
  if (ok != true) return null;
  return verifiedPhoneOf(ref.read(authRepoProvider).currentUser);
}
