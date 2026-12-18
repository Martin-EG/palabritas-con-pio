import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'app.dart';
import 'data.dart';
import 'voice.dart';
import 'widgets.dart';

enum Phase { learn, play, end }

/// Un mundo: primero aprender cada palabra, luego jugar a encontrarla.
class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key, required this.worldIndex});
  final int worldIndex;
  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> with TickerProviderStateMixin {
  World get world => worlds[widget.worldIndex];
  Phase phase = Phase.learn;
  late List<Word> list = List.of(world.words);
  int k = 0, miss = 0, tries = 0, confetti = 0, stars = 0;
  bool turnOn = false, listening = false, praised = false, busy = false, moved = false, closed = false;
  String line = '';
  List<Word> options = [];
  int? wrongIndex, rightIndex;
  VideoPlayerController? video;
  late final AnimationController hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late final AnimationController wig = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  Word get w => list[k];

  @override
  void initState() {
    super.initState();
    line = '${world.name}. ¡Vamos a aprender!';
    _prepareVideo();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ok = await app.voice.say([world.name, const Pause(500), '¡Vamos a aprender!', const Pause(900)]);
      if (ok && alive && phase == Phase.learn && k == 0) _speakCur();
    });
  }

  bool get alive => mounted && !closed;

  @override
  void dispose() {
    closed = true;
    app.voice.hush();
    app.listener.stop();
    video?.dispose();
    hop.dispose();
    wig.dispose();
    super.dispose();
  }

  // ---------- Aprender ----------

  void _prepareVideo() {
    video?.dispose();
    video = null;
    final m = app.store.media[w.text];
    if (phase == Phase.learn && m != null && m.isVideo && !world.colors) {
      final c = VideoPlayerController.file(File(m.path), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
      video = c;
      c.initialize().then((_) {
        if (alive && video == c) setState(() {});
      });
    }
  }

  Future<void> _speakCur() async {
    if (!alive) return;
    final word = w, kk = k;
    if (phase == Phase.play) {
      app.voice.say([questionFor(world, word)]);
      return;
    }
    setState(() {
      turnOn = false;
      line = '¿Puedes decir ${word.text}?';
    });
    bool ok;
    final c = video;
    if (c != null) {
      await app.voice.hush();
      ok = await _playVideo(c);
      if (ok && alive && k == kk) ok = await app.voice.say([const Pause(700), '¿Puedes decir...', const Pause(400), Slow('${word.text}?')]);
    } else {
      ok = await app.voice.say([Slow(word.text), const Pause(1100), '¿Puedes decir...', const Pause(400), Slow('${word.text}?')]);
    }
    if (!ok || !alive || phase != Phase.learn || k != kk) return;
    setState(() => turnOn = true);
    _listen(word, kk);
  }

  Future<bool> _playVideo(VideoPlayerController c) async {
    try {
      if (!c.value.isInitialized) await c.initialize();
      await c.setLooping(false);
      await c.setVolume(1);
      await c.seekTo(Duration.zero);
      await c.play();
      final done = Completer<void>();
      void check() {
        final v = c.value;
        if (!v.isPlaying && v.position >= v.duration - const Duration(milliseconds: 200) && !done.isCompleted) done.complete();
      }

      c.addListener(check);
      await done.future.timeout(Duration(milliseconds: min(20000, c.value.duration.inMilliseconds + 1500)), onTimeout: () {});
      c.removeListener(check);
      return alive;
    } catch (_) {
      return alive;
    }
  }

  Future<void> _listen(Word word, int kk) async {
    if (!app.store.mic) return;
    setState(() => listening = true);
    final r = await app.listener.listen(word.text);
    await app.voice.afterListening();
    if (!alive) return;
    setState(() => listening = false);
    if (phase != Phase.learn || k != kk || praised) return;
    switch (r) {
      case Heard.match:
        _praise(true);
      case Heard.other:
        _praise(false);
      case Heard.silence:
        if (tries < 1) {
          tries++;
          setState(() => line = '¿Puedes decir ${word.text}?');
          final ok = await app.voice.say(['¿Puedes decir...', const Pause(300), Slow('${word.text}?')]);
          if (ok && alive && phase == Phase.learn && k == kk) _listen(word, kk);
        }
      case Heard.unavailable:
        break;
    }
  }

  Future<void> _praise(bool exact) async {
    if (praised || phase != Phase.learn) return;
    praised = true;
    await app.listener.stop();
    final msg = exact ? pick(['¡Muy bien!', '¡Excelente!', '¡Bravo!', '¡Eso es!']) : pick(['¡Buen intento!', '¡Casi!', '¡Muy bien, sigue así!']);
    app.sfx.yay();
    hop.forward(from: 0);
    setState(() {
      confetti++;
      line = msg;
    });
    final ok = await app.voice.say([msg, const Pause(900), Slow('${w.text}!'), const Pause(600)]);
    if (ok && alive && phase == Phase.learn) _nextWord();
  }

  void _skip() {
    app.sfx.pop();
    app.voice.hush();
    app.listener.stop();
    _nextWord();
  }

  void _nextWord() {
    if (k + 1 < list.length) {
      setState(() {
        k++;
        tries = 0;
        praised = false;
        turnOn = false;
        listening = false;
      });
      _prepareVideo();
      _speakCur();
    } else {
      _startPlay();
    }
  }

  // ---------- Jugar ----------

  Future<void> _startPlay() async {
    video?.dispose();
    video = null;
    setState(() {
      phase = Phase.play;
      k = 0;
      miss = 0;
      list = List.of(world.words)..shuffle(rng);
      _newOptions();
    });
    final ok = await app.voice.say(['¡Ahora a jugar!', const Pause(500), 'Toca el dibujo correcto.', const Pause(700)]);
    if (ok && alive && phase == Phase.play && k == 0) _speakCur();
  }

  void _newOptions() {
    final other = pick(world.words.where((x) => x != w).toList());
    options = [w, other]..shuffle(rng);
    busy = false;
    wrongIndex = null;
    rightIndex = null;
  }

  Future<void> _choose(int i) async {
    if (busy) return;
    final o = options[i];
    if (o == w) {
      busy = true;
      app.sfx.yay();
      hop.forward(from: 0);
      setState(() => rightIndex = i);
      final ok = await app.voice.say([pick(['¡Muy bien!', '¡Bravo!', '¡Excelente!', '¡Eso es!']), const Pause(900), Slow('${w.text}!'), const Pause(700)]);
      if (!ok || !alive || phase != Phase.play) return;
      if (k + 1 < list.length) {
        setState(() {
          k++;
          _newOptions();
        });
        _speakCur();
      } else {
        _finish();
      }
    } else {
      miss++;
      app.sfx.boop();
      setState(() => wrongIndex = i);
      wig.forward(from: 0);
      await Future.delayed(const Duration(milliseconds: 350));
      if (alive) app.voice.say(['Ese es ${askName(world, o)}', const Pause(800), questionFor(world, w)]);
    }
  }

  void _finish() {
    stars = miss == 0 ? 3 : miss <= 3 ? 2 : 1;
    moved = app.store.complete(widget.worldIndex, stars) || moved;
    app.sfx.yay();
    setState(() {
      phase = Phase.end;
      k = list.length - 1;
      confetti++;
    });
    app.voice.say(['¡Lo lograste! ¡Muy bien!']);
  }

  void _restart() {
    setState(() {
      phase = Phase.learn;
      list = List.of(world.words);
      k = 0;
      miss = 0;
      tries = 0;
      praised = false;
      turnOn = false;
      line = '${world.name}. ¡Vamos a aprender!';
    });
    _prepareVideo();
    _speakCur();
  }

  void _close() {
    closed = true;
    app.voice.hush();
    app.listener.stop();
    Navigator.of(context).pop(moved);
  }

  // ---------- Vista ----------

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        body: LayoutBuilder(builder: (context, c) {
          return Stack(children: [
            const Positioned.fill(child: SceneBackground()),
            Positioned.fill(child: switch (phase) {
              Phase.learn => _learn(c.biggest, pad),
              Phase.play => _play(c.biggest, pad),
              Phase.end => _end(pad),
            }),
            Positioned(
              left: 16 + pad.left,
              right: 16 + pad.right,
              top: 12 + pad.top,
              child: Row(children: [
                RoundButton(icon: Icons.arrow_back_ios_new_rounded, label: 'Volver al mapa', onTap: _close),
                Expanded(child: _dots()),
                RoundButton(
                  icon: Icons.volume_up_rounded,
                  label: 'Escuchar otra vez',
                  onTap: () {
                    if (phase != Phase.end) _speakCur();
                  },
                ),
              ]),
            ),
            Positioned.fill(child: Confetti(trigger: confetti)),
          ]);
        }),
      ),
    );
  }

  Widget _dots() {
    final done = phase == Phase.end ? list.length : k;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        for (var i = 0; i < list.length; i++)
          Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, color: i < done ? orange : const Color(0x26000000))),
      ],
    );
  }

  Widget _hopping(Widget child) => AnimatedBuilder(
        animation: hop,
        builder: (_, c) {
          final t = sin(hop.value * pi);
          return Transform.translate(offset: Offset(0, -18 * t), child: Transform.scale(scale: 1 + .04 * t, child: c));
        },
        child: child,
      );

  Widget _learn(Size size, EdgeInsets pad) {
    final W = size.width, H = size.height;
    final landscape = W > H, tall = H >= 560;
    final simple = app.store.simple;

    // Tamaños según orientación (igual que la versión web).
    double pioH, cocoH, castX, castBottom, bubbleW, bubbleTop;
    double? bubbleLeft;
    double sayW = 640;
    double? castW; // known row width, to center it exactly on castX
    if (!landscape) {
      pioH = min(H * .21, W * .38);
      cocoH = min(H * .19, W * .34);
      castX = W / 2;
      castBottom = H * .285;
      bubbleW = min(min(W * .58, 270), H * .27);
      bubbleTop = max(74 + pad.top, H * .09);
    } else if (tall) {
      pioH = min(H * .34, W * .28);
      cocoH = min(H * .30, W * .25);
      castX = W * .33;
      castBottom = H * .285;
      bubbleW = min(min(H * .46, W * .34), 520);
      bubbleTop = max(78 + pad.top, H * .09);
      bubbleLeft = W * .56;
    } else {
      // Three columns inside the safe area, so nothing overlaps:
      // Pío and Coco | bubble (tail pointing at them) | dialog box.
      final x0 = pad.left + 12, cw = W - pad.left - pad.right - 24;
      pioH = H * .34;
      cocoH = H * .30;
      // Width of the Pío + Coco row (SVG aspect ratios 104:118 and 84:140).
      castW = pioH * 104 / 118 + H * .02 + cocoH * 84 / 140;
      castX = x0 + castW / 2 + cw * .02;
      castBottom = H * .24;
      bubbleW = min(H * .48, cw * .25);
      bubbleTop = 54 + pad.top;
      bubbleLeft = castX + castW / 2 + 60; // room for the tail
      sayW = min(x0 + cw - (bubbleLeft + bubbleW + 16), 360);
    }
    final side = landscape;

    final bubble = GestureDetector(
      onTap: () {
        hop.forward(from: 0);
        _speakCur();
      },
      child: Semantics(
        button: true,
        label: 'Escuchar ${w.text}',
        child: _hopping(CustomPaint(
          foregroundPainter: _TailPainter(side: side),
          child: Container(
            width: bubbleW,
            padding: EdgeInsets.fromLTRB(14, 14, 14, simple ? 14 : 6),
            decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(30), boxShadow: const [BoxShadow(color: Color(0x262B2340), offset: Offset(0, 8))]),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AspectRatio(aspectRatio: 1, child: Center(child: WordArt(world: world, word: w, store: app.store, video: video))),
              if (!simple)
                FittedBox(
                  child: Text(w.syllables,
                      style: TextStyle(fontSize: min(bubbleW * .17, 56), fontWeight: FontWeight.w800, color: const Color(0xFFD9631F), letterSpacing: 1.5, height: 1.15)),
                ),
            ]),
          ),
        )),
      ),
    );

    Widget lodijo(bool expand) => Pulse(
              on: turnOn && !praised,
              child: BigButton(
                label: '¡Lo dijo!',
                big: simple,
                expand: expand,
                color: green,
                shadow: const Color(0xFF2A8A3F),
                onTap: praised
                    ? null
                    : () {
                        app.listener.stop();
                        _praise(true);
                      },
              ),
            );

    final say = Container(
      constraints: BoxConstraints(maxWidth: sayW),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
      decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(18), boxShadow: const [BoxShadow(color: Color(0x402B2340), offset: Offset(0, 6))]),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (app.store.mic && listening) ...[
            Pulse(
              on: true,
              child: Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(color: Color(0xFFFF5D5D), shape: BoxShape.circle),
                child: const Icon(Icons.mic_rounded, color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(width: 6),
          ],
          const Text('Pío', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFD9631F))),
        ]),
        if (!simple)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(line, textAlign: TextAlign.center, style: TextStyle(fontSize: landscape && !tall ? 20 : 28, fontWeight: FontWeight.w800, height: 1.15)),
          ),
        AnimatedOpacity(
          opacity: turnOn ? 1 : .4,
          duration: const Duration(milliseconds: 300),
          child: simple
              ? Center(child: lodijo(false))
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Row(children: [
                    Expanded(child: lodijo(true)),
                    const SizedBox(width: 12),
                    Expanded(child: GhostButton(label: k < list.length - 1 ? 'Saltar' : '¡A jugar!', onTap: _skip, large: true)),
                  ]),
                ),
        ),
      ]),
    );

    return Stack(children: [
      Positioned(
        left: 0,
        right: 0,
        bottom: castBottom,
        child: IgnorePointer(
          child: Align(
            // Align places the child's left edge at (W - w) * (a + 1) / 2.
            alignment: Alignment(castW == null ? castX / W * 2 - 1 : (2 * castX - W) / (W - castW), 0),
            child: ValueListenableBuilder(
              valueListenable: app.voice.talking,
              builder: (_, talking, _) => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Pio(height: pioH, talking: talking),
                SizedBox(width: H * .02),
                Coco(height: cocoH),
              ]),
            ),
          ),
        ),
      ),
      Positioned(
        top: bubbleTop,
        left: bubbleLeft ?? 0,
        right: bubbleLeft == null ? 0 : null,
        width: bubbleLeft == null ? null : bubbleW,
        child: bubbleLeft == null ? Center(child: bubble) : bubble,
      ),
      if (landscape && !tall)
        Positioned(right: 12 + pad.right, bottom: 12 + pad.bottom, child: SizedBox(width: sayW, child: say))
      else
        Positioned(left: 16 + pad.left, right: 16 + pad.right, bottom: max(14, H * .025) + pad.bottom, child: Center(child: say)),
    ]);
  }

  Widget _play(Size size, EdgeInsets pad) {
    final W = size.width, H = size.height;
    final cardW = min(min((W - 32 - 28) / 2, 300.0), H * .38);
    return SafeArea(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const SizedBox(height: 50),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x262B2340), offset: Offset(0, 5))]),
          child: Text(questionFor(world, w), textAlign: TextAlign.center, style: TextStyle(fontSize: min(W * .07, 40), fontWeight: FontWeight.w800, height: 1.1)),
        ),
        SizedBox(height: H * .04),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 28),
            _choice(i, cardW),
          ],
        ]),
        const SizedBox(height: 14),
        const Text('Toca el altavoz para oír otra vez', style: TextStyle(color: Colors.white, fontSize: 16, shadows: [Shadow(color: Color(0x99000000), blurRadius: 3)])),
      ]),
    );
  }

  Widget _choice(int i, double size) {
    final o = options[i];
    Widget card = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .08),
      decoration: BoxDecoration(
        color: cream,
        borderRadius: BorderRadius.circular(32),
        border: rightIndex == i ? Border.all(color: const Color(0xFF6BD26B), width: 8) : null,
        boxShadow: const [BoxShadow(color: Color(0x24000000), offset: Offset(0, 10))],
      ),
      child: Center(child: WordArt(world: world, word: o, store: app.store)),
    );
    if (rightIndex == i) card = _hopping(card);
    if (wrongIndex == i) {
      card = AnimatedBuilder(animation: wig, builder: (_, c) => Transform.rotate(angle: sin(wig.value * pi * 4) * .12, child: c), child: card);
    }
    return Semantics(button: true, label: o.text, child: GestureDetector(onTap: () => _choose(i), child: card));
  }

  Widget _end(EdgeInsets pad) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 40),
            const Pio(height: 160),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(20)),
              child: const Text('¡Lo lograste!', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, height: 1.1)),
            ),
            const SizedBox(height: 12),
            Row(mainAxisSize: MainAxisSize.min, children: [for (var j = 0; j < 3; j++) Padding(padding: const EdgeInsets.all(4), child: StarIcon(on: j < stars, size: 66))]),
            const SizedBox(height: 20),
            Wrap(spacing: 14, runSpacing: 10, alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
              GhostButton(label: 'Otra vez', onTap: _restart),
              BigButton(label: 'Al mapa', icon: Icons.chevron_right_rounded, onTap: _close),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// Colita del globo: hacia abajo (vertical) o hacia la izquierda (horizontal).
class _TailPainter extends CustomPainter {
  _TailPainter({required this.side});
  final bool side;
  @override
  void paint(Canvas canvas, Size s) {
    // Painted over the bubble so its base blends into the bubble's edge and
    // covers the bubble's own shadow; gets a matching shadow of its own.
    final p = Path();
    if (side) {
      final y = s.height * .68;
      p
        ..moveTo(6, y - 28)
        ..quadraticBezierTo(-14, y + 4, -44, y + 22)
        ..quadraticBezierTo(-10, y + 20, 6, y + 26);
    } else {
      final x = s.width * .3;
      p
        ..moveTo(x, s.height - 6)
        ..quadraticBezierTo(x + 4, s.height + 22, x - 16, s.height + 46)
        ..quadraticBezierTo(x + 26, s.height + 34, x + 58, s.height - 6);
    }
    p.close();
    canvas.drawPath(p.shift(const Offset(0, 8)), Paint()..color = const Color(0x262B2340));
    canvas.drawPath(p, Paint()..color = cream);
  }

  @override
  bool shouldRepaint(_TailPainter o) => o.side != side;
}
