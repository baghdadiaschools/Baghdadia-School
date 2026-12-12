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

class GlassShortcuts extends StatelessWidget {
  const GlassShortcuts({
    super.key,
    required this.arabic,
    required this.dark,
    required this.save,
    required this.reduced,
    required this.solid,
  });
  final void Function(String, String)? save;
  final bool arabic, dark, reduced, solid;

  @override
  Widget build(BuildContext context) {
    final opaque =
        solid ||
        MediaQuery.highContrastOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final tint = dark ? const Color(0xff172941) : const Color(0xffeaf3ff);
    final inkColor = dark ? Colors.white : navy;
    final extent = badgeExtent(context);
    final radius = BorderRadius.circular(extent / 2);
    final time = reduced ? Duration.zero : Ui.shift;
    final action = dark
        ? (arabic ? 'التبديل إلى الوضع الفاتح' : 'Switch to light mode')
        : (arabic ? 'التبديل إلى الوضع الداكن' : 'Switch to dark mode');

    Widget shortcut(String key, String hint, String value, Widget child) {
      return Tooltip(
        message: hint,
        excludeFromSemantics: true,
        child: Semantics(
          label: hint,
          button: true,
          child: TextButton(
            key: ValueKey('quick-$key'),
            onPressed: save == null ? null : () => save!(key, value),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: inkColor,
              minimumSize: Size(56, extent - 4),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const StadiumBorder(),
            ),
            child: ExcludeSemantics(child: child),
          ),
        ),
      );
    }

    final surface = AnimatedContainer(
      duration: time,
      height: extent,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: opaque ? tint : null,
        gradient: opaque
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [
                        Color(0xcb385373),
                        Color(0xb4111f38),
                        Color(0xb7264162),
                      ]
                    : const [
                        Color(0xd9ffffff),
                        Color(0x86e8f4ff),
                        Color(0xb5ffffff),
                      ],
              ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: shortcut(
                'lang',
                arabic ? 'Switch to English' : 'التبديل إلى العربية',
                arabic ? 'en' : 'ar',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.globe, size: 21),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        arabic ? 'EN' : 'عربي',
                        style: Ui.strong.copyWith(fontSize: 16, height: 1.35),
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: 1,
              height: 22,
              color: inkColor.withValues(alpha: .2),
            ),
            shortcut(
              'theme',
              action,
              dark ? 'light' : 'dark',
              AnimatedSwitcher(
                duration: time,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: RotationTransition(
                    turns: Tween<double>(
                      begin: -.12,
                      end: 0,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Icon(
                  dark ? CupertinoIcons.sun_max : CupertinoIcons.moon,
                  key: ValueKey(dark),
                  size: 23,
                  color: dark ? gold : blue,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: (dark ? Colors.black : blue).withValues(
              alpha: dark ? .35 : .16,
            ),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: inkColor.withValues(alpha: .13),
            blurRadius: 2,
            spreadRadius: .5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          foregroundPainter: _GlassEdge(dark),
          child: opaque
              ? surface
              : BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: surface,
                ),
        ),
      ),
    );
  }
}

class _GlassEdge extends CustomPainter {
  const _GlassEdge(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final edge = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: dark
          ? const [Color(0xbbffffff), Color(0x21bfdcff), Color(0x85ebf7ff)]
          : const [Colors.white, Color(0x74ffffff), Colors.white],
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(.8),
        Radius.circular(size.height / 2),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = edge.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassEdge old) => old.dark != dark;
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
