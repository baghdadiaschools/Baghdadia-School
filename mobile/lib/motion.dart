part of 'main.dart';

// Listen only until this section intersects the nearest scroll viewport.
class Reveal extends StatefulWidget {
  const Reveal(this.child, {super.key, this.index = 0, required this.reduced});
  final Widget child;
  final int index;
  final bool reduced;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: 440.ms,
  );
  ScrollPosition? position;
  Timer? delay;
  bool triggered = false, checkPending = false, first = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (triggered) return;
    position?.removeListener(check);
    position = Scrollable.maybeOf(context)?.position;
    position?.addListener(check);
    // A change in viewport dimensions can uncover a waiting section.
    MediaQuery.sizeOf(context);
    check();
  }

  void check() {
    if (checkPending || triggered) return;
    checkPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkPending = false;
      if (!mounted || triggered) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      final scroll = position;
      final restore =
          first && scroll != null && scroll.hasPixels && scroll.pixels > 0;
      final initial = first;
      first = false;
      if (!widget.reduced &&
          viewport != null &&
          scroll != null &&
          scroll.hasContentDimensions) {
        final y = viewport.getOffsetToReveal(box, 0).offset - scroll.pixels;
        if (y >= scroll.viewportDimension || y + box.size.height < 0) return;
      }
      triggered = true;
      position?.removeListener(check);
      if (restore || widget.reduced) {
        controller.value = 1;
        return;
      }
      final stagger = initial ? widget.index : min(widget.index % 2, 1);
      if (stagger == 0) {
        controller.forward();
      } else {
        delay = Timer((stagger * 48).ms, () {
          if (mounted) controller.forward();
        });
      }
    });
  }

  @override
  void didUpdateWidget(Reveal old) {
    super.didUpdateWidget(old);
    if (widget.reduced && !old.reduced) {
      triggered = true;
      position?.removeListener(check);
      delay?.cancel();
      controller.value = 1;
    }
  }

  @override
  void dispose() {
    position?.removeListener(check);
    delay?.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduced) return widget.child;
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (ctx, child) {
        final t = controller.value;
        final spring = Curves.easeOutBack.transform(t);
        return Opacity(
          opacity: Curves.easeOut.transform(min(1, t * 1.6)),
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - spring)),
            transformHitTests: false,
            child: Transform.scale(
              scale: .96 + .04 * spring,
              transformHitTests: false,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

// The shadow responds to threshold crossings without rebuilding the page.
class ScrollHeader extends StatefulWidget {
  const ScrollHeader({
    super.key,
    required this.page,
    required this.header,
    required this.content,
    required this.reduced,
  });
  final Widget header, content;
  final String page;
  final bool reduced;
  @override
  State<ScrollHeader> createState() => _ScrollHeaderState();
}

class _ScrollHeaderState extends State<ScrollHeader> {
  bool elevated = false;
  @override
  void didUpdateWidget(ScrollHeader old) {
    super.didUpdateWidget(old);
    if (widget.page != old.page) elevated = false;
  }

  bool updateShadow(int depth, ScrollMetrics metrics) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      final next = metrics.extentBefore > 2;
      if (elevated != next) setState(() => elevated = next);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      widget.header,
      Expanded(
        child: Stack(
          fit: StackFit.expand,
          children: [
            NotificationListener<ScrollMetricsNotification>(
              onNotification: (n) => updateShadow(n.depth, n.metrics),
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) => updateShadow(n.depth, n.metrics),
                child: widget.content,
              ),
            ),

            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 10,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: widget.reduced ? Duration.zero : Ui.shift,
                  opacity: elevated ? 1 : 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          context.dark
                              ? const Color(0x44050e21)
                              : const Color(0x190b3995),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

double badgeExtent(BuildContext context) =>
    max(52, MediaQuery.textScalerOf(context).scale(16) * 1.5 + 24);

class GlassSettings extends StatefulWidget {
  const GlassSettings({
    super.key,
    required this.text,
    required this.onTap,
    required this.selected,
    required this.reduced,
    required this.solid,
  });
  final VoidCallback? onTap;
  final String text;
  final bool selected, reduced, solid;
  @override
  State<GlassSettings> createState() => _GlassSettingsState();
}

class _GlassSettingsState extends State<GlassSettings> {
  bool down = false, focus = false, hover = false;
  @override
  Widget build(BuildContext context) {
    final dark = context.dark;
    final active = hover || focus || widget.selected;
    final opaque =
        widget.solid ||
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final time = widget.reduced ? Duration.zero : Ui.shift;
    final fill = dark
        ? (active ? const Color(0xff254781) : const Color(0xff203865))
        : (active ? const Color(0xffd6e6ff) : const Color(0xffedf5ff));
    final color = dark ? Colors.white : blue;
    final radius = BorderRadius.circular(100);
    final surface = AnimatedContainer(
      constraints: BoxConstraints(
        minWidth: 154,
        minHeight: badgeExtent(context),
      ),
      duration: time,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: fill.withValues(
          alpha: opaque
              ? 1
              : dark
              ? .86
              : .78,
        ),
        border: Border.all(
          width: focus ? 2 : 1.3,
          color: focus
              ? context.colors.primary
              : dark
              ? const Color(0x739ec5ff)
              : const Color(0xeaffffff),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onTap,
          onHover: (v) => setState(() => hover = v),
          onFocusChange: (v) => setState(() => focus = v),
          onHighlightChanged: (v) => setState(() => down = v),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedRotation(
                      turns: widget.reduced
                          ? 0
                          : widget.selected
                          ? .16
                          : active
                          ? .08
                          : 0,
                      duration: time,
                      child: Icon(
                        Icons.settings_rounded,
                        color: dark ? const Color(0xffaac9ff) : Ui.playful,
                        size: 25,
                      ),
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: gold,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    widget.text,
                    style: Ui.strong.copyWith(
                      fontSize: 16,
                      color: color,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return AnimatedScale(
      scale: down && !widget.reduced ? .96 : 1,
      duration: widget.reduced
          ? Duration.zero
          : down
          ? Ui.fast
          : Ui.page,
      curve: down ? Curves.easeOut : Curves.easeOutBack,
      child: AnimatedContainer(
        duration: time,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: (dark ? Colors.black : blue).withValues(
                alpha: active ? .24 : .16,
              ),
              blurRadius: active ? 24 : 17,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: context.colors.primary.withValues(alpha: .14),
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: opaque
              ? surface
              : BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: surface,
                ),
        ),
      ),
    );
  }
}

// A finite drift plays once on entry. Only the illustration repaints.
class CampusScene extends StatelessWidget {
  const CampusScene(this.reduced, {super.key});
  final bool reduced;
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: reduced
        ? const CustomPaint(painter: Campus())
        : TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: 5600.ms,
            builder: (ctx, t, _) =>
                CustomPaint(painter: Campus(sin(t * 2 * pi) * sin(t * pi))),
          ),
  );
}
