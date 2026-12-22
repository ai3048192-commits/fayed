// Localization delegates for the decoupled material_ui / cupertino_ui
// packages. The gen-l10n list (AppLocalizations.localizationsDelegates)
// references the legacy flutter_localizations Material/Cupertino delegates,
// whose types the new MaterialApp no longer looks up, so Arabic would fail.
import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' as material;

import 'app_localizations.dart';

const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  material.GlobalMaterialLocalizations.delegate,
  cupertino.GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
