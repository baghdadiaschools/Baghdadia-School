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
        child: Icon(
          icons[feature]!,
          size: size,
          color: context.tone(switch (feature) {
            'grades' || 'manage' || 'broadcast' => 2,
            'students' || 'messages' || 'send' => 3,
            'history' || 'attendance' || 'homework' => 1,
            'office' || 'schedule' => 5,
            _ => 0,
          }),
        ),
      ),
    );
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
