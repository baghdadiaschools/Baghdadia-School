import 'package:baghdadia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show TestApi;

class PreviewApi extends Api {
  Data preferences = {};
  @override
  Future<void> init() async {}
  @override
  Future<Data> call(String action, [Data body = const {}]) async {
    if (action == 'login') return {'session': 'guest_example', 'guest': true};
    if (action == 'prefs') {
      preferences = {...preferences, ...body['prefs']};
      return {'prefs': preferences};
    }
    if (action == 'state') {
      return (TestApi(guestRole!)..preferences = preferences).call(action);
    }
    return super.call(action, body);
  }
}

void main() {
  testWidgets('Guest switches isolated views without restoring a session', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final api = PreviewApi();
    await t.pumpWidget(School(api: api));
    await t.pumpAndSettle();
    final s = t.state<SchoolState>(find.byType(School));
    await s.login('test only');
    await t.pumpAndSettle();
    expect(s.student, isTrue);
    expect(find.text('ضيف · للعرض فقط'), findsOneWidget);
    await expectLater(api.call('account'), throwsA('guestReadOnly'));
    for (final lang in ['ar', 'en']) {
      if (lang == 'en') t.view.physicalSize = const Size(1440, 900);
      await s.savePref('lang', lang);
      await t.pumpAndSettle();
      for (final role in ['teacher', 'admin', 'student']) {
        await t.tap(find.byKey(ValueKey('guest-$role')));
        await t.pumpAndSettle();
        expect(s.role, role);
        expect(s.page, 'home');
        for (final text in [
          'Teaching overview',
          'My school',
          'School Overview',
          'مدرستي',
          'لوحة المدرّس',
          'نظرة عامة على المدرسة',
        ]) {
          expect(find.text(text), findsNothing);
        }
        expect(t.takeException(), isNull);
      }
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(School(api: PreviewApi()));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('login')), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Full volume by default and explicit audio preferences win', (
    t,
  ) async {
    final api = TestApi('student');
    await t.pumpWidget(School(api: api));
    await t.pumpAndSettle();
    final s = t.state<SchoolState>(find.byType(School));
    expect(s.soundEnabled, isTrue);
    expect(s.effectVolume, 1.0);
    await s.savePref('volume', 0.25);
    await s.savePref('sound', false);
    await s.sync();
    expect(s.soundEnabled, isFalse);
    expect(s.effectVolume, 0.25);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
