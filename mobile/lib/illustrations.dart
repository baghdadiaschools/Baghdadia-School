part of 'main.dart';

class _PressSignal extends InheritedWidget {
  const _PressSignal({
    required this.down,
    required this.active,
    required this.reduced,
    required super.child,
  });
  final bool down, active, reduced;
  @override
  bool updateShouldNotify(_PressSignal old) =>
      old.down != down || old.active != active || old.reduced != reduced;
}

class SchoolIcon extends StatelessWidget {
  const SchoolIcon(this.feature, this.size, {super.key});
  final String feature;
  final double size;
  @override
  Widget build(BuildContext context) {
    final p = context.dependOnInheritedWidgetOfExactType<_PressSignal>()!;
    final duration = p.reduced
        ? Duration.zero
        : p.down
        ? Ui.fast
        : Ui.page;
    return AnimatedRotation(
      turns: p.reduced
          ? 0
          : p.down
          ? -.028
          : p.active
          ? .016
          : 0,
      duration: duration,
      curve: Curves.easeOutBack,
      child: AnimatedScale(
        scale: p.reduced
            ? 1
            : p.down
            ? .91
            : p.active
            ? 1.08
            : 1,
        duration: duration,
        curve: Curves.easeOutBack,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(size),
            painter: Stationery(feature, context.dark),
          ),
        ),
      ),
    );
  }
}

// Draw the main action symbols on a shared 96-unit grid.
class Stationery extends CustomPainter {
  const Stationery(this.feature, this.dark);
  final String feature;
  final bool dark;
  @override
  bool shouldRepaint(Stationery old) =>
      old.feature != feature || old.dark != dark;
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 96);
    const cobalt = Color(0xff2557cc),
        deep = Color(0xff173f9e),
        sky = Color(0xff93c8ff),
        paper = Color(0xfffffdf6),
        sun = Color(0xffffca37),
        honey = Color(0xffe88a24),
        violet = Color(0xff8c70e8),
        mint = Color(0xff34b9a8),
        white = Colors.white;
    final p = Paint();
    void box(double x, double y, double w, double h, double r, Color col) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          p..color = col,
        );
    void dot(double x, double y, double r, Color col) =>
        c.drawCircle(Offset(x, y), r, p..color = col);
    void line(double x, double y, double u, double v, double w, Color col) =>
        c.drawLine(
          Offset(x, y),
          Offset(u, v),
          Paint()
            ..color = col
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w,
        );
    void poly(Color col, List<double> coords) {
      final path = Path()..moveTo(coords[0], coords[1]);
      for (int i = 2; i < coords.length; i += 2) {
        path.lineTo(coords[i], coords[i + 1]);
      }
      c.drawPath(path..close(), p..color = col);
    }

    void turn(double theta, VoidCallback draw) {
      c.save();
      c.translate(48, 48);
      c.rotate(theta);
      c.translate(-48, -48);
      draw();
      c.restore();
    }

    void star(double x, double y, double r, Color col) {
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final t = i * pi / 5 - pi / 2, d = r * (i.isEven ? 1 : .51);
        if (i == 0) {
          path.moveTo(x, y - d);
        } else {
          path.lineTo(x + cos(t) * d, y + sin(t) * d);
        }
      }
      c.drawPath(path..close(), p..color = col);
    }

    final backdrop = dark ? const Color(0x16499aff) : const Color(0x285f89e8);
    turn(-.3, () => box(13, 16, 70, 67, 26, backdrop));
    turn(
      .25,
      () => box(
        16,
        15,
        65,
        65,
        23,
        dark ? const Color(0x19ffffff) : const Color(0xbfffffff),
      ),
    );
    dot(10, 64, 3, sky);
    dot(80, 29, 2.5, white);
    c.drawOval(
      const Rect.fromLTWH(24, 77, 50, 6),
      p..color = const Color(0x230b3995),
    );
    switch (feature) {
      case 'assign' || 'homework':
        turn(-.12, () {
          box(21, 17, 47, 59, 7, deep);
          box(24, 20, 44, 53, 5, white);
          box(21, 14, 47, 55, 6, Ui.playful);
          box(27, 14, 4, 55, 2, cobalt);
          box(36, 25, 24, 14, 3, paper);
          line(41, 30, 55, 30, 2, sky);
          line(41, 34, 50, 34, 2, sky);
          for (double y = 22; y < 67; y += 10) {
            box(17, y, 9, 4, 2, sky);
          }
        });
        turn(.56, () {
          box(66, 17, 11, 42, 4, honey);
          box(66, 18, 7, 40, 3, sun);
          box(66, 16, 11, 8, 3, Color(0xffff8c77));
          box(66, 23, 11, 4, 1, white);
          poly(Ui.butter, [66, 58, 77, 58, 71.5, 70]);
          poly(deep, [69, 65, 74, 65, 71.5, 70]);
        });
      case 'broadcast' || 'announcements':
        turn(-.23, () {
          box(29, 51, 13, 27, 4, deep);
          box(29, 54, 8, 21, 3, Ui.playful);
          dot(27, 44, 12, deep);
          box(22, 31, 26, 26, 6, Ui.playful);
          poly(sun, [43, 32, 68, 18, 68, 70, 43, 56]);
          poly(gold, [43, 32, 68, 18, 68, 41, 43, 43]);
          box(64, 16, 9, 56, 5, cobalt);
          box(67, 19, 3, 47, 2, Ui.playful);
          line(28, 37, 38, 37, 3, sky);
          line(79, 44, 86, 44, 4, honey);
          line(78, 34, 84, 30, 4, honey);
          line(78, 54, 84, 58, 4, honey);
        });
      case 'messages' || 'students' || 'send':
        box(35, 36, 46, 34, 12, deep);
        poly(deep, [59, 67, 75, 77, 73, 63]);
        box(34, 34, 46, 33, 12, Ui.playful);
        line(45, 54, 67, 54, 4, sky);
        turn(-.08, () {
          box(13, 21, 53, 38, 13, honey);
          poly(honey, [19, 52, 19, 68, 34, 57]);
          box(13, 18, 53, 38, 13, sun);
          poly(sun, [19, 50, 19, 64, 35, 53]);
          line(23, 24, 36, 24, 3, Ui.butter);
          for (final x in [27.0, 39.0, 51.0]) {
            dot(x, 38, 3.3, deep);
          }
        });
      case 'office':
        box(17, 32, 62, 43, 7, deep);
        poly(cobalt, [17, 35, 48, 14, 79, 35, 48, 62]);
        box(26, 18, 44, 44, 5, paper);
        line(35, 29, 60, 29, 3, sky);
        line(35, 36, 54, 36, 3, sky);
        poly(Ui.playful, [17, 35, 49, 56, 79, 35, 79, 70, 17, 70]);
        poly(cobalt, [17, 71, 48, 48, 79, 71]);
        dot(69, 24, 13, sun);
        star(69, 24, 9, white);
      case 'staff':
        turn(.16, () {
          dot(48, 19, 7, cobalt);
          dot(48, 68, 10, deep);
          box(25, 19, 46, 47, 22, sun);
          box(25, 43, 46, 22, 3, sun);
          box(25, 43, 6, 20, 3, honey);
          box(18, 58, 60, 11, 5, honey);
          box(18, 56, 60, 10, 5, gold);
          line(33, 36, 37, 30, 4, Ui.butter);
          dot(66, 30, 13, Ui.playful);
          line(59, 30, 72, 30, 2.5, white);
          line(59, 35, 67, 35, 2.5, white);
        });
      case 'accounts':
        for (final x in [25.0, 70.0, 48.0]) {
          final mid = x == 48;
          final y = mid ? 49.0 : 39.0;
          final col = mid
              ? Ui.playful
              : x == 25
              ? mint
              : sun;
          box(
            x - (mid ? 19 : 13),
            y + 6,
            mid ? 38 : 26,
            mid ? 22 : 21,
            12,
            col,
          );
          dot(x, y - 7, mid ? 16 : 12, paper);
          dot(x, y - 7, mid ? 13 : 10, col);
          if (mid) {
            line(40, y + 13, 46, y + 13, 3, sky);
          }
        }
        dot(68, 68, 12, deep);
        line(63, 68, 73, 68, 3, white);
        line(68, 63, 68, 73, 3, white);
      case 'manage' || 'grades':
        turn(.09, () {
          poly(cobalt, [34, 50, 49, 55, 36, 83, 29, 73, 19, 74]);
          poly(Ui.playful, [61, 50, 47, 55, 59, 83, 67, 73, 77, 74]);
          if (feature == 'manage') {
            line(22, 75, 37, 48, 5, violet);
          }
          dot(48, 40, 27, honey);
          dot(48, 37, 27, sun);
          dot(48, 37, 21, Ui.butter);
          dot(48, 37, 18, gold);
          star(48, 37, 14, honey);
          star(48, 35, 14, white);
        });
      case 'schedule':
        box(17, 24, 62, 53, 9, cobalt);
        box(18, 21, 60, 52, 8, white);
        box(17, 20, 62, 18, 6, Ui.playful);
        for (final x in [31.0, 64.0]) {
          box(x - 3, 14, 6, 13, 3, deep);
        }
        for (double x = 27; x <= 62; x += 11) {
          for (double y = 44; y <= 61; y += 9) {
            box(x, y, 7, 5, 2, sky);
          }
        }
        dot(67, 62, 15, sun);
        line(67, 54, 67, 62, 3, deep);
        line(67, 62, 73, 65, 3, deep);
      default:
        const edge = cobalt;
        turn(.10, () {
          box(22, 18, 51, 61, 8, deep);
          box(22, 15, 51, 61, 8, edge);
          box(27, 20, 41, 51, 5, paper);
          box(37, 11, 21, 13, 5, sun);
          for (double y = 34; y < 65; y += 12) {
            line(33, y, 36, y + 3, 2.8, mint);
            line(36, y + 3, 41, y - 3, 2.8, mint);
            line(47, y, 60, y, 3, sky);
          }
        });
    }
    line(14, 15, 14, 23, 3, sun);
    line(10, 19, 18, 19, 3, sun);
    dot(79, 12, 3, sky);
  }
}

class BannerSky extends CustomPainter {
  const BannerSky(this.rtl);
  final bool rtl;
  @override
  bool shouldRepaint(BannerSky old) => old.rtl != rtl;
  @override
  void paint(Canvas c, Size s) {
    if (rtl) {
      c.translate(s.width, 0);
      c.scale(-1, 1);
    }
    final p = Paint()..color = const Color(0x13ffffff);
    c.drawCircle(Offset(s.width * .96, s.height * 1.18), s.width * .47, p);
    c.drawCircle(Offset(s.width * .88, -10), s.width * .15, p);
    for (final o in [Offset(s.width * .7, 21), Offset(s.width * .93, 46)]) {
      p
        ..color = const Color(0xaaffee97)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      c.drawLine(o - const Offset(3, 0), o + const Offset(3, 0), p);
      c.drawLine(o - const Offset(0, 3), o + const Offset(0, 3), p);
    }
  }
}
