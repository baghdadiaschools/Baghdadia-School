import 'package:baghdadia/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show TestApi;

void main() {
  for (final mode in ['dark', 'light']) {
    testWidgets('Sign-in labels, contrast, keyboard and direction in $mode', (
      t,
    ) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final semantics = t.ensureSemantics();
      final api = TestApi('student')
        ..preferences = {'theme': mode, 'motion': 'reduced'};
      await t.pumpWidget(School(api: api));
      await t.pumpAndSettle();
      final s = t.state<SchoolState>(find.byType(School));
      await s.clear();
      await t.pumpAndSettle();
      for (final locale in ['ar', 'en']) {
        expect(s.ar, locale == 'ar');
        expect(
          Theme.of(t.element(find.byType(TextField))).brightness.name,
          mode,
        );
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(textContrastGuideline));
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        expect(FocusManager.instance.primaryFocus?.context, isNotNull);
        if (locale == 'ar') {
          await t.ensureVisible(find.text('English'));
          await t.tap(find.text('English'));
          await t.pumpAndSettle();
        }
      }
      await t.ensureVisible(find.text('Privacy'));
      await t.tap(find.text('Privacy'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      semantics.dispose();
    });
  }
  testWidgets(
    'Admin authenticator accepts Arabic digits and validates length',
    (t) async {
      await t.pumpWidget(School(api: TestApi('admin')));
      await t.pumpAndSettle();
      final s = t.state<SchoolState>(find.byType(School));
      final result = s.promptSecret(otp: true);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextFormField), '١٢');
      await t.tap(find.text('متابعة'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await t.enterText(find.byType(TextFormField), '١٢٣٤٥٦');
      await t.tap(find.text('متابعة'));
      await t.pumpAndSettle();
      expect(await result, '123456');
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
