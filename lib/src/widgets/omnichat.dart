import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:flutter/services.dart';

import '../controller.dart';
import '../models.dart';
import '../providers/chat_provider.dart';
import '../store.dart';
import '../style.dart';
import 'attachments.dart';
import 'brand.dart';
import 'compat.dart';
import 'parts.dart';

/// Builds one message. [defaultView] is the built-in rendering: return it,
/// wrap it, or replace it entirely.
typedef OmniMessageBuilder = Widget Function(
  BuildContext context,
  ChatMessage message,
  Widget defaultView,
);

/// Builds a section of the chat (header, composer, empty state, sidebar).
/// [defaultView] is the built-in version: return it, wrap it, or replace it.
typedef OmniSlotBuilder = Widget Function(
  BuildContext context,
  OmniChatController controller,
  Widget defaultView,
);

/// A complete AI chat app in one widget: streaming replies, saved
/// conversations with a searchable sidebar, model picker, markdown and code
/// blocks, edit, regenerate and stop.
///
/// ```dart
/// OmniChat(provider: OpenAIProvider(baseUrl: 'https://my-proxy.dev/v1'))
/// ```
///
/// Customize the look with [style], and replace any part with the builders.
class OmniChat extends StatefulWidget {
  /// Creates the chat. Pass a [provider], or a [controller] you own.
  const OmniChat({
    super.key,
    this.provider,
    this.controller,
    this.store,
    this.systemPrompt,
    this.style,
    this.title,
    this.greeting,
    this.suggestions = const [],
    this.placeholder = 'Message',
    this.showSidebar = true,
    this.showModelPicker = true,
    this.onAttach,
    this.onVoice,
    this.attachActions,
    this.headerActions = const [],
    this.sidebarFooter,
    this.messageBuilder,
    this.headerBuilder,
    this.composerBuilder,
    this.emptyStateBuilder,
    this.sidebarBuilder,
  }) : assert(
         provider != null || controller != null,
         'Pass a provider or a controller.',
       );

  /// Where replies come from. Ignored when [controller] is given.
  final ChatProvider? provider;

  /// Drive the chat from outside. When null, one is created internally.
  final OmniChatController? controller;

  /// Where conversations are saved. Defaults to [LocalChatStore].
  final ChatStore? store;

  /// Instructions sent to the model with every request.
  final String? systemPrompt;

  /// Visual style. Defaults to [OmniChatStyle.fromTheme] of the app theme.
  final OmniChatStyle? style;

  /// Header title shown when the model picker is hidden.
  final String? title;

  /// Text shown on an empty chat. Defaults to a greeting for the time of day.
  final String? greeting;

  /// Prompt chips shown on an empty chat; tapping one sends it.
  final List<String> suggestions;

  /// Input hint text.
  final String placeholder;

  /// Whether to show the conversation sidebar (a drawer on narrow screens).
  final bool showSidebar;

  /// Whether the header shows a model picker.
  final bool showModelPicker;

  /// Replaces the built-in "+" attachment menu with your own handler.
  final VoidCallback? onAttach;

  /// Rows of the "+" menu. Null shows Camera (on phones), Photos and Files.
  /// Pass your own [OmniAttachAction]s to add sources, or `const []` to hide
  /// the "+" button.
  final List<OmniAttachAction>? attachActions;

  /// Shows a microphone button in the composer that calls this.
  final VoidCallback? onVoice;

  /// Extra buttons at the end of the header.
  final List<Widget> headerActions;

  /// Widget at the bottom of the sidebar (profile, settings, upgrade...).
  final Widget? sidebarFooter;

  /// Customizes or replaces each message.
  final OmniMessageBuilder? messageBuilder;

  /// Customizes or replaces the header.
  final OmniSlotBuilder? headerBuilder;

  /// Customizes or replaces the input bar.
  final OmniSlotBuilder? composerBuilder;

  /// Customizes or replaces the empty-chat screen.
  final OmniSlotBuilder? emptyStateBuilder;

  /// Customizes or replaces the sidebar.
  final OmniSlotBuilder? sidebarBuilder;

  @override
  State<OmniChat> createState() => _OmniChatState();
}

class _OmniChatState extends State<OmniChat> {
  final _scaffold = GlobalKey<ScaffoldState>();
  late OmniChatController _controller;
  bool _owned = false;
  final _scroll = ScrollController();
  bool _showJump = false;
  String? _convId;
  String? _turnKey;
  final _turn = GlobalKey();

  @override
  void initState() {
    super.initState();
    _attach();
    _scroll.addListener(_updateJump);
  }

  /// Shows the jump-to-bottom button when the end of the chat is off screen.
  void _updateJump() {
    if (!mounted || !_scroll.hasClients) return;
    final p = _scroll.position;
    final away = p.maxScrollExtent - p.pixels > 120;
    if (away != _showJump) setState(() => _showJump = away);
  }

  /// Scrolls to the end, or with [toTurn] so the latest question sits at the
  /// top of the screen (its reply then streams in below it).
  void _toBottom({bool animate = false, bool toTurn = false}) {
    void go() {
      if (!mounted || !_scroll.hasClients) return;
      var end = _scroll.position.maxScrollExtent;
      final box = _turn.currentContext?.findRenderObject();
      if (toTurn && box != null && box.attached) {
        end = RenderAbstractViewport.of(box)
            .getOffsetToReveal(box, 0)
            .offset
            .clamp(0.0, end);
      }
      if (animate) {
        _scroll.animateTo(
          end,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      } else {
        _scroll.jumpTo(end);
      }
    }

    // Twice: lazily built lists refine their extent after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      go();
      WidgetsBinding.instance.addPostFrameCallback((_) => go());
    });
  }

  /// Like ChatGPT: opening a chat shows its end; sending a message scrolls it
  /// to the top of the screen and the reply streams in below without
  /// dragging the view along.
  void _onChange() {
    final c = _controller;
    final users = c.messages.where((m) => m.role == ChatRole.user);
    final turn = '${users.length}:${users.isEmpty ? '' : users.last.id}';
    final id = c.current?.id;
    if (turn != _turnKey && (id == _convId || c.isGenerating)) {
      // Sent a message (possibly the first one of a new chat).
      _toBottom(animate: true, toTurn: true);
    } else if (id != _convId && !c.isGenerating) {
      // Opened another chat: show its end.
      _toBottom();
    }
    _convId = id;
    _turnKey = turn;
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateJump());
  }

  static String _timeGreeting() {
    final h = DateTime.now().hour;
    final part = h < 12
        ? 'Good morning'
        : (h < 18 ? 'Good afternoon' : 'Good evening');
    return '$part. What can I help with?';
  }

  void _attach() {
    _owned = widget.controller == null;
    _convId = null;
    _controller =
        widget.controller ??
        OmniChatController(
          provider: widget.provider!,
          store: widget.store,
          systemPrompt: widget.systemPrompt,
        );
    _controller.addListener(_onChange);
    _onChange();
  }

  @override
  void didUpdateWidget(OmniChat old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      _controller.removeListener(_onChange);
      if (_owned) _controller.dispose();
      _attach();
    } else if (_owned) {
      if (widget.provider != null && widget.provider != old.provider) {
        _controller.provider = widget.provider!;
      }
      _controller.systemPrompt = widget.systemPrompt;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChange);
    if (_owned) _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? OmniChatStyle.fromTheme(Theme.of(context));
    final theme = ThemeData(
      brightness: style.brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: style.accent,
        brightness: style.brightness,
      ),
      fontFamily: style.fontFamily,
      splashFactory: InkSparkle.splashFactory,
    );
    return MaterialUiScope(
      child: Theme(
        data: theme,
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => LayoutBuilder(
            builder: (context, box) =>
                _layout(context, style, box.maxWidth >= 900),
          ),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, OmniChatStyle s, bool wide) {
    final c = _controller;
    Widget? sidebar;
    if (widget.showSidebar) {
      final base = ChatSidebar(
        controller: c,
        style: s,
        title: widget.title ?? 'Chats',
        footer: widget.sidebarFooter,
        onSelected: wide ? null : () => _scaffold.currentState?.closeDrawer(),
      );
      sidebar = widget.sidebarBuilder?.call(context, c, base) ?? base;
    }

    final chat = Column(
      children: [
        _slot(
          widget.headerBuilder,
          _header(s, wide && sidebar != null, sidebar != null),
        ),
        Expanded(
          child: c.messages.isEmpty
              ? _slot(widget.emptyStateBuilder, _emptyState(s))
              : Stack(
                  children: [
                    _messages(s),
                    if (_showJump)
                      Positioned(
                        bottom: 8,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Material(
                            color: s.surface,
                            elevation: 2,
                            shape: CircleBorder(
                              side: BorderSide(color: s.border),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => _toBottom(animate: true),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Icon(
                                  Symbols.arrow_downward_rounded,
                                  color: s.text,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: _centered(
            s,
            _slot(
              widget.composerBuilder,
              Composer(
                controller: c,
                style: s,
                placeholder: widget.placeholder,
                onAttach: widget.onAttach,
                onVoice: widget.onVoice,
                attachActions: widget.attachActions,
              ),
            ),
          ),
        ),
      ],
    );

    final dark = s.brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: _withFont(
        context,
        s,
        DecoratedBox(
          decoration: BoxDecoration(
            color: s.background,
            gradient: s.backgroundGradient,
          ),
          child: Scaffold(
            key: _scaffold,
            backgroundColor: Colors.transparent,
            drawer: !wide && sidebar != null
                ? Drawer(
                    backgroundColor: s.background,
                    child: SafeArea(child: sidebar),
                  )
                : null,
            body: SafeArea(
              child: wide && sidebar != null
                  ? Row(
                      children: [
                        SizedBox(width: 280, child: sidebar),
                        VerticalDivider(width: 1, color: s.border),
                        Expanded(child: chat),
                      ],
                    )
                  : chat,
            ),
          ),
        ),
      ),
    );
  }

  /// Applies [OmniChatStyle.fontFamily] to everything inside, including
  /// text fields, menus, sheets and dialogs opened from here.
  static Widget _withFont(BuildContext context, OmniChatStyle s, Widget child) {
    final family = s.fontFamily;
    if (family == null) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: family),
        primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: family),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontFamily: family),
        child: child,
      ),
    );
  }

  Widget _slot(OmniSlotBuilder? builder, Widget base) =>
      builder?.call(context, _controller, base) ?? base;

  Widget _centered(OmniChatStyle s, Widget child) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: s.maxContentWidth),
      child: child,
    ),
  );

  Widget _header(OmniChatStyle s, bool sidebarVisible, bool hasSidebar) {
    final c = _controller;
    final title = widget.showModelPicker && c.provider.models.length > 1
        ? PopupMenuButton<String>(
            tooltip: 'Choose model',
            initialValue: c.model,
            onSelected: (m) => c.model = m,
            itemBuilder: (_) => [
              for (final m in c.provider.models)
                PopupMenuItem(value: m, child: Text(m)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    c.model,
                    style: s.bodyText.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Symbols.keyboard_arrow_down_rounded, color: s.mutedText),
                ],
              ),
            ),
          )
        : Text(
            widget.title ?? c.provider.name,
            style: s.bodyText.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          );

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Row(
        children: [
          if (hasSidebar && !sidebarVisible)
            RoundIconButton(
              icon: Symbols.notes_rounded,
              style: s,
              tooltip: 'Chats',
              onPressed: () => _scaffold.currentState?.openDrawer(),
            ),
          Expanded(child: Center(child: title)),
          ...widget.headerActions,
          const SizedBox(width: 6),
          RoundIconButton(
            icon: Symbols.edit_square_rounded,
            style: s,
            tooltip: 'New chat',
            onPressed: c.messages.isEmpty ? null : c.newChat,
          ),
        ],
      ),
    );
  }

  Widget _emptyState(OmniChatStyle s) => Column(
    children: [
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                s.logo ?? OmniLogo(size: 52, color: s.accent),
                const SizedBox(height: 18),
                Text(
                  widget.greeting ?? _timeGreeting(),
                  textAlign: TextAlign.center,
                  style:
                      s.greetingStyle ??
                      s.bodyText.copyWith(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
      if (widget.suggestions.isNotEmpty)
        _centered(
          s,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Column(
              children: [
                for (final p in widget.suggestions)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _controller.send(p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Symbols.north_east_rounded,
                            size: 20,
                            color: s.mutedText,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              p,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: s.bodyText.copyWith(
                                fontSize: 16,
                                color: s.text.withValues(alpha: 0.85),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _messages(OmniChatStyle s) {
    final msgs = _controller.messages;
    // The latest question and its replies form the "turn", at least one
    // screen tall, so scrolling to the end puts the question at the top.
    final turnStart = msgs
        .lastIndexWhere((m) => m.role == ChatRole.user)
        .clamp(0, msgs.length);

    Widget item(int i) {
      final m = msgs[i];
      final base = MessageView(
        message: m,
        controller: _controller,
        style: s,
        isLast: i == msgs.length - 1,
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: _centered(
          s,
          widget.messageBuilder?.call(context, m, base) ?? base,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) => ShaderMask(
        // Soft fade under the header instead of a hard cut.
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0x00000000), Color(0xFF000000)],
          stops: [0, (20 / rect.height).clamp(0.0, 1.0)],
        ).createShader(rect),
        blendMode: BlendMode.dstIn,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverList.builder(
                itemCount: turnStart,
                itemBuilder: (_, i) => item(i),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: ConstrainedBox(
                  key: _turn,
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = turnStart; i < msgs.length; i++)
                          _Appear(key: ValueKey(msgs[i].id), child: item(i)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades and slides a new message in once, when it first appears.
class _Appear extends StatelessWidget {
  const _Appear({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 280),
    curve: Curves.easeOutCubic,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
    ),
    child: child,
  );
}
