part of 'main.dart';

abstract final class Ui {
  static const gap = 16.0, corner = 22.0, pad = 24.0;
  static const fast = Duration(milliseconds: 130),
      shift = Duration(milliseconds: 220),
      page = Duration(milliseconds: 360);
  static const playful = Color(0xff4678f5),
      powder = Color(0xffeaf2ff),
      butter = Color(0xfffff3b0);
  static const tileColors = [
    powder,
    Color(0xfffff7cf),
    Color(0xfff1edff),
    Color(0xffe3f2ff),
    Color(0xfffff5cd),
    Color(0xffe0f8f3),
  ];
  static const nightTiles = [
    Color(0xff1e365f),
    Color(0xff39374a),
    Color(0xff302d52),
    Color(0xff193653),
    Color(0xff3b3541),
    Color(0xff173d48),
  ];
  static const banner = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blue, Color(0xff265bcd), playful],
  );
  static const tones = [
    Color(0xff2457c5),
    Color(0xff10776c),
    Color(0xffaa550d),
    Color(0xff7151b9),
    Color(0xffb73c68),
    Color(0xff246990),
  ];
  static const pastels = [
    powder,
    Color(0xffdef6ee),
    butter,
    Color(0xffefe9ff),
    Color(0xffffe5ee),
    Color(0xffdff2ff),
  ];
  static const lightTones = [
    Color(0xff9cbcff),
    Color(0xff74dfc5),
    Color(0xffffc678),
    Color(0xffceb8ff),
    Color(0xffffaac8),
    Color(0xff97d5fa),
  ];
  static const title = TextStyle(
    fontSize: 20,
    height: 1.45,
    fontWeight: FontWeight.w800,
  );
  static const strong = TextStyle(
    fontFamily: 'Nunito',
    fontFamilyFallback: ['Tajawal'],
    fontSize: 15,
    height: 1.5,
    fontWeight: FontWeight.w700,
  );
  static const heading = TextStyle(
    fontSize: 24,
    height: 1.4,
    fontWeight: FontWeight.w800,
  );
}

extension Palette on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get dark => colors.brightness == Brightness.dark;
  Color tone(int n) => (dark ? Ui.lightTones : Ui.tones)[n % 6];
  Color tint(int n) =>
      dark ? tone(n).withValues(alpha: .13) : Ui.pastels[n % 6];
  TextStyle get meta =>
      TextStyle(fontSize: 13, height: 1.55, color: colors.onSurfaceVariant);
  bool get bigText => MediaQuery.textScalerOf(this).scale(16) > 20;
}

ThemeData design(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final text = dark ? const Color(0xfff3f6ff) : const Color(0xff192747);
  final sub = dark ? const Color(0xffb3c1db) : const Color(0xff526483);
  final border = dark ? const Color(0xff2c3b57) : const Color(0xffdce6f8);
  final surface = dark ? const Color(0xff192843) : Colors.white;
  final primary = dark ? const Color(0xffa5c2ff) : blue;
  final scheme = ColorScheme.fromSeed(seedColor: blue, brightness: brightness)
      .copyWith(
        primary: primary,
        onPrimary: dark ? navy : Colors.white,
        surface: surface,
        onSurface: text,
        onSurfaceVariant: sub,
        outlineVariant: border,
        secondary: primary,
        secondaryContainer: dark
            ? const Color(0xff263d68)
            : const Color(0xffe7efff),
        onSecondaryContainer: primary,
        surfaceContainerLow: surface,
        surfaceContainerHighest: dark
            ? const Color(0xff293856)
            : const Color(0xffedf1f9),
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  OutlineInputBorder edge(Color c, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: width),
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Nunito',
    fontFamilyFallback: const ['Tajawal'],
    scaffoldBackgroundColor: dark ? navy : snow,
    visualDensity: VisualDensity.standard,
    focusColor: primary.withValues(alpha: .2),
    dividerTheme: DividerThemeData(color: border, space: 1),
    textTheme: TextTheme(
      bodyMedium: TextStyle(color: text, fontSize: 14, height: 1.55),
      bodyLarge: TextStyle(color: text, fontSize: 15, height: 1.55),
      titleLarge: Ui.title.copyWith(color: text),
      titleMedium: Ui.strong.copyWith(color: text),
      labelLarge: const TextStyle(fontWeight: FontWeight.w700, height: 1.5),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: surface,
      foregroundColor: text,
      scrolledUnderElevation: 0,
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: Ui.strong.copyWith(color: text),
      subtitleTextStyle: TextStyle(
        fontFamily: 'Nunito',
        fontFamilyFallback: const ['Tajawal'],
        color: sub,
        height: 1.55,
        fontSize: 13,
      ),
      iconColor: primary,
      shape: shape,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: primary,
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: border),
        borderRadius: BorderRadius.circular(Ui.corner),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: edge(border),
      enabledBorder: edge(border),
      focusedBorder: edge(primary, 2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      hintStyle: TextStyle(color: sub),
      labelStyle: TextStyle(
        color: sub,
        fontFamily: 'Nunito',
        fontFamilyFallback: const ['Tajawal'],
      ),
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontFamilyFallback: ['Tajawal'],
          fontWeight: FontWeight.w700,
          fontSize: 15,
          height: 1.55,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(44, 46),
        side: BorderSide(color: border),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: shape,
      side: BorderSide(color: border),
      backgroundColor: surface,
      selectedColor: scheme.secondaryContainer,
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final double padding;
  final Color? color;
  const Panel(this.child, {super.key, this.padding = 20, this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color ?? context.colors.surface,
      border: Border.all(color: context.colors.outlineVariant),
      borderRadius: BorderRadius.circular(Ui.corner),
      boxShadow: context.dark
          ? null
          : const [
              BoxShadow(
                offset: Offset(0, 5),
                blurRadius: 16,
                color: Color(0x0b21478f),
              ),
            ],
    ),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

class Glyph extends StatelessWidget {
  final IconData icon;
  final int tone;
  final double size;
  const Glyph(this.icon, this.tone, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: context.tint(tone),
      borderRadius: BorderRadius.circular(size * .31),
    ),
    child: Icon(icon, size: size * .54, color: context.tone(tone)),
  );
}

class Tag extends StatelessWidget {
  final String value;
  final int tone;
  const Tag(this.value, [this.tone = 0]);
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.tint(tone),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        value,
        style: context.meta.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: context.tone(tone),
        ),
      ),
    ),
  );
}

class Press extends StatefulWidget {
  final VoidCallback onTap;
  final Widget child;
  final bool reduced;
  final int? tile;
  const Press({
    super.key,
    required this.child,
    required this.onTap,
    required this.reduced,
    this.tile,
  });
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false, hover = false, focused = false;
  @override
  Widget build(BuildContext context) {
    final active = hover || focused;
    final tile = widget.tile;
    final wash = tile == null
        ? context.colors.surface
        : (context.dark ? Ui.nightTiles : Ui.tileColors)[tile];
    return AnimatedScale(
      scale: down && !widget.reduced ? .96 : 1,
      duration: widget.reduced
          ? Duration.zero
          : down
          ? Ui.fast
          : Ui.page,
      curve: down ? Curves.easeOut : Curves.easeOutBack,
      child: AnimatedContainer(
        duration: widget.reduced ? Duration.zero : Ui.shift,
        transform: Matrix4.translationValues(
          0,
          active && !widget.reduced && !down ? -4 : 0,
          0,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(
                wash,
                context.colors.surface,
                context.dark ? .45 : .52,
              )!,
              wash,
            ],
          ),
          borderRadius: BorderRadius.circular(Ui.corner),
          border: Border.all(
            color: active
                ? context.colors.primary
                : tile == null
                ? context.colors.outlineVariant
                : Color.lerp(
                    wash,
                    context.tone(tile == 1 || tile == 4 ? 2 : 0),
                    context.dark ? .12 : .14,
                  )!,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (context.dark ? Colors.black : blue).withValues(
                alpha: context.dark
                    ? .17
                    : active
                    ? .13
                    : .065,
              ),
              offset: Offset(0, active ? 10 : 5),
              blurRadius: active ? 24 : 15,
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(Ui.corner),
            onHover: (v) => setState(() => hover = v),
            onFocusChange: (v) => setState(() => focused = v),
            onHighlightChanged: (v) => setState(() => down = v),
            onTap: widget.onTap,
            child: _PressSignal(
              down: down,
              active: active,
              reduced: widget.reduced,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

Widget flow(
  List<Widget> children, {
  int columns = 2,
  double minWidth = 245,
  double gap = 16,
  bool equal = false,
}) => LayoutBuilder(
  builder: (ctx, c) {
    final count = max(
      1,
      min(columns, ((c.maxWidth + gap) / (minWidth + gap)).floor()),
    );
    final width = (c.maxWidth - (count - 1) * gap) / count;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i += count) ...[
          if (i > 0) SizedBox(height: gap),
          if (equal && count > 1)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = i; j < min(children.length, i + count); j++) ...[
                    if (j > i) SizedBox(width: gap),
                    Expanded(child: children[j]),
                  ],
                ],
              ),
            )
          else
            Wrap(
              spacing: gap,
              children: [
                for (final child in children.skip(i).take(count))
                  SizedBox(width: width, child: child),
              ],
            ),
        ],
      ],
    );
  },
);
Widget stackOf(List<Widget> children, {double gap = 16}) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final (i, w) in children.indexed) ...[
      if (i > 0) SizedBox(height: gap),
      w,
    ],
  ],
);
Widget heading(String title, {Widget? trailing}) => Wrap(
  spacing: 12,
  runSpacing: 6,
  alignment: WrapAlignment.spaceBetween,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: [
    Text(title, style: Ui.title),
    ?trailing,
  ],
);
Widget brandLogo(double size) => ClipOval(
  child: ColoredBox(
    color: logoBlue,
    child: Padding(
      padding: EdgeInsets.all(size * .06),
      child: Image.asset(
        'assets/logo.png',
        width: size * .88,
        height: size * .88,
      ),
    ),
  ),
);
Widget avatar(String name, {double size = 40}) => Builder(
  builder: (ctx) => CircleAvatar(
    radius: size / 2,
    backgroundColor: ctx.tint(0),
    foregroundColor: ctx.tone(0),
    child: Text(
      name
          .trim()
          .split(RegExp(r'\s+'))
          .where((s) => s.isNotEmpty)
          .take(2)
          .map((s) => s.characters.first)
          .join(' ')
          .toUpperCase(),
      textScaler: TextScaler.noScaling,
      style: TextStyle(fontWeight: FontWeight.w800, fontSize: size * .36),
    ),
  ),
);

// The school courtyard is drawn at any scale, anchored to the end of the banner.
class Campus extends CustomPainter {
  const Campus([this.drift = 0]);
  final double drift;
  @override
  void paint(Canvas c, Size size) {
    final scale = min(size.width / 480, size.height / 190);
    c.translate(size.width - 480 * scale, size.height - 190 * scale);
    c.scale(scale);
    final p = Paint()..isAntiAlias = true;
    const sky = Color(0xff2456ba),
        distant = Color(0xff4575d6),
        shadow = Color(0xff193e91),
        roof = Color(0xff2d60bc),
        glass = Color(0xff699bf0),
        stone = Color(0xffccddff),
        white = Color(0xfff9fbff),
        ochre = Color(0xffffbe47);
    void rect(num x, num y, num w, num h, Color color, [double r = 0]) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x.toDouble(),
              y.toDouble(),
              w.toDouble(),
              h.toDouble(),
            ),
            Radius.circular(r),
          ),
          p..color = color,
        );
    void circle(double x, double y, double r, Color color) =>
        c.drawCircle(Offset(x, y), r, p..color = color);
    void poly(List<double> a, Color color) {
      final path = Path()..moveTo(a[0], a[1]);
      for (int i = 2; i < a.length; i += 2) {
        path.lineTo(a[i], a[i + 1]);
      }
      c.drawPath(path..close(), p..color = color);
    }

    void line(
      double x,
      double y,
      double a,
      double b,
      Color col, [
      double w = 2,
    ]) => c.drawLine(
      Offset(x, y),
      Offset(a, b),
      Paint()
        ..color = col
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round,
    );
    circle(282, 197, 182, sky);
    circle(406, 73, 39, gold);
    for (final cloud in [
      const Offset(120, 72),
      const Offset(329, 46),
      const Offset(38, 121),
    ]) {
      c.save();
      c.translate(cloud.dx + 15 * drift, cloud.dy + 4 * drift);
      rect(0, 0, 63, 5, distant, 3);
      circle(31, 0, 12, distant);
      circle(18, 0, 7, distant);
      circle(43, 0, 6, distant);
      c.restore();
    }
    for (int i = 0; i < 13; i++) {
      rect(80 + i * 32, 151 - ((i * 37) % 53), 30, 97, distant, 3);
    }
    for (final x in [78.0, 153.0, 192.0, 446.0]) {
      final y = 26 + x % 41 + drift * 6;
      line(x, y, x + 6, y + 4, white, 1.6);
      line(x + 6, y + 4, x + 12, y - 2, white, 1.6);
    }
    for (final x in [103, 299]) {
      rect(x, 102, 124, 79, stone);
      rect(x, 111, 124, 5, const Color(0xff9ebdf5));
      rect(x - 4, 99, 132, 12, roof, 2);
      rect(x - 5, 98, 134, 4, white);
      for (int i = 0; i < 5; i++) {
        for (final y in [120, 150]) {
          final a = x + 9 + 22 * i;
          rect(a, y, 14, 22, white, 2);
          rect(a + 2, y + 2, 10, 17, roof);
          rect(a + 4, y + 5, 8, 14, glass);
          rect(a + 2, y + 10, 10, 1, stone);
        }
      }
      rect(x, 143, 124, 4, white);
      rect(x, 174, 124, 7, roof);
    }
    rect(261, 12, 3, 52, white, 1);
    poly([264, 13, 296, 20, 288, 28, 296, 36, 264, 32], gold);
    rect(204, 88, 118, 95, white);
    rect(211, 98, 104, 77, stone);
    for (int i = 0; i < 4; i++) {
      final x = [213, 233, 283, 303][i];
      rect(x, 99, 10, 78, white);
      rect(x - 2, 103, 14, 4, stone);
      rect(x - 2, 171, 14, 6, white);
    }
    poly([193, 90, 263, 46, 333, 90], white);
    poly([203, 88, 263, 52, 323, 88], roof);
    rect(196, 89, 134, 7, white, 2);
    rect(200, 96, 126, 4, ochre);
    circle(263, 74, 13, ochre);
    circle(263, 74, 11, white);
    line(263, 74, 263, 66, shadow);
    line(263, 74, 269, 77, shadow);
    circle(263, 137, 18, white);
    rect(245, 137, 36, 42, white);
    circle(263, 137, 15, roof);
    rect(248, 137, 30, 42, shadow);
    rect(262, 137, 2, 41, glass);
    rect(248, 137, 30, 3, stone);
    for (int i = 0; i < 3; i++) {
      rect(199 - i * 5, 177 + i * 4, 128 + i * 10, 4, i.isEven ? stone : white);
    }
    for (final x in [68.0, 100.0, 422.0, 461.0]) {
      final y = 112 + x % 24;
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 31, height: 68),
        p..color = x == 100 || x == 461 ? ochre : const Color(0xff50c5b2),
      );
      line(x, y - 12, x, 181, shadow, 3);
      line(x, y + 12, x + 9, y + 2, shadow);
      line(x, y + 5, x - 9, y - 5, shadow);
    }
    for (int i = 0; i < 11; i++) {
      circle(21 + i * 16, 188, 8 + (i * 7) % 16, roof);
      circle(350 + i * 15, 188, 7 + (i * 5) % 13, roof);
    }
    rect(0, 188, 480, 3, shadow);
    // A little paper plane with a dashed flight path.
    final path = Path()
      ..moveTo(0, 92)
      ..cubicTo(66, 87, 38, 6, 100, 34);
    for (final m in path.computeMetrics()) {
      for (double n = 0; n < m.length; n += 9) {
        c.drawPath(
          m.extractPath(n, n + 4),
          Paint()
            ..color = stone
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
    c.translate(drift * 10, -drift * 10);
    poly([90, 25, 133, 25, 111, 47, 108, 34], gold);
    poly([108, 34, 133, 25, 113, 38, 111, 47], ochre);
  }

  @override
  bool shouldRepaint(Campus oldDelegate) => oldDelegate.drift != drift;
}
