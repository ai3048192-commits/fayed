import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/app_icons.dart';
import '../../core/design/theme.dart';
import '../../core/design/tokens.dart';
import '../../domain/enums.dart';
import '../../data/models.dart';
import '../../data/repositories/storage_repository.dart';
import '../../domain/validators.dart';
import '../../state/app_config.dart';
import '../../state/providers.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/buttons.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/feedback.dart';
import '../../ui/widgets/fields.dart';

const appVersion = '0.1.0';

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.label, required this.onTap, this.trailing, this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: Touch.min + 8,
      leading: Icon(icon, color: color),
      title: Text(label, style: context.text.bodyLarge?.copyWith(color: color)),
      trailing: trailing ?? Icon(AppIcons.forward(context), size: IconSizes.m),
      onTap: onTap,
    );
  }
}

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.colors;
    final user = ref.watch(currentUserProvider).value;
    final phone = ref.watch(verifiedPhoneProvider);
    if (user == null) return const SizedBox.shrink();
    final other = user.role == UserRole.donor ? UserRole.beneficiary : UserRole.donor;

    return Scaffold(
      appBar: AppBar(title: Text(l.profileTitle), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          AppCard(
            child: Row(children: [
              UserAvatar(user: user, radius: 32),
              const SizedBox(width: Space.x4),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.displayName, style: context.text.titleLarge),
                  const SizedBox(height: Space.x1),
                  StatusBadge(label: roleLabel(l, user.role), tone: Tone.primary),
                  const SizedBox(height: Space.x1),
                  Row(children: [
                    Icon(AppIcons.phone, size: IconSizes.s, color: c.textSecondary),
                    const SizedBox(width: Space.x1),
                    Text(phone ?? l.profilePhoneNotVerified,
                        textDirection: TextDirection.ltr,
                        style: context.text.bodySmall?.copyWith(color: phone == null ? c.warning : null)),
                  ]),
                ]),
              ),
              IconButton(
                tooltip: l.profileEdit,
                icon: const Icon(AppIcons.edit),
                onPressed: () => _editProfile(context, ref),
              ),
            ]),
          ),
          if (phone == null) ...[
            const SizedBox(height: Space.gap),
            SecondaryButton(label: l.profileVerifyPhone, icon: AppIcons.phone, onPressed: () => context.push('/otp')),
          ],
          const SizedBox(height: Space.section),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              if (user.role.isIndividual)
                _NavRow(
                  icon: AppIcons.users,
                  label: l.profileSwitchRole(roleLabel(l, other)),
                  onTap: () => ref.read(userRepoProvider).switchIndividualRole(user.id, other),
                ),
              if (user.role.isProfessional)
                _NavRow(icon: AppIcons.verified, label: l.profileProfessional, onTap: () => context.push('/professional')),
              if (user.role == UserRole.admin)
                _NavRow(icon: AppIcons.dashboard, label: l.adminTitle, onTap: () => context.push('/admin')),
              if (user.role == UserRole.admin)
                _NavRow(icon: AppIcons.menu, label: l.adminManageTitle, onTap: () => context.push('/admin/manage')),
              _NavRow(icon: AppIcons.bell, label: l.notificationsTitle, onTap: () => context.push('/notifications')),
              _NavRow(icon: AppIcons.settings, label: l.settingsTitle, onTap: () => context.push('/settings')),
            ]),
          ),
          const SizedBox(height: Space.section),
          SectionHeader(title: l.engagementSection),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              if (user.role.isIndividual) ...[
                _NavRow(icon: AppIcons.award, label: l.impactTitle, onTap: () => context.push('/impact')),
                _NavRow(icon: AppIcons.bellRing, label: l.waitlistTitle, onTap: () => context.push('/waitlist')),
                _NavRow(icon: AppIcons.calendarClock, label: l.remindersTitle, onTap: () => context.push('/reminders')),
              ],
              if (const {UserRole.pharmacist, UserRole.charity, UserRole.admin}.contains(user.role))
                _NavRow(icon: AppIcons.hourglass, label: l.expiringTitle, onTap: () => context.push('/expiring')),
              if (user.role == UserRole.pharmacist)
                _NavRow(icon: AppIcons.scan, label: l.handoverScanTitle, onTap: () => context.push('/handover/scan')),
              _NavRow(icon: AppIcons.target, label: l.campaignsTitle, onTap: () => context.push('/campaigns')),
              _NavRow(icon: AppIcons.listChecks, label: l.donationGuideTitle, onTap: () => context.push('/donation-guide')),
              _NavRow(icon: AppIcons.share, label: l.inviteTitle, onTap: () => context.push('/invite')),
            ]),
          ),
          const SizedBox(height: Space.section),
          SectionHeader(title: l.infoHubTitle),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              _NavRow(icon: AppIcons.users, label: l.infoAboutUs, onTap: () => context.push('/page/about_us')),
              _NavRow(icon: AppIcons.info, label: l.aboutTitle, onTap: () => context.push('/about')),
              _NavRow(icon: AppIcons.book, label: l.infoGuide, onTap: () => context.push('/guide')),
              _NavRow(icon: AppIcons.help, label: l.infoFaq, onTap: () => context.push('/faq')),
              _NavRow(icon: AppIcons.mapPin, label: l.infoLocations, onTap: () => context.push('/locations')),
              _NavRow(icon: AppIcons.shieldCheck, label: l.infoPrivacySecurity, onTap: () => context.push('/privacy')),
              _NavRow(icon: AppIcons.phone, label: l.infoContact, onTap: () => context.push('/contact')),
              _NavRow(icon: AppIcons.message, label: l.feedbackTitle, onTap: () => context.push('/feedback')),
            ]),
          ),
          const SizedBox(height: Space.section),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              _NavRow(
                icon: AppIcons.logout,
                label: l.authLogout,
                onTap: () async {
                  if (await confirmDialog(context, title: l.authLogoutConfirm)) {
                    await ref.read(authRepoProvider).signOut();
                  }
                },
              ),
              _NavRow(
                icon: AppIcons.error,
                label: l.profileDeleteAccount,
                color: c.error,
                trailing: user.deletionRequested ? Icon(AppIcons.clock, color: c.error) : null,
                onTap: () async {
                  if (user.deletionRequested) {
                    showToast(context, l.profileDeleteRequested);
                    return;
                  }
                  if (!await confirmDialog(context, title: l.profileDeleteAccount, body: l.profileDeleteConfirm, destructive: true)) {
                    return;
                  }
                  try {
                    await ref.read(userRepoProvider).requestDeletion(user.id);
                    if (context.mounted) showToast(context, l.profileDeleteRequested);
                  } catch (e) {
                    if (context.mounted) showError(context, e);
                  }
                },
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context, WidgetRef ref) async {
    final user = ref.read(currentUserProvider).value!;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _EditProfileSheet(name: user.displayName, governorate: user.governorate, uid: user.id),
    );
  }
}

/// Profile photo, or the first letter of the name when there is none.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({super.key, required this.user, this.radius = 28});
  final AppUser user;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final bytes = ref.watch(avatarBytesProvider((user.id, user.avatarVersion))).value;
    return CircleAvatar(
      radius: radius,
      backgroundColor: c.primarySoft,
      foregroundImage: bytes == null ? null : MemoryImage(bytes),
      child: Text(user.displayName.characters.firstOrNull ?? '?',
          style: context.text.titleLarge?.copyWith(color: c.primary)),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.name, required this.governorate, required this.uid});
  final String name;
  final String governorate;
  final String uid;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final _name = TextEditingController(text: widget.name);
  late String? _gov = widget.governorate.isEmpty ? null : widget.governorate;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool _photoBusy = false;

  Future<void> _pickPhoto(ImageSource source) async {
    final l = context.l10n;
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;
    try {
      final x = await ImagePicker().pickImage(source: source, maxWidth: 600, maxHeight: 600, imageQuality: 80);
      if (x == null) return;
      final f = UploadFile.fromNameAndBytes(x.name, await x.readAsBytes());
      if (!mounted) return;
      if (f == null || f.contentType == 'application/pdf') {
        showToast(context, l.errorGeneric, error: true);
        return;
      }
      setState(() => _photoBusy = true);
      await ref.read(avatarRepoProvider).upload(user.id, f, user.avatarVersion);
      if (mounted) showToast(context, l.profilePhotoSaved);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;
    setState(() => _photoBusy = true);
    try {
      await ref.read(avatarRepoProvider).remove(user.id);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _save() async {
    final l = context.l10n;
    if (!Validators.lengthBetween(_name.text, 2, 80)) return;
    setState(() => _busy = true);
    try {
      await ref.read(userRepoProvider).updateSelf(widget.uid, displayName: _name.text, governorate: _gov);
      if (mounted) {
        Navigator.pop(context);
        showToast(context, l.profileSaved);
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
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, MediaQuery.viewInsetsOf(context).bottom + Space.x5),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.profileEdit, style: context.text.titleLarge),
        const SizedBox(height: Space.x4),
        Center(
          child: Stack(alignment: Alignment.center, children: [
            if (ref.watch(currentUserProvider).value case final u?) UserAvatar(user: u, radius: 44),
            if (_photoBusy) const CircularProgressIndicator(),
          ]),
        ),
        const SizedBox(height: Space.x2),
        Wrap(alignment: WrapAlignment.center, spacing: Space.x2, children: [
          TextButton.icon(
            onPressed: _photoBusy ? null : () => _pickPhoto(ImageSource.gallery),
            icon: const Icon(AppIcons.image),
            label: Text(l.profileChoosePhoto),
          ),
          TextButton.icon(
            onPressed: _photoBusy ? null : () => _pickPhoto(ImageSource.camera),
            icon: const Icon(AppIcons.camera),
            label: Text(l.profileTakePhoto),
          ),
          if ((ref.watch(currentUserProvider).value?.avatarVersion ?? 0) > 0)
            TextButton.icon(
              onPressed: _photoBusy ? null : _removePhoto,
              icon: Icon(AppIcons.trash, color: context.colors.error),
              label: Text(l.profileRemovePhoto, style: TextStyle(color: context.colors.error)),
            ),
        ]),
        const SizedBox(height: Space.x4),
        AppTextField(label: l.authFullName, controller: _name, maxLength: 80),
        const SizedBox(height: Space.x4),
        AppDropdown<String>(
          label: l.governorate,
          items: egyptGovernorates,
          value: _gov,
          itemLabel: (g) => g,
          onChanged: (v) => setState(() => _gov = v),
        ),
        const SizedBox(height: Space.x5),
        PrimaryButton(label: l.commonSave, loading: _busy, onPressed: _save),
      ]),
    );
  }
}

// ---------------------------------------------------------------- settings
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final prefs = ref.watch(appPrefsProvider);
    final notifier = ref.read(appPrefsProvider.notifier);
    final user = ref.watch(currentUserProvider).value;
    final config = ref.watch(appConfigProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          SectionHeader(title: l.settingsLanguage),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {prefs.locale.languageCode},
            onSelectionChanged: (s) => notifier.setLocale(Locale(s.first)),
          ),
          if (config.darkModeEnabled) ...[
            const SizedBox(height: Space.section),
            SectionHeader(title: l.settingsTheme),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(value: ThemeMode.system, label: Text(l.themeSystem), icon: const Icon(AppIcons.settings)),
                ButtonSegment(value: ThemeMode.light, label: Text(l.themeLight), icon: const Icon(AppIcons.light)),
                ButtonSegment(value: ThemeMode.dark, label: Text(l.themeDark), icon: const Icon(AppIcons.dark)),
              ],
              selected: {prefs.themeMode},
              onSelectionChanged: (s) => notifier.setTheme(s.first),
            ),
          ],
          if (config.largeTextEnabled) ...[
            const SizedBox(height: Space.section),
            SectionHeader(title: l.settingsTextSize),
            SegmentedButton<double>(
              segments: [
                ButtonSegment(value: AppPrefs.textScales[0], label: Text(l.textSizeNormal)),
                ButtonSegment(value: AppPrefs.textScales[1], label: Text(l.textSizeLarge)),
                ButtonSegment(value: AppPrefs.textScales[2], label: Text(l.textSizeLargest)),
              ],
              selected: {prefs.textScale},
              onSelectionChanged: (s) => notifier.setTextScale(s.first),
            ),
            const SizedBox(height: Space.x2),
            Text(l.textSizeHint, style: context.text.bodySmall),
          ],
          if (user != null && user.isActive) ...[
            const SizedBox(height: Space.section),
            SectionHeader(title: l.settingsNotifications),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(children: [
                SwitchListTile(
                  secondary: const Icon(AppIcons.volume),
                  title: Text(l.settingsNotificationSound, style: context.text.bodyLarge),
                  subtitle: Text(l.settingsNotificationSoundHint, style: context.text.bodySmall),
                  value: prefs.notificationSound,
                  onChanged: notifier.setNotificationSound,
                ),
                for (final (key, label) in [
                  ('requestUpdates', l.notifRequestUpdates),
                  ('donationUpdates', l.notifDonationUpdates),
                  ('availability', l.notifAvailability),
                  ('admin', l.notifAdmin),
                ])
                  SwitchListTile(
                    title: Text(label, style: context.text.bodyLarge),
                    value: user.notificationPrefs[key] ?? true,
                    onChanged: (v) {
                      final next = {...user.notificationPrefs, key: v};
                      ref.read(userRepoProvider).setNotificationPref(user.id, next).catchError((Object e) {
                        if (context.mounted) showError(context, e);
                      });
                    },
                  ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ report
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key, required this.targetType, required this.targetId});
  final String targetType;
  final String targetId;

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  final _reason = TextEditingController();
  final _details = TextEditingController();
  late String _type = widget.targetType;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final uid = ref.read(currentUidProvider);
    if (uid == null || !Validators.lengthBetween(_reason.text, 3, 60)) return;
    setState(() => _busy = true);
    try {
      await ref.read(reportRepoProvider).submit(
            reporterId: uid,
            targetType: _type,
            targetId: widget.targetId,
            reason: _reason.text,
            details: _details.text,
          );
      if (!mounted) return;
      showToast(context, context.l10n.reportSent);
      context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final types = {
      'medicine': l.reportTypeMedicine,
      'facility': l.reportTypeFacility,
      'request': l.reportTypeRequest,
      'donation': l.reportTypeRequest,
      'app': l.reportTypeApp,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l.reportTitle)),
      body: ListView(
        padding: const EdgeInsets.all(Space.screen),
        children: [
          AppDropdown<String>(
            label: l.reportType,
            items: types.keys.where((k) => k != 'donation' || _type == 'donation').toList(),
            value: _type,
            itemLabel: (k) => types[k]!,
            onChanged: (v) => setState(() => _type = v ?? _type),
          ),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.reportReason, controller: _reason, maxLength: 60, onChanged: (_) => setState(() {})),
          const SizedBox(height: Space.x4),
          AppTextField(label: l.reportDetails, controller: _details, maxLines: 5, maxLength: 1000),
          const SizedBox(height: Space.x5),
          PrimaryButton(
            label: l.commonSubmit,
            loading: _busy,
            onPressed: Validators.lengthBetween(_reason.text, 3, 60) ? _submit : null,
          ),
        ],
      ),
    );
  }
}

