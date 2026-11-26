import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:trajectory/l10n/app_localizations.dart';

/// Localization delegates for the whole app.
///
/// material_ui and cupertino_ui ship their own [MaterialLocalizations] /
/// [CupertinoLocalizations] types, so the SDK flutter_localizations
/// Material/Cupertino delegates do not reach their widgets. Their widgets
/// fall back to the English-only Default*Localizations, which are skipped
/// for any other locale: with Arabic, [MaterialLocalizations.of] returned
/// null and the release build crashed to a grey, unresponsive screen.
/// Use this list everywhere (app + tests) instead of
/// [AppLocalizations.localizationsDelegates].
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
];
