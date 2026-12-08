import 'package:material_ui/material_ui.dart';

/// The OmniChat logo, tinted with [color].
/// Replace it with your own via `OmniChatStyle(logo: ...)`.
class OmniLogo extends StatelessWidget {
  /// Creates the logo at [size] in [color].
  const OmniLogo({super.key, this.size = 40, required this.color});

  /// Width and height.
  final double size;

  /// Logo color.
  final Color color;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/omnichat_logo.png',
    package: 'omnichat_ui',
    width: size,
    height: size,
    color: color,
    colorBlendMode: BlendMode.srcIn,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'OmniChat',
  );
}
