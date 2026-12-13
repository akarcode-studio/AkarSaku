import 'package:material_ui/material_ui.dart' as m;
import 'package:material_ui/material_ui.dart'
    show BuildContext, InheritedWidget, Widget, StatelessWidget;
import 'package:flutter/painting.dart';

import '../providers/customization_provider.dart';
import 'en.dart';

/// Shares the active locale with the whole tree (set in `MaterialApp.builder`).
class AppLocaleScope extends InheritedWidget {
  const AppLocaleScope({super.key, required this.locale, required super.child});

  final AppLocale locale;

  static AppLocale of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLocaleScope>()?.locale ??
      AppLocale.id;

  @override
  bool updateShouldNotify(AppLocaleScope old) => locale != old.locale;
}

/// Indonesian source text -> English. Falls back to the source text.
String translate(AppLocale locale, String id) {
  if (locale != AppLocale.en) return id;
  final hit = enStrings[id];
  if (hit != null) return hit;
  for (final r in enPatterns) {
    final match = r.$1.firstMatch(id);
    if (match != null) {
      return r.$2.replaceAllMapped(
        RegExp(r'\$(\d)'),
        (g) => match.group(int.parse(g.group(1)!)) ?? '',
      );
    }
  }
  return id;
}

extension AppStr on BuildContext {
  /// Translate an Indonesian literal (the dictionary key) for the current locale.
  /// For words whose English differs by context (e.g. "Keluar": Out / Sign Out).
  String strAs(String id, String en) =>
      AppLocaleScope.of(this) == AppLocale.en ? en : id;

  String str(String id) => translate(AppLocaleScope.of(this), id);
}

/// Drop-in `Text` that translates its literal through the dictionary.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
    this.semanticsLabel,
    this.textScaler,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;
  final String? semanticsLabel;
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) => m.Text(
    context.str(data),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
    softWrap: softWrap,
    semanticsLabel: semanticsLabel,
    textScaler: textScaler,
  );
}
