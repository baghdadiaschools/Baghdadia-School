import 'package:baghdadia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show TestApi;

class PreviewApi extends Api {
  Data preferences = {};
  String today = '2026-12-12', tomorrow = '2026-12-13';
  int delay = 86400000;
  bool connected = true;
  bool beforeNoon = false;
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
      if (!connected) throw 'offline';
      final data = await (TestApi(
        guestRole!,
      )..preferences = preferences).call(action);
      data['today'] = today;
      data['tomorrow'] = tomorrow;
      data['scheduleDate'] = beforeNoon ? today : tomorrow;
      data['rolloverMs'] = delay;
      if (guestRole == 'student') {
        final weekday = DateTime.parse(data['scheduleDate']).weekday % 7;
        data['calendar'] = {'school': weekday < 5};
        data['classes'] = [
          {'id': 1, 'name': 'الرابع الإعدادي'},
        ];
        data['sections'] = [
          {'id': 1, 'class_id': 1, 'name': 'أجنبي', 'year_id': 1},
        ];
        data['subjects'] = [
          {'id': 1, 'name': 'أحياء'},
          {'id': 2, 'name': 'جرائم البعث'},
        ];
        data['lessons'][0]['subject_id'] = weekday == 0 ? 1 : 2;
      }
      return data;
    }
    return super.call(action, body);
  }
}

void main() {
  testWidgets(
    'Guest keeps lessons at midnight, recovers offline and advances at noon',
    (t) async {
      final api = PreviewApi()..delay = 5000;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(School(api: api));
      await t.pumpAndSettle();
      final s = t.state<SchoolState>(find.byType(School));
      await s.login('test only');
      await t.pumpAndSettle();
      expect(find.text('أحياء'), findsOneWidget);
      api.today = '2026-12-13';
      api.tomorrow = '2026-12-14';
      api.beforeNoon = true;
      api.connected = false;
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(s.scheduleStale, isTrue);
      api.connected = true;
      await t.pump(const Duration(seconds: 8));
      await t.pumpAndSettle();
      expect(s.scheduleStale, isFalse);
      expect(s.me['section_id'], 1);
      expect(s.state['scheduleDate'], '2026-12-13');
      expect(find.text('جدول اليوم'), findsOneWidget);
      expect(find.text('أحياء'), findsOneWidget);
      api.beforeNoon = false;
      api.delay = 43200000;
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(s.state['scheduleDate'], '2026-12-14');
      expect(find.text('جدول الغد'), findsOneWidget);
      expect(find.text('جرائم البعث'), findsOneWidget);
      api.today = '2026-12-17';
      api.tomorrow = '2026-12-18';
      await s.poll(resumed: true);
      await t.pumpAndSettle();
      expect(find.textContaining('يوم عطلة'), findsOneWidget);
      expect(find.text('جرائم البعث'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final lang in ['ar', 'en']) {
    testWidgets(
      'Guest sees fourth preparatory English without switching controls in $lang',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.reset);
        final api = PreviewApi()..preferences = {'lang': lang};
        await t.pumpWidget(School(api: api));
        await t.pumpAndSettle();
        final s = t.state<SchoolState>(find.byType(School));
        await s.login('test only');
        await t.pumpAndSettle();
        for (final view in ['student', 'teacher', 'student']) {
          await s.switchGuest(view);
          await t.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('guest-schedule-section')),
            findsNothing,
          );
          expect(find.byKey(const ValueKey('guest-next-day')), findsNothing);
          if (view == 'student') {
            expect(
              s.section(s.me['section_id']),
              contains('الرابع الإعدادي · أجنبي'),
            );
            expect(find.text('أحياء'), findsOneWidget);
            expect(
              find.text(lang == 'ar' ? 'جدول الغد' : 'Tomorrow’s Schedule'),
              findsOneWidget,
            );
          }
        }
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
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
