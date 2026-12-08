import 'package:material_ui/material_ui.dart';
import 'package:omnichat_ui/omnichat_ui.dart';

/// Run with a real model:
///   flutter run --dart-define=OPENAI_API_KEY=sk-...
///   flutter run --dart-define=ANTHROPIC_API_KEY=...
///   flutter run --dart-define=GEMINI_API_KEY=...
/// Without a key, the demo provider streams sample replies.
/// For production apps, use a proxy instead of shipping keys (see README).
void main() => runApp(const ExampleApp());

ChatProvider _provider() {
  const openai = String.fromEnvironment('OPENAI_API_KEY');
  const anthropic = String.fromEnvironment('ANTHROPIC_API_KEY');
  const gemini = String.fromEnvironment('GEMINI_API_KEY');
  if (openai.isNotEmpty) return OpenAIProvider(apiKey: openai);
  if (anthropic.isNotEmpty) return AnthropicProvider(apiKey: anthropic);
  if (gemini.isNotEmpty) return GeminiProvider(apiKey: gemini);
  return DemoProvider();
}

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final _provider0 = _provider();
  String _style = 'emerald';

  static final _styles = <String, OmniChatStyle Function()>{
    'emerald': OmniChatStyle.emerald,
    'midnight': OmniChatStyle.midnight,
    'minimal': OmniChatStyle.minimal,
    'bubbles': OmniChatStyle.bubbles,
    'aurora': OmniChatStyle.aurora,
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OmniChat',
      debugShowCheckedModeBanner: false,
      home: Builder(
        builder: (context) => OmniChat(
          provider: _provider0,
          style: _styles[_style]!(),
          suggestions: const [
            'Explain Flutter keys simply',
            'Write a Dart extension for dates',
            'Plan a 3-day trip to Goa',
          ],
          onVoice: () => _toast(context, 'Hook up speech-to-text here'),
          headerActions: [
            PopupMenuButton<String>(
              tooltip: 'Style',
              icon: Icon(
                Icons.palette_outlined,
                color: _styles[_style]!().mutedText,
              ),
              initialValue: _style,
              onSelected: (s) => setState(() => _style = s),
              itemBuilder: (_) => [
                for (final s in _styles.keys)
                  PopupMenuItem(value: s, child: Text(s)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _toast(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
