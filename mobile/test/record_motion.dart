// Optional deterministic capture of real widgets using the visual test fixtures.
// Run separately with flutter test test/record_motion.dart --no-pub.
import 'dart:io';
import 'dart:ui' as ui;
import 'package:baghdadia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'responsive_test.dart' show VisualApi, fonts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(fonts);
  testWidgets('Record hover, touch, docking and quick switches', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    final api = VisualApi('teacher')
      ..preferences = {'lang': 'en', 'theme': 'light', 'motion': 'full'};
    final key = GlobalKey();
    final cursor = ValueNotifier<Offset?>(null);
    final touch = ValueNotifier<Offset?>(null);
    addTearDown(cursor.dispose);
    addTearDown(touch.dispose);
    final directory = Directory('build/motion')..createSync(recursive: true);
    var index = 0;
    debugDisableShadows = false;
    try {
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: Stack(
            textDirection: TextDirection.ltr,
            fit: StackFit.expand,
            children: [
              School(api: api),
              IgnorePointer(
                child: CustomPaint(painter: _Pointers(cursor, touch)),
              ),
            ],
          ),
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
        touch.value = Offset(108, from);
        final gesture = await t.startGesture(touch.value!);
        await frames(5);
        for (int j = 1; j <= 41; j++) {
          final v = Curves.easeInOutCubic.transform(j / 41);
          touch.value = Offset(108, from + (to - from) * v);
          await gesture.moveTo(
            touch.value!,
            timeStamp: Duration(milliseconds: 33 * j),
          );
          await frames(1);
        }
        await gesture.up(timeStamp: const Duration(milliseconds: 1400));
        touch.value = null;
        await frames(13);
      }

      Future<void> tapQuick(String id) async {
        touch.value = t.getCenter(find.byKey(ValueKey(id)));
        final g = await t.startGesture(touch.value!);
        await frames(5);
        await g.up();
        touch.value = null;
        await frames(25);
      }

      await frames(26);
      final tile = find.byKey(const ValueKey('square-assign'));
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(2, 218));
      Future<void> hover(Offset end, int count) async {
        final from = cursor.value ?? const Offset(2, 218);
        for (int j = 1; j <= count; j++) {
          cursor.value = Offset.lerp(
            from,
            end,
            Curves.easeInOut.transform(j / count),
          );
          await mouse.moveTo(cursor.value!);
          await frames(1);
        }
      }

      final edge = t.getRect(tile).centerRight + const Offset(5, 0);
      await hover(edge, 20);
      await frames(6);
      await hover(edge + const Offset(63, -58), 13);
      await hover(const Offset(390, 236), 14);
      await mouse.removePointer();
      cursor.value = null;
      await frames(9);
      final badge = find.byType(SettingsPill);
      final start = t.getCenter(badge);
      await swipe(720, 213);
      expect(t.getCenter(badge).dy, lessThan(start.dy));
      expect(
        t.getTopLeft(badge).dy,
        closeTo(t.getTopLeft(find.byKey(const ValueKey('pill-dock'))).dy, .1),
      );
      expect(
        t.getBottomLeft(find.byKey(const ValueKey('recent'))).dy,
        lessThan(t.getTopLeft(badge).dy),
      );
      await tapQuick('switch-appearance');
      await tapQuick('switch-language');
      await swipe(133, 712);
      expect(t.getCenter(badge).dy, start.dy);
      await frames(22);
      expect(api.preferences['lang'], 'ar');
      expect(api.preferences['theme'], 'dark');
      expect(find.text('English'), findsOneWidget);
      expect(index, 288);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
    } finally {
      debugDisableShadows = true;
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}

// Recording only. These indicators follow the coordinates sent to Flutter.
class _Pointers extends CustomPainter {
  _Pointers(this.cursor, this.touch)
    : super(repaint: Listenable.merge([cursor, touch]));
  final ValueNotifier<Offset?> cursor, touch;
  @override
  void paint(Canvas canvas, Size size) {
    final mouse = cursor.value;
    final finger = touch.value;
    if (mouse != null) {
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(1, 21)
        ..lineTo(6, 16)
        ..lineTo(10, 24)
        ..lineTo(14, 22)
        ..lineTo(10, 14)
        ..lineTo(18, 14)
        ..close();
      canvas.save();
      canvas.translate(mouse.dx, mouse.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = snow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(path, Paint()..color = ink);
      canvas.restore();
    }
    if (finger != null) {
      canvas.drawCircle(finger, 13, Paint()..color = const Color(0x55274688));
      canvas.drawCircle(
        finger,
        13,
        Paint()
          ..color = snow
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_Pointers old) => false;
}
