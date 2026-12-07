import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../style.dart';
import 'compat.dart';

/// Largest file the built-in pickers accept.
const maxAttachmentBytes = 20 * 1024 * 1024;

/// One row in the "+" menu. Return the picked files from [pick], or an empty
/// list if the user cancelled.
///
/// ```dart
/// OmniAttachAction(
///   icon: Symbols.cloud_rounded,
///   label: 'Google Drive',
///   pick: () => myDrivePicker(),
/// )
/// ```
class OmniAttachAction {
  /// Creates a menu action.
  const OmniAttachAction({
    required this.icon,
    required this.label,
    required this.pick,
  });

  /// Icon shown in the round tile.
  final IconData icon;

  /// Row label.
  final String label;

  /// Opens a picker and returns the chosen files.
  final Future<List<ChatAttachment>> Function() pick;

  /// Takes a photo with the camera (Android and iOS only).
  static final camera = OmniAttachAction(
    icon: Symbols.photo_camera_rounded,
    label: 'Camera',
    pick: () async {
      final x = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        imageQuality: 85,
      );
      return x == null ? const [] : [await _fromXFile(x)];
    },
  );

  /// Picks one or more photos from the gallery.
  static final photos = OmniAttachAction(
    icon: Symbols.photo_library_rounded,
    label: 'Photos',
    pick: () async {
      final xs = await ImagePicker().pickMultiImage(
        maxWidth: 2048,
        imageQuality: 85,
      );
      return [for (final x in xs) await _fromXFile(x)];
    },
  );

  /// Picks any files: PDFs, code, text, images...
  static final files = OmniAttachAction(
    icon: Symbols.attach_file_rounded,
    label: 'Files',
    pick: () async {
      final picked = await FilePicker.pickFiles();
      return [
        for (final f in picked)
          ChatAttachment(name: f.name, bytes: await f.readAsBytes()),
      ];
    },
  );

  /// The built-in actions for the current platform.
  static List<OmniAttachAction> get defaults => [
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS))
      camera,
    photos,
    files,
  ];

  static Future<ChatAttachment> _fromXFile(XFile x) async => ChatAttachment(
    name: x.name,
    bytes: await x.readAsBytes(),
    mimeType: x.mimeType,
  );
}

/// Shows the "+" menu as a card floating just above [anchor] (the input bar),
/// and returns the files picked from the chosen action.
Future<List<ChatAttachment>> showAttachMenu({
  required BuildContext context,
  required GlobalKey anchor,
  required List<OmniAttachAction> actions,
  required OmniChatStyle style,
}) async {
  // Close the keyboard first so the input bar settles where the menu opens.
  FocusManager.instance.primaryFocus?.unfocus();

  final chosen = await showGeneralDialog<OmniAttachAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.08),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => MaterialUiScope(
      child: _AboveAnchor(
        anchor: anchor,
        child: _AttachMenuCard(actions: actions, style: style),
      ),
    ),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.92, end: 1.0).animate(curved),
          alignment: Alignment.bottomLeft,
          child: child,
        ),
      );
    },
  );
  if (chosen == null) return const [];
  try {
    final files = await chosen.pick();
    return [
      for (final f in files)
        if ((f.bytes?.length ?? 0) <= maxAttachmentBytes) f,
    ];
  } on Object {
    return const []; // Permission denied or picker unavailable.
  }
}

/// Keeps [child] just above [anchor] (the input bar), following it if it
/// moves, for example while the keyboard closes.
class _AboveAnchor extends StatefulWidget {
  const _AboveAnchor({required this.anchor, required this.child});

  final GlobalKey anchor;
  final Widget child;

  @override
  State<_AboveAnchor> createState() => _AboveAnchorState();
}

class _AboveAnchorState extends State<_AboveAnchor> {
  Rect? _rect;

  Rect? _read() {
    final box = widget.anchor.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void _follow() {
    if (!mounted) return;
    final now = _read();
    if (now != _rect) setState(() => _rect = now);
    // Keep checking while the bar is still moving.
    if (now != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
    }
  }

  @override
  void initState() {
    super.initState();
    _rect = _read();
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final r = _rect;
    return Stack(
      children: [
        Positioned(
          left: r == null ? 12 : r.left.clamp(12.0, screen.width).toDouble(),
          right: 12,
          bottom: r == null
              ? 96
              : (screen.height - r.top + 8).clamp(12.0, screen.height),
          child: Align(alignment: Alignment.bottomLeft, child: widget.child),
        ),
      ],
    );
  }
}

class _AttachMenuCard extends StatelessWidget {
  const _AttachMenuCard({required this.actions, required this.style});

  final List<OmniAttachAction> actions;
  final OmniChatStyle style;

  @override
  Widget build(BuildContext context) {
    final s = style;
    final dark = s.brightness == Brightness.dark;
    return Material(
      color: dark ? const Color(0xFF2B2B2B) : Colors.white,
      elevation: 12,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 240, maxWidth: 300),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final a in actions)
                InkWell(
                  onTap: () => Navigator.pop(context, a),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: dark
                                ? const Color(0x1FFFFFFF)
                                : const Color(0xFFF0F1F0),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(a.icon, color: s.text, size: 22),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          a.label,
                          style: s.bodyText.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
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
    );
  }
}

/// A thumbnail (images) or file tile (everything else), with an optional
/// remove button.
class AttachmentPreview extends StatelessWidget {
  /// Creates a preview.
  const AttachmentPreview({
    super.key,
    required this.attachment,
    required this.style,
    this.onRemove,
    this.size = 64,
  });

  /// The file to show.
  final ChatAttachment attachment;

  /// Chat style.
  final OmniChatStyle style;

  /// Shows an "x" that calls this.
  final VoidCallback? onRemove;

  /// Height of the preview (and width of image thumbnails).
  final double size;

  @override
  Widget build(BuildContext context) {
    final a = attachment;
    final s = style;
    final radius = BorderRadius.circular(14);
    final Widget body;
    if (a.isImage && a.bytes != null) {
      body = ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          a.bytes!,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    } else {
      body = Container(
        height: size,
        constraints: const BoxConstraints(maxWidth: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: s.brightness == Brightness.dark
              ? const Color(0x14FFFFFF)
              : const Color(0xFFF4F5F4),
          borderRadius: radius,
          border: Border.all(color: s.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: a.isPdf ? const Color(0xFFEF4444) : s.accent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                a.isPdf
                    ? Symbols.picture_as_pdf_rounded
                    : a.isImage
                    ? Symbols.image_rounded
                    : a.isText
                    ? Symbols.description_rounded
                    : Symbols.draft_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: s.bodyText.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    a.extension.isEmpty ? 'File' : a.extension.toUpperCase(),
                    style: TextStyle(color: s.mutedText, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    if (onRemove == null) return body;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        body,
        Positioned(
          top: -6,
          right: -6,
          child: Material(
            color: s.text,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onRemove,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(
                  Symbols.close_rounded,
                  size: 14,
                  color: s.background,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
