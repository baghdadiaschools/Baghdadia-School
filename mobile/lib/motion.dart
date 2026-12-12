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
    duration: 350.ms,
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
        delay = Timer((stagger * 38).ms, () {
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
            offset: Offset(0, 14 * (1 - spring)),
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
  Widget build(BuildContext context) => ClipRect(
    child: CustomMultiChildLayout(
      delegate: _HeaderLayout(),
      children: [
        LayoutId(
          id: 'content',
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (n) => updateShadow(n.depth, n.metrics),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) => updateShadow(n.depth, n.metrics),
              child: widget.content,
            ),
          ),
        ),
        LayoutId(
          id: 'bar',
          child: AnimatedContainer(
            duration: widget.reduced ? Duration.zero : Ui.fast,
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(
                bottom: BorderSide(
                  color: elevated
                      ? context.frame
                      : context.colors.outlineVariant,
                  width: 2,
                ),
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: widget.header,
            ),
          ),
        ),
      ],
    ),
  );
}

// Measure the bar with the current locale and text scale, then paint it last.
class _HeaderLayout extends MultiChildLayoutDelegate {
  @override
  void performLayout(Size size) {
    final bar = layoutChild(
      'bar',
      BoxConstraints.tightFor(
        width: size.width,
      ).enforce(BoxConstraints.loose(size)),
    );
    layoutChild(
      'content',
      BoxConstraints.tight(Size(size.width, max(0, size.height - bar.height))),
    );
    positionChild('content', Offset(0, bar.height));
  }

  @override
  bool shouldRelayout(_HeaderLayout old) => false;
}

double badgeExtent(BuildContext context) =>
    max(52, MediaQuery.textScalerOf(context).scale(16) * 1.5 + 24);

class SettingsPill extends StatefulWidget {
  const SettingsPill({
    super.key,
    required this.label,
    required this.open,
    required this.reduced,
  });
  final String label;
  final VoidCallback? open;
  final bool reduced;
  @override
  State<SettingsPill> createState() => _SettingsPillState();
}

class _SettingsPillState extends State<SettingsPill> {
  bool down = false, focus = false, hover = false;
  @override
  Widget build(BuildContext context) {
    final time = widget.reduced
        ? Duration.zero
        : down
        ? Ui.fast
        : Ui.page;
    return AnimatedScale(
      scale: !widget.reduced && down ? .955 : 1,
      duration: time,
      curve: down ? Curves.easeOut : Curves.easeOutBack,
      child: TactileSurface(
        color: context.dark ? ink : Ui.butter,
        down: down,
        focused: focus,
        reduced: widget.reduced,
        radius: 100,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onFocusChange: (v) => setState(() => focus = v),
          onHover: (v) => setState(() => hover = v),
          onHighlightChanged: (v) => setState(() => down = v),
          onTap: widget.open,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: 150,
              minHeight: badgeExtent(context),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedRotation(
                    turns: widget.reduced
                        ? 0
                        : down
                        ? .16
                        : hover
                        ? .07
                        : 0,
                    curve: Curves.easeOutCubic,
                    duration: time,
                    child: Icon(
                      PhosphorIconsBold.gearSix,
                      size: 24,
                      color: context.dark ? gold : blue,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      widget.label,
                      style: Ui.strong.copyWith(
                        fontSize: 16,
                        color: context.dark ? Colors.white : navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Preserve the child and its gestures when a fresh server count arrives.
class CountBadge extends StatefulWidget {
  const CountBadge({
    super.key,
    required this.count,
    required this.reduced,
    required this.child,
  });
  final int count;
  final bool reduced;
  final Widget child;
  @override
  State<CountBadge> createState() => _CountBadgeState();
}

class _CountBadgeState extends State<CountBadge>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: Ui.shift,
    value: 1,
  );
  late final pop = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 60,
    ),
  ]).animate(controller);

  @override
  void didUpdateWidget(CountBadge old) {
    super.didUpdateWidget(old);
    if (widget.reduced || widget.count == 0) {
      controller.value = 1;
    } else if (old.count != widget.count) {
      controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: widget.count > 0,
    backgroundColor: gold,
    textColor: ink,
    label: ScaleTransition(
      scale: pop,
      child: Text(
        '${widget.count}',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    child: widget.child,
  );
}
