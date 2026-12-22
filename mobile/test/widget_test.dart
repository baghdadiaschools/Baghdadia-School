import 'package:baghdadia/main.dart';
import 'package:flutter/material.dart';
import 'package:baghdadia/symbols.dart';
import 'package:flutter_test/flutter_test.dart';

class TestApi extends Api {
  final String role;
  TestApi(this.role);
  Data preferences = {};
  final actions = <String>[];
  @override
  Future<void> init() async {
    token = 'test';
  }

  @override
  Future<Data> call(String action, [Data body = const {}]) async {
    actions.add(action);
    if (action == 'prefs') {
      preferences = {...preferences, ...body['prefs']};
      return {'prefs': preferences};
    }
    if (action == 'history') return {'records': []};
    if (action == 'thread') return {'messages': []};
    return {
      'me': {
        'role': role,
        'id': 1,
        'name': 'علي',
        'school_id': '001',
        'section_id': role == 'student' ? 1 : null,
        'prefs': preferences,
        'enrolled': '2026-12-12T09:00:00Z',
      },
      'tomorrow': '2026-12-13',
      'today': '2026-12-12',
      'calendar': role == 'student' ? {'school': true} : [],
      'lessons': [
        for (int n = 1; n <= 7; n++) {'slot': n},
      ],
      'classes': [
        {'id': 1, 'name': 'السادس'},
      ],
      'sections': [
        {'id': 1, 'class_id': 1, 'name': 'أ', 'year_id': 1},
      ],
      'years': [
        {'id': 1, 'name': '2026'},
      ],
      'people': [
        {'id': 2, 'name': 'أحمد', 'role': 'teacher'},
      ],
      'subjects': [
        {'id': 1, 'name': 'العلوم'},
      ],
      'accounts': [
        {
          'id': 2,
          'name': 'أحمد',
          'school_id': '002',
          'role': 'teacher',
          'active': true,
        },
      ],
      'assignments': [
        {'id': 1, 'teacher_id': 2, 'subject_id': 1, 'section_id': 1},
      ],
      'counts': [],
      'posts': [],
    };
  }
}

class ScheduleApi extends TestApi {
  ScheduleApi() : super('student');
  int revision = 1;
  String scheduleDate = '2026-12-23';
  @override
  Future<Data> call(String action, [Data body = const {}]) async {
    final data = await super.call(action, body);
    data['today'] = '2026-12-23';
    data['tomorrow'] = '2026-12-24';
    data['scheduleDate'] = scheduleDate;
    data['scheduleVersion'] = '$revision';
    data['rolloverMs'] = 12000;
    data['calendar'] = {'school': revision != 2};
    return data;
  }
}

void main() {
  testWidgets(
    'Open student dashboard follows calendar edits and noon without manual refresh',
    (t) async {
      final api = ScheduleApi();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(School(api: api));
      await t.pumpAndSettle();
      final s = t.state<SchoolState>(find.byType(School));
      expect(find.text('جدول اليوم'), findsOneWidget);
      expect(find.byKey(const ValueKey('2026-12-23')), findsOneWidget);
      api.revision = 2;
      await t.pump(const Duration(seconds: 8));
      await t.pumpAndSettle();
      expect(s.state['scheduleVersion'], '2');
      expect(find.textContaining('يوم عطلة'), findsOneWidget);
      api.revision = 3;
      api.scheduleDate = '2026-12-24';
      await t.pump(const Duration(seconds: 12));
      await t.pumpAndSettle();
      expect(s.state['scheduleDate'], '2026-12-24');
      expect(find.text('جدول الغد'), findsOneWidget);
      expect(find.byKey(const ValueKey('2026-12-24')), findsOneWidget);
      expect(find.textContaining('يوم عطلة'), findsNothing);
      expect(
        find.byKey(const ValueKey('guest-schedule-section')),
        findsNothing,
      );
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Arabic sign-in stays independent of saved account language', (
    t,
  ) async {
    final api = TestApi('admin')..preferences = {'lang': 'en'};
    await t.pumpWidget(School(api: api));
    await t.pumpAndSettle();
    final s = t.state<SchoolState>(find.byType(School));
    final login = find.byKey(const ValueKey('login'));
    expect(s.ar, isFalse);
    await s.clear();
    await t.pumpAndSettle();
    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(Directionality.of(t.element(login)), TextDirection.rtl);
    await t.ensureVisible(find.text('English'));
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(Directionality.of(t.element(login)), TextDirection.ltr);
    await s.restore();
    await t.pumpAndSettle();
    expect(s.ar, isFalse);
    await s.clear();
    await t.pumpAndSettle();
    expect(find.text('مرحباً بعودتك'), findsOneWidget);
    expect(api.actions, isNot(contains('prefs')));
    expect(api.preferences['lang'], 'en');
    api.preferences = {};
    await s.restore();
    await t.pumpAndSettle();
    expect(
      Directionality.of(t.element(find.byType(SettingsPill))),
      TextDirection.rtl,
    );
    await t.pumpWidget(const SizedBox.shrink());
  });

  test('CSV preserves text, quotes commas and protects formulas', () {
    final csv = attendanceCsv([
      {
        'school_id': '001',
        'name': '=a,b',
        'day': '2026-12-11',
        'status': 'present',
        'editor_name': 'المدير',
      },
    ], (_) => 'A');
    expect(csv, contains('001,"\'=a,b",present,المدير'));
  });
  testWidgets('Manual timetable entry and correction with Arabic digits', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(820, 1300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(School(api: TestApi('admin')));
    await tester.pumpAndSettle();
    final s = tester.state<SchoolState>(find.byType(School));
    s.go(
      'monthly',
      data: {
        'class_id': 1,
        'section_id': 1,
        'year_id': 1,
        'month': '2026-12',
        'csv': '$header\n',
        '_line': <String, dynamic>{
          'day': '2026-12-13',
          'subject_id': 1,
          'teacher_id': 2,
          'slot': 3,
          'start': '٠٨:١٠',
        },
      },
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة حصة أو تصحيحها'));
    await tester.pumpAndSettle();
    for (int i = 0; i < 2; i++) {
      final btn = find.text('تطبيق على المسودة');
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();
      expect(s.draft['csv'], '$header\n2026-12-13,3,العلوم,002,08:10,');
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final role in ['student', 'teacher', 'admin']) {
    testWidgets('$role navigation and settings', (tester) async {
      await tester.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = TestApi(role);
      Future<void> start() async {
        await tester.pumpWidget(School(api: api));
        await tester.pumpAndSettle();
      }

      await start();
      Future<void> drawerSettings(String label) async {
        await tester.tap(find.byIcon(PhosphorIconsBold.list));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: find.byType(Drawer), matching: find.text(label)),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('preferences-sheet')), findsOneWidget);
      }

      final s = tester.state<SchoolState>(find.byType(School));
      expect(
        Directionality.of(tester.element(find.byType(SettingsPill))),
        TextDirection.rtl,
      );
      if (role == 'student') {
        expect(find.text('غير مجدول'), findsNWidgets(7));
        await tester.scrollUntilVisible(find.text('المساعد الذكي'), 300);
        await tester.pumpAndSettle();
        final n = api.actions.length;
        await tester.tap(find.text('المساعد الذكي'));
        await tester.pumpAndSettle();
        expect(s.page, 'home');
        expect(api.actions.length, n);
      }
      for (final form in switch (role) {
        'teacher' => ['grade', 'post'],
        'admin' => ['account', 'post'],
        _ => ['thread'],
      }) {
        s.go(
          form,
          id: 2,
          data: {
            'role': 'student',
            'section_id': 1,
            'audience': role == 'teacher' ? 'homework' : 'all',
          },
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        s.back();
        await tester.pumpAndSettle();
      }
      for (final card in s.cards) {
        s.go(card);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(s.page, card);
        s.back();
        await tester.pumpAndSettle();
      }
      await drawerSettings('الإعدادات');
      await tester.ensureVisible(
        find.descendant(
          of: find.byKey(const ValueKey('preferences-sheet')),
          matching: find.text('English'),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('preferences-sheet')),
          matching: find.text('English'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('Settings').first)),
        TextDirection.ltr,
      );
      for (final mode in ['Dark', 'Light', 'Follow system']) {
        await tester.ensureVisible(find.text(mode).first);
        await tester.tap(find.text(mode).first);
        await tester.pumpAndSettle();
        final expected = mode == 'Follow system'
            ? 'system'
            : mode.toLowerCase();
        expect(api.preferences['theme'], expected);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await start();
        expect(
          tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode?.name,
          expected,
        );
        await drawerSettings('Settings');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
