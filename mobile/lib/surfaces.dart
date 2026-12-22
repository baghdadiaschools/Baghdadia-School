part of 'main.dart';

/// Paint the stroke over the child to keep the square grid and tap targets
/// the same size in focus, at rest and under pressure.
class TactileSurface extends StatelessWidget {
  const TactileSurface({
    super.key,
    required this.child,
    required this.color,
    this.radius = Ui.corner,
    this.down = false,
    this.focused = false,
    this.lift = false,
    this.reduced = false,
    this.primary = false,
    this.sculpted = false,
  });
  final Widget child;
  final Color color;
  final double radius;
  final bool down, focused, lift, reduced, primary, sculpted;

  @override
  Widget build(BuildContext context) {
    final quiet = reduced || MediaQuery.disableAnimationsOf(context);
    final edge = BorderRadius.circular(radius);
    final outline = focused
        ? (context.dark ? gold : blue)
        : primary
        ? (context.dark ? Night.canvas : ink)
        : context.frame;
    final move = quiet
        ? Offset.zero
        : down
        ? const Offset(2, 3)
        : lift
        ? const Offset(0, -2)
        : Offset.zero;
    return TweenAnimationBuilder<Offset>(
      tween: Tween(end: move),
      duration: quiet
          ? Duration.zero
          : down
          ? Ui.fast
          : Ui.shift,
      curve: Curves.easeOutCubic,
      builder: (_, offset, child) => Transform.translate(
        offset: offset,
        transformHitTests: false,
        child: child,
      ),
      child: AnimatedContainer(
        duration: quiet
            ? Duration.zero
            : down
            ? Ui.fast
            : Ui.shift,
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: color,
          borderRadius: edge,
          boxShadow: [
            BoxShadow(
              color: context.stamp,
              offset: down ? const Offset(1, 1) : const Offset(3, 4),
            ),
          ],
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: edge,
          border: Border.all(color: outline, width: focused ? 3 : 2),
        ),
        child: ClipRRect(
          borderRadius: edge,
          child: Material(
            type: MaterialType.transparency,
            child: sculpted
                ? CustomPaint(
                    painter: _TileRim(radius, context.dark, down),
                    child: child,
                  )
                : child,
          ),
        ),
      ),
    );
  }
}

// Inset edges give the square keys a shallow bevel without moving the label.
class _TileRim extends CustomPainter {
  const _TileRim(this.radius, this.dark, this.down);
  final double radius;
  final bool dark, down;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final edge = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    void lip(double dy, Color color) {
      canvas.drawDRRect(
        edge,
        edge.deflate(dy.abs()).shift(Offset(0, dy)),
        Paint()..color = color,
      );
    }

    lip(down ? 1.2 : 2.2, Colors.white.withValues(alpha: dark ? .09 : .76));
    lip(
      down ? -1.5 : -3.5,
      dark ? Colors.black38 : blue.withValues(alpha: .09),
    );
  }

  @override
  bool shouldRepaint(_TileRim old) =>
      old.radius != radius || old.dark != dark || old.down != down;
}

class FramedPanel extends StatelessWidget {
  const FramedPanel(this.child, {super.key, this.padding = 20});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => TactileSurface(
    color: context.colors.surface,
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

/// Keep Flutter's button semantics, focus handling and disabled behavior.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({super.key, required this.onPressed, required this.child})
    : icon = null,
      iconAlignment = IconAlignment.start;
  const PrimaryButton.icon({
    super.key,
    required this.onPressed,
    required Widget label,
    required this.icon,
    this.iconAlignment = IconAlignment.start,
  }) : child = label;
  final VoidCallback? onPressed;
  final Widget child;
  final Widget? icon;
  final IconAlignment iconAlignment;
  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  final states = WidgetStatesController();
  @override
  void dispose() {
    states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Magnetic(
    enabled: widget.onPressed != null,
    child: ListenableBuilder(
      listenable: states,
      builder: (context, child) => TactileSurface(
        color: widget.onPressed == null
            ? (context.dark ? Night.selected : Ui.powder)
            : gold,
        primary: true,
        radius: 13,
        down: states.value.contains(WidgetState.pressed),
        focused: states.value.contains(WidgetState.focused),
        child: child!,
      ),
      child: widget.icon == null
          ? FilledButton(
              statesController: states,
              onPressed: widget.onPressed,
              child: widget.child,
            )
          : FilledButton.icon(
              statesController: states,
              onPressed: widget.onPressed,
              icon: widget.icon,
              label: widget.child,
              iconAlignment: widget.iconAlignment,
            ),
    ),
  );
}
