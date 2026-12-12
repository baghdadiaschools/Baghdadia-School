import 'dart:io';
import 'dart:ui' as ui;
import 'package:baghdadia/main.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'widget_test.dart' show TestApi;
import 'responsive_test.dart' show fonts;

void main() {
  setUpAll(fonts);
  test('Login QR filters out links and short unrelated content', () {
    expect(isSchoolQr('https://example.org/'), isFalse);
    expect(isSchoolQr('00001'), isFalse);
    expect(isSchoolQr(null), isFalse);
    expect(isSchoolQr('test_QR-1234567890xy'), isTrue);
  });
  testWidgets(
    'Render a fictional credential with the actual school card dialog',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(390, 844);
      addTearDown(t.view.reset);
      await t.pumpWidget(School(api: TestApi('admin')));
      await t.pumpAndSettle();
      final s = t.state<SchoolState>(find.byType(School));
      s.credential(s.workspaceKey.currentContext!, {
        'name': 'Test',
        'school_id': '00000',
      }, 'test_QR-1234567890xy');
      await t.pumpAndSettle();
      final finder = find.byType(QrImageView);
      expect(finder, findsOneWidget);
      final repaint = t
          .element(finder)
          .findAncestorRenderObjectOfType<RenderRepaintBoundary>()!;
      await t.runAsync(() async {
        final image = await repaint.toImage(pixelRatio: 3);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        File(
          'build/qr-fixture.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
