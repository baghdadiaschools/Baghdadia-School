import 'package:baghdadia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show TestApi;

class PreviewApi extends Api {
  Data preferences = {};
  String today = '2026-12-12', tomorrow = '2026-12-13';
  int delay = 86400000;
  bool connected = true;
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
      data['rolloverMs'] = delay;
      if (guestRole == 'student') {
        final weekday = DateTime.parse(tomorrow).weekday % 7;
        data['calendar'] = {'school': weekday < 5};
        data['classes'] = [
          {'id': 1, 'name': 'السادس الإعدادي'},
          {'id': 2, 'name': 'الأول المتوسط'},
        ];
        data['sections'] = [
          {'id': 1, 'class_id': 1, 'name': 'عربي', 'year_id': 1},
          {'id': 7, 'class_id': 2, 'name': 'أجنبي (ب)', 'year_id': 1},
        ];
        data['subjects'] = [
          {'id': 1, 'name': 'كيمياء'},
          {'id': 2, 'name': 'عربي'},
          {'id': 3, 'name': 'رياضيات'},
        ];
        data['guestWeeks'] = [
          for (final id in [1, 7])
            {
              'section_id': id,
              'tomorrow': [
                id == 1
                    ? 1
                    : weekday == 0
                    ? 2
                    : 3,
                null,
                null,
                null,
                null,
                null,
                null,
              ],
              'days': [
                for (var i = 0; i < 5; i++)
                  [
                    id == 1
                        ? 1
                        : i == 0
                        ? 2
                        : 3,
                    null,
                    null,
                    null,
                    null,
                    null,
                    null,
                  ],
              ],
            },
        ];
      }
      return data;
    }
    return super.call(action, body);
  }
}

void main() {
  testWidgets(
    'Midnight restores automatic mode for the selected guest section and retries after disconnection',
    (t) async {
      final api = PreviewApi()..delay = 5000;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(School(api: api));
      await t.pumpAndSettle();
      final s = t.state<SchoolState>(find.byType(School));
      await s.login('test only');
      await t.pumpAndSettle();
      s.update(() {
        s.guestScheduleSection = 7;
        s.guestScheduleDay = 0;
      });
      await t.pumpAndSettle();
      api.today = '2026-12-13';
      api.tomorrow = '2026-12-14';
      api.connected = false;
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(s.scheduleStale, isTrue);
      api.connected = true;
      api.delay = 86400000;
      await t.pump(const Duration(seconds: 8));
      await t.pumpAndSettle();
      expect(s.scheduleStale, isFalse);
      expect(s.guestScheduleDay, isNull);
      expect(s.guestScheduleSection, 7);
      expect(s.state['tomorrow'], '2026-12-14');
      expect(find.text('رياضيات'), findsOneWidget);
      api.today = '2026-12-17';
      api.tomorrow = '2026-12-18';
      await s.poll(resumed: true);
      await t.pumpAndSettle();
      expect(find.textContaining('يوم عطلة'), findsOneWidget);
      expect(find.text('رياضيات'), findsNothing);
      await t.tap(find.byKey(const ValueKey('guest-next-day')));
      await t.pumpAndSettle();
      expect(s.guestScheduleDay, 0);
      await t.tap(find.byKey(const ValueKey('guest-auto-day')));
      await t.pumpAndSettle();
      expect(find.textContaining('يوم عطلة'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final lang in ['ar', 'en']) {
    testWidgets(
      'Guest browses sections and weekdays in $lang without changing profile',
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
        expect(find.text('كيمياء'), findsOneWidget);
        expect(
          find.text(lang == 'ar' ? 'غير مجدول' : 'Not scheduled'),
          findsNWidgets(6),
        );
        await t.tap(find.byKey(const ValueKey('guest-schedule-section')));
        await t.pumpAndSettle();
        await t.tap(find.text('الأول المتوسط · أجنبي (ب)').last);
        await t.pumpAndSettle();
        expect(find.text('عربي'), findsWidgets);
        expect(find.text('كيمياء'), findsNothing);
        expect(s.guestScheduleSection, 7);
        expect(s.me['section_id'], 1);
        await t.tap(find.byKey(const ValueKey('guest-previous-day')));
        await t.pumpAndSettle();
        expect(s.guestScheduleDay, 4);
        expect(find.text('رياضيات'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('guest-next-day')));
        await t.pumpAndSettle();
        expect(s.guestScheduleDay, 0);
        await t.tap(find.byKey(const ValueKey('guest-schedule-day-0')));
        await t.pumpAndSettle();
        await t.tap(find.text(lang == 'ar' ? 'الثلاثاء' : 'Tuesday').last);
        await t.pumpAndSettle();
        expect(s.guestScheduleDay, 2);
        await s.switchGuest('teacher');
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('guest-schedule-section')),
          findsNothing,
        );
        await s.switchGuest('student');
        await t.pumpAndSettle();
        expect(find.text('رياضيات'), findsOneWidget);
        await s.clear();
        await t.pumpAndSettle();
        expect(s.guestScheduleDay, isNull);
        expect(s.guestScheduleSection, isNull);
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
