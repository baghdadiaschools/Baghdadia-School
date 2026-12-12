import 'dart:async';

import 'package:baghdadia/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:video_player/video_player.dart';

import 'widget_test.dart' show TestApi;

class _Guest extends Api {
  final Completer<void>? wait;
  _Guest([this.wait]);
  bool began = false;
  @override
  Future<void> init() async {
    began = true;
    await wait?.future;
  }
}

class _Player extends VideoPlayerController {
  _Player({this.wait, this.fail = false}) : super.asset('assets/intro.mp4');
  final Completer<void>? wait;
  final bool fail;
  int starts = 0, releases = 0, inits = 0;
  double? volume;
  @override
  Future<void> initialize() async {
    inits++;
    if (fail) throw StateError('Decoder unavailable');
    await wait?.future;
    if (releases == 0) {
      value = value.copyWith(
        isInitialized: true,
        duration: const Duration(milliseconds: 3200),
        size: const Size.square(1080),
      );
    }
  }

  @override
  Future<void> play() async {
    starts++;
    value = value.copyWith(isPlaying: true);
  }

  @override
  Future<void> setVolume(double v) async {
    volume = v;
  }

  void advance() =>
      value = value.copyWith(position: const Duration(milliseconds: 100));
  void end() => value = value.copyWith(
    position: value.duration,
    isCompleted: true,
    isPlaying: false,
  );
  @override
  Future<void> dispose() async {
    releases++;
    await super.dispose();
  }
}

final cover = find.byKey(const ValueKey('intro-cover'));
final logo = find.descendant(
  of: find.byType(StartupIntro),
  matching: find.image(const AssetImage('assets/intro-logo.png')),
);
final login = find.byKey(const ValueKey('login'));
Future<void> _launch(
  WidgetTester t,
  Api api,
  _Player player, {
  bool reduced = false,
}) async {
  await t.pumpWidget(
    MediaQuery(
      data: MediaQueryData(
        size: t.view.physicalSize / t.view.devicePixelRatio,
        disableAnimations: reduced,
      ),
      child: School(api: api, introPlayer: () => player),
    ),
  );
  await t.pump();
  await t.pump();
}

Future<void> closeApp(WidgetTester t) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump();
}

void backgroundAndResume(WidgetTester t) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  testWidgets(
    'Cold start covers texture until progress and fades to Arabic sign-in once',
    (t) async {
      final p = _Player(), api = _Guest();
      await _launch(t, api, p);
      expect(api.began, isTrue);
      expect(p.starts, 1);
      expect(p.volume, 0);
      expect(cover, findsOneWidget);
      expect(logo, findsNothing);
      expect(login, findsNothing);
      p.advance();
      await t.pump();
      expect(cover, findsNothing);
      expect(logo, findsNothing);
      expect(find.byType(VideoPlayer), findsOneWidget);
      p.end();
      await t.pump();
      await t.pump();
      expect(p.releases, 1);
      expect(logo, findsOneWidget);
      expect(login, findsOneWidget);
      await t.pumpAndSettle();
      expect(logo, findsNothing);
      expect(find.text('مرحباً بعودتك'), findsOneWidget);
      backgroundAndResume(t);
      await t.pumpAndSettle();
      expect(p.starts, 1);
      expect(find.byType(StartupIntro), findsNothing);
      await closeApp(t);
    },
  );
  for (final size in [const Size(390, 844), const Size(1194, 834)]) {
    testWidgets('Slow restore holds the centered original at $size', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      final wait = Completer<void>(), p = _Player();
      await _launch(t, _Guest(wait), p);
      expect(p.starts, 1);
      p.advance();
      await t.pump();
      expect(
        t.getSize(find.byType(VideoPlayer)),
        Size.square(size.shortestSide),
      );
      p.end();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(login, findsNothing);
      expect(t.getSize(logo), Size.square(size.shortestSide));
      expect(t.getCenter(logo), size.center(Offset.zero));
      expect(p.releases, 1);
      wait.complete();
      await t.pumpAndSettle();
      expect(login, findsOneWidget);
      await closeApp(t);
    });
  }
  testWidgets('A slow cold load still plays Reach through the final frame', (
    t,
  ) async {
    final pending = Completer<void>(), p = _Player(wait: pending);
    await _launch(t, _Guest(), p);
    await t.pump(const Duration(seconds: 3));
    expect(cover, findsOneWidget);
    pending.complete();
    await t.pump();
    p.advance();
    await t.pump(const Duration(milliseconds: 3200));
    expect(p.starts, 1);
    expect(find.byType(VideoPlayer), findsOneWidget);
    expect(login, findsNothing);
    p.end();
    await t.pumpAndSettle();
    expect(login, findsOneWidget);
    expect(p.releases, 1);
    await closeApp(t);
  });
  testWidgets('System reduced motion never opens the decoder', (t) async {
    final wait = Completer<void>(), p = _Player();
    await _launch(t, _Guest(wait), p, reduced: true);
    expect(logo, findsOneWidget);
    expect(p.inits, 0);
    wait.complete();
    await t.pumpAndSettle();
    expect(login, findsOneWidget);
    await closeApp(t);
  });
  testWidgets('English restored dashboard waits for the clip', (t) async {
    final api = TestApi('admin')..preferences = {'lang': 'en'};
    final p = _Player();
    await _launch(t, api, p);
    expect(api.actions, ['state']);
    expect(find.byType(StartupIntro), findsOneWidget);
    p.end();
    await t.pumpAndSettle();
    final school = t.state<SchoolState>(find.byType(School));
    expect(school.starting, isFalse);
    expect(school.ar, isFalse);
    expect(school.admin, isTrue);
    expect(login, findsNothing);
    expect(find.byType(StartupIntro), findsNothing);
    await closeApp(t);
  });
  testWidgets('Restored motion preference interrupts a pending decoder', (
    t,
  ) async {
    final api = TestApi('admin')..preferences = {'motion': 'reduced'};
    final pending = Completer<void>(), p = _Player(wait: pending);
    await _launch(t, api, p);
    await t.pumpAndSettle();
    pending.complete();
    await t.pump();
    expect(p.starts, 0);
    expect(p.releases, p.inits);
    expect(find.byType(StartupIntro), findsNothing);
    await closeApp(t);
  });
  testWidgets('Initialization failure shows static artwork until ready', (
    t,
  ) async {
    final wait = Completer<void>(), p = _Player(fail: true);
    await _launch(t, _Guest(wait), p);
    expect(logo, findsOneWidget);
    expect(p.starts, 0);
    expect(p.releases, 1);
    wait.complete();
    await t.pumpAndSettle();
    expect(login, findsOneWidget);
    await closeApp(t);
  });
  for (final reason in ['timeout', 'background', 'dispose']) {
    testWidgets('Late initialization after $reason cannot start playback', (
      t,
    ) async {
      final pending = Completer<void>(), p = _Player(wait: pending);
      await _launch(t, _Guest(), p);
      expect(cover, findsOneWidget);
      if (reason == 'dispose') {
        await closeApp(t);
      } else if (reason == 'timeout') {
        await t.pump(const Duration(milliseconds: 5100));
      } else {
        backgroundAndResume(t);
      }
      await t.pumpAndSettle();
      pending.complete();
      await t.pump();
      expect(p.starts, 0);
      expect(p.releases, 1);
      if (reason != 'dispose') expect(login, findsOneWidget);
      await closeApp(t);
    });
  }
  for (final reason in ['stall', 'decoder error', 'background']) {
    testWidgets('Playback $reason always lets startup finish', (t) async {
      final p = _Player();
      await _launch(t, _Guest(), p);
      p.advance();
      await t.pump();
      if (reason == 'stall') {
        await t.pump(const Duration(milliseconds: 5300));
      } else if (reason == 'decoder error') {
        p.value = VideoPlayerValue.erroneous('error');
      } else {
        backgroundAndResume(t);
      }
      await t.pumpAndSettle();
      expect(p.starts, 1);
      expect(p.releases, 1);
      expect(login, findsOneWidget);
      await closeApp(t);
    });
  }
}
