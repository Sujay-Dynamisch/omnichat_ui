import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omnichat_ui/omnichat_ui.dart';

void main() {
  testWidgets('every interaction runs without framework errors', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    final c = OmniChatController(
      provider: DemoProvider(delay: const Duration(milliseconds: 5)),
      store: InMemoryChatStore(),
    );
    var style = OmniChatStyle.emerald();
    late StateSetter set;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, s) {
            set = s;
            return OmniChat(
              controller: c,
              style: style,
              suggestions: const ['Explain Flutter keys simply'],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explain Flutter keys simply'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'second');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    for (final st in [
      OmniChatStyle.midnight(),
      OmniChatStyle.bubbles(),
      OmniChatStyle.aurora(),
      OmniChatStyle.minimal(),
    ]) {
      set(() => style = st);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('Chats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chats'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explain Flutter keys simply').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Attach'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(350, 100));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField).last);
    tester.view.viewInsets = const FakeViewPadding(bottom: 600);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Attach'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(350, 100));
    await tester.pumpAndSettle();
    await c.send('third');
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    final user = find
        .byWidgetPredicate(
          (w) => w is MessageView && w.message.role == ChatRole.user,
        )
        .last;
    await tester.longPress(user);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'edited');
    await tester.tap(find.text('Send').last);
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    final bot = find
        .byWidgetPredicate(
          (w) => w is MessageView && w.message.role == ChatRole.assistant,
        )
        .last;
    await tester.longPress(bot);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Regenerate').last);
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chats'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search chats'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'ex');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
  });
}
