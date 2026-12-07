import 'package:material_ui/material_ui.dart';

/// How messages are laid out.
enum MessageLayout {
  /// User messages in a bubble on the right, assistant replies as full-width
  /// text with no bubble — the modern AI assistant look.
  plain,

  /// Both sides in bubbles, assistant on the left with an avatar — the
  /// classic messenger look.
  bubbles,
}

/// Every visual choice of [OmniChat] in one object.
///
/// Start from a preset and override what you need:
///
/// ```dart
/// OmniChat(
///   provider: myProvider,
///   style: OmniChatStyle.midnight().copyWith(accent: Colors.teal),
/// )
/// ```
@immutable
class OmniChatStyle {
  /// Creates a style. Prefer a preset such as [OmniChatStyle.minimal].
  const OmniChatStyle({
    required this.background,
    required this.surface,
    required this.text,
    required this.mutedText,
    required this.accent,
    required this.onAccent,
    required this.userBubble,
    required this.userText,
    required this.border,
    this.assistantBubble,
    this.backgroundGradient,
    this.layout = MessageLayout.plain,
    this.bubbleRadius = 20,
    this.composerRadius = 28,
    this.maxContentWidth = 760,
    this.fontFamily = defaultFontFamily,
    this.greetingStyle,
    this.assistantAvatar,
    this.logo,
    this.brightness = Brightness.light,
    this.composerShadow = false,
  });

  /// Inter, bundled with the package. Used by every preset except
  /// [OmniChatStyle.fromTheme], which keeps your app's font.
  static const defaultFontFamily = 'packages/omnichat_ui/Inter';

  /// Bright and airy with a green accent, floating round controls and a
  /// softly elevated input bar.
  factory OmniChatStyle.emerald() => const OmniChatStyle(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF111827),
    mutedText: Color(0xFF6B7280),
    accent: Color(0xFF16A34A),
    onAccent: Color(0xFFFFFFFF),
    userBubble: Color(0xFFF1F4F2),
    userText: Color(0xFF111827),
    border: Color(0xFFE7EAE8),
    composerShadow: true,
  );

  /// Clean, light and neutral. Plain assistant text, soft gray user bubbles.
  factory OmniChatStyle.minimal() => const OmniChatStyle(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF3F3F3),
    text: Color(0xFF171717),
    mutedText: Color(0xFF737373),
    accent: Color(0xFF171717),
    onAccent: Color(0xFFFFFFFF),
    userBubble: Color(0xFFF0F0F0),
    userText: Color(0xFF171717),
    border: Color(0xFFE5E5E5),
    composerShadow: true,
  );

  /// Warm dark theme with an amber accent and a serif greeting.
  factory OmniChatStyle.midnight() => const OmniChatStyle(
    brightness: Brightness.dark,
    background: Color(0xFF1B1A19),
    surface: Color(0xFF2A2927),
    text: Color(0xFFF2EFEA),
    mutedText: Color(0xFFA39E96),
    accent: Color(0xFFF2A65A),
    onAccent: Color(0xFF1B1A19),
    userBubble: Color(0xFF34322F),
    userText: Color(0xFFF2EFEA),
    border: Color(0xFF3A3835),
    greetingStyle: TextStyle(
      fontFamily: 'serif',
      fontFamilyFallback: ['Georgia', 'Times New Roman'],
      fontSize: 30,
      fontWeight: FontWeight.w400,
      color: Color(0xFFF2EFEA),
    ),
  );

  /// Classic messenger: bubbles on both sides, avatars, indigo accent.
  factory OmniChatStyle.bubbles() => const OmniChatStyle(
    background: Color(0xFFF6F7FB),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF1F2333),
    mutedText: Color(0xFF7A8099),
    accent: Color(0xFF5B5BD6),
    onAccent: Color(0xFFFFFFFF),
    userBubble: Color(0xFF5B5BD6),
    userText: Color(0xFFFFFFFF),
    assistantBubble: Color(0xFFFFFFFF),
    border: Color(0xFFE3E5EE),
    layout: MessageLayout.bubbles,
    bubbleRadius: 18,
  );

  /// Dark with a soft aurora gradient and translucent surfaces.
  factory OmniChatStyle.aurora() => const OmniChatStyle(
    brightness: Brightness.dark,
    background: Color(0xFF0B1020),
    backgroundGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF0B1020), Color(0xFF16213E), Color(0xFF2A1B3D)],
    ),
    surface: Color(0x26FFFFFF),
    text: Color(0xFFEAF0FF),
    mutedText: Color(0xFF9AA6C7),
    accent: Color(0xFF7DD3FC),
    onAccent: Color(0xFF0B1020),
    userBubble: Color(0x33FFFFFF),
    userText: Color(0xFFEAF0FF),
    border: Color(0x33FFFFFF),
  );

  /// Builds a style from your app's Material [theme], so the chat matches it.
  factory OmniChatStyle.fromTheme(ThemeData theme) {
    final c = theme.colorScheme;
    return OmniChatStyle(
      brightness: c.brightness,
      background: c.surface,
      surface: c.surfaceContainerHighest,
      text: c.onSurface,
      mutedText: c.onSurfaceVariant,
      accent: c.primary,
      onAccent: c.onPrimary,
      userBubble: c.primaryContainer,
      userText: c.onPrimaryContainer,
      border: c.outlineVariant,
      fontFamily: theme.textTheme.bodyMedium?.fontFamily,
    );
  }

  /// Page background color.
  final Color background;

  /// Optional gradient painted behind everything (overrides [background]).
  final Gradient? backgroundGradient;

  /// Composer, sidebar and card color.
  final Color surface;

  /// Main text color.
  final Color text;

  /// Secondary text and icon color.
  final Color mutedText;

  /// Send button and highlight color.
  final Color accent;

  /// Content color on top of [accent].
  final Color onAccent;

  /// User message bubble color.
  final Color userBubble;

  /// User message text color.
  final Color userText;

  /// Assistant bubble color. Only used with [MessageLayout.bubbles].
  final Color? assistantBubble;

  /// Divider and outline color.
  final Color border;

  /// Message layout.
  final MessageLayout layout;

  /// Corner radius of message bubbles.
  final double bubbleRadius;

  /// Corner radius of the input bar.
  final double composerRadius;

  /// Maximum width of the message column on wide screens.
  final double maxContentWidth;

  /// Font family for all text. Defaults to the bundled Inter; null uses the
  /// app's font.
  final String? fontFamily;

  /// Text style of the empty-state greeting.
  final TextStyle? greetingStyle;

  /// Avatar next to assistant messages in [MessageLayout.bubbles].
  final Widget? assistantAvatar;

  /// Logo shown above the greeting (defaults to a sparkle icon).
  final Widget? logo;

  /// Whether the style is light or dark.
  final Brightness brightness;

  /// Whether the input bar and floating buttons cast a soft shadow.
  final bool composerShadow;

  /// The soft shadow used when [composerShadow] is true.
  List<BoxShadow>? get softShadow => composerShadow
      ? const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 24,
            offset: Offset(0, 6),
          ),
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ]
      : null;

  /// Returns a copy with the given fields replaced.
  OmniChatStyle copyWith({
    Color? background,
    Gradient? backgroundGradient,
    Color? surface,
    Color? text,
    Color? mutedText,
    Color? accent,
    Color? onAccent,
    Color? userBubble,
    Color? userText,
    Color? assistantBubble,
    Color? border,
    MessageLayout? layout,
    double? bubbleRadius,
    double? composerRadius,
    double? maxContentWidth,
    String? fontFamily,
    TextStyle? greetingStyle,
    Widget? assistantAvatar,
    Widget? logo,
    Brightness? brightness,
    bool? composerShadow,
  }) => OmniChatStyle(
    background: background ?? this.background,
    backgroundGradient: backgroundGradient ?? this.backgroundGradient,
    surface: surface ?? this.surface,
    text: text ?? this.text,
    mutedText: mutedText ?? this.mutedText,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    userBubble: userBubble ?? this.userBubble,
    userText: userText ?? this.userText,
    assistantBubble: assistantBubble ?? this.assistantBubble,
    border: border ?? this.border,
    layout: layout ?? this.layout,
    bubbleRadius: bubbleRadius ?? this.bubbleRadius,
    composerRadius: composerRadius ?? this.composerRadius,
    maxContentWidth: maxContentWidth ?? this.maxContentWidth,
    fontFamily: fontFamily ?? this.fontFamily,
    greetingStyle: greetingStyle ?? this.greetingStyle,
    assistantAvatar: assistantAvatar ?? this.assistantAvatar,
    logo: logo ?? this.logo,
    brightness: brightness ?? this.brightness,
    composerShadow: composerShadow ?? this.composerShadow,
  );

  /// Body text style derived from this style.
  TextStyle get bodyText =>
      TextStyle(color: text, fontSize: 16, height: 1.5, fontFamily: fontFamily);
}
