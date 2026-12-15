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

/// The footer sliver reports how far its leading edge is above the
/// floating baseline. Only the overlay repaints as the two meet.
class PillDock extends ChangeNotifier {
  double shift = 0;
  ScrollPosition? position;
  void align(ScrollPosition scroll, double distance) {
    position = scroll;
    final next = max(0.0, distance);
    if (shift == next) return;
    shift = next;
    notifyListeners();
  }
}

class PillPosition extends FlowDelegate {
  PillPosition(this.dock, this.inset, this.reserved) : super(repaint: dock);
  final PillDock dock;
  final double inset;
  final bool reserved;
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      constraints.loosen();
  @override
  void paintChildren(FlowPaintingContext ctx) {
    final pill = ctx.getChildSize(0)!;
    final top =
        ctx.size.height - pill.height - inset - (reserved ? 0 : dock.shift);
    ctx.paintChild(
      0,
      transform: Matrix4.translationValues(
        (ctx.size.width - pill.width) / 2,
        max(0.0, top),
        0,
      ),
    );
  }

  @override
  bool shouldRepaint(PillPosition old) =>
      old.inset != inset || old.reserved != reserved || old.dock != dock;
}

class SettingsPill extends StatefulWidget {
  const SettingsPill({
    super.key,
    required this.dock,
    required this.arabic,
    required this.dark,
    required this.themeHint,
    required this.switchLanguage,
    required this.switchTheme,
  });
  final PillDock? dock;
  final bool arabic, dark;
  final String themeHint;
  final VoidCallback? switchLanguage, switchTheme;
  @override
  State<SettingsPill> createState() => _SettingsPillState();
}

class _SettingsPillState extends State<SettingsPill> {
  bool down = false;
  Drag? drag;

  // The overlay is a sibling of the viewport. Pass vertical drags that
  // start here to the same ScrollPosition for native physics and momentum.
  void startDrag(DragStartDetails details) {
    final position = widget.dock?.position;
    if (position == null || !position.hasContentDimensions) return;
    drag = position.drag(details, () {
      drag = null;
    });
  }

  @override
  void dispose() {
    drag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inkColor = context.dark ? Night.sky.line : blue;
    Widget action(
      String id,
      String hint,
      VoidCallback? callback,
      Widget child,
    ) => Tooltip(
      message: hint,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: hint,
        excludeSemantics: true,
        onTap: callback,
        child: InkWell(
          key: ValueKey(id),
          onHighlightChanged: (v) => setState(() => down = v),
          onTap: callback,
          focusColor: context.colors.secondaryContainer,
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
    return GestureDetector(
      excludeFromSemantics: true,
      onVerticalDragStart: widget.dock == null ? null : startDrag,
      onVerticalDragUpdate: widget.dock == null ? null : (d) => drag?.update(d),
      onVerticalDragEnd: widget.dock == null ? null : (d) => drag?.end(d),
      onVerticalDragCancel: widget.dock == null ? null : () => drag?.cancel(),
      child: Magnetic(
        child: TactileSurface(
          color: context.dark ? Night.raised : Ui.butter,
          down: down,
          radius: 100,
          child: SizedBox(
            height: badgeExtent(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: action(
                    'switch-language',
                    widget.arabic ? 'Switch to English' : 'التبديل إلى العربية',
                    widget.switchLanguage,
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: 18,
                        end: 13,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsBold.globe,
                            size: 22,
                            color: inkColor,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.arabic ? 'English' : 'عربي',
                              textDirection: widget.arabic
                                  ? TextDirection.ltr
                                  : TextDirection.rtl,
                              style: Ui.strong.copyWith(
                                fontSize: 16,
                                color: context.dark ? snow : ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: ColoredBox(
                    color: context.dark ? Night.frame : const Color(0xffa79f70),
                    child: const SizedBox(width: 1, height: 24),
                  ),
                ),
                action(
                  'switch-appearance',
                  widget.themeHint,
                  widget.switchTheme,
                  SizedBox(
                    width: 56,
                    child: Icon(
                      widget.dark
                          ? PhosphorIconsBold.sun
                          : PhosphorIconsBold.moon,
                      size: 23,
                      color: context.dark ? gold : blue,
                    ),
                  ),
                ),
              ],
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
    offset: context.dark && widget.child is Icon
        ? Offset(Directionality.of(context) == TextDirection.rtl ? -8 : 8, -8)
        : null,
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
