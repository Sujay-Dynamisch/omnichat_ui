import 'package:material_ui/material_ui.dart';
import 'package:val_highlight/languages/all.dart';
import 'package:val_highlight/themes/dark.dart';
import 'package:val_highlight/themes/light.dart';
import 'package:val_highlight_flutter/val_highlight_flutter.dart'
    show CodeStyles, Highlighter, LanguageRegistry, documentSpans;

final _languages = LanguageRegistry(allLanguages)
  ..add(pythonLanguage, aliases: const ['python3', 'py'])
  ..add(bashLanguage, aliases: const ['shellscript', 'sh', 'shell', 'zsh']);
final _highlighter = Highlighter(registry: _languages);
final _light = CodeStyles(lightTheme);
final _dark = CodeStyles(darkTheme);

// Code blocks rebuild on every streamed token, so keep recent results.
final _cache = <String, List<InlineSpan>>{};

/// Syntax-highlighted spans for [code] in [language] (the fence tag, such as
/// `dart`). Unknown languages, and any grammar error, fall back to plain text.
List<InlineSpan> highlightCode(
  String code,
  String language,
  Brightness brightness,
) {
  final key = '${brightness.name}|$language|$code';
  final cached = _cache.remove(key);
  if (cached != null) return _cache[key] = cached;

  List<InlineSpan> spans = [TextSpan(text: code)];
  final grammar = _languages.lookup(language.trim().toLowerCase());
  if (grammar != null) {
    try {
      spans = documentSpans(
        _highlighter.highlight(code, language: grammar),
        brightness == Brightness.dark ? _dark : _light,
      );
    } on Object {
      // A grammar failure must never break the reply.
    }
  }
  _cache[key] = spans;
  if (_cache.length > 64) _cache.remove(_cache.keys.first);
  return spans;
}
