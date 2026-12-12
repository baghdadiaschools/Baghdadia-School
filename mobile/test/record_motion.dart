// Optional deterministic capture of real widgets using the visual test fixtures.
// Run separately with flutter test test/record_motion.dart --no-pub.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:baghdadia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'responsive_test.dart' show VisualApi, fonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(fonts);
  testWidgets('Record dashboard scroll and settings gestures', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final api = VisualApi('teacher')
      ..preferences = {'lang': 'en', 'theme': 'light', 'motion': 'full'};
    final key = GlobalKey();
    final directory = Directory('build/motion')..createSync(recursive: true);
    var index = 0;
    debugDisableShadows = false;
    try {
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: School(api: api),
        ),
      );
      await t.pump();
      await t.pump();
      Future<void> frames(int count) async {
        for (int j = 0; j < count; j++) {
          await t.pump(const Duration(microseconds: 33333));
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            File(
              '${directory.path}/${index.toString().padLeft(4, '0')}.png',
            ).writeAsBytesSync(bytes!.buffer.asUint8List());
            image.dispose();
          });
          index++;
        }
      }

      Future<void> swipe(double from, double to) async {
        final gesture = await t.startGesture(Offset(191, from));
        for (int j = 1; j <= 24; j++) {
          final v = Curves.easeInOutCubic.transform(j / 24);
          await gesture.moveTo(
            Offset(191, from + (to - from) * v),
            timeStamp: Duration(milliseconds: 33 * j),
          );
          await frames(1);
        }
        await gesture.up(timeStamp: const Duration(milliseconds: 830));
      }

      await frames(38);
      final tile = find.byKey(const ValueKey('square-assign'));
      final press = await t.startGesture(t.getCenter(tile));
      await frames(6);
      await press.cancel();
      await frames(11);
      final badge = find.byType(SettingsPill);
      final start = t.getCenter(badge);
      await swipe(715, 166);
      await frames(22);
      expect(t.getCenter(badge), start);
      expect(
        t.getBottomLeft(find.byKey(const ValueKey('recent'))).dy,
        lessThan(t.getTopLeft(badge).dy),
      );
      await swipe(168, 718);
      await frames(13);
      final gear = await t.startGesture(start);
      await frames(5);
      await gear.up();
      await frames(30);
      await t.tap(find.text('Dark'));
      await frames(26);
      await t.tap(find.text('العربية'));
      await frames(25);
      await t.tap(find.byKey(const ValueKey('close-settings')));
      await frames(40);
      expect(api.preferences['lang'], 'ar');
      expect(api.preferences['theme'], 'dark');
      expect(find.text('الإعدادات'), findsOneWidget);
      expect(index, 264);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
    } finally {
      debugDisableShadows = true;
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
