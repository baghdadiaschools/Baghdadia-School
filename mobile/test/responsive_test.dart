import 'dart:io';
import 'dart:ui' as ui;
import 'package:baghdadia/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'widget_test.dart' show TestApi;

// Synthetic, test-only records for reproducible visual regression checks.
class VisualApi extends TestApi {
  VisualApi(super.role);
  @override
  Future<Data> call(String action, [Data body = const {}]) async {
    final ar = preferences['lang'] == 'ar';
    const now = '2026-12-12T09:00:00Z';
    if (action == 'thread') {
      return {
        'messages': [
          for (int i = 0; i < 3; i++)
            {
              'sender': i == 1 ? 1 : 2,
              'body': [
                'صباح الخير، هل نحتاج إلى إحضار دفتر العلوم غداً؟',
                'نعم، سنراجع التجربة معاً في الحصة الثانية.',
                'شكراً جزيلاً!',
              ][i],
              'created': now,
            },
        ],
      };
    }
    if (action == 'history') {
      return {
        'records': [
          for (int i = 0; i < 4; i++)
            {
              'name': ['علي سالم', 'هدى ناصر', 'أمير عباس', 'سلمى حسن'][i],
              'student_id': i + 10,
              'section_id': 1,
              'day': '2026-12-12',
              'changed': now,
              'editor_name': 'عمر كريم',
              'status': ['present', 'late', 'absent', 'excused'][i],
            },
        ],
      };
    }
    final s = await super.call(action, body);
    if (action != 'state') return s;
    s['me']['name'] = ar
        ? {
            'teacher': 'ليلى عدنان',
            'admin': 'نورا أحمد',
            'student': 'علي سالم',
          }[role]
        : 'Noor Ahmed';
    s['counts'] = [
      {'sender': 2, 'n': 3, 'latest': 12},
    ];
    s['accounts'] = [
      for (int i = 0; i < 38; i++)
        {
          'id': i + 2,
          'name': ar
              ? [
                  'ليلى عدنان',
                  'عمر كريم',
                  'أحمد عباس',
                  'لمى حسن',
                  'سيف كاظم',
                ][i % 5]
              : [
                  'Leila Adnan',
                  'Omar Karim',
                  'Ahmed Abbas',
                  'Lama Hassan',
                  'Saif Kadhim',
                ][i % 5],
          'school_id': '00${102 + i}',
          'role': i < 6 ? 'teacher' : 'student',
          'active': i != 4,
          'section_id': i < 6 ? null : 1,
        },
    ];
    s['coverage'] = {'recorded': 29, 'missing': 3, 'absent': 1};
    s['activity'] = [
      for (final op in ['publish', 'grade', 'post', 'attendance'])
        {
          'name': ar ? 'ليلى عدنان' : 'Leila Adnan',
          'action': op,
          'created': now,
        },
    ];
    s['sections'] = [
      for (int i = 1; i <= 4; i++)
        {'id': i, 'class_id': 1, 'name': 'ABCD'[i - 1], 'year_id': 1},
    ];
    s['schedules'] = [
      for (int i = 1; i <= 3; i++)
        {'id': i, 'month': '2026-12-01', 'section_id': i},
    ];
    s['subjects'] = [
      for (int i = 0; i < 7; i++)
        {
          'id': i + 1,
          'name': ar
              ? [
                  'الرياضيات',
                  'العلوم',
                  'اللغة العربية',
                  'اللغة الإنجليزية',
                  'التاريخ',
                  'التربية الفنية',
                  'الرياضة',
                ][i]
              : [
                  'Math',
                  'Science',
                  'Arabic',
                  'English',
                  'History',
                  'Art',
                  'PE',
                ][i],
        },
    ];
    s['lessons'] = [
      for (int i = 1; i <= 7; i++)
        {
          'slot': i,
          'subject_id': i,
          'teacher': ['علي كريم', 'ليلى عدنان', 'عمر كريم'][i % 3],
          'start_time': '${(7 + i).toString().padLeft(2, '0')}:00',
          'end_time': '${(7 + i).toString().padLeft(2, '0')}:45',
        },
    ];
    s['posts'] = [
      for (int i = 0; i < 3; i++)
        {
          'id': i + 1,
          'writer_role': 'admin',
          'author': 4,
          'read': i == 1,
          'files': [],
          'writer': ar ? 'إدارة المدرسة' : 'School office',
          'audience': i == 2 ? 'homework' : 'all',
          'body': 'Test body',
          'due': '2026-12-17',
          'subject_id': 1,
          'created': now,
          'title': ar
              ? [
                  'موعد اجتماع أولياء الأمور',
                  'معرض العلوم السنوي',
                  'مراجعة الكسور',
                ][i]
              : [
                  'Parent and teacher meeting',
                  'Annual science fair',
                  'Review fractions',
                ][i],
        },
    ];
    s['terms'] = [
      {'id': 1, 'name': 'Term 1', 'year_id': 1},
    ];
    s['grades'] = [
      {
        'id': 1,
        'student_id': 2,
        'term_id': 1,
        'subject_id': 1,
        'name': 'Quiz 2',
        'day': '2026-12-10',
        'score': '19',
        'maximum': '20',
      },
    ];
    return s;
  }
}

Future<void> fonts() async {
  for (final font in {
    'Inter': 'inter.ttf',
    'NotoArabic': 'notosansarabic.ttf',
    'MaterialIcons': 'MaterialIcons-Regular.otf',
  }.entries) {
    await (FontLoader(
      font.key,
    )..addFont(rootBundle.load('fonts/${font.value}'))).load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(fonts);
  for (final width in [390, 768, 1105, 1440]) {
    for (final lang in ['en', 'ar']) {
      for (final theme in ['light', 'dark']) {
        testWidgets('$width $lang $theme dashboards and features', (t) async {
          final double h = width == 390
              ? 844
              : width == 768
              ? 1024
              : 1000;
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(width.toDouble(), h);
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final key = GlobalKey();
          Future<void> capture(String name) async {
            if (!const bool.fromEnvironment('CAPTURE')) return;
            await t.runAsync(() async {
              final obj =
                  key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary;
              final image = await obj.toImage(pixelRatio: 1);
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              Directory('build/screens').createSync(recursive: true);
              File(
                'build/screens/$name.png',
              ).writeAsBytesSync(data!.buffer.asUint8List());
              image.dispose();
            });
          }

          for (final role in ['admin', 'student', 'teacher']) {
            final api = VisualApi(role)
              ..preferences = {
                'lang': lang,
                'theme': theme,
                'motion': 'reduced',
              };
            await t.pumpWidget(
              RepaintBoundary(
                key: key,
                child: School(key: ValueKey(role), api: api),
              ),
            );
            await t.pumpAndSettle();
            final s = t.state<SchoolState>(find.byType(School));
            await t.runAsync(() async {
              await precacheImage(
                const AssetImage('assets/logo.png'),
                s.context,
              );
            });
            await t.pumpAndSettle();
            expect(s.reduced, isTrue);
            final boxes = s.cards
                .where((k) => k != 'catalog')
                .map((k) => t.getRect(find.byKey(ValueKey('square-$k'))))
                .toList();
            expect(boxes[0].top, boxes[1].top);
            expect(boxes[2].top, greaterThan(boxes[0].top));
            expect(
              boxes[0].left,
              lang == 'ar'
                  ? greaterThan(boxes[1].left)
                  : lessThan(boxes[1].left),
            );
            for (final box in boxes) {
              expect(
                box.height,
                closeTo(box.width, 2),
                reason: 'Square actions $role',
              );
            }
            if (role == 'admin' &&
                width == 1105 &&
                theme == 'dark' &&
                lang == 'en') {
              await capture('admin-1105-en-dark');
            }
            if (role == 'teacher' &&
                width == 1440 &&
                theme == 'dark' &&
                lang == 'en') {
              await capture('teacher-desktop');
            }
            if (role == 'student' &&
                width == 1440 &&
                theme == 'light' &&
                lang == 'en') {
              await capture('student-desktop');
            }
            expect(t.takeException(), isNull, reason: role);
            if (role == 'admin' &&
                width == 390 &&
                theme == 'light' &&
                lang == 'en') {
              await capture('admin-mobile');
            }
            if ((role == 'admin' &&
                    width == 1440 &&
                    ((lang == 'ar') == (theme == 'light'))) ||
                (role == 'teacher' &&
                    width == 768 &&
                    lang == 'en' &&
                    theme == 'light') ||
                (role == 'student' &&
                    width == 390 &&
                    lang == 'ar' &&
                    theme == 'dark')) {
              await capture('$role-$width-$lang-$theme');
            }
            expect(find.byType(Drawer), findsNothing);
            await t.tap(find.byIcon(Icons.menu_rounded));
            await t.pumpAndSettle();
            expect(s.workspaceKey.currentState!.isDrawerOpen, isTrue);
            final navBox = t.getRect(find.byType(Drawer));
            expect(
              lang == 'ar' ? width - navBox.right : navBox.left,
              closeTo(0, 1),
            );
            if (width == 390 &&
                role == 'teacher' &&
                lang == 'ar' &&
                theme == 'light') {
              await capture('navigation');
            }
            await t.tap(find.byIcon(Icons.close_rounded));
            await t.pumpAndSettle();
            await t.tap(find.byIcon(Icons.notifications_none_rounded));
            await t.pumpAndSettle();
            expect(s.workspaceKey.currentState!.isEndDrawerOpen, isTrue);
            final side = t.getRect(find.byType(Drawer));
            expect(
              lang == 'ar' ? side.left : width - side.right,
              closeTo(0, 1),
            );
            if (width == 1105 &&
                role == 'admin' &&
                lang == 'en' &&
                theme == 'dark') {
              await capture('updates');
            }
            await t.tap(find.byIcon(Icons.close_rounded));
            await t.pumpAndSettle();
            if (width == 390 && role == 'admin' && theme == 'light') {
              for (final left in [true, false]) {
                await t.dragFrom(
                  Offset(left ? 2 : 388, 370),
                  Offset(left ? 300 : -300, 0),
                );
                await t.pumpAndSettle();
                expect(
                  left == (lang == 'en')
                      ? s.workspaceKey.currentState!.isDrawerOpen
                      : s.workspaceKey.currentState!.isEndDrawerOpen,
                  isTrue,
                );
                await t.tap(find.byIcon(Icons.close_rounded));
                await t.pumpAndSettle();
              }
            }
            final firstButton = find.byKey(ValueKey('square-${s.cards.first}'));
            await t.ensureVisible(firstButton);
            await t.pumpAndSettle();
            await t.tap(firstButton);
            await t.pumpAndSettle();
            expect(s.page, s.cards.first);
            for (final p in [
              ...s.cards,
              'settings',
              'alerts',
              'thread',
              if (role == 'admin') ...['account', 'monthly', 'news'],
              if (role == 'teacher') ...['grade', 'post'],
            ]) {
              s.go(
                p,
                id: 2,
                data: {
                  'month': '2026-12',
                  'csv': '$header\n',
                  'audience': 'homework',
                  'section_id': 1,
                  'role': 'student',
                },
              );
              await t.pumpAndSettle();
              expect(t.takeException(), isNull, reason: '$role $p');
              if (role == 'admin' &&
                  width == 1440 &&
                  lang == 'ar' &&
                  theme == 'dark' &&
                  p == 'settings') {
                await capture('settings');
              }
              if (role == 'teacher' &&
                  width == 768 &&
                  lang == 'ar' &&
                  theme == 'light' &&
                  p == 'post') {
                await capture('homework');
              }
              if (role == 'admin' &&
                  width == 1440 &&
                  lang == 'en' &&
                  theme == 'light' &&
                  p == 'accounts') {
                await capture('directory');
              }
              if (role == 'student' &&
                  width == 390 &&
                  lang == 'ar' &&
                  theme == 'light' &&
                  p == 'thread') {
                await capture('chat');
              }
            }
            await s.clear();
            await t.pumpAndSettle();
            if (role == 'admin' &&
                width == 1440 &&
                lang == 'ar' &&
                theme == 'light') {
              await capture('login');
            }
            await t.pumpWidget(const SizedBox.shrink());
            await t.pumpAndSettle();
          }
        });
      }
    }
  }
  testWidgets('Phone large text with software keyboard and focused composer', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(t.view.reset);
    final api = VisualApi('admin')
      ..preferences = {'lang': 'ar', 'theme': 'dark'};
    await t.pumpWidget(School(api: api));
    await t.pumpAndSettle();
    final s = t.state<SchoolState>(find.byType(School));
    s.go('thread', id: 2);
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 310);
    await t.enterText(find.byType(TextField), 'مرحباً');
    await t.pumpAndSettle();
    expect(
      t.getBottomLeft(find.byType(TextField)).dy,
      lessThan(t.getTopLeft(find.text('الإعدادات')).dy),
    );
    expect(t.getBottomLeft(find.text('الإعدادات')).dy, lessThan(534));
    await t.pumpWidget(const SizedBox.shrink());
  });
}
