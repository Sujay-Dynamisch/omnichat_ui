import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/services.dart';
import 'package:gpt_markdown/gpt_markdown.dart';

import '../controller.dart';
import '../models.dart';
import '../style.dart';
import 'attachments.dart';
import 'brand.dart';
import 'compat.dart';
import 'highlight.dart';

/// An icon button that copies [text] and briefly shows a check mark.
class CopyButton extends StatefulWidget {
  /// Creates a copy button.
  const CopyButton({
    super.key,
    required this.text,
    required this.color,
    this.size = 18,
  });

  /// Text to copy.
  final String text;

  /// Icon color.
  final Color color;

  /// Icon size.
  final double size;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ActionIcon(
    icon: _copied ? Symbols.check_rounded : Symbols.content_copy_rounded,
    tooltip: _copied ? 'Copied' : 'Copy',
    color: widget.color,
    size: widget.size,
    onTap: () {
      Clipboard.setData(ClipboardData(text: widget.text));
      setState(() => _copied = true);
      _timer?.cancel();
      _timer = Timer(
        const Duration(milliseconds: 1500),
        () => mounted ? setState(() => _copied = false) : null,
      );
    },
  );
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
    this.size = 18,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: size, color: color),
      ),
    ),
  );
}

/// A bottom sheet built entirely by OmniChat, so it works whether the app
/// uses the framework's Material library or material_ui. Slides up, closes
/// on a tap outside or a swipe down, and uses the chat's colors and theme.
Future<T?> _showSheet<T>({
  required BuildContext context,
  required OmniChatStyle style,
  required WidgetBuilder builder,
}) {
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context).context,
  );
  final dark = style.brightness == Brightness.dark;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.4),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, _, _) => themes.wrap(
      MaterialUiScope(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 300) Navigator.pop(ctx);
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Material(
                color: dark ? style.surface : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(top: 12, bottom: 8),
                      decoration: BoxDecoration(
                        color: style.mutedText.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Builder(builder: builder),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    transitionBuilder: (ctx, anim, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

/// A round, floating icon button used in the header and drawer.
class RoundIconButton extends StatelessWidget {
  /// Creates the button.
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.style,
    required this.tooltip,
    this.onPressed,
  });

  /// Icon to show.
  final IconData icon;

  /// Chat style.
  final OmniChatStyle style;

  /// Tooltip and accessibility label.
  final String tooltip;

  /// Tap handler; null disables the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final s = style;
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: s.surface,
          boxShadow: s.softShadow,
          border: s.composerShadow ? null : Border.all(color: s.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(
              width: 46,
              height: 46,
              child: Icon(
                icon,
                size: 22,
                color: onPressed == null ? s.mutedText : s.text,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three pulsing dots shown while waiting for the first token.
class TypingIndicator extends StatefulWidget {
  /// Creates a typing indicator.
  const TypingIndicator({super.key, required this.color});

  /// Dot color.
  final Color color;

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 24,
    child: AnimatedBuilder(
      animation: _anim,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: Opacity(
                opacity:
                    0.25 +
                    0.75 *
                        (1 -
                            ((_anim.value * 3 - i) % 3 - 0.5).abs().clamp(
                              0,
                              1,
                            )),
                child: CircleAvatar(radius: 4, backgroundColor: widget.color),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Renders markdown with styled, copyable code blocks.
class MarkdownBody extends StatelessWidget {
  /// Creates a markdown view.
  const MarkdownBody({
    super.key,
    required this.data,
    required this.style,
    this.textColor,
  });

  /// Markdown text.
  final String data;

  /// Chat style.
  final OmniChatStyle style;

  /// Overrides the text color.
  final Color? textColor;

  @override
  Widget build(BuildContext context) => GptMarkdown(
    data,
    style: style.bodyText.copyWith(color: textColor),
    inlineCodeStyle: InlineCodeStyle(
      color: textColor ?? style.text,
      backgroundColor: style.brightness == Brightness.dark
          ? const Color(0x1FFFFFFF)
          : const Color(0x0F000000),
      borderColor: style.border,
    ),
    styleSheet: GptMarkdownStyleSheet(
      table: TableStyle(
        borderColor: style.border,
        borderRadius: const Radius.circular(12),
        cellPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        headerBackground: style.brightness == Brightness.dark
            ? const Color(0x14FFFFFF)
            : const Color(0xFFF7F7F8),
        headerTextStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    codeBuilder: (context, name, code, closed) => Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: style.brightness == Brightness.dark
            ? const Color(0xFF0D0D0D)
            : const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 4, 0),
            child: Row(
              children: [
                Text(
                  name.isEmpty ? 'code' : name,
                  style: TextStyle(color: style.mutedText, fontSize: 12),
                ),
                const Spacer(),
                CopyButton(text: code, color: style.mutedText, size: 16),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
            child: SelectableText.rich(
              TextSpan(children: highlightCode(code, name, style.brightness)),
              style: TextStyle(
                fontFamily: 'JetBrainsMono',
                package: 'gpt_markdown',
                fontFamilyFallback: const ['Consolas', 'Menlo', 'Courier New'],
                fontSize: 13.5,
                height: 1.5,
                color: style.brightness == Brightness.dark
                    ? const Color(0xFFE6E6E6)
                    : const Color(0xFF1F2328),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The default view of one message.
class MessageView extends StatelessWidget {
  /// Creates a message view.
  const MessageView({
    super.key,
    required this.message,
    required this.controller,
    required this.style,
    required this.isLast,
  });

  /// The message.
  final ChatMessage message;

  /// The chat controller.
  final OmniChatController controller;

  /// Chat style.
  final OmniChatStyle style;

  /// Whether this is the newest message.
  final bool isLast;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onLongPress: () => _menu(context),
    child: message.role == ChatRole.user ? _user(context) : _assistant(context),
  );

  /// Long-press actions, as in the Claude and ChatGPT apps.
  Future<void> _menu(BuildContext context) => _showSheet<void>(
    context: context,
    style: style,
    builder: (ctx) => MaterialUiScope(
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Symbols.content_copy_rounded),
              title: const Text('Copy'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content));
                Navigator.pop(ctx);
              },
            ),
            if (message.role == ChatRole.user && !controller.isGenerating)
              ListTile(
                leading: const Icon(Symbols.edit_rounded),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(ctx);
                  _edit(context);
                },
              ),
            if (message.role == ChatRole.assistant &&
                isLast &&
                !controller.isGenerating)
              ListTile(
                leading: const Icon(Symbols.refresh_rounded),
                title: const Text('Regenerate'),
                onTap: () {
                  Navigator.pop(ctx);
                  controller.regenerate();
                },
              ),
          ],
        ),
      ),
    ),
  );

  Widget _user(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (message.attachments.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in message.attachments)
                  AttachmentPreview(
                    attachment: a,
                    style: style,
                    size: a.isImage ? 140 : 56,
                  ),
              ],
            ),
          ),
        if (message.content.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: style.maxContentWidth * 0.78),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: style.userBubble,
                borderRadius: BorderRadius.circular(style.bubbleRadius),
              ),
              child: SelectableText(
                message.content,
                style: style.bodyText.copyWith(color: style.userText),
              ),
            ),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CopyButton(text: message.content, color: style.mutedText, size: 16),
            if (!controller.isGenerating)
              _ActionIcon(
                icon: Symbols.edit_rounded,
                tooltip: 'Edit',
                color: style.mutedText,
                size: 16,
                onTap: () => _edit(context),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _assistant(BuildContext context) {
    final streaming = message.status == MessageStatus.streaming;
    Widget body = streaming && message.content.isEmpty
        ? TypingIndicator(color: style.mutedText)
        : MarkdownBody(data: message.content, style: style);
    if (message.status == MessageStatus.error) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.content.isNotEmpty) body,
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0x1FEF4444),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x66EF4444)),
            ),
            child: Text(
              message.error ?? 'Something went wrong.',
              style: style.bodyText.copyWith(fontSize: 14),
            ),
          ),
        ],
      );
    }
    final bubbles = style.layout == MessageLayout.bubbles;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (bubbles)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: style.assistantBubble ?? style.surface,
              borderRadius: BorderRadius.circular(style.bubbleRadius),
              border: Border.all(color: style.border),
            ),
            child: body,
          )
        else
          body,
        if (!streaming && message.content.isNotEmpty)
          Row(
            children: [
              CopyButton(text: message.content, color: style.mutedText),
              if (isLast && !controller.isGenerating)
                _ActionIcon(
                  icon: Symbols.refresh_rounded,
                  tooltip: 'Regenerate',
                  color: style.mutedText,
                  onTap: controller.regenerate,
                ),
              if (message.status == MessageStatus.stopped)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    'Stopped',
                    style: TextStyle(color: style.mutedText, fontSize: 12),
                  ),
                ),
            ],
          )
        else if (message.status == MessageStatus.error && isLast)
          TextButton.icon(
            onPressed: controller.regenerate,
            icon: Icon(Symbols.refresh_rounded, color: style.accent, size: 18),
            label: Text('Retry', style: TextStyle(color: style.accent)),
          ),
      ],
    );
    if (!bubbles) return content;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        style.assistantAvatar ??
            CircleAvatar(
              radius: 16,
              backgroundColor: style.accent,
              child: OmniLogo(size: 16, color: style.onAccent),
            ),
        const SizedBox(width: 10),
        Flexible(child: content),
      ],
    );
  }

  Future<void> _edit(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextPrompt(
        title: 'Edit message',
        initial: message.content,
        action: 'Send',
        maxLines: 8,
      ),
    );
    if (result != null) controller.editAndResend(message.id, result);
  }
}

/// A dialog with one text field. It owns its controller, so the field is
/// only disposed after the closing animation has finished.
class _TextPrompt extends StatefulWidget {
  const _TextPrompt({
    required this.title,
    required this.initial,
    required this.action,
    this.maxLines = 1,
  });

  final String title;
  final String initial;
  final String action;
  final int maxLines;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _field = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialUiScope(
    child: AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 500,
        child: TextField(
          controller: _field,
          autofocus: true,
          minLines: 1,
          maxLines: widget.maxLines,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _field.text),
          child: Text(widget.action),
        ),
      ],
    ),
  );
}

/// The default input bar.
class Composer extends StatefulWidget {
  /// Creates a composer.
  const Composer({
    super.key,
    required this.controller,
    required this.style,
    required this.placeholder,
    this.onAttach,
    this.onVoice,
    this.attachActions,
  });

  /// The chat controller.
  final OmniChatController controller;

  /// Chat style.
  final OmniChatStyle style;

  /// Hint text.
  final String placeholder;

  /// Replaces the built-in "+" menu with your own handler.
  final VoidCallback? onAttach;

  /// Rows of the "+" menu. Null uses [OmniAttachAction.defaults]; an empty
  /// list hides the "+" button.
  final List<OmniAttachAction>? attachActions;

  /// Shows a microphone button that calls this when tapped.
  final VoidCallback? onVoice;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _text = TextEditingController();
  late final _focus = FocusNode(onKeyEvent: _onKey);
  final _anchor = GlobalKey();
  final _pending = <ChatAttachment>[];

  List<OmniAttachAction> get _actions =>
      widget.attachActions ?? OmniAttachAction.defaults;

  bool get _canSend => _text.text.trim().isNotEmpty || _pending.isNotEmpty;

  Future<void> _attach() async {
    if (widget.onAttach != null) return widget.onAttach!();
    final files = await showAttachMenu(
      context: context,
      anchor: _anchor,
      actions: _actions,
      style: widget.style,
    );
    if (files.isNotEmpty && mounted) setState(() => _pending.addAll(files));
  }

  bool get _enterSends =>
      kIsWeb ||
      const {
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }.contains(defaultTargetPlatform);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (_enterSends &&
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.enter &&
        !HardwareKeyboard.instance.isShiftPressed) {
      _send();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _send() {
    if (widget.controller.isGenerating || !_canSend) return;
    HapticFeedback.lightImpact();
    widget.controller.send(_text.text, attachments: List.of(_pending));
    _text.clear();
    setState(_pending.clear);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.style;
    final generating = widget.controller.isGenerating;
    final showPlus = widget.onAttach != null || _actions.isNotEmpty;
    return Container(
      key: _anchor,
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: s.surface,
        borderRadius: BorderRadius.circular(s.composerRadius),
        border: s.composerShadow ? null : Border.all(color: s.border),
        boxShadow: s.softShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_pending.isNotEmpty)
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                itemCount: _pending.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => AttachmentPreview(
                  attachment: _pending[i],
                  style: s,
                  onRemove: () => setState(() => _pending.removeAt(i)),
                ),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (showPlus)
                _RoundButton(
                  icon: Symbols.add_rounded,
                  color: s.text,
                  tooltip: 'Attach',
                  onTap: _attach,
                ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: showPlus ? 4 : 12),
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    minLines: 1,
                    maxLines: 6,
                    textInputAction: _enterSends
                        ? TextInputAction.newline
                        : TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    onChanged: (_) => setState(() {}),
                    cursorColor: s.accent,
                    style: s.bodyText,
                    decoration: InputDecoration(
                      hintText: widget.placeholder,
                      hintStyle: s.bodyText.copyWith(color: s.mutedText),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
              if (widget.onVoice != null)
                _RoundButton(
                  icon: Symbols.mic_rounded,
                  color: s.mutedText,
                  onTap: widget.onVoice,
                ),
              const SizedBox(width: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: generating
                    ? _RoundButton(
                        key: const ValueKey('stop'),
                        icon: Symbols.stop_rounded,
                        color: s.onAccent,
                        background: s.accent,
                        tooltip: 'Stop',
                        onTap: widget.controller.stop,
                      )
                    : _RoundButton(
                        key: const ValueKey('send'),
                        icon: Symbols.arrow_upward_rounded,
                        color: s.onAccent,
                        background: _canSend
                            ? s.accent
                            : s.accent.withValues(alpha: 0.35),
                        tooltip: 'Send',
                        onTap: _send,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.color,
    this.background,
    this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final Color color;
  final Color? background;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: background ?? Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: color, size: 22, fill: 1, weight: 600),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// The default sidebar: new chat, search and the conversation list.
class ChatSidebar extends StatefulWidget {
  /// Creates a sidebar.
  const ChatSidebar({
    super.key,
    required this.controller,
    required this.style,
    this.onSelected,
    this.footer,
    this.title = 'Chats',
  });

  /// Large heading at the top of the sidebar.
  final String title;

  /// The chat controller.
  final OmniChatController controller;

  /// Chat style.
  final OmniChatStyle style;

  /// Called after a conversation is picked (e.g. to close a drawer).
  final VoidCallback? onSelected;

  /// Optional widget at the bottom, such as a profile or settings tile.
  final Widget? footer;

  @override
  State<ChatSidebar> createState() => _ChatSidebarState();
}

class _ChatSidebarState extends State<ChatSidebar> {
  String _query = '';
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.style;
    final c = widget.controller;
    final q = _query.toLowerCase();
    final items = c.conversations
        .where((x) => q.isEmpty || x.title.toLowerCase().contains(q))
        .toList();

    final groups = <String, List<Conversation>>{};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final x in items) {
      final d = x.updatedAt;
      final label = !d.isBefore(today)
          ? 'Today'
          : !d.isBefore(today.subtract(const Duration(days: 1)))
          ? 'Yesterday'
          : !d.isBefore(today.subtract(const Duration(days: 7)))
          ? 'Previous 7 days'
          : 'Older';
      groups.putIfAbsent(label, () => []).add(x);
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: s.bodyText.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                RoundIconButton(
                  icon: _searching
                      ? Symbols.close_rounded
                      : Symbols.search_rounded,
                  style: s,
                  tooltip: _searching ? 'Close search' : 'Search chats',
                  onPressed: () => setState(() {
                    _searching = !_searching;
                    if (!_searching) _query = '';
                  }),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            child: !_searching
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                    child: TextField(
                      autofocus: true,
                      onChanged: (v) => setState(() => _query = v),
                      style: s.bodyText.copyWith(fontSize: 15),
                      decoration: InputDecoration(
                        hintText: 'Search chats',
                        hintStyle: TextStyle(color: s.mutedText, fontSize: 15),
                        prefixIcon: Icon(
                          Symbols.search_rounded,
                          color: s.mutedText,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: s.userBubble,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              children: [
                for (final g in groups.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
                    child: Text(
                      g.key,
                      style: TextStyle(
                        color: s.mutedText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  for (final x in g.value) _tile(x),
                ],
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _query.isEmpty ? 'No chats yet' : 'No matches',
                      style: TextStyle(color: s.mutedText),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                Material(
                  color: s.accent,
                  shape: const StadiumBorder(),
                  elevation: s.composerShadow ? 4 : 0,
                  shadowColor: s.accent.withValues(alpha: 0.4),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      c.newChat();
                      widget.onSelected?.call();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Symbols.edit_square_rounded,
                            color: s.onAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'New chat',
                            style: TextStyle(
                              color: s.onAccent,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              fontFamily: s.fontFamily,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (widget.footer != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: widget.footer,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(Conversation x) {
    final s = widget.style;
    final selected = widget.controller.current?.id == x.id;
    return Material(
      color: selected ? s.userBubble : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          widget.controller.select(x.id);
          widget.onSelected?.call();
        },
        child: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  x.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: s.bodyText.copyWith(fontSize: 14),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Symbols.more_horiz_rounded,
                  color: s.mutedText,
                  size: 18,
                ),
                tooltip: 'More',
                onSelected: (v) =>
                    v == 'delete' ? widget.controller.delete(x.id) : _rename(x),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'rename', child: Text('Rename')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _rename(Conversation x) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) =>
          _TextPrompt(title: 'Rename chat', initial: x.title, action: 'Save'),
    );
    if (result != null) widget.controller.rename(x.id, result);
  }
}
