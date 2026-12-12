part of 'main.dart';

const startupBlue = Color(0xff043699);

// Keep the outgoing surface opaque under the incoming page. Two fading
// surfaces would expose the Navigator's background during the handoff.
Widget _startupTransition(Widget child, Animation<double> animation) =>
    child is StartupIntro
    ? child
    : FadeTransition(opacity: animation, child: child);

class StartupIntro extends StatefulWidget {
  const StartupIntro({
    super.key,
    required this.ready,
    required this.reduced,
    required this.onDone,
    this.createPlayer,
  });
  final bool ready, reduced;
  final VoidCallback onDone;
  final VideoPlayerController Function()? createPlayer;

  @override
  State<StartupIntro> createState() => _StartupIntroState();
}

class _StartupIntroState extends State<StartupIntro>
    with WidgetsBindingObserver {
  VideoPlayerController? _player;
  Timer? _limit;
  bool _holding = false, _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _considerPlayback();
  }

  @override
  void didUpdateWidget(StartupIntro oldWidget) {
    super.didUpdateWidget(oldWidget);
    _considerPlayback();
  }

  void _considerPlayback() {
    if (_holding) return;
    if (widget.reduced) {
      _finish();
    } else if (widget.ready && _player == null) {
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    // Allow the remote asset to buffer on a cold mobile connection.
    _limit = Timer(5.seconds, _finish);
    try {
      final v = _player =
          widget.createPlayer?.call() ??
          VideoPlayerController.asset(
            'assets/intro.mp4',
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          );
      await v.initialize();
      if (_player != v) return;
      v.addListener(_progress);
      await v.setVolume(0);
      if (_player != v) return;
      // Attach the texture under an opaque cover before starting playback.
      setState(() {});
      _limit?.cancel();
      // Finish on the decoder's completion event. Bound stalls independently
      // of initialization, allowing the full clip and a brief buffering pause.
      _limit = Timer(v.value.duration + 2.seconds, _finish);
      await v.play();
    } catch (_) {
      _finish();
    }
  }

  void _progress() {
    final value = _player?.value;
    if (value == null) return;
    if (value.hasError || value.isCompleted) {
      _finish();
    } else if (!_visible && value.position > Duration.zero) {
      setState(() => _visible = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Retire an interrupted intro, including a pending initialization.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _finish();
    }
  }

  void _finish() {
    if (!mounted || _holding) return;
    _limit?.cancel();
    final old = _player;
    old?.removeListener(_progress);
    setState(() {
      _holding = true;
      _player = null;
    });
    // Detach VideoPlayer before releasing its texture. The PNG stays in
    // the tree during playback, so completion never has to load it afresh.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (old != null) unawaited(_release(old));
      if (mounted) widget.onDone();
    });
  }

  Future<void> _release(VideoPlayerController player) async {
    try {
      await player.dispose();
    } catch (error) {
      debugPrint('Intro player cleanup failed: $error');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _limit?.cancel();
    final v = _player;
    _player = null;
    if (v != null) {
      v.removeListener(_progress);
      unawaited(_release(v));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: startupBlue,
      ),
      child: ColoredBox(
        color: startupBlue,
        child: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Offstage(
                  offstage: !_holding,
                  child: Image.asset(
                    'assets/intro-logo.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                ),
                if (player != null && player.value.isInitialized)
                  VideoPlayer(player),
                if (!_holding && !_visible)
                  const ColoredBox(
                    key: ValueKey('intro-cover'),
                    color: startupBlue,
                  ),
                if (!_holding && _visible) ...[
                  // Blend just the empty margins for hardware decoders that
                  // round YUV differently. No emblem pixels are covered.
                  for (final horizontal in [true, false])
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: horizontal
                              ? Alignment.centerLeft
                              : Alignment.topCenter,
                          end: horizontal
                              ? Alignment.centerRight
                              : Alignment.bottomCenter,
                          colors: const [
                            startupBlue,
                            Color(0x00043699),
                            Color(0x00043699),
                            startupBlue,
                          ],
                          stops: const [0, .065, .935, 1],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
