import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoLocalizations,
        DefaultCupertinoLocalizations,
        GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';

/// Lets OmniChat's widgets run inside apps that are still built on the
/// framework's own Material library (`package:flutter/material.dart`).
///
/// OmniChat uses `package:material_ui`, whose widgets look up their labels
/// (tooltips, menus, text selection) in material_ui's own localizations. An
/// app whose `MaterialApp` comes from the framework doesn't provide those, so
/// this adds them, in the app's language when supported and English
/// otherwise. Apps that already provide them are left untouched.
class MaterialUiScope extends StatelessWidget {
  /// Wraps [child].
  const MaterialUiScope({super.key, required this.child});

  /// The subtree that uses material_ui widgets.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final hasMaterial =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) !=
        null;
    final hasCupertino =
        Localizations.of<CupertinoLocalizations>(
          context,
          CupertinoLocalizations,
        ) !=
        null;
    if (hasMaterial && hasCupertino) return child;

    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    return Localizations.override(
      context: context,
      locale: locale,
      delegates: [
        if (!hasMaterial)
          GlobalMaterialLocalizations.delegate.isSupported(locale)
              ? GlobalMaterialLocalizations.delegate
              : DefaultMaterialLocalizations.delegate,
        if (!hasCupertino)
          GlobalCupertinoLocalizations.delegate.isSupported(locale)
              ? GlobalCupertinoLocalizations.delegate
              : DefaultCupertinoLocalizations.delegate,
      ],
      child: child,
    );
  }
}
