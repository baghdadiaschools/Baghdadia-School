import 'dart:io';
import 'dart:ui' as ui;
import 'package:baghdadia/main.dart';
import 'package:flutter/material.dart';
import 'package:baghdadia/symbols.dart';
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
  final arabic = FontLoader('Tajawal');
  for (final weight in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
    arabic.addFont(rootBundle.load('fonts/Tajawal-$weight.ttf'));
  }
  await arabic.load();
  for (final weight in ['Duotone', 'Bold']) {
    await (FontLoader('packages/phosphor_flutter/Phosphor$weight')..addFont(
          rootBundle.load(
            'packages/phosphor_flutter/lib/fonts/Phosphor-$weight.ttf',
          ),
        ))
        .load();
  }
  for (final font in {
    'Nunito': 'Nunito.ttf',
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
  testWidgets('Primary press and count feedback only on updates', (t) async {
    int taps = 0;
    Widget view(int count, {bool reduced = false}) => MaterialApp(
      theme: design(Brightness.light),
      home: Scaffold(
        body: Column(
          children: [
            PrimaryButton(
              onPressed: () => taps++,
              child: const Text('Publish'),
            ),
            CountBadge(
              count: count,
              reduced: reduced,
              child: const Icon(PhosphorIconsBold.bell),
            ),
          ],
        ),
      ),
    );
    await t.pumpWidget(view(2));
    final button = find.byType(PrimaryButton);
    final surface = find
        .descendant(of: button, matching: find.byType(AnimatedContainer))
        .first;
    Offset shadow() =>
        (t.widget<AnimatedContainer>(surface).decoration as BoxDecoration)
            .boxShadow!
            .single
            .offset;
    final start = t.getCenter(find.text('Publish'));
    expect(shadow(), const Offset(3, 4));
    final g = await t.startGesture(start);
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('Publish')), start + const Offset(2, 3));
    expect(shadow(), const Offset(1, 1));
    await g.up();
    await t.pumpAndSettle();
    expect(taps, 1);
    expect(t.getCenter(find.text('Publish')), start);
    expect(shadow(), const Offset(3, 4));
    double scale() => t
        .widget<ScaleTransition>(
          find
              .descendant(
                of: find.byType(CountBadge),
                matching: find.byType(ScaleTransition),
              )
              .last,
        )
        .scale
        .value;
    expect(scale(), 1);
    await t.pumpWidget(view(3));
    await t.pump(const Duration(milliseconds: 88));
    expect(scale(), greaterThan(1));
    await t.pumpAndSettle();
    await t.pumpWidget(view(3));
    await t.pump(const Duration(milliseconds: 88));
    expect(scale(), 1);
    await t.pumpWidget(view(4, reduced: true));
    await t.pump(const Duration(milliseconds: 88));
    expect(scale(), 1);
  });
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
          debugDisableShadows = false;
          addTearDown(() => debugDisableShadows = true);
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
            if (width == 390 && theme == 'dark' && lang == 'en') {
              await capture('$role-phone-dark');
            }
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
            if (role == 'teacher' &&
                width == 390 &&
                theme == 'light' &&
                lang == 'en') {
              await capture('teacher-mobile');
              final list = Scrollable.of(
                t.element(find.byKey(const ValueKey('square-assign'))),
              ).position;
              list.jumpTo(list.maxScrollExtent);
              await t.pumpAndSettle();
              await capture('teacher-scrolled');
              list.jumpTo(0);
              await t.pumpAndSettle();
            }
            expect(find.byType(Drawer), findsNothing);
            await t.tap(find.byIcon(PhosphorIconsBold.list));
            await t.pumpAndSettle();
            expect(s.workspaceKey.currentState!.isDrawerOpen, isTrue);
            final navBox = t.getRect(find.byType(Drawer));
            if (width == 390 &&
                role == 'admin' &&
                theme == 'dark' &&
                lang == 'ar') {
              await capture('navigation-dark');
            }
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
            await t.tap(find.byIcon(PhosphorIconsBold.x));
            await t.pumpAndSettle();
            await t.tap(find.byKey(const ValueKey('show-alerts')));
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
            await t.tap(find.byIcon(PhosphorIconsBold.x));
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
                await t.tap(find.byIcon(PhosphorIconsBold.x));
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
              if (p == 'settings') {
                expect(
                  find.byKey(const ValueKey('preferences-sheet')),
                  findsOneWidget,
                );
                if (width == 390 &&
                    lang == 'en' &&
                    role == 'teacher' &&
                    theme == 'light') {
                  await capture('settings-mobile');
                }
                if (width == 390) {
                  final about = find.byKey(const ValueKey('about-app'));
                  await t.ensureVisible(about);
                  await t.pumpAndSettle();
                  await t.tap(about);
                  await t.pumpAndSettle();
                  final phone = find.descendant(
                    of: about,
                    matching: find.byType(SelectableText),
                  );
                  expect(
                    find.text(
                      lang == 'en'
                          ? 'An app Built by Yousif Mustafa Faek'
                          : 'تطبيق من تطوير يوسف مصطفى فائق',
                    ),
                    findsOneWidget,
                  );
                  await t.ensureVisible(phone);
                  await t.pumpAndSettle();
                  expect(t.widget<SelectableText>(phone).data, '07721604061');
                  expect(
                    t.widget<SelectableText>(phone).textDirection,
                    TextDirection.ltr,
                  );
                  if (role == 'teacher') await capture('about-$lang-$theme');
                }
                await t.tap(find.byKey(const ValueKey('close-settings')));
                await t.pumpAndSettle();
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
                lang == 'en' &&
                theme == 'dark') {
              await capture('login-dark');
            }
            if (role == 'admin' &&
                width == 1440 &&
                lang == 'ar' &&
                theme == 'light') {
              await capture('login');
            }
            await t.pumpWidget(const SizedBox.shrink());
            await t.pumpAndSettle();
          }
          debugDisableShadows = true;
        });
      }
    }
  }
  testWidgets('Full motion, press, scroll reveal and dock clearance', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(t.view.reset);
    final api = VisualApi('teacher')
      ..preferences = {'lang': 'en', 'theme': 'light', 'motion': 'full'};
    await t.pumpWidget(School(api: api));
    await t.pump();
    await t.pump();
    final s = t.state<SchoolState>(find.byType(School));
    final card = find.byKey(const ValueKey('square-assign'));
    Finder reveal(String key) => find.byKey(ValueKey(key));
    double opacity(String key) => t
        .widget<Opacity>(
          find
              .descendant(of: reveal(key), matching: find.byType(Opacity))
              .first,
        )
        .opacity;
    await t.pump(const Duration(milliseconds: 65));
    await t.pump(const Duration(milliseconds: 75));
    expect(opacity('reveal-assign'), inExclusiveRange(0, 1));
    expect(opacity('reveal-assign'), greaterThan(opacity('reveal-attendance')));
    await t.pumpAndSettle();
    expect(opacity('reveal-assign'), 1);
    expect(opacity('recent'), 0);
    final badge = find.byType(SettingsPill);
    expect(
      find.descendant(of: badge, matching: find.byType(InkWell)),
      findsNWidgets(2),
    );
    final rect = t.getRect(badge);
    expect(rect.width, inInclusiveRange(138, 195));
    expect(rect.height, inInclusiveRange(48, 56));
    expect(rect.bottom, lessThanOrEqualTo(844 - 24));
    expect(
      find.descendant(of: badge, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    AnimatedContainer frame(Finder parent) => t.widget<AnimatedContainer>(
      find
          .descendant(of: parent, matching: find.byType(AnimatedContainer))
          .first,
    );
    Offset shadow(Finder parent) =>
        (frame(parent).decoration as BoxDecoration).boxShadow!.single.offset;
    for (final feature in s.cards) {
      final tile = find.byKey(ValueKey('square-$feature'));
      final surface = frame(tile);
      final fill = surface.decoration as BoxDecoration;
      expect(fill.gradient, isNull);
      expect(fill.color!.a, 1);
      expect(fill.boxShadow!.single.blurRadius, 0);
      expect(shadow(tile), const Offset(3, 4));
      final face = surface.foregroundDecoration as BoxDecoration;
      expect((face.border as Border).top.width, 2);
      expect(
        find.descendant(of: tile, matching: find.byType(FeatureGlyph)),
        findsOneWidget,
      );
    }
    expect(shadow(badge), const Offset(3, 4));
    final press = find
        .descendant(
          of: card,
          matching: find.byKey(const ValueKey("press-scale")),
        )
        .first;
    final gesture = await t.startGesture(t.getCenter(card));
    await t.pump(const Duration(milliseconds: 135));
    await t.pump(const Duration(milliseconds: 130));
    expect(t.widget<TweenAnimationBuilder<double>>(press).tween.end, .96);
    expect(shadow(card), const Offset(1, 1));
    expect(
      t
          .widget<AnimatedRotation>(
            find
                .descendant(of: card, matching: find.byType(AnimatedRotation))
                .first,
          )
          .turns,
      lessThan(0),
    );
    await gesture.cancel();
    await t.pumpAndSettle();
    expect(t.widget<TweenAnimationBuilder<double>>(press).tween.end, 1);
    final scroll = Scrollable.of(t.element(card)).position;
    expect(scroll.maxScrollExtent, greaterThan(50));
    scroll.jumpTo(scroll.maxScrollExtent);
    await t.pump();
    await t.pump(const Duration(milliseconds: 52));
    await t.pump(const Duration(milliseconds: 82));
    expect(opacity('recent'), inExclusiveRange(0, 1));
    await t.pumpAndSettle();
    final dock = find.byKey(const ValueKey('pill-dock'));
    expect(t.getTopLeft(badge).dy, t.getTopLeft(dock).dy);
    expect(t.getTopLeft(badge).dy, rect.top - 44);
    expect(
      t.getBottomLeft(reveal('recent')).dy,
      lessThan(t.getTopLeft(badge).dy),
    );
    for (final delta in [12.0, 43.0, 44.0, 45.0, 60.0, 44.0, 43.0, 20.0, 0.0]) {
      scroll.jumpTo(scroll.maxScrollExtent - delta);
      await t.pump();
      expect(
        t.getTopLeft(badge).dy,
        closeTo(delta >= 44 ? rect.top : rect.top - 44 + delta, .01),
      );
      expect(t.getCenter(badge).dx, rect.center.dx);
      expect(badge, findsOneWidget);
    }
    scroll.jumpTo(0);
    await t.pumpAndSettle();
    scroll.jumpTo(scroll.maxScrollExtent);
    await t.pump();
    expect(opacity('recent'), 1);
    expect(
      find.descendant(of: card, matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    expect(find.byIcon(PhosphorIconsBold.globe), findsOneWidget);
    expect(find.text('عربي'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsBold.moon), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('switch-appearance')));
    await t.pumpAndSettle();
    expect(api.preferences['theme'], 'dark');
    expect(find.byIcon(PhosphorIconsBold.sun), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('switch-language')));
    await t.pumpAndSettle();
    expect(api.preferences['lang'], 'ar');
    expect(find.text('English'), findsOneWidget);
    expect(Directionality.of(t.element(badge)), TextDirection.rtl);
    await t.tap(find.byKey(const ValueKey('profile-menu')));
    await t.pumpAndSettle();
    await t.tap(find.text('الإعدادات').last);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('preferences-sheet')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('close-settings')));
    await t.pumpAndSettle();
    expect(s.page, 'home');
    expect(Scrollable.of(t.element(card)).position.pixels, greaterThan(0));
    expect(opacity('recent'), 1);
    expect(find.byType(BackdropFilter), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });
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
      lessThan(t.getTopLeft(find.byType(SettingsPill)).dy),
    );
    expect(t.getBottomLeft(find.byType(SettingsPill)).dy, lessThan(534));
    await t.tap(find.byKey(const ValueKey('switch-appearance')));
    await t.pumpAndSettle();
    expect(api.preferences['theme'], 'light');
    expect(s.message.text, 'مرحباً');
    s.settings();
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('preferences-sheet')), findsOneWidget);
    expect(
      t.getBottomLeft(find.byKey(const ValueKey('preferences-sheet'))).dy,
      lessThan(534),
    );
    t.view.viewInsets = const FakeViewPadding();
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('close-settings')));
    await t.pumpAndSettle();
    expect(s.page, 'thread');
    expect(s.message.text, 'مرحباً');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
