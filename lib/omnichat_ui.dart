/// A complete AI chat app in one Flutter widget.
///
/// Start with [OmniChat], pick a [ChatProvider], and style it with
/// [OmniChatStyle].
library;

export 'src/controller.dart';
export 'src/models.dart';
export 'src/providers/builtin_providers.dart';
export 'src/providers/chat_provider.dart'
    show
        ChatProvider,
        ChatProviderException,
        parseSse,
        sseData,
        attachmentAsText;
export 'src/store.dart';
export 'src/style.dart';
export 'src/widgets/attachments.dart'
    show
        AttachmentPreview,
        OmniAttachAction,
        maxAttachmentBytes,
        showAttachMenu;
export 'src/widgets/brand.dart' show OmniLogo;
export 'src/widgets/omnichat.dart';
export 'src/widgets/parts.dart'
    show
        ChatSidebar,
        Composer,
        CopyButton,
        MarkdownBody,
        MessageView,
        TypingIndicator;
