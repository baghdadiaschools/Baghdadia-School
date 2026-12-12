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
          color: switch (feature) {
            'grades' ||
            'manage' => context.dark ? gold : const Color(0xffaa6500),
            _ =>
              context.dark ? const Color(0xffa6cdff) : const Color(0xff1349b3),
          },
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
    final w = s.width, h = s.height;
    final p = Paint();
    c.drawRect(
      Offset.zero & s,
      p
        ..shader = ui.Gradient.radial(Offset(w * .93, h * .78), w * .51, [
          const Color(0x6298dfff),
          const Color(0x001370ff),
        ]),
    );
    final wave = Path()
      ..moveTo(.28 * w, h)
      ..cubicTo(w * .48, h * .83, w * .76, h * .91, w * .95, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..close();
    c.drawPath(
      wave,
      p
        ..shader = ui.Gradient.linear(Offset(w * .55, h), Offset(w, .15 * h), [
          const Color(0x28c6e6ff),
          const Color(0x06d3ffff),
        ]),
    );
    c.drawCircle(
      Offset(w * .87, -h * .55),
      h * .9,
      p
        ..shader = null
        ..color = const Color(0x11ffffff),
    );
    c.drawPath(
      Path()
        ..moveTo(w * .12, 0)
        ..quadraticBezierTo(w * .64, h * 1.25, w, h * .59)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..lineTo(0, 0)
        ..close(),
      p
        ..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), [
          const Color(0x292579ff),
          const Color(0x071583ef),
        ]),
    );
  }
}
