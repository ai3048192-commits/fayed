import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/design/app_icons.dart';
import '../core/design/theme.dart';
import '../core/design/tokens.dart';
import '../domain/enums.dart';
import '../features/account/account_screens.dart' show appVersion;
import '../state/app_config.dart';
import '../state/providers.dart';
import 'labels.dart';
import 'widgets/brand.dart';
import 'widgets/buttons.dart';

Future<void> _open(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Applies the admin's live settings (public.app_config) around every screen:
/// maintenance mode (admins still get in), forced / optional update, the
/// announcement banner, and the admin's choice on larger text.
class AppConfigGate extends ConsumerStatefulWidget {
  const AppConfigGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppConfigGate> createState() => _AppConfigGateState();
}

class _AppConfigGateState extends ConsumerState<AppConfigGate> {
  String? _hiddenAnnouncement;
  bool _hideUpdate = false;

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final prefs = ref.watch(appPrefsProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final isAdmin = ref.watch(currentUserProvider).value?.role == UserRole.admin;

    // Larger text, only while the admin allows it.
    final media = MediaQuery.of(context);
    final scale = config.largeTextEnabled ? prefs.textScale : 1.0;
    Widget scaled(Widget w) => scale == 1.0
        ? w
        : MediaQuery(
            data: media.copyWith(textScaler: TextScaler.linear((media.textScaler.scale(1) * scale).clamp(1.0, 2.0))),
            child: w,
          );

    if (config.maintenanceMode && !isAdmin) {
      return scaled(_BlockingScreen(
        icon: AppIcons.wrench,
        title: context.l10n.maintenanceTitle,
        body: config.maintenanceMessage(lang).isNotEmpty ? config.maintenanceMessage(lang) : context.l10n.maintenanceBody,
      ));
    }
    if (config.mustUpdate(appVersion) && !isAdmin) {
      final url = config.storeUrl(_isIos);
      return scaled(_BlockingScreen(
        icon: AppIcons.download,
        title: context.l10n.updateRequiredTitle,
        body: config.updateMessage(lang).isNotEmpty ? config.updateMessage(lang) : context.l10n.updateRequiredBody,
        actionLabel: url.isEmpty ? null : context.l10n.updateNow,
        onAction: url.isEmpty ? null : () => _open(url),
      ));
    }

    final announcement = config.announcement(lang);
    final showAnnouncement = config.announcementEnabled && announcement.isNotEmpty && _hiddenAnnouncement != announcement;
    final showUpdate = !_hideUpdate && config.canUpdate(appVersion) && config.storeUrl(_isIos).isNotEmpty;

    final banners = <Widget>[
      if (showAnnouncement)
        _Banner(
          tone: switch (config.announcementTone) {
            'success' => Tone.success,
            'warning' => Tone.warning,
            'danger' => Tone.error,
            _ => Tone.info,
          },
          icon: AppIcons.megaphone,
          text: announcement,
          onTap: config.announcementUrl.isEmpty ? null : () => _open(config.announcementUrl),
          onClose: () => setState(() => _hiddenAnnouncement = announcement),
        ),
      if (showUpdate)
        _Banner(
          tone: Tone.primary,
          icon: AppIcons.download,
          text: config.updateMessage(lang).isNotEmpty ? config.updateMessage(lang) : context.l10n.updateAvailable,
          onTap: () => _open(config.storeUrl(_isIos)),
          onClose: () => setState(() => _hideUpdate = true),
        ),
    ];
    if (banners.isEmpty) return scaled(widget.child);

    return scaled(Column(children: [
      Material(
        color: context.colors.surface,
        child: SafeArea(bottom: false, child: Column(mainAxisSize: MainAxisSize.min, children: banners)),
      ),
      Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: widget.child)),
    ]));
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.tone, required this.icon, required this.text, this.onTap, required this.onClose});
  final Tone tone;
  final IconData icon;
  final String text;
  final VoidCallback? onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = toneColors(context, tone);
    return Material(
      color: t.bg,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(Space.x4, Space.x2, Space.x1, Space.x2),
          child: Row(children: [
            Icon(icon, size: IconSizes.m, color: t.fg),
            const SizedBox(width: Space.x3),
            Expanded(child: Text(text, style: context.text.bodyMedium?.copyWith(color: t.fg))),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              icon: Icon(AppIcons.close, size: IconSizes.s, color: t.fg),
              onPressed: onClose,
            ),
          ]),
        ),
      ),
    );
  }
}

class _BlockingScreen extends StatelessWidget {
  const _BlockingScreen({required this.icon, required this.title, required this.body, this.actionLabel, this.onAction});
  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.background,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.x8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const BrandMark(size: 64, showWordmark: false),
              const SizedBox(height: Space.x8),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(color: c.primarySoft, shape: BoxShape.circle),
                child: Icon(icon, size: 40, color: c.primary),
              ),
              const SizedBox(height: Space.x5),
              Text(title, textAlign: TextAlign.center, style: context.text.headlineSmall),
              const SizedBox(height: Space.x3),
              Text(body, textAlign: TextAlign.center, style: context.text.bodyLarge?.copyWith(color: c.textSecondary)),
              if (actionLabel != null) ...[
                const SizedBox(height: Space.x8),
                PrimaryButton(label: actionLabel!, icon: AppIcons.download, onPressed: onAction),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Shows [child] only while the admin keeps that part of the app open
/// (donations / requests / registration); otherwise a "paused" notice.
class FeatureGate extends ConsumerWidget {
  const FeatureGate({super.key, required this.feature, required this.child});

  /// One of: donations, requests, registration.
  final String feature;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(appConfigProvider);
    final open = switch (feature) {
      'donations' => c.donationsEnabled,
      'requests' => c.requestsEnabled,
      'registration' => c.registrationEnabled,
      _ => true,
    };
    if (open || ref.watch(currentUserProvider).value?.role == UserRole.admin) return child;
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.x8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(AppIcons.pending, size: 56, color: context.colors.warning),
              const SizedBox(height: Space.x4),
              Text(l.featurePausedTitle, style: context.text.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: Space.x2),
              Text(
                switch (feature) {
                  'donations' => l.featurePausedDonations,
                  'requests' => l.featurePausedRequests,
                  _ => l.featurePausedRegistration,
                },
                textAlign: TextAlign.center,
                style: context.text.bodyLarge,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
