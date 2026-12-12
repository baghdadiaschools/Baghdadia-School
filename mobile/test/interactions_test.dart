import 'dart:async';
import 'dart:ui' as ui;
import 'package:baghdadia/main.dart';
import 'package:baghdadia/symbols.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'responsive_test.dart' show VisualApi, fonts;

class DelayedApi extends VisualApi {
  DelayedApi() : super('teacher');
  Completer<void>? pending;
  @override
  Future<Data> call(String action, [Data body = const {}]) async {
    if (action == 'prefs') await pending?.future;
    return super.call(action, body);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(fonts);
  final tile = find.byKey(const ValueKey('square-assign'));
  final pill = find.byType(SettingsPill);
  final dock = find.byKey(const ValueKey('pill-dock'));
  final lang = find.byKey(const ValueKey('switch-language'));
  final theme = find.byKey(const ValueKey('switch-appearance'));

  Offset pull(WidgetTester t, Finder f) {
    final transform = t
        .widget<Transform>(
          find
              .descendant(
                of: f,
                matching: find.byKey(const ValueKey('magnetic-surface')),
              )
              .first,
        )
        .transform;
    return Offset(transform[12], transform[13]);
  }

  Future<SchoolState> start(
    WidgetTester t, {
    VisualApi? api,
    bool reduced = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final backend = api ?? VisualApi('teacher');
    backend.preferences = {
      'lang': 'en',
      'theme': 'light',
      'motion': reduced ? 'reduced' : 'full',
    };
    await t.pumpWidget(School(api: backend));
    await t.pumpAndSettle();
    return t.state<SchoolState>(find.byType(School));
  }

  testWidgets('Mouse proximity pulls one surface and leaves stable targets', (
    t,
  ) async {
    await start(t);
    final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(0, 0));
    final rect = t.getRect(tile);
    final neighbour = find.byKey(const ValueKey('square-broadcast'));
    await mouse.moveTo(rect.centerRight + const Offset(5, 0));
    await t.pumpAndSettle();
    expect(pull(t, tile).dx, inInclusiveRange(4, 6));
    expect(pull(t, neighbour), Offset.zero);
    expect(t.getRect(tile), rect);
    await mouse.moveTo(t.getTopLeft(pill) + const Offset(18, 18));
    await t.pumpAndSettle();
    expect(pull(t, tile), Offset.zero);
    expect(pull(t, pill).dx, lessThan(-1));
    expect(pull(t, pill).distance, lessThanOrEqualTo(4));
    final menu = find
        .ancestor(
          of: find.byIcon(PhosphorIconsBold.list),
          matching: find.byType(Magnetic),
        )
        .first;
    await mouse.moveTo(t.getCenter(menu) + const Offset(16, 0));
    await t.pumpAndSettle();
    expect(pull(t, menu).dx, greaterThan(1));
    expect(pull(t, pill), Offset.zero);
    await mouse.moveTo(const Offset(2, 165));
    await t.pumpAndSettle();
    expect(pull(t, menu), Offset.zero);
    await mouse.removePointer();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Touch tracks light contact, releases on drag and opens with one tap',
    (t) async {
      final s = await start(t);
      final origin = t.getCenter(tile) + const Offset(-58, 30);
      final gesture = await t.startGesture(origin);
      await t.pumpAndSettle();
      final first = pull(t, tile);
      expect(first.dx, lessThan(-3));
      expect(first.dy, greaterThan(0));
      await gesture.moveBy(const Offset(8, -3));
      await t.pumpAndSettle();
      expect(pull(t, tile).dx, greaterThan(first.dx));
      await gesture.moveBy(const Offset(0, -60));
      await gesture.moveBy(const Offset(0, -94));
      await t.pumpAndSettle();
      expect(pull(t, tile), Offset.zero);
      await gesture.up();
      await t.pumpAndSettle();
      expect(s.page, 'home');
      final position = Scrollable.of(t.element(tile)).position;
      expect(position.pixels, greaterThan(0));
      position.jumpTo(0);
      await t.pumpAndSettle();
      await t.tapAt(t.getCenter(tile));
      await t.pumpAndSettle();
      expect(s.page, 'assign');
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Swiping from a pill control scrolls the page without a toggle', (
    t,
  ) async {
    final api = VisualApi('teacher');
    await start(t, api: api);
    final pos = Scrollable.of(t.element(tile)).position;
    await t.drag(lang, const Offset(0, -170));
    await t.pumpAndSettle();
    expect(pos.pixels, greaterThan(0));
    expect(api.actions, isNot(contains('prefs')));
    await t.tap(lang);
    await t.pumpAndSettle();
    expect(api.preferences['lang'], 'ar');
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Reduced motion suppresses both pointer and touch attraction', (
    t,
  ) async {
    await start(t, reduced: true);
    final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer();
    final point = t.getCenter(tile) + const Offset(40, 10);
    await mouse.moveTo(point);
    await t.pumpAndSettle();
    expect(pull(t, tile), Offset.zero);
    await mouse.removePointer();
    final finger = await t.startGesture(point);
    await t.pumpAndSettle();
    expect(pull(t, tile), Offset.zero);
    await finger.cancel();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Short page docks immediately and follows viewport changes', (
    t,
  ) async {
    await start(t);
    t.view.physicalSize = const Size(1440, 1400);
    await t.pumpAndSettle();
    expect(t.getTopLeft(pill).dy, t.getTopLeft(dock).dy);
    expect(t.getCenter(pill).dx, 720);
    expect(Scrollable.of(t.element(tile)).position.maxScrollExtent, 0);
    t.view.physicalSize = const Size(768, 680);
    await t.pumpAndSettle();
    expect(t.getTopLeft(pill).dy, t.getTopLeft(dock).dy);
    expect(t.getBottomLeft(pill).dy, lessThan(668));
    t.view.physicalSize = const Size(768, 540);
    await t.pumpAndSettle();
    expect(t.getBottomLeft(pill).dy, 528);
    expect(t.getCenter(pill).dx, 384);
    expect(pill, findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Quick toggles save, restore and roll back a rejected update', (
    t,
  ) async {
    final api = DelayedApi();
    await start(t, api: api);
    api.pending = Completer<void>();
    await t.tap(lang);
    await t.pump();
    expect(Directionality.of(t.element(pill)), TextDirection.rtl);
    expect(t.getCenter(lang).dx, greaterThan(t.getCenter(theme).dx));
    await t.tap(theme);
    await t.pump();
    expect(find.byIcon(PhosphorIconsBold.sun), findsOneWidget);
    api.pending!.complete();
    await t.pumpAndSettle();
    api.pending = null;
    await t.pumpAndSettle();
    expect(api.preferences['theme'], 'dark');
    expect(api.preferences['lang'], 'ar');
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(School(api: api));
    await t.pumpAndSettle();
    expect(Directionality.of(t.element(pill)), TextDirection.rtl);
    expect(find.byIcon(PhosphorIconsBold.sun), findsOneWidget);
    api.pending = Completer<void>();
    await t.tap(theme);
    await t.pump();
    expect(find.byIcon(PhosphorIconsBold.moon), findsOneWidget);
    api.pending!.completeError('server');
    await t.pumpAndSettle();
    expect(find.byIcon(PhosphorIconsBold.sun), findsOneWidget);
    expect(api.preferences['theme'], 'dark');
    api.pending = null;
    await t.tap(theme);
    await t.pumpAndSettle();
    await t.tap(lang);
    await t.pumpAndSettle();
    expect(api.preferences['theme'], 'light');
    expect(api.preferences['lang'], 'en');
    expect(t.getCenter(lang).dx, lessThan(t.getCenter(theme).dx));
    await t.pumpWidget(const SizedBox.shrink());
  });
}
