part of 'main.dart';

// The navigator, including its modal routes, shares the platform preference.
class GlassPolicy extends InheritedWidget {
  const GlassPolicy({super.key, required this.solid, required super.child});
  final bool solid;
  // Assistive navigation alone does not express a transparency preference.
  static bool opaque(BuildContext context) =>
      (context.dependOnInheritedWidgetOfExactType<GlassPolicy>()?.solid ??
          false) ||
      MediaQuery.highContrastOf(context);
  @override
  bool updateShouldNotify(GlassPolicy old) => old.solid != solid;
}

// Draw the light field once. It has no image textures or full-screen filters.
class Atmosphere extends StatelessWidget {
  const Atmosphere({super.key, required this.child, required this.reduced});
  final Widget child;
  final bool reduced;
  @override
  Widget build(BuildContext context) {
    final dark = context.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _LightField(dark))),
        if (!reduced && !GlassPolicy.opaque(context))
          IgnorePointer(
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 2400),
              tween: Tween(begin: 0, end: 1),
              curve: Curves.easeOutCubic,
              builder: (_, t, layer) => FractionalTranslation(
                translation: Offset(.055 * (1 - t), -.04 * (1 - t)),
                child: layer,
              ),
              child: RepaintBoundary(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(.56, -.08),
                      radius: .46,
                      colors: [
                        dark
                            ? const Color(0x1285caff)
                            : const Color(0x42ffffff),
                        const Color(0x00ffffff),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        KeyedSubtree(key: const ValueKey('foreground'), child: child),
      ],
    );
  }
}

class _LightField extends CustomPainter {
  const _LightField(this.dark);
  final bool dark;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawColor(
      dark ? const Color(0xff09152d) : const Color(0xfff9faff),
      BlendMode.src,
    );
    void light(double x, double y, double rx, double ry, int day, int night) {
      final hue = Color(dark ? night : day);
      c.save();
      c.translate(x * w, y * h);
      c.scale(rx * w, ry * h);
      c.drawCircle(
        Offset.zero,
        1,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            1,
            [hue, hue.withValues(alpha: hue.a * .60), hue.withValues(alpha: 0)],
            const [0, .46, 1],
          ),
      );
      c.restore();
    }

    light(.02, .19, .83, .55, 0xe393bffc, 0xb01b50ad);
    light(.94, .02, .64, .42, 0x89c4dfff, 0x743966b5);
    light(1.01, .49, .67, .42, 0xe2ffe58b, 0x738d682b);
    light(.02, .81, .72, .40, 0xb3c9bcff, 0x80543c91);
    light(.73, 1.06, .73, .44, 0xb497d2ff, 0x991766ad);
    // Very broad, feathered caustics behind the tiles.
    c.save();
    c.translate(w * .51, h * .51);
    c.rotate(-.44);
    final r = max(w, h) * .86;
    c.drawCircle(
      Offset(0, r),
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(0, r),
          r,
          [
            const Color(0x00ffffff),
            const Color(0x00ffffff),
            dark ? const Color(0x12196de2) : const Color(0x35ffffff),
            dark ? const Color(0x220b4da0) : const Color(0x70ffffff),
            dark ? const Color(0x000b4da0) : const Color(0x00ffffff),
          ],
          const [0, .5, .81, .945, 1],
        ),
    );
    c.restore();
  }

  @override
  bool shouldRepaint(_LightField old) => dark != old.dark;
}

enum GlassKind { tile, reading, pill, navigation, sheet, header }

class Glass extends StatelessWidget {
  const Glass(
    this.child, {
    super.key,
    this.kind = GlassKind.tile,
    this.warm = false,
    this.active = false,
    this.focused = false,
    this.reduced = false,
    this.radius = 27,
  });
  final Widget child;
  final GlassKind kind;
  final bool warm, active, focused, reduced;
  final double radius;

  // Enhance only the sampled background. All foreground painting stays sharp.
  static ui.ImageFilter _frost(double sigma) => ui.ImageFilter.compose(
    outer: const ColorFilter.matrix([
      1.095,
      -.086,
      -.009,
      0,
      0,
      -.025,
      1.034,
      -.009,
      0,
      0,
      -.025,
      -.086,
      1.111,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]),
    inner: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
  );
  static final _tile = _frost(10), _control = _frost(16), _sheet = _frost(20);
  @override
  Widget build(BuildContext context) {
    final dark = context.dark, opaque = GlassPolicy.opaque(context);
    final pill = kind == GlassKind.pill, tile = kind == GlassKind.tile;
    final header = kind == GlassKind.header;
    final panel = kind == GlassKind.navigation || kind == GlassKind.sheet;
    final rounding = BorderRadius.circular(radius);
    final base = dark ? const Color(0xff132444) : const Color(0xfffbfdff);
    final tint = warm
        ? (dark ? const Color(0xff514539) : const Color(0xffffefb8))
        : (dark ? const Color(0xff30549a) : const Color(0xffc9e4ff));
    final middle = Color.lerp(base, tint, tile ? .18 : .065)!;
    final alpha = switch (kind) {
      GlassKind.tile => dark ? .47 : .32,
      GlassKind.pill => dark ? .66 : .52,
      GlassKind.header => active ? .81 : .57,
      GlassKind.reading => dark ? .73 : .67,
      _ => dark ? .85 : .79,
    };
    // Preserve depth with baked-in light when the backdrop must stay hidden.
    final body = AnimatedContainer(
      duration: reduced || opaque ? Duration.zero : Ui.shift,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: opaque
              ? [
                  Color.lerp(base, Colors.white, dark ? .09 : .86)!,
                  Color.lerp(
                    base,
                    tint,
                    tile
                        ? .50
                        : pill
                        ? .45
                        : .16,
                  )!,
                  Color.lerp(base, tint, tile ? .66 : .26)!,
                  Color.lerp(
                    base,
                    dark ? const Color(0xff213455) : const Color(0xfff7f4ff),
                    .6,
                  )!,
                ]
              : [
                  Color.lerp(
                    base,
                    Colors.white,
                    dark ? .085 : .6,
                  )!.withValues(alpha: min(1, alpha + .24)),
                  middle.withValues(alpha: alpha + (active ? .09 : 0)),
                  Color.lerp(
                    base,
                    tint,
                    tile ? .34 : .08,
                  )!.withValues(alpha: min(1, alpha + .07)),
                  base.withValues(alpha: min(1, alpha + .18)),
                ],
        ),
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    final filter = panel
        ? _sheet
        : tile
        ? _tile
        : _control;
    // Keep the widget tree and any active fields intact when transparency changes.
    final lit = tile
        ? BackdropFilter.grouped(enabled: !opaque, filter: filter, child: body)
        : BackdropFilter(enabled: !opaque, filter: filter, child: body);
    return AnimatedContainer(
      duration: reduced ? Duration.zero : Ui.shift,
      decoration: BoxDecoration(
        borderRadius: rounding,
        boxShadow: panel || (header && !active)
            ? null
            : [
                BoxShadow(
                  color: (dark ? Colors.black : const Color(0xff294f96))
                      .withValues(
                        alpha: dark
                            ? .15
                            : pill
                            ? .13
                            : active
                            ? .09
                            : .055,
                      ),
                  blurRadius: active
                      ? 24
                      : pill
                      ? 17
                      : 15,
                  spreadRadius: pill ? -2 : -4,
                  offset: Offset(0, active ? 9 : 6),
                ),
                if (!header)
                  BoxShadow(
                    color: (dark ? Colors.black : blue).withValues(
                      alpha: dark ? .065 : .028,
                    ),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
              ],
      ),
      child: ClipRRect(
        borderRadius: rounding,
        child: CustomPaint(
          foregroundPainter: _Rim(
            radius,
            dark,
            active,
            focused ? context.colors.primary : null,
          ),
          child: lit,
        ),
      ),
    );
  }
}

// A narrow reflective rim plus an inset band of light. No blurred strokes.
class _Rim extends CustomPainter {
  const _Rim(this.radius, this.dark, this.active, this.focus);
  final double radius;
  final bool dark, active;
  final Color? focus;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(radius),
    ).scaleRadii();
    final stroke = Paint()..style = PaintingStyle.stroke;
    if (radius == 0) {
      canvas.drawLine(
        rect.bottomLeft,
        rect.bottomRight,
        stroke
          ..color = dark ? const Color(0x42aed3ff) : const Color(0xbaffffff)
          ..strokeWidth = 2,
      );
      return;
    }
    final white = Colors.white;
    final edge = ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      [
        white.withValues(alpha: dark ? .52 : .99),
        white.withValues(alpha: dark ? .14 : .57),
        dark ? const Color(0x24a4ceff) : const Color(0x56bad2ed),
        white.withValues(alpha: dark ? .29 : .95),
      ],
      const [0, .38, .69, 1],
    );
    canvas.drawRRect(
      shape.deflate(.65),
      stroke
        ..strokeWidth = 1.3
        ..shader = edge,
    );
    final sheen = ui.Gradient.linear(
      rect.topCenter,
      rect.bottomCenter,
      [
        white.withValues(
          alpha: dark ? (active ? .22 : .12) : (active ? .67 : .42),
        ),
        white.withValues(alpha: 0),
        white.withValues(alpha: 0),
        white.withValues(alpha: dark ? .04 : .14),
      ],
      const [0, .26, .76, 1],
    );
    canvas.drawRRect(
      shape.deflate(2.4),
      stroke
        ..strokeWidth = 2.8
        ..shader = sheen,
    );
    if (focus != null) {
      canvas.drawRRect(
        shape.deflate(2),
        stroke
          ..shader = null
          ..strokeWidth = 2
          ..color = focus!,
      );
    }
  }

  @override
  bool shouldRepaint(_Rim old) =>
      old.dark != dark ||
      old.active != active ||
      old.focus != focus ||
      old.radius != radius;
}

class GlassPanel extends StatelessWidget {
  const GlassPanel(this.child, {super.key, this.padding = 20});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Glass(
    Padding(padding: EdgeInsets.all(padding), child: child),
    kind: GlassKind.reading,
    reduced: MediaQuery.disableAnimationsOf(context),
  );
}
