// Most apps still build on the framework's own Material library. OmniChat
// uses package:material_ui, so this checks it works inside such an app.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as fw;
import 'package:flutter_test/flutter_test.dart';
import 'package:omnichat_ui/omnichat_ui.dart';

void main() {
  testWidgets('works inside a framework MaterialApp', (tester) async {
    final c = OmniChatController(
      provider: DemoProvider(delay: Duration.zero),
      store: InMemoryChatStore(),
    );
    await tester.pumpWidget(
      fw.MaterialApp(
        theme: fw.ThemeData(colorSchemeSeed: const fw.Color(0xFF16A34A)),
        home: OmniChat(controller: c, style: OmniChatStyle.emerald()),
      ),
    );
    await tester.pumpAndSettle();

    // Type and send.
    await tester.enterText(find.byType(fw.EditableText), 'Hello');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.pumpAndSettle();
    expect(c.messages, hasLength(2));

    // + menu, then close it.
    await tester.tap(find.byTooltip('Attach'));
    await tester.pumpAndSettle();
    expect(find.text('Files'), findsOneWidget);
    await tester.tapAt(const Offset(400, 50));
    await tester.pumpAndSettle();

    // Long-press sheet and edit dialog.
    final user = find.byWidgetPredicate(
      (w) => w is MessageView && w.message.role == ChatRole.user,
    );
    await tester.longPress(user);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit message'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Drawer.
    await tester.tap(find.byTooltip('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('New chat'), findsOneWidget);

    // Rename through the drawer's popup menu.
    await tester.tap(find.byTooltip('More').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(700, 300)); // close the drawer
    await tester.pumpAndSettle();

    // Model picker popup.
    await tester.tap(find.byTooltip('Choose model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('demo-smart').last);
    await tester.pumpAndSettle();
    expect(c.model, 'demo-smart');
  });
}
