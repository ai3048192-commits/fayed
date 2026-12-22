import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../domain/enums.dart';
import '../../domain/validators.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/brand.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';

// ------------------------------------------------------------------- login
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref.read(authRepoProvider).signIn(_email.text, _password.text);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final l = context.l10n;
    if (!Validators.isEmail(_email.text)) {
      showToast(context, l.authEmailInvalid, error: true);
      return;
    }
    try {
      await ref.read(authRepoProvider).sendPasswordReset(_email.text);
      if (mounted) showToast(context, l.authResetSent);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.screen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const BrandMark(size: 72),
                      const SizedBox(height: Space.x6),
                      Text(l.authLoginTitle, style: context.text.headlineMedium, textAlign: TextAlign.center),
                      Text(l.authLoginSubtitle,
                          style: context.text.bodyMedium?.copyWith(color: context.colors.textSecondary),
                          textAlign: TextAlign.center),
                      const SizedBox(height: Space.x8),
                      AppTextField(
                        label: l.authEmail,
                        controller: _email,
                        icon: AppIcons.mail,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.email, AutofillHints.username],
                        validator: (v) => Validators.isEmail(v ?? '') ? null : l.authEmailInvalid,
                      ),
                      const SizedBox(height: Space.x4),
                      AppTextField(
                        label: l.authPassword,
                        controller: _password,
                        icon: AppIcons.lock,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        validator: (v) => (v ?? '').isEmpty ? l.commonRequiredField : null,
                        onSubmitted: (_) => _submit(),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(onPressed: _reset, child: Text(l.authForgotPassword)),
                      ),
                      const SizedBox(height: Space.x2),
                      PrimaryButton(label: l.authLogin, loading: _busy, onPressed: _submit),
                      const SizedBox(height: Space.gap),
                      SecondaryButton(
                        label: l.phoneLoginButton,
                        icon: AppIcons.phone,
                        onPressed: _busy ? null : () => context.push('/login/phone'),
                      ),
                      const SizedBox(height: Space.x4),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(l.authNoAccount, style: context.text.bodyMedium),
                        TextButton(onPressed: () => context.push('/register'), child: Text(l.authCreateAccount)),
                      ]),
                      const SizedBox(height: Space.x2),
                      Wrap(alignment: WrapAlignment.center, children: [
                        TextButton.icon(
                          onPressed: () => context.push('/info'),
                          icon: const Icon(AppIcons.menu, size: IconSizes.m),
                          label: Text(l.infoHubTitle),
                        ),
                        TextButton(onPressed: () => context.push('/page/about_us'), child: Text(l.infoAboutUs)),
                        TextButton(onPressed: () => context.push('/guide'), child: Text(l.infoGuide)),
                        TextButton(onPressed: () => context.push('/contact'), child: Text(l.infoContact)),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- register
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _terms = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.l10n;
    if (!_form.currentState!.validate()) return;
    if (!_terms) {
      showToast(context, l.authMustAcceptTerms, error: true);
      return;
    }
    final locale = Localizations.localeOf(context).languageCode;
    setState(() => _busy = true);
    try {
      // Emails banned by the admin can never register again (the database
      // refuses them too; this only gives a clear message).
      if (await ref.read(banRepoProvider).isEmailBanned(_email.text)) {
        if (mounted) showToast(context, l.authEmailBanned, error: true);
        return;
      }
      final needsConfirmation = await ref
          .read(authRepoProvider)
          .register(_email.text, _password.text, locale: locale);
      // Signed in right away: the router continues to role selection.
      // Otherwise the user must open the confirmation email first.
      if (needsConfirmation && mounted) {
        showToast(context, l.authCheckEmail);
        context.go('/login');
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.screen),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l.authRegisterTitle, style: context.text.headlineMedium),
                      Text(l.authRegisterSubtitle,
                          style: context.text.bodyMedium?.copyWith(color: context.colors.textSecondary)),
                      const SizedBox(height: Space.x6),
                      AppTextField(
                        label: l.authEmail,
                        controller: _email,
                        icon: AppIcons.mail,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        autofillHints: const [AutofillHints.email],
                        validator: (v) => Validators.isEmail(v ?? '') ? null : l.authEmailInvalid,
                      ),
                      const SizedBox(height: Space.x4),
                      AppTextField(
                        label: l.authPassword,
                        controller: _password,
                        icon: AppIcons.lock,
                        obscure: true,
                        helper: l.authPasswordHint,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) {
                          final p = v ?? '';
                          if (Validators.passwordTooShort(p)) return l.authPasswordTooShort;
                          if (Validators.passwordCommon(p)) return l.authPasswordCommon;
                          return null;
                        },
                      ),
                      const SizedBox(height: Space.x4),
                      AppTextField(
                        label: l.authConfirmPassword,
                        controller: _confirm,
                        icon: AppIcons.lock,
                        obscure: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) => v == _password.text ? null : l.authPasswordMismatch,
                      ),
                      const SizedBox(height: Space.x3),
                      CheckboxListTile(
                        value: _terms,
                        onChanged: (v) => setState(() => _terms = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.authAcceptTerms, style: context.text.bodyMedium),
                      ),
                      Wrap(spacing: Space.x2, children: [
                        TextButton(onPressed: () => context.push('/legal/terms'), child: Text(l.legalTerms)),
                        TextButton(onPressed: () => context.push('/legal/privacy'), child: Text(l.legalPrivacy)),
                      ]),
                      const SizedBox(height: Space.x4),
                      PrimaryButton(label: l.authCreateAccount, loading: _busy, onPressed: _submit),
                      const SizedBox(height: Space.x3),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(l.authHaveAccount, style: context.text.bodyMedium),
                        TextButton(onPressed: () => context.go('/login'), child: Text(l.authLogin)),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- role choice
class RoleSelectScreen extends ConsumerStatefulWidget {
  const RoleSelectScreen({super.key});

  @override
  ConsumerState<RoleSelectScreen> createState() => _RoleSelectScreenState();
}

class _RoleSelectScreenState extends ConsumerState<RoleSelectScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  UserRole? _role;
  String? _gov;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.l10n;
    if (!_form.currentState!.validate()) return;
    if (_role == null) {
      showToast(context, l.roleChooseTitle, error: true);
      return;
    }
    final uid = ref.read(currentUidProvider);
    if (uid == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(userRepoProvider).createProfile(
            uid: uid,
            displayName: _name.text,
            role: _role!,
            governorate: _gov ?? '',
            locale: Localizations.localeOf(context).languageCode,
          );
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final options = [
      (UserRole.beneficiary, AppIcons.heartHandshake, l.roleBeneficiary, l.roleBeneficiaryDesc),
      (UserRole.donor, AppIcons.packageCheck, l.roleDonor, l.roleDonorDesc),
      (UserRole.pharmacist, AppIcons.building, l.rolePharmacist, l.rolePharmacistDesc),
      (UserRole.doctor, AppIcons.doctor, l.roleDoctor, l.roleDoctorDesc),
      (UserRole.charity, AppIcons.users, l.roleCharity, l.roleCharityDesc),
    ];
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l.authLogout,
            icon: const Icon(AppIcons.logout),
            onPressed: () => ref.read(authRepoProvider).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(Space.screen),
            children: [
              Text(l.roleChooseTitle, style: context.text.headlineMedium),
              Text(l.roleChooseSubtitle, style: context.text.bodyMedium?.copyWith(color: context.colors.textSecondary)),
              const SizedBox(height: Space.x6),
              AppTextField(
                label: l.authFullName,
                controller: _name,
                icon: AppIcons.user,
                autofillHints: const [AutofillHints.name],
                maxLength: 80,
                validator: (v) => Validators.lengthBetween(v ?? '', 2, 80) ? null : l.commonRequiredField,
              ),
              const SizedBox(height: Space.x4),
              AppDropdown<String>(
                label: l.governorate,
                hint: l.governorateChoose,
                items: egyptGovernorates,
                value: _gov,
                itemLabel: (g) => g,
                onChanged: (v) => setState(() => _gov = v),
                validator: (v) => v == null ? l.commonRequiredField : null,
              ),
              const SizedBox(height: Space.x6),
              for (final (role, icon, title, desc) in options) ...[
                Semantics(
                  selected: _role == role,
                  child: AppCard(
                    onTap: () => setState(() => _role = role),
                    color: _role == role ? context.colors.primarySoft : null,
                    child: Row(children: [
                      IconTile(icon: icon),
                      const SizedBox(width: Space.x3),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: context.text.titleMedium),
                          Text(desc, style: context.text.bodySmall),
                        ]),
                      ),
                      Icon(_role == role ? AppIcons.success : null, color: context.colors.primary),
                    ]),
                  ),
                ),
                const SizedBox(height: Space.gap),
              ],
              if (_role?.isProfessional ?? false)
                InfoBanner(text: l.roleProfessionalNote, tone: Tone.warning, icon: AppIcons.shieldCheck),
              const SizedBox(height: Space.x6),
              PrimaryButton(label: l.commonContinue, loading: _busy, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
