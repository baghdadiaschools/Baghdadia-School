part of 'main.dart';

/// One hover owner per application. Touch stays with Flutter's normal
/// gesture arena. These listeners never claim a tap or a drag.
class MagneticField extends StatefulWidget {
  const MagneticField({super.key, required this.child});
  final Widget child;
  @override
  State<MagneticField> createState() => _MagneticFieldState();
}

class _MagneticFieldState extends State<MagneticField> {
  final targets = <_MagneticState>{};
  _MagneticState? current;
  bool quiet = false;

  void reset() {
    current?.release();
    current = null;
  }

  void select(_MagneticState? next, Offset point) {
    if (current != next) reset();
    current = next;
    current?.aim(point);
  }

  void hover(PointerHoverEvent event) {
    if (quiet ||
        event.kind != ui.PointerDeviceKind.mouse ||
        current?.pointer != null) {
      return;
    }
    final point = event.position;
    var nearest = 13.0;
    _MagneticState? candidate;
    Offset? probe;
    for (final target in targets) {
      if (!target.widget.enabled) continue;
      final box = target.bounds;
      if (box == null) continue;
      final local = box.globalToLocal(point);
      final rect = Offset.zero & box.size;
      if (!rect.inflate(nearest).contains(local)) continue;
      final inside = Offset(
        local.dx.clamp(1.0, max(1.0, box.size.width - 1)),
        local.dy.clamp(1.0, max(1.0, box.size.height - 1)),
      );
      final distance = (inside - local).distance;
      if (distance >= nearest) continue;
      candidate = target;
      nearest = distance;
      probe = box.localToGlobal(inside);
    }
    // Resolve clipped, covered and overlapping surfaces against the actual
    // hit path, including drawers, dialogs and the floating switcher.
    if (candidate != null) {
      final hits = HitTestResult();
      WidgetsBinding.instance.hitTestInView(hits, probe!, event.viewId);
      final path = hits.path.map((entry) => entry.target).toSet();
      candidate = targets
          .where((t) => t.widget.enabled && path.contains(t.bounds))
          .firstOrNull;
    }
    select(candidate, point);
  }

  @override
  Widget build(BuildContext context) {
    quiet = MediaQuery.disableAnimationsOf(context);
    return MouseRegion(
      onExit: (_) => reset(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerHover: hover,
        onPointerSignal: (_) => reset(),
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (_) {
            reset();
            return false;
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Visual feedback lives inside a stationary listener. The transform never
/// participates in hit testing and is independent of each control's entrance.
class Magnetic extends StatefulWidget {
  const Magnetic({
    super.key,
    required this.child,
    this.card = false,
    this.enabled = true,
  });
  final Widget child;
  final bool card, enabled;
  @override
  State<Magnetic> createState() => _MagneticState();
}

class _MagneticState extends State<Magnetic> {
  _MagneticFieldState? field;
  int? pointer;
  Offset origin = Offset.zero, target = Offset.zero;
  bool quiet = false;
  RenderBox? get bounds {
    final box = context.findRenderObject() as RenderBox?;
    return box != null && box.attached && box.hasSize && !box.size.isEmpty
        ? box
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    quiet = MediaQuery.disableAnimationsOf(context);
    final parent = context.findAncestorStateOfType<_MagneticFieldState>();
    if (parent != field) {
      unregister();
      field = parent;
      field?.targets.add(this);
    }
    if (quiet) {
      pointer = null;
      target = Offset.zero;
    }
  }

  @override
  void didUpdateWidget(Magnetic old) {
    super.didUpdateWidget(old);
    if (!widget.enabled) {
      pointer = null;
      target = Offset.zero;
    }
  }

  void unregister() {
    field?.targets.remove(this);
    if (field?.current == this) field?.current = null;
  }

  @override
  void dispose() {
    unregister();
    super.dispose();
  }

  void aim(Offset point) {
    final box = bounds;
    if (box == null || quiet) return;
    final center = box.size.center(Offset.zero);
    final delta = box.globalToLocal(point) - center;
    final unit = Offset(
      delta.dx / max(1, center.dx),
      delta.dy / max(1, center.dy),
    );
    final limit = widget.card ? 6.0 : 3.0;
    final strength = limit / max(1, unit.distance);
    final next =
        unit * strength +
        (pointer == null && !widget.card ? const Offset(0, -.7) : Offset.zero);
    if (next != target || pointer != null) setState(() => target = next);
  }

  void release() {
    if (!mounted || pointer == null && target == Offset.zero) return;
    setState(() {
      pointer = null;
      target = Offset.zero;
    });
  }

  void down(PointerDownEvent e) {
    if (field == null ||
        quiet ||
        !widget.enabled ||
        field?.current?.pointer != null) {
      return;
    }
    origin = e.position;
    pointer = e.pointer;
    field?.select(this, e.position);
  }

  void move(PointerMoveEvent e) {
    if (e.pointer != pointer) return;
    if ((e.position - origin).distance > kTouchSlop ||
        !(Offset.zero & bounds!.size).contains(e.localPosition)) {
      end(e);
    } else {
      aim(e.position);
    }
  }

  void end(PointerEvent e) {
    if (e.pointer == pointer) field?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final active = pointer != null || target != Offset.zero;
    final duration = quiet
        ? Duration.zero
        : active
        ? const Duration(milliseconds: 105)
        : const Duration(milliseconds: 255);
    return Listener(
      onPointerDown: down,
      onPointerMove: move,
      onPointerUp: end,
      onPointerCancel: end,
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(begin: Offset.zero, end: target),
        duration: duration,
        curve: active ? Curves.easeOutCubic : Curves.easeOutBack,
        builder: (context, v, child) => Transform.translate(
          key: const ValueKey('magnetic-surface'),
          offset: quiet ? Offset.zero : v,
          transformHitTests: false,
          child: child,
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(
            end: !quiet && pointer != null && !widget.card ? .975 : 1.0,
          ),
          builder: (_, scale, child) => Transform.scale(
            scale: scale,
            transformHitTests: false,
            child: child,
          ),
          duration: duration,
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}
