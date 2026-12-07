## 0.2.0

- **Migrated to `package:material_ui`**, Flutter's new home for the Material widgets. This clears the `package:flutter/material.dart` deprecation notices on Flutter 3.48 and newer.
- **Requires Flutter 3.47 or newer** (Dart 3.13), the minimum for `material_ui`.
- Works in apps on either Material library: when the app's `MaterialApp` comes from `package:flutter/material.dart`, OmniChat adds the `material_ui` localizations it needs, in the app's language when supported.
- The long-press message menu is now a custom sheet, so it opens correctly in both kinds of app.

## 0.1.0

- First release: `OmniChat` widget with streaming replies, saved conversations, searchable sidebar, model picker, edit, regenerate and stop.
- Providers: OpenAI (and OpenAI-compatible), Anthropic, Gemini, and a key-free `DemoProvider`.
- Photos, camera and file attachments through a built-in + menu (`OmniAttachAction`), sent to OpenAI, Anthropic and Gemini as images, PDFs or inlined text.
- Styles: `emerald`, `midnight`, `minimal`, `bubbles`, `aurora` and `fromTheme`, plus builders to replace any part.
- Bundled Inter font and Material Symbols (rounded) icons.
- Cloudflare Worker proxy template to keep API keys off the device.
