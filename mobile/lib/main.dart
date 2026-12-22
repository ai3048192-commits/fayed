import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'state/providers.dart';

Future<void> main() async {
  LucideIcons.forceCompileTimeTreeShaking();
  WidgetsFlutterBinding.ensureInitialized();

  // Never surface raw errors to users; log type only (no personal data).
  FlutterError.onError = (details) {
    dev.log('FlutterError ${details.exception.runtimeType}', name: 'fayed');
    if (kDebugMode) FlutterError.dumpErrorToConsole(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    dev.log('Uncaught ${error.runtimeType}', name: 'fayed');
    return true;
  };

  final prefs = await SharedPreferences.getInstance();

  if (!Env.isConfigured) {
    runApp(ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const ConfigMissingApp(),
    ));
    return;
  }

  // The session is persisted by the SDK (secure local storage on device).
  await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabaseAnonKey, debug: false);

  runApp(ProviderScope(
    overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    child: const FayedApp(),
  ));
}
