import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omnichat_ui/omnichat_ui.dart';
import 'package:omnichat_ui/src/widgets/highlight.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A mock client that answers every request with [sse] as an event stream.
http.Client sseClient(
  String sse, {
  int status = 200,
  void Function(http.Request)? onRequest,
}) => MockClient.streaming((request, body) async {
  onRequest?.call(request as http.Request);
  return http.StreamedResponse(Stream.value(utf8.encode(sse)), status);
});

class FailingProvider extends ChatProvider {
  @override
  String get name => 'Failing';
  @override
  List<String> get models => const ['x'];
  @override
  Stream<String> streamReply(
    List<ChatMessage> history, {
    required String model,
    String? systemPrompt,
  }) async* {
    yield 'partial ';
    throw ChatProviderException('quota exceeded');
  }
}

/// Streams [chunks] only when [release] completes, to test stop().
class SlowProvider extends ChatProvider {
  final release = Completer<void>();
  @override
  String get name => 'Slow';
  @override
  List<String> get models => const ['slow'];
  @override
  Stream<String> streamReply(
    List<ChatMessage> history, {
    required String model,
    String? systemPrompt,
  }) async* {
    yield 'first ';
    await release.future;
    yield 'second';
  }
}

Future<void> drain(OmniChatController c) async {
  while (c.isGenerating) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('parseSse', () {
    test('handles chunk boundaries, blank lines and [DONE]', () async {
      final out = await parseSse(
        Stream.fromIterable([
          'data: {"a"',
          ':1}\n\nevent: x\ndata: two\n',
          'data: [DONE]\n',
        ]),
      ).toList();
      expect(out, ['{"a":1}', 'two']);
    });
  });

  group('providers', () {
    test('OpenAI streams deltas and sends system prompt + auth', () async {
      late http.Request sent;
      final p = OpenAIProvider(
        apiKey: 'k',
        client: sseClient(
          'data: {"choices":[{"delta":{"content":"Hel"}}]}\n\n'
          'data: {"choices":[{"delta":{"content":"lo"}}]}\n\ndata: [DONE]\n\n',
          onRequest: (r) => sent = r,
        ),
      );
      final text = await p
          .streamReply(
            [ChatMessage(role: ChatRole.user, content: 'hi')],
            model: 'm',
            systemPrompt: 'be nice',
          )
          .join();
      expect(text, 'Hello');
      expect(sent.headers['authorization'], 'Bearer k');
      final body = jsonDecode(sent.body) as Map;
      expect((body['messages'] as List).first, {
        'role': 'system',
        'content': 'be nice',
      });
    });

    test('Anthropic streams text deltas', () async {
      final p = AnthropicProvider(
        apiKey: 'k',
        client: sseClient(
          'event: content_block_delta\ndata: {"type":"content_block_delta","delta":{"type":"text_delta","text":"Hi"}}\n\n'
          'data: {"type":"message_stop"}\n\n',
        ),
      );
      expect(
        await p.streamReply([
          ChatMessage(role: ChatRole.user, content: 'x'),
        ], model: 'm').join(),
        'Hi',
      );
    });

    test('Gemini streams candidate parts', () async {
      final p = GeminiProvider(
        apiKey: 'k',
        client: sseClient(
          'data: {"candidates":[{"content":{"parts":[{"text":"Yo"}]}}]}\n\n',
        ),
      );
      expect(
        await p.streamReply([
          ChatMessage(role: ChatRole.user, content: 'x'),
        ], model: 'm').join(),
        'Yo',
      );
    });

    group('attachments', () {
      final png = ChatAttachment(
        name: 'cat.png',
        bytes: Uint8List.fromList([1, 2, 3]),
      );
      final pdf = ChatAttachment(
        name: 'spec.pdf',
        bytes: Uint8List.fromList([4, 5]),
      );
      final txt = ChatAttachment(
        name: 'notes.md',
        bytes: Uint8List.fromList(utf8.encode('# Notes')),
      );
      final msg = ChatMessage(
        role: ChatRole.user,
        content: 'look',
        attachments: [png, pdf, txt],
      );

      Future<Map> body(ChatProvider Function(http.Client) make) async {
        late http.Request sent;
        final p = make(sseClient('', onRequest: (r) => sent = r));
        await p.streamReply([msg], model: 'm').drain<void>();
        return jsonDecode(sent.body) as Map;
      }

      test('guesses mime types', () {
        expect(png.mimeType, 'image/png');
        expect(png.isImage, isTrue);
        expect(pdf.isPdf, isTrue);
        expect(txt.isText, isTrue);
      });

      test('OpenAI sends image_url, file and inlined text parts', () async {
        final b = await body((c) => OpenAIProvider(apiKey: 'k', client: c));
        final parts = ((b['messages'] as List).last as Map)['content'] as List;
        expect(parts.map((p) => (p as Map)['type']), [
          'image_url',
          'file',
          'text',
          'text',
        ]);
        expect(jsonEncode(parts[0]), contains('data:image/png;base64,AQID'));
        expect(jsonEncode(parts[2]), contains('# Notes'));
        expect((parts.last as Map)['text'], 'look');
      });

      test('Anthropic sends image and document blocks', () async {
        final b = await body((c) => AnthropicProvider(apiKey: 'k', client: c));
        final parts = ((b['messages'] as List).last as Map)['content'] as List;
        expect(parts.map((p) => (p as Map)['type']), [
          'image',
          'document',
          'text',
          'text',
        ]);
        expect(
          ((parts[1] as Map)['source'] as Map)['media_type'],
          'application/pdf',
        );
      });

      test('Gemini sends inline_data parts', () async {
        final b = await body((c) => GeminiProvider(apiKey: 'k', client: c));
        final parts = ((b['contents'] as List).last as Map)['parts'] as List;
        expect((parts[0] as Map)['inline_data'], {
          'mime_type': 'image/png',
          'data': 'AQID',
        });
        expect((parts.last as Map)['text'], 'look');
      });

      test('controller sends attachments without text', () async {
        final c = OmniChatController(
          provider: DemoProvider(delay: Duration.zero),
          store: InMemoryChatStore(),
        );
        await c.send('', attachments: [png]);
        await drain(c);
        expect(c.messages.first.attachments.single.name, 'cat.png');
        expect(c.current!.title, 'cat.png');
        expect(c.messages.last.status, MessageStatus.done);
      });

      test('attachments persist by name only', () {
        final json = msg.toJson();
        final back = ChatMessage.fromJson(json);
        expect(back.attachments.map((a) => a.name), [
          'cat.png',
          'spec.pdf',
          'notes.md',
        ]);
        expect(back.attachments.first.bytes, isNull);
      });
    });

    test('HTTP errors surface the API message', () async {
      final p = OpenAIProvider(
        apiKey: 'bad',
        client: sseClient(
          '{"error":{"message":"Invalid API key"}}',
          status: 401,
        ),
      );
      expect(
        p.streamReply([
          ChatMessage(role: ChatRole.user, content: 'x'),
        ], model: 'm').join(),
        throwsA(
          isA<ChatProviderException>().having(
            (e) => e.message,
            'message',
            'Invalid API key (401)',
          ),
        ),
      );
    });
  });

  group('production hardening', () {
    test('a server that never answers times out with a clear error', () {
      final never = MockClient.streaming(
        (_, _) => Completer<http.StreamedResponse>().future,
      );
      expect(
        sseData(
          never,
          http.Request('POST', Uri.parse('https://x.dev')),
          responseTimeout: const Duration(milliseconds: 50),
        ).toList(),
        throwsA(
          isA<ChatProviderException>().having(
            (e) => e.message,
            'message',
            contains('too long'),
          ),
        ),
      );
    });

    test('HTML error pages are not dumped into the chat', () async {
      final p = OpenAIProvider(
        apiKey: 'k',
        client: sseClient('<html>${'x' * 5000}</html>', status: 502),
      );
      expect(
        p.streamReply([
          ChatMessage(role: ChatRole.user, content: 'x'),
        ], model: 'm').join(),
        throwsA(
          isA<ChatProviderException>().having(
            (e) => e.message,
            'message',
            'Request failed (502)',
          ),
        ),
      );
    });

    test('LocalChatStore keeps only the most recent chats', () async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalChatStore(maxConversations: 2);
      final now = DateTime.now();
      await store.save([
        for (var i = 0; i < 3; i++)
          Conversation(title: 'c$i')..updatedAt = now.add(Duration(minutes: i)),
      ]);
      expect(
        (await store.load()).map((c) => c.title),
        unorderedEquals(['c1', 'c2']),
      );
    });

    test('code blocks are syntax highlighted', () {
      final spans = highlightCode('final x = 1;', 'dart', Brightness.light);
      expect(spans.length, greaterThan(1));
      expect(highlightCode('plain', 'nope', Brightness.light), hasLength(1));
    });
  });

  group('OmniChatController', () {
    test('listeners see isGenerating as soon as the reply appears', () async {
      final c = OmniChatController(
        provider: SlowProvider(),
        store: InMemoryChatStore(),
      );
      final seen = <bool>[];
      c.addListener(() {
        if (c.messages.isNotEmpty) seen.add(c.isGenerating);
      });
      await c.send('hi');
      expect(seen.first, isTrue);
      c.stop();
    });

    OmniChatController make(ChatProvider p, [ChatStore? s]) =>
        OmniChatController(provider: p, store: s ?? InMemoryChatStore());

    test(
      'send streams a reply, titles and persists the conversation',
      () async {
        final store = InMemoryChatStore();
        final c = make(DemoProvider(delay: Duration.zero), store);
        await c.send('Explain Flutter keys simply');
        await drain(c);
        expect(c.messages, hasLength(2));
        expect(c.messages.last.status, MessageStatus.done);
        expect(c.messages.last.content, contains('Explain Flutter keys'));
        expect(c.current!.title, 'Explain Flutter keys simply');

        final reloaded = make(DemoProvider(), store);
        await reloaded.ready;
        expect(reloaded.conversations.single.messages, hasLength(2));
      },
    );

    test('errors are captured on the message and retry works', () async {
      final c = make(FailingProvider());
      await c.send('hi');
      await drain(c);
      expect(c.messages.last.status, MessageStatus.error);
      expect(c.messages.last.error, 'quota exceeded');
      expect(c.messages.last.content, 'partial ');

      c.provider = DemoProvider(delay: Duration.zero);
      c.regenerate();
      await drain(c);
      expect(c.messages, hasLength(2));
      expect(c.messages.last.status, MessageStatus.done);
    });

    test('stop keeps partial text and marks it stopped', () async {
      final slow = SlowProvider();
      final c = make(slow);
      await c.send('hi');
      await Future<void>.delayed(Duration.zero);
      expect(c.isGenerating, isTrue);
      c.stop();
      expect(c.isGenerating, isFalse);
      expect(c.messages.last.status, MessageStatus.stopped);
      expect(c.messages.last.content, 'first ');
    });

    test('editAndResend truncates and asks again', () async {
      final c = make(DemoProvider(delay: Duration.zero));
      await c.send('one');
      await drain(c);
      c.editAndResend(c.messages.first.id, 'two');
      await drain(c);
      expect(c.messages.map((m) => m.role), [
        ChatRole.user,
        ChatRole.assistant,
      ]);
      expect(c.messages.first.content, 'two');
    });

    test('newChat, select, rename and delete', () async {
      final c = make(DemoProvider(delay: Duration.zero));
      await c.send('first');
      await drain(c);
      final id = c.current!.id;
      c.newChat();
      expect(c.current, isNull);
      await c.send('second');
      await drain(c);
      expect(c.conversations, hasLength(2));
      c.select(id);
      expect(c.current!.title, 'first');
      c.rename(id, 'Renamed');
      expect(c.conversations.firstWhere((x) => x.id == id).title, 'Renamed');
      c.delete(id);
      expect(c.current, isNull);
      expect(c.conversations, hasLength(1));
    });
  });

  testWidgets('OmniChat sends a suggestion and renders the reply', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OmniChat(
          provider: DemoProvider(delay: Duration.zero),
          store: InMemoryChatStore(),
          style: OmniChatStyle.midnight(),
          greeting: 'Hello there',
          suggestions: const ['Tell me a joke'],
        ),
      ),
    );
    expect(find.text('Hello there'), findsOneWidget);
    await tester.tap(find.text('Tell me a joke'));
    for (var i = 0; i < 300; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(find.text('Hello there'), findsNothing);
    expect(find.text('Tell me a joke'), findsOneWidget); // the user message
    expect(find.byTooltip('Regenerate'), findsOneWidget);
  });

  testWidgets('builders can replace parts of the UI', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OmniChat(
          provider: DemoProvider(),
          store: InMemoryChatStore(),
          style: OmniChatStyle.bubbles(),
          emptyStateBuilder: (context, controller, _) =>
              const Text('Custom empty'),
          headerBuilder: (context, controller, defaultView) =>
              Column(children: [const Text('Banner'), defaultView]),
        ),
      ),
    );
    expect(find.text('Custom empty'), findsOneWidget);
    expect(find.text('Banner'), findsOneWidget);
    expect(find.text('demo-fast'), findsOneWidget); // default header kept
  });

  testWidgets('the + menu opens just above the input bar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OmniChat(
          provider: DemoProvider(),
          store: InMemoryChatStore(),
          style: OmniChatStyle.emerald(),
          attachActions: [
            OmniAttachAction(
              icon: Icons.photo,
              label: 'Photos',
              pick: () async => const [],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(Composer));
    await tester.tap(find.byTooltip('Attach'));
    await tester.pumpAndSettle();
    final item = tester.getRect(find.text('Photos'));
    expect(item.bottom, lessThan(bar.top + 24));
    expect(bar.top - item.bottom, lessThan(120));
  });

  testWidgets('a sent question moves to the top, reply streams below', (
    tester,
  ) async {
    final c = OmniChatController(
      provider: DemoProvider(delay: Duration.zero),
      store: InMemoryChatStore(),
    );
    await tester.pumpWidget(MaterialApp(home: OmniChat(controller: c)));
    await tester.pumpAndSettle();
    await c.send('Earlier question');
    await tester.pumpAndSettle();
    await c.send('Latest question ${'and more words ' * 4}');
    await tester.pumpAndSettle();

    final q = tester.getRect(find.textContaining('Latest question').first);
    final bar = tester.getRect(find.byType(Composer));
    expect(q.top, lessThan(150), reason: 'question pinned near the top');
    expect(
      find.text('Earlier question'),
      findsNothing,
      reason: 'scrolled above',
    );
    expect(bar.top - q.bottom, greaterThan(200), reason: 'reply area below it');
  });

  testWidgets('the first question of a new chat also stays at the top', (
    tester,
  ) async {
    final c = OmniChatController(
      provider: DemoProvider(delay: Duration.zero),
      store: InMemoryChatStore(),
    );
    await tester.pumpWidget(MaterialApp(home: OmniChat(controller: c)));
    await tester.pumpAndSettle();
    await c.send('Very first question');
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Very first question')).top, lessThan(150));
  });
}
