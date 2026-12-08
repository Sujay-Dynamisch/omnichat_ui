<div align="center">

<img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/logo.png" alt="OmniChat logo" width="96">

<h1>OmniChat</h1>

<p><b>A complete AI chat app in one Flutter widget.</b><br>
Streaming replies, saved chats, photos and files, any model, any look.</p>

<p>
<a href="https://pub.dev/packages/omnichat_ui"><img src="https://img.shields.io/pub/v/omnichat_ui?style=flat-square&logo=dart&logoColor=white&label=pub&color=16A34A" alt="pub version"></a>
<a href="https://pub.dev/packages/omnichat_ui/score"><img src="https://img.shields.io/pub/points/omnichat_ui?style=flat-square&color=16A34A" alt="pub points"></a>
<a href="https://github.com/Sujay-Dynamisch/omnichat_ui/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/Sujay-Dynamisch/omnichat_ui/ci.yml?branch=main&style=flat-square&label=tests" alt="tests"></a>
<a href="https://github.com/Sujay-Dynamisch/omnichat_ui/stargazers"><img src="https://img.shields.io/github/stars/Sujay-Dynamisch/omnichat_ui?style=flat-square&color=16A34A" alt="GitHub stars"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-16A34A?style=flat-square" alt="MIT license"></a>
</p>

<p>
<a href="https://sujay-dynamisch.github.io/omnichat_ui/"><b>Live demo</b></a> ·
<a href="#-quick-start"><b>Quick start</b></a> ·
<a href="#-make-it-yours"><b>Customize</b></a> ·
<a href="https://pub.dev/documentation/omnichat_ui/latest/"><b>API docs</b></a> ·
<a href="https://github.com/Sujay-Dynamisch/omnichat_ui/issues/new/choose"><b>Report a bug</b></a>
</p>

<img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/hero.png" alt="OmniChat on three phones: the home screen, a chat with a table and code, and the dark Midnight style" width="100%">

</div>

```dart
OmniChat(provider: OpenAIProvider(apiKey: 'sk-...'))
```

That one line gives your app a full assistant screen: streaming markdown replies, a searchable chat history, a model picker, photo and file uploads, and edit, regenerate and stop. You write no UI code unless you want to.

<br>

## ✨ Features

<table>
<tr>
<td width="33%" valign="top">

### ⚡ Streaming
Replies appear word by word, with markdown, tables and code blocks that have a copy button. Your question moves to the top and the answer flows in below it.

</td>
<td width="33%" valign="top">

### 📎 Photos and files
A built-in **+** menu for Camera, Photos and Files. Images and PDFs go to vision models, and text and code files are sent as text.

</td>
<td width="33%" valign="top">

### 🔌 Any model
OpenAI, Anthropic and Gemini built in. Ollama, OpenRouter, Groq, LM Studio and any other OpenAI-compatible API work by changing one URL.

</td>
</tr>
<tr>
<td valign="top">

### 💾 Saved chats
History is saved on the device by default, in a searchable drawer grouped by date. Plug in your own store to sync with Firebase, Supabase or your API.

</td>
<td valign="top">

### 🎨 Any look
Five built-in styles, or one that follows your app's theme. Every part, from messages to the input bar, can be replaced with your own widget.

</td>
<td valign="top">

### 🔒 Keys stay safe
A ready-made Cloudflare Worker proxy keeps your API key on the server, not in your app. It deploys in about two minutes on the free tier.

</td>
</tr>
</table>

<br>

## 🚀 Quick start

**1. Install**

```bash
flutter pub add omnichat_ui material_ui
```

**2. Add the widget.** `DemoProvider` streams sample replies, so you can try the UI without an API key:

```dart
import 'package:material_ui/material_ui.dart';
import 'package:omnichat_ui/omnichat_ui.dart';

void main() => runApp(MaterialApp(
      home: OmniChat(
        provider: DemoProvider(),
        style: OmniChatStyle.emerald(),
      ),
    ));
```

**3. Connect a real model** when you're ready:

```dart
OmniChat(provider: OpenAIProvider(apiKey: key));
```

> [!TIP]
> Try it in your browser first: **[open the live demo](https://sujay-dynamisch.github.io/omnichat_ui/)**.

<br>

## 📸 Screens

<table>
<tr>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/emerald_home.png" width="220" alt="Home screen with greeting and suggestions"><br><sub><b>Home</b>: greeting and suggestions</sub></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/emerald_menu.png" width="220" alt="The plus menu with Camera, Photos and Files"><br><sub><b>+ menu</b>: camera, photos, files</sub></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/emerald_file.png" width="220" alt="A PDF attached to a message and its summary"><br><sub><b>Files</b>: ask about a PDF</sub></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/emerald_drawer.png" width="220" alt="Chat history drawer"><br><sub><b>History</b>: search, rename, delete</sub></td>
</tr>
</table>

<p align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/desktop.png" width="100%" alt="OmniChat on a wide screen with the chat list always visible"><br><sub>On tablets, desktop and web, the chat list stays open beside the chat.</sub></p>

<br>

## 🔌 Providers

```dart
OmniChat(provider: OpenAIProvider(apiKey: key));
OmniChat(provider: AnthropicProvider(apiKey: key));
OmniChat(provider: GeminiProvider(apiKey: key));

// Anything OpenAI-compatible: change the base URL.
OmniChat(provider: OpenAIProvider(
  baseUrl: 'http://localhost:11434/v1', // Ollama
  models: ['llama3.2', 'qwen2.5'],
));
```

| Provider | Streaming | Images | PDFs | Text and code files |
|---|:---:|:---:|:---:|:---:|
| `OpenAIProvider` | ✅ | ✅ | ✅ | ✅ |
| `AnthropicProvider` | ✅ | ✅ | ✅ | ✅ |
| `GeminiProvider` | ✅ | ✅ | ✅ | ✅ |
| `DemoProvider` (no key) | ✅ | n/a | n/a | n/a |

Whether a file is understood still depends on the model you pick. For example, a text-only model ignores images.

<details>
<summary><b>Bring your own backend</b></summary>

<br>

Extend `ChatProvider` and implement one method:

```dart
class MyBackend extends ChatProvider {
  @override
  String get name => 'My backend';

  @override
  List<String> get models => const ['house-model'];

  @override
  Stream<String> streamReply(
    List<ChatMessage> history, {
    required String model,
    String? systemPrompt,
  }) async* {
    // Call your API and yield text chunks as they arrive.
    yield 'Hello ';
    yield 'from my backend!';
  }
}
```

</details>

<br>

## 🔒 Keep your API key safe

> [!WARNING]
> An API key inside a mobile or web app can be extracted in minutes. Use `apiKey` only for prototypes.

For production, deploy the included **[Cloudflare Worker proxy](proxy/worker.js)**. It holds your key on the server and checks an app token:

```dart
OmniChat(
  provider: OpenAIProvider(
    baseUrl: 'https://omnichat-proxy.you.workers.dev/v1',
    headers: {'x-app-token': 'your-app-token'},
  ),
)
```

The proxy is locked down by default:

| Protection | How |
|---|---|
| No open proxy | Refuses to run until `APP_TOKEN` and `UPSTREAM_KEY` are set, and compares the token in constant time |
| Only chat | Forwards only the provider's chat-streaming endpoint; every other path returns 404 |
| No leaks | Forwards only the headers the provider needs, so cookies don't pass through in either direction |
| Size limit | Rejects requests over `MAX_BODY_BYTES` (32 MB by default) |
| Optional limits | `ALLOWED_MODELS` restricts which models can be used; `ALLOWED_ORIGINS` restricts which websites can call it |

For a public app, also add Cloudflare rate limiting in front of the worker, since a token shipped in an app can still be extracted.

<br>

## 🎨 Make it yours

### Pick a style

<table>
<tr>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/emerald_chat.png" width="170" alt="Emerald style"><br><code>emerald()</code></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/midnight_chat.png" width="170" alt="Midnight style"><br><code>midnight()</code></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/aurora_chat.png" width="170" alt="Aurora style"><br><code>aurora()</code></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/bubbles_chat.png" width="170" alt="Bubbles style"><br><code>bubbles()</code></td>
<td align="center"><img src="https://raw.githubusercontent.com/Sujay-Dynamisch/omnichat_ui/main/doc/screens/minimal_chat.png" width="170" alt="Minimal style"><br><code>minimal()</code></td>
</tr>
</table>

| Style | Look |
|---|---|
| `OmniChatStyle.emerald()` | Bright, green accent, floating round controls |
| `OmniChatStyle.midnight()` | Warm dark theme, amber accent, serif greeting |
| `OmniChatStyle.aurora()` | Dark gradient with see-through surfaces |
| `OmniChatStyle.bubbles()` | Messenger-style bubbles with avatars |
| `OmniChatStyle.minimal()` | Clean, light and neutral |
| `OmniChatStyle.fromTheme(Theme.of(context))` | Follows your app's Material theme (the default) |

Change any detail with `copyWith`:

```dart
OmniChat(
  provider: provider,
  style: OmniChatStyle.midnight().copyWith(
    accent: Colors.teal,
    layout: MessageLayout.bubbles,
    composerRadius: 12,
    logo: Image.asset('assets/logo.png', height: 40),
  ),
)
```

Every preset uses **Inter**, which ships with the package, so text looks the same on every device. Pass `fontFamily: null` to use your app's font. Icons are Material Symbols (rounded).

### Configure the experience

```dart
OmniChat(
  provider: provider,
  systemPrompt: 'You are a friendly cooking assistant.',
  title: 'Chef',                       // heading of the chat list
  greeting: "What's cooking?",         // default changes with the time of day
  suggestions: ['Quick dinner ideas', 'Vegan desserts'],
  placeholder: 'Ask about any recipe',
  onVoice: startDictation,             // shows a mic button
  headerActions: [IconButton(icon: Icon(Icons.settings), onPressed: openSettings)],
  sidebarFooter: TextButton(onPressed: upgrade, child: Text('Upgrade')),
  showSidebar: true,
  showModelPicker: true,
)
```

### Attach photos and files

The **+** button opens a menu just above the input bar with Camera (Android and iOS), Photos and Files. Picked files show above the input bar and are sent with the message. Choose your own actions, or add a cloud picker:

```dart
OmniChat(
  provider: provider,
  attachActions: [
    OmniAttachAction.photos,
    OmniAttachAction.files,
    OmniAttachAction(
      icon: Icons.cloud_outlined,
      label: 'Google Drive',
      pick: () => myDrivePicker(), // returns List<ChatAttachment>
    ),
  ],
)
```

Pass `onAttach` to handle the **+** button yourself, or `attachActions: []` to hide it. Files over 20 MB are skipped. Only file names are saved with the chat history, not the file contents.

### Replace any part

Every section has a builder that receives the default widget, so you can wrap it, restyle it or swap it out:

```dart
OmniChat(
  provider: provider,
  messageBuilder: (context, message, defaultView) =>
      message.role == ChatRole.assistant ? Card(child: defaultView) : defaultView,
  emptyStateBuilder: (context, controller, _) => MyOnboarding(),
  composerBuilder: (context, controller, defaultView) => Column(
    children: [MyQuickActions(onTap: controller.send), defaultView],
  ),
  headerBuilder: (context, controller, defaultView) => defaultView,
  sidebarBuilder: (context, controller, defaultView) => defaultView,
)
```

### Drive it from code

```dart
final chat = OmniChatController(provider: provider);

OmniChat(controller: chat);

chat.send('Summarize my notes');
chat.stop();
chat.regenerate();
chat.newChat();
chat.model = 'gpt-4o';
```

### Save history anywhere

Chats are saved on the device by default (`LocalChatStore`, which works on every platform). To sync them to Firebase, Supabase or your own API, implement `ChatStore`. It has two methods, `load` and `save`.

<br>

## 📱 Platforms

| Android | iOS | Web | macOS | Windows | Linux |
|:---:|:---:|:---:|:---:|:---:|:---:|
| ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

Requires **Flutter 3.47 or newer**. OmniChat is built on [`material_ui`](https://pub.dev/packages/material_ui), Flutter's new Material library, and works whether your app imports `package:material_ui/material_ui.dart` or the older `package:flutter/material.dart`. On Flutter 3.44 to 3.46, use `omnichat_ui: ^0.1.0`.

<details>
<summary><b>Setup for the photo and file pickers</b></summary>

<br>

**iOS**: add these keys to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Take a photo to send in the chat.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Pick photos to send in the chat.</string>
```

**macOS**: add `com.apple.security.files.user-selected.read-only` to both entitlements files.

**Android, web, Windows and Linux**: no setup needed.

</details>

<br>

## ❓ FAQ

<details>
<summary><b>Is this an official ChatGPT, Claude or Gemini app?</b></summary>
<br>
No. OmniChat is an independent open-source UI kit. It talks to those companies' public APIs using your own key or proxy.
</details>

<details>
<summary><b>Does it work offline or with local models?</b></summary>
<br>
Yes. Point <code>OpenAIProvider</code> at Ollama or LM Studio on your network. Chat history is stored on the device.
</details>

<details>
<summary><b>Can I use my own design system?</b></summary>
<br>
Yes. Use <code>OmniChatStyle.fromTheme</code> to follow your Material theme, override colors with <code>copyWith</code>, or replace whole sections with the builders.
</details>

<details>
<summary><b>How do I show tool calls, images from the model, or citations?</b></summary>
<br>
Use <code>messageBuilder</code> to render any message your way. Built-in support is on the roadmap.
</details>

<br>

## 🗺️ Roadmap

- [x] Streaming markdown, tables and code blocks
- [x] OpenAI, Anthropic, Gemini and OpenAI-compatible providers
- [x] Photo, camera and file attachments
- [x] Five styles plus builders for every part
- [ ] Built-in voice input
- [ ] Tool calls and citation cards
- [ ] Images generated by the model
- [ ] Translations of the built-in labels

Have an idea? [Open a feature request](https://github.com/Sujay-Dynamisch/omnichat_ui/issues/new?template=feature_request.yml).

<br>

## 🤝 Contributing

Contributions are welcome, from typo fixes to new providers. Read the [contributing guide](CONTRIBUTING.md) to get set up. Please follow the [code of conduct](CODE_OF_CONDUCT.md).

If OmniChat saves you time, **a ⭐ on GitHub** helps other Flutter developers find it.

<a href="https://star-history.com/#Sujay-Dynamisch/omnichat_ui&Date">
  <img src="https://api.star-history.com/svg?repos=Sujay-Dynamisch/omnichat_ui&type=Date" alt="Star history chart" width="600">
</a>

## 📄 License

[MIT](LICENSE). The bundled Inter font is licensed under the [SIL Open Font License 1.1](assets/fonts/OFL.txt).
