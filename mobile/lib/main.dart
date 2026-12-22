import 'dart:async';
import 'camera_stub.dart' if (dart.library.js_interop) 'camera_web.dart';
import 'sound_stub.dart' if (dart.library.js_interop) 'sound_web.dart';
import 'guest_stub.dart' if (dart.library.js_interop) 'guest_web.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:csv/csv.dart';
import 'package:baghdadia/symbols.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show Drag, kTouchSlop;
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
part 'startup.dart';
part 'scanner.dart';
part 'design.dart';
part 'motion.dart';
part 'magnetic.dart';
part 'surfaces.dart';
part 'illustrations.dart';
part 'overview.dart';
part 'workspace.dart';
part 'forms.dart';
part 'features.dart';
part 'security.dart';

typedef Data = Map<String, dynamic>;
const logoBlue = Color(0xff033599),
    blue = Color(0xff0b3995),
    gold = Color(0xffffe34d),
    navy = Color(0xff0c1426),
    ink = Color(0xff142647),
    snow = Color(0xfffffef8);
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
        defaultValue: kReleaseMode
            ? 'https://baghdadia-school.pages.dev'
            : 'http://10.0.2.2:4100',
      );
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const School());
}

class Api {
  String device = '', token = '';
  String? guestRole;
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
    if (guestRole != null &&
        !const {
          'state',
          'pulse',
          'thread',
          'monthly',
          'history',
          'preview',
          'prefs',
          'logout',
        }.contains(action)) {
      throw 'guestReadOnly';
    }
    if (kReleaseMode &&
        !endpoint.startsWith('https://') &&
        !(kIsWeb && ['localhost', '127.0.0.1'].contains(Uri.base.host))) {
      throw 'https';
    }
    final res = await http
        .post(
          Uri.parse('$endpoint/api/$action'),
          headers: {
            'Content-Type': 'application/json',
            'X-Device': device,
            'Authorization': token,
            'X-Preview-Role': ?guestRole,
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
  final VideoPlayerController Function()? introPlayer;
  const School({super.key, this.api, this.introPlayer});
  @override
  State<School> createState() => SchoolState();
}

class SchoolState extends State<School> with WidgetsBindingObserver {
  late final Api api = widget.api ?? Api();
  final workspaceKey = GlobalKey<ScaffoldState>();
  final messenger = GlobalKey<ScaffoldMessengerState>(),
      nav = GlobalKey<NavigatorState>();
  final code = TextEditingController(), message = TextEditingController();
  Data state = {}, prefs = {}, draft = {}, filters = {};
  String page = 'home', problem = '', query = '', kind = 'classes';
  String? previous;
  int? selected, peer;
  bool busy = false,
      starting = true,
      styleReady = false,
      offline = false,
      reduced = false,
      expanded = true,
      polling = false;
  int monthOffset = 0;
  Timer? timer, _rollover;
  bool scheduleStale = false;
  final _introDone = Completer<void>();
  List chat = [], records = [];
  int lastMessage = -1;
  DateTime lastSound = DateTime(2000);
  Data get me => state['me'] ?? {};
  String get role => me['role'] ?? '';
  bool get admin => role == 'admin';
  bool get student => role == 'student';
  bool get teacher => role == 'teacher';
  bool get guest => api.guestRole != null;
  bool get soundEnabled => prefs['sound'] != false;
  double get effectVolume => (prefs['volume'] as num?)?.toDouble() ?? 1.0;
  Data? _beforeGuest;
  int? guestScheduleSection, guestScheduleDay;
  // A signed-out device can still have the previous account's cached style.
  bool loginArabic = true;
  bool get ar => state.isEmpty ? loginArabic : prefs['lang'] != 'en';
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
    dock.dispose();
    settingsRevision.dispose();
    timer?.cancel();
    _rollover?.cancel();
    if (!_introDone.isCompleted) _introDone.complete();
    message.dispose();
    code.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      poll(resumed: true);
    }
  }

  final dock = PillDock();
  final settingsRevision = ValueNotifier(0);
  bool settingsOpen = false;
  void update([VoidCallback? f]) {
    if (!mounted) return;
    setState(f ?? () {});
    if (settingsOpen) settingsRevision.value++;
  }

  Future<void> boot() async {
    await restore();
    await _introDone.future;
    if (!mounted) return;
    update(() => starting = false);
    timer = Timer.periodic(8.seconds, (_) => poll());
  }

  Future<void> _readStartupStyle() async {
    try {
      if (widget.api == null) {
        final p = await vault.read(key: 'style').timeout(3.seconds);
        if (p != null) prefs = jsonDecode(p);
      }
    } catch (_) {
      // A missing or unavailable local style must not prevent session restore.
    } finally {
      update(() => styleReady = true);
    }
  }

  Future<void> restore() async {
    try {
      await Future.wait([api.init().timeout(5.seconds), _readStartupStyle()]);
      if (!mounted) return;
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
    _rollover?.cancel();
    scheduleStale = false;
    final wasGuest = guest;
    if (wasGuest) {
      if (widget.api == null) watchGuest('', '');
      prefs = _beforeGuest ?? {};
      _beforeGuest = null;
      guestScheduleSection = guestScheduleDay = null;
      api.guestRole = null;
    }
    api.token = '';
    loginArabic = true;
    state = {};
    draft = {};
    filters = {};
    chat = [];
    records = [];
    page = 'home';
    query = '';
    lastMessage = -1;
    peer = null;
    message.clear();
    code.clear();
    offline = false;
    nav.currentState?.popUntil((r) => r.isFirst);
    update();
    if (widget.api == null && !wasGuest) {
      try {
        await vault.delete(key: 'session').timeout(3.seconds);
      } catch (_) {
        /* The server has already revoked this token. */
      }
    }
  }

  void _acceptState(Data data) {
    if (state['today'] != data['today']) {
      guestScheduleDay = null;
      monthOffset = 0;
    }
    state = data;
    prefs = me['prefs'] ?? {};
    scheduleStale = false;
    _rollover?.cancel();
    final delay = data['rolloverMs'];
    if (delay is int && delay > 0) {
      _rollover = Timer(Duration(milliseconds: delay), () {
        _rollover = null;
        poll(midnight: true);
      });
    }
  }

  Future<void> sync() async {
    final key = api.token;
    final view = api.guestRole;
    final data = await api.call('state');
    if (!mounted || key != api.token || view != api.guestRole) return;
    _acceptState(data);
    offline = false;
    notice(rows('counts'), silent: lastMessage < 0);
    update();
  }

  Future<void> switchGuest(String next) => run(() async {
    if (!guest || role == next) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final original = api.guestRole;
    final token = api.token;
    api.guestRole = next;
    try {
      final data = await api.call('state');
      if (!mounted || token != api.token) return;
      _acceptState(data);
      draft = {};
      filters = {};
      query = '';
      kind = 'classes';
      previous = null;
      selected = peer = null;
      chat = [];
      records = [];
      message.clear();
      monthOffset = 0;
      expanded = true;
      lastMessage = -1;
      notice(rows('counts'), silent: true);
      page = 'home';
      fx('feature');
    } catch (_) {
      if (token == api.token) api.guestRole = original;
      rethrow;
    }
  });

  void notice(List counts, {bool silent = false}) {
    final latest = counts.fold<int>(0, (v, c) => max(v, c['latest'] as int));
    if (!silent && latest > lastMessage && prefs['messages'] != false) {
      fx('receive');
    }
    lastMessage = max(lastMessage, latest);
  }

  Future<void> poll({bool resumed = false, bool midnight = false}) async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (starting ||
        (guest && !resumed && !scheduleStale && _rollover?.isActive == true) ||
        busy ||
        polling ||
        state.isEmpty ||
        lifecycle == AppLifecycleState.hidden ||
        lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.detached) {
      return;
    }
    polling = true;
    final key = api.token;
    final view = api.guestRole;
    try {
      // A suspended tab may resume after several school days. Ask the
      // school for the date again, without trusting the device wall clock.
      if (guest || midnight || scheduleStale) {
        await sync();
        return;
      }
      final pulse = await api.call('pulse');
      if (!mounted || key != api.token || view != api.guestRole || busy) return;
      notice(pulse['counts']);
      state['counts'] = pulse['counts'];
      if (pulse['tomorrow'] != state['tomorrow'] ||
          pulse['scheduleVersion'] != state['scheduleVersion'] ||
          pulse['latest'] != rows('posts').firstOrNull?['id']) {
        await sync();
      }
      if (page == 'thread' && key == api.token) await loadChat();
      update();
    } catch (e) {
      if (!mounted || key != api.token || view != api.guestRole) return;
      if (e == 'session') {
        await clear();
      } else if (student && !scheduleStale) {
        update(() => scheduleStale = true);
      }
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
    if (!soundEnabled ||
        effectVolume == 0 ||
        (DateTime.now().difference(lastSound) < 95.ms &&
            !['success', 'login', 'error', 'sent'].contains(sound))) {
      return;
    }
    lastSound = DateTime.now();
    if (kIsWeb) {
      webSound(sound, effectVolume);
      return;
    }
    channel
        .invokeMethod<void>('play', {'id': sound, 'volume': effectVolume})
        .catchError((_) {});
  }

  String error(Object e) => e == 'qrImage'
      ? imageProblem(ar)
      : labels.containsKey('$e')
      ? label('$e')
      : tr(
          'Connection failed. Check your network and try again.',
          'تعذّر الاتصال. تحقق من الشبكة وحاول مجدداً.',
        );
  void toast(String msg, {bool ok = false, bool celebrate = false}) {
    final icon = Icon(
      ok ? PhosphorIconsBold.checkCircle : PhosphorIconsBold.info,
      color: gold,
      size: celebrate ? 32 : 24,
    );
    messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          elevation: 0,
          backgroundColor: nav.currentContext?.dark == true
              ? Night.selected
              : blue,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            badgeExtent(nav.currentContext!) + 24,
          ),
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
    late final Data r;
    try {
      r = await api.call('login', {'code': input.trim()});
    } catch (e) {
      if (e != 'otpRequired') rethrow;
      final token = await promptSecret(otp: true);
      if (token == null || !mounted) return;
      r = await api.call('login', {'code': input.trim(), 'otp': token});
    }
    api.token = r['session'];
    code.clear();
    if (r['guest'] == true) {
      _beforeGuest = prefs;
      api.guestRole = 'student';
      if (widget.api == null) watchGuest(api.token, api.device);
      try {
        if (!loginArabic) {
          await api.call('prefs', {
            'prefs': {'lang': 'en'},
          });
        }
        await sync();
      } catch (_) {
        await clear();
        rethrow;
      }
      fx('login');
      return;
    }
    if (widget.api == null) await vault.write(key: 'session', value: api.token);
    await sync();
    if (widget.api == null) {
      await vault.write(key: 'style', value: jsonEncode(prefs));
    }
    fx('login');
  });
  final Data pendingPrefs = {};
  bool savingPrefs = false;

  /// Keep both switches responsive even if the other write is still in
  /// flight. A late response must never replace a newer local selection.
  Future<void> savePref(String k, dynamic v) async {
    if (busy && !savingPrefs) return;
    var confirmed = prefs;
    pendingPrefs[k] = v;
    if (k == 'lang' || k == 'theme') update(() => prefs = {...prefs, k: v});
    if (savingPrefs) return;
    savingPrefs = true;
    await run(() async {
      try {
        while (pendingPrefs.isNotEmpty) {
          final changes = {...pendingPrefs};
          pendingPrefs.clear();
          final r = await api.call('prefs', {'prefs': changes});
          confirmed = r['prefs'];
          update(() => prefs = {...confirmed, ...pendingPrefs});
          if (widget.api == null && !guest) {
            await vault.write(key: 'style', value: jsonEncode(confirmed));
          }
        }
        if (k == 'sound' || k == 'volume') fx('tap');
      } catch (_) {
        pendingPrefs.clear();
        update(() => prefs = confirmed);
        rethrow;
      } finally {
        savingPrefs = false;
      }
    });
  }

  void go(String p, {int? id, Data? data, String? back}) {
    if (p == 'settings') {
      settings();
      return;
    }
    workspaceKey.currentState?.closeEndDrawer();
    fx('feature');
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
    final target = previous ?? 'home';
    go(target);
    if (target == 'home') run(sync);
  }

  @override
  Widget build(BuildContext context) {
    reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.reduceMotionOf(context) ||
        prefs['motion'] == 'reduced';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: nav,
      scaffoldMessengerKey: messenger,
      locale: Locale(ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: MagneticField(child: child!),
      ),
      theme: design(Brightness.light),
      darkTheme: design(Brightness.dark),
      themeMode: ThemeMode.values.firstWhere(
        (v) => v.name == prefs['theme'],
        orElse: () => ThemeMode.system,
      ),
      themeAnimationDuration: reduced ? Duration.zero : 420.ms,
      home: Builder(
        builder: (ctx) => AnimatedSwitcher(
          duration: reduced ? Duration.zero : 300.ms,
          switchInCurve: Curves.easeInOut,
          transitionBuilder: _startupTransition,
          child: starting
              ? StartupIntro(
                  key: const ValueKey('intro'),
                  ready: styleReady,
                  reduced:
                      reduced ||
                      (widget.api != null && widget.introPlayer == null),
                  createPlayer: widget.introPlayer,
                  onDone: () {
                    if (!_introDone.isCompleted) _introDone.complete();
                  },
                )
              : state.isEmpty
              ? loginView(ctx)
              : LayoutBuilder(
                  builder: (c, b) => MediaQuery(
                    data: MediaQuery.of(c).copyWith(size: b.biggest),
                    child: Builder(builder: shell),
                  ),
                ),
        ),
      ),
    );
  }
}
