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
        child: FeatureGlyph(feature, size),
      ),
    );
  }
}

class FeatureGlyph extends StatelessWidget {
  const FeatureGlyph(this.feature, this.size, {super.key});
  final String feature;
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = Night.accent(feature);
    final stroke = context.dark ? accent.line : blue;
    final glyph = icons[feature]!;
    final symbol = Stack(
      alignment: Alignment.center,
      children: [
        Icon(
          secondaryGlyph[glyph],
          size: size,
          color: context.dark ? accent.fill : gold,
        ),
        Icon(glyph, size: size, color: stroke),
      ],
    );
    if (feature != 'accounts' && feature != 'history') return symbol;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        symbol,
        if (feature == 'accounts')
          Positioned(
            right: -size * .08,
            bottom: 0,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: gold,
              ),
              child: Icon(
                PhosphorIconsBold.plusCircle,
                color: blue,
                size: size * .46,
              ),
            ),
          )
        else
          Padding(
            padding: EdgeInsets.only(top: size * .1),
            child: Icon(
              PhosphorIconsBold.check,
              color: stroke,
              size: size * .43,
              textDirection: TextDirection.ltr,
            ),
          ),
      ],
    );
  }
}
