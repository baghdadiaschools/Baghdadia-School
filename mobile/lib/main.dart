import 'dart:async';
import 'sound_stub.dart' if (dart.library.js_interop) 'sound_web.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart' show DateFormat;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:video_player/video_player.dart';
part 'school.dart';
part 'forms.dart';
part 'features.dart';

typedef Data = Map<String, dynamic>;
const blue = Color(0xff033599),
    gold = Color(0xfff5e413),
    navy = Color(0xff08162f),
    ink = Color(0xff122951),
    snow = Color(0xfff1f5fc);
const schoolEn = 'Al-Baghdadia Schools Group',
    schoolAr = 'مجموعة مدارس البغدادية';
const vault = FlutterSecureStorage(
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);
const channel = MethodChannel('school/sound');
final endpoint = kIsWeb
    ? Uri.base.origin
    : const String.fromEnvironment(
        'API_URL',
        defaultValue: 'http://10.0.2.2:4100',
      );
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const School());
}

class Api {
  String device = '', token = '';
  Future<void> init() async {
    device = await vault.read(key: 'device') ?? '';
    if (device.isEmpty) {
      final rng = Random.secure();
      device = List.generate(
        32,
        (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await vault.write(key: 'device', value: device);
    }
    token = await vault.read(key: 'session') ?? '';
  }

  Future<Data> call(String action, [Data body = const {}]) async {
    if (kReleaseMode &&
        !endpoint.startsWith('https://') &&
        !(kIsWeb && ['localhost', '127.0.0.1'].contains(Uri.base.host)))
      throw 'https';
    final res = await http
        .post(
          Uri.parse('$endpoint/api/$action'),
          headers: {
            'Content-Type': 'application/json',
            'X-Device': device,
            'Authorization': token,
          },
          body: jsonEncode(body),
        )
        .timeout(action == 'state' ? 12.seconds : 25.seconds);
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Data;
    if (res.statusCode != 200) throw data['error'] ?? 'server';
    return data;
  }
}

class School extends StatefulWidget {
  final Api? api;
  const School({super.key, this.api});
  @override
  State<School> createState() => SchoolState();
}

ThemeData design(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: blue, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xffacc7ff) : blue,
        surface: dark ? ink : Colors.white,
        secondary: dark ? gold : blue,
        secondaryContainer: gold,
        onSecondaryContainer: navy,
      );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? navy : snow,
    appBarTheme: const AppBarTheme(
      backgroundColor: blue,
      foregroundColor: Colors.white,
      centerTitle: true,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
    ),
  );
}

class SchoolState extends State<School> with WidgetsBindingObserver {
  late final Api api = widget.api ?? Api();
  final messenger = GlobalKey<ScaffoldMessengerState>(),
      nav = GlobalKey<NavigatorState>();
  final code = TextEditingController(), message = TextEditingController();
  Data state = {}, prefs = {}, draft = {}, filters = {};
  String page = 'home', problem = '', query = '', kind = 'classes';
  String? previous;
  int? selected, peer;
  bool busy = false,
      starting = true,
      playing = false,
      offline = false,
      reduced = false,
      expanded = true,
      polling = false;
  Timer? timer;
  VideoPlayerController? video;
  List chat = [], records = [];
  int lastMessage = -1;
  DateTime lastSound = DateTime(2000);
  Data get me => state['me'] ?? {};
  String get role => me['role'] ?? '';
  bool get admin => role == 'admin';
  bool get student => role == 'student';
  bool get teacher => role == 'teacher';
  bool get ar => prefs['lang'] != 'en';
  String tr(String en, String arabic) => ar ? arabic : en;
  String get school => tr(schoolEn, schoolAr);
  String label(String key) => labels[key]?[ar ? 1 : 0] ?? key;
  List rows(String k) => state[k] ?? [];
  Data find(String k, dynamic id) =>
      rows(k).where((a) => a['id'] == id).firstOrNull ?? <String, dynamic>{};
  String name(String k, dynamic id) => find(k, id)['name'] ?? '—';
  String section(dynamic id) {
    final s = find('sections', id);
    return "${name('classes', s['class_id'])} · ${s['name'] ?? '—'} · ${name('years', s['year_id'])}";
  }

  String date(dynamic val, {bool time = false}) {
    if (val == null) return '—';
    final d = DateTime.parse(val).toLocal();
    final fmt = DateFormat.yMMMd(ar ? 'ar' : 'en');
    if (time) fmt.add_Hm();
    return fmt.format(d);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    boot();
  }

  @override
  void dispose() {
    timer?.cancel();
    video?.dispose();
    message.dispose();
    code.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) poll();
  }

  void update([VoidCallback? f]) {
    if (mounted) setState(f ?? () {});
  }

  Future<void> intro() async {
    if (widget.api != null) return;
    final v = video = VideoPlayerController.asset(
      'assets/intro.mp4',
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await v.initialize();
      if (!mounted || !starting) return;
      final done = Completer<void>();
      v.addListener(() {
        if ((v.value.isCompleted || v.value.hasError) && !done.isCompleted) {
          done.complete();
        }
      });
      await v.setVolume(0);
      await v.play();
      if (!mounted || !starting) return;
      update(() => playing = true);
      await done.future;
    } catch (_) {
      update(() => playing = false);
      await Future.delayed(900.ms);
    }
    update(() => playing = false);
  }

  Future<void> boot() async {
    final clip = intro().timeout(
      5.seconds,
      onTimeout: () {
        update(() => playing = false);
      },
    );
    await restore();
    await clip;
    if (!mounted) return;
    update(() => starting = false);
    final ended = video;
    video = null;
    Future.delayed(450.ms, () => ended?.dispose());
    timer = Timer.periodic(8.seconds, (_) => poll());
  }

  Future<void> restore() async {
    try {
      await api.init().timeout(5.seconds);
      if (widget.api == null) {
        final p = await vault.read(key: 'style').timeout(3.seconds);
        if (p != null) prefs = jsonDecode(p);
      }
      if (api.token.isNotEmpty) await sync();
      offline = false;
    } catch (e) {
      if (e == 'session') {
        await clear();
      } else {
        offline = true;
        problem = error(e);
      }
    }
    update();
  }

  Future<void> clear() async {
    api.token = '';
    state = {};
    draft = {};
    filters = {};
    chat = [];
    records = [];
    page = 'home';
    query = '';
    lastMessage = -1;
    returnPage = null;
    peer = null;
    message.clear();
    code.clear();
    offline = false;
    nav.currentState?.popUntil((r) => r.isFirst);
    update();
    if (widget.api == null) {
      try {
        await vault.delete(key: 'session').timeout(3.seconds);
      } catch (_) {
        /* The server has already revoked this token. */
      }
    }
  }

  Future<void> sync() async {
    final key = api.token;
    final data = await api.call('state');
    if (key != api.token) return;
    state = data;
    prefs = me['prefs'] ?? {};
    offline = false;
    notice(rows('counts'), silent: lastMessage < 0);
    update();
  }

  void notice(List counts, {bool silent = false}) {
    final latest = counts.fold<int>(0, (v, c) => max(v, c['latest'] as int));
    if (!silent && latest > lastMessage && prefs['messages'] != false) {
      fx('receive');
    }
    lastMessage = max(lastMessage, latest);
  }

  Future<void> poll() async {
    if (starting ||
        busy ||
        polling ||
        state.isEmpty ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    polling = true;
    final key = api.token;
    try {
      final pulse = await api.call('pulse');
      if (key != api.token || busy) return;
      notice(pulse['counts']);
      state['counts'] = pulse['counts'];
      if (page == 'thread') {
        await loadChat();
      }
      if (pulse['tomorrow'] != state['tomorrow'] ||
          pulse['latest'] != rows('posts').firstOrNull?['id']) {
        await sync();
      }
      update();
    } catch (e) {
      if (e == 'session' && key == api.token) await clear();
    } finally {
      polling = false;
    }
  }

  void fx(String sound) {
    if (prefs['haptic'] == true &&
        sound != 'receive' &&
        sound != 'featureBack') {
      HapticFeedback.selectionClick();
    }
    if (prefs['sound'] != true ||
        (DateTime.now().difference(lastSound) < 95.ms &&
            !['success', 'login', 'error', 'sent'].contains(sound))) {
      return;
    }
    lastSound = DateTime.now();
    if (kIsWeb) {
      webSound(sound, (prefs['volume'] ?? .35).toDouble());
      return;
    }
    channel
        .invokeMethod<void>('play', {
          'id': sound,
          'volume': (prefs['volume'] ?? .35).toDouble(),
        })
        .catchError((_) {});
  }

  String error(Object e) => labels.containsKey('$e')
      ? label('$e')
      : tr(
          'Connection failed. Check your network and try again.',
          'تعذّر الاتصال. تحقق من الشبكة وحاول مجدداً.',
        );
  void toast(String msg, {bool ok = false, bool stars = false}) {
    final icon = Icon(
      stars
          ? Icons.auto_awesome_rounded
          : ok
          ? Icons.check_circle
          : Icons.info_outline,
      color: gold,
    );
    messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: blue,
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              reduced
                  ? icon
                  : icon
                        .animate()
                        .scale(duration: 430.ms, curve: Curves.easeOutBack)
                        .rotate(begin: -.2, end: 0),
              const SizedBox(width: 10),
              Expanded(
                child: Text(msg, style: const TextStyle(color: Colors.white)),
              ),
            ],
          ),
          duration: 3.seconds,
        ),
      );
  }

  Future<void> run(Future<void> Function() task) async {
    if (busy) return;
    update(() {
      busy = true;
      problem = '';
    });
    try {
      await task();
    } catch (e) {
      if (e == 'session') await clear();
      if (state.isEmpty && api.token.isNotEmpty) offline = true;
      problem = error(e);
      fx('error');
      toast(problem);
    } finally {
      update(() => busy = false);
    }
  }

  Future<void> login(String input) => run(() async {
    fx('tap');
    if (input.trim().isEmpty) throw 'invalid';
    final r = await api.call('login', {'code': input.trim()});
    api.token = r['session'];
    code.clear();
    if (widget.api == null) await vault.write(key: 'session', value: api.token);
    await sync();
    if (widget.api == null) {
      await vault.write(key: 'style', value: jsonEncode(prefs));
    }
    fx('login');
  });
  Future<void> savePref(String k, dynamic v) => run(() async {
    final r = await api.call('prefs', {
      'prefs': {k: v},
    });
    update(() => prefs = r['prefs']);
    if (widget.api == null) {
      await vault.write(key: 'style', value: jsonEncode(prefs));
    }
    if (k == 'sound' || k == 'volume') fx('tap');
  });
  void go(String p, {int? id, Data? data, String? back}) {
    if (busy && data == null && p == 'settings') return;
    fx(
      p == 'settings'
          ? 'open'
          : page == 'settings'
          ? 'close'
          : 'feature',
    );
    update(() {
      page = p;
      selected = id;
      query = '';
      previous = back;
      draft = data ?? {};
      problem = '';
      if (p == 'history' || p == 'attendance') {
        filters = {'from': state['today'], 'to': state['today']};
        records = [];
      }
      if (p == 'thread') {
        peer = id;
        chat = [];
        message.clear();
      }
    });
    if (p == 'thread') run(loadChat);
    if (p == 'history' || p == 'attendance') run(history);
  }

  void back() {
    if (busy) return;
    if (page == 'settings') {
      restorePage();
      return;
    }
    final target = previous ?? 'home';
    go(target);
    if (target == 'home') run(sync);
  }

  VoidCallback? returnPage;
  void settings() {
    if (page == 'settings') {
      restorePage();
      return;
    }
    final p = page, d = draft, q = query, i = selected, b = previous;
    returnPage = () {
      page = p;
      draft = d;
      query = q;
      selected = i;
      previous = b;
    };
    go('settings');
  }

  void restorePage() {
    fx('close');
    update(() {
      returnPage?.call();
      returnPage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    reduced =
        MediaQuery.disableAnimationsOf(context) || prefs['motion'] == 'reduced';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: nav,
      scaffoldMessengerKey: messenger,
      locale: Locale(ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => reduced
          ? MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            )
          : child!,
      theme: design(Brightness.light),
      darkTheme: design(Brightness.dark),
      themeMode: ThemeMode.values.firstWhere(
        (v) => v.name == prefs['theme'],
        orElse: () => ThemeMode.system,
      ),
      themeAnimationDuration: reduced ? Duration.zero : 420.ms,
      home: Builder(
        builder: (ctx) => AnimatedSwitcher(
          duration: reduced ? 60.ms : 360.ms,
          child: starting
              ? Scaffold(
                  key: const ValueKey('intro'),
                  backgroundColor: blue,
                  body: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: playing && video != null
                          ? VideoPlayer(video!)
                          : Image.asset('assets/logo.png'),
                    ),
                  ),
                )
              : state.isEmpty
              ? loginView(ctx)
              : shell(ctx),
        ),
      ),
    );
  }

  Widget loginView(BuildContext ctx) => Scaffold(
    key: const ValueKey('login'),
    backgroundColor: blue,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                Image.asset('assets/logo.png', width: 174),
                Text(
                  school,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 28),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (offline)
                          FilledButton(
                            onPressed: busy ? null : () => run(restore),
                            child: Text(label('retry')),
                          )
                        else ...[
                          TextField(
                            controller: code,
                            textDirection: TextDirection.ltr,
                            obscureText: true,
                            enableSuggestions: false,
                            autocorrect: false,
                            onSubmitted: login,
                            decoration: InputDecoration(
                              labelText: label('code'),
                              prefixIcon: const Icon(Icons.key_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: busy ? null : () => login(code.text),
                            child: Text(label('login')),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: busy
                                ? null
                                : () async {
                                    final scan = await Navigator.push<String>(
                                      ctx,
                                      MaterialPageRoute(
                                        builder: (_) => Scanner(ar: ar),
                                      ),
                                    );
                                    if (scan != null) {
                                      fx('scan');
                                      await login(scan);
                                    }
                                  },
                            icon: const Icon(Icons.qr_code_scanner),
                            label: Text(tr('Scan QR code', 'مسح رمز QR')),
                          ),
                        ],
                        if (busy) const LinearProgressIndicator(),
                        if (problem.isNotEmpty) Text(problem),
                      ],
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      update(() => prefs['lang'] = ar ? 'en' : 'ar'),
                  child: Text(
                    ar ? 'English' : 'العربية',
                    style: const TextStyle(color: gold),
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

class Scanner extends StatefulWidget {
  final bool ar;
  const Scanner({super.key, required this.ar});
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  bool read = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.ar ? 'مسح الرمز' : 'Scan code')),
    body: MobileScanner(
      errorBuilder: (ctx, e) => Center(
        child: TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            widget.ar
                ? 'الكاميرا غير متاحة. اسمح باستخدامها في إعدادات الجهاز أو اضغط للإدخال اليدوي.'
                : 'Camera unavailable. Allow camera access in settings or tap for manual entry.',
          ),
        ),
      ),
      onDetect: (capture) {
        final value = capture.barcodes.firstOrNull?.rawValue;
        if (!read && value != null) {
          read = true;
          Navigator.pop(context, value);
        }
      },
    ),
  );
}
