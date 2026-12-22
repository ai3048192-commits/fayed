import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/design/app_icons.dart';
import 'core/notifications/local_alerts.dart';
import 'core/notifications/push.dart';
import 'core/design/theme.dart';
import 'l10n/app_localizations.dart';
import 'l10n/delegates.dart';
import 'router.dart';
import 'state/app_config.dart';
import 'ui/app_config_gate.dart';
import 'state/providers.dart';
import 'ui/labels.dart';
import 'ui/widgets/states.dart';

class FayedApp extends ConsumerStatefulWidget {
  const FayedApp({super.key});

  @override
  ConsumerState<FayedApp> createState() => _FayedAppState();
}

class _FayedAppState extends ConsumerState<FayedApp> {
  @override
  void initState() {
    super.initState();
    // Tapping a status-bar notification opens the matching screen.
    void open(String route) => ref.read(routerProvider).push(route);
    LocalAlerts.instance.init(onOpen: open);
    // Push (FCM) for alerts while the app is closed; follows the signed-in user.
    Push.instance.init(onOpen: open).then((_) {
      if (!mounted) return;
      ref.listenManual<String?>(currentUidProvider, (_, uid) {
        Push.instance.setUser(uid);
        if (uid != null) ref.read(engagementRepoProvider).runDueReminders();
      }, fireImmediately: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPrefsProvider);
    final router = ref.watch(routerProvider);
    final config = ref.watch(appConfigProvider);
    ref.watch(notificationAlertsProvider);
    return MaterialApp.router(
      onGenerateTitle: (c) => c.l10n.appFullName,
      debugShowCheckedModeBanner: false,
      theme: FayedTheme.light(),
      darkTheme: FayedTheme.dark(),
      // Dark mode is offered only while the admin allows it.
      themeMode: config.darkModeEnabled ? prefs.themeMode : ThemeMode.light,
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      routerConfig: router,
      builder: (context, child) => Column(
        children: [
          Expanded(child: AppConfigGate(child: child ?? const SizedBox.shrink())),
          const OfflineBanner(),
        ],
      ),
    );
  }
}

/// Shown when the build has no Supabase configuration (see mobile/README.md).
class ConfigMissingApp extends ConsumerWidget {
  const ConfigMissingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: FayedTheme.light(),
      darkTheme: FayedTheme.dark(),
      themeMode: prefs.themeMode,
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: Builder(
        builder: (c) => Scaffold(
          body: SafeArea(
            child: EmptyState(
              icon: AppIcons.settings,
              title: c.l10n.configMissingTitle,
              body: c.l10n.configMissingBody,
            ),
          ),
        ),
      ),
    );
  }
}
