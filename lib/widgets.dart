import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:video_player/video_player.dart';

import 'data.dart';
import 'store.dart';

/// Dibujo de una palabra: foto/video propio, círculo de color o ilustración.
class WordArt extends StatelessWidget {
  const WordArt({super.key, required this.world, required this.word, required this.store, this.video, this.radius = 24});
  final World world;
  final Word word;
  final Store store;

  /// Controlador del video cuando la pantalla lo maneja (aprender). Si es null, el video va en bucle y sin sonido.
  final VideoPlayerController? video;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (world.colors) {
      return FractionallySizedBox(
        widthFactor: .66,
        child: AspectRatio(
          aspectRatio: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: word.color,
              boxShadow: const [BoxShadow(color: Color(0x22000000), offset: Offset(0, 6))],
              gradient: RadialGradient(
                center: const Alignment(-.35, -.4),
                radius: .9,
                colors: [Color.lerp(word.color, Colors.white, .35)!, word.color!, Color.lerp(word.color, Colors.black, .18)!],
                stops: const [0, .55, 1],
              ),
            ),
          ),
        ),
      );
    }
    final m = store.media[word.text];
    if (m != null) {
      final child = m.isVideo
          ? (video != null ? _VideoView(video!) : LoopVideo(path: m.path))
          : Image.file(File(m.path), fit: BoxFit.cover);
      return ClipRRect(borderRadius: BorderRadius.circular(radius), child: AspectRatio(aspectRatio: 1, child: child));
    }
    return SvgPicture.asset(word.artAsset, fit: BoxFit.contain);
  }
}

class _VideoView extends StatelessWidget {
  const _VideoView(this.c);
  final VideoPlayerController c;
  @override
  Widget build(BuildContext context) => c.value.isInitialized
      ? FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)))
      : const ColoredBox(color: Color(0xFFF3EFE4));
}

/// Video sin sonido en bucle (miniaturas y opciones del juego).
class LoopVideo extends StatefulWidget {
  const LoopVideo({super.key, required this.path});
  final String path;
  @override
  State<LoopVideo> createState() => _LoopVideoState();
}

class _LoopVideoState extends State<LoopVideo> {
  late final VideoPlayerController c = VideoPlayerController.file(File(widget.path), videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));

  @override
  void initState() {
    super.initState();
    c.initialize().then((_) {
      if (!mounted) return;
      c
        ..setVolume(0)
        ..setLooping(true)
        ..play();
      setState(() {});
    });
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _VideoView(c);
}

/// Sube y baja suave, como respirando.
class Bob extends StatefulWidget {
  const Bob({super.key, required this.child, this.delay = 0, this.amount = 7, this.fast = false});
  final Widget child;
  final double delay, amount;
  final bool fast;
  @override
  State<Bob> createState() => _BobState();
}

class _BobState extends State<Bob> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void didUpdateWidget(Bob old) {
    super.didUpdateWidget(old);
    a.duration = Duration(milliseconds: widget.fast ? 330 : 1400);
    a.repeat();
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: a,
      builder: (_, c) {
        final t = sin((a.value + widget.delay) * 2 * pi);
        return Transform.translate(
          offset: Offset(0, -widget.amount * (t + 1) / 2),
          child: Transform.rotate(angle: widget.fast ? t * .05 : 0, child: c),
        );
      },
      child: widget.child,
    );
  }
}

class Pio extends StatelessWidget {
  const Pio({super.key, required this.height, this.talking = false});
  final double height;
  final bool talking;
  @override
  Widget build(BuildContext context) => Bob(
        fast: talking,
        amount: talking ? 5 : 7,
        child: SvgPicture.asset('assets/chars/pio.svg', height: height),
      );
}

class Coco extends StatelessWidget {
  const Coco({super.key, required this.height});
  final double height;
  @override
  Widget build(BuildContext context) => Bob(delay: .25, child: SvgPicture.asset('assets/chars/coco.svg', height: height));
}

/// Paisaje de fondo para aprender y jugar.
class SceneBackground extends StatelessWidget {
  const SceneBackground({super.key});
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight;
      Widget dec(String a, {double? left, double? right, double? top, double? bottom, required double width}) =>
          Positioned(left: left, right: right, top: top, bottom: bottom, width: width, child: SvgPicture.asset('assets/scene/$a.svg', width: width));
      return Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF7FCBEF), Color(0xFFD6F0FA)], stops: [0, .55]),
            ),
          ),
        ),
        Positioned.fill(child: SvgPicture.asset('assets/scene/land.svg', fit: BoxFit.fill)),
        dec('tree', left: w * .06, bottom: h * .36, width: min(h * .16, w * .22)),
        dec('tree', right: w * .05, bottom: h * .35, width: min(h * .2, w * .26)),
        dec('bush', right: w * .24, bottom: h * .37, width: min(h * .08, w * .12)),
        dec('cloud', left: w * .08, top: h * .14, width: min(h * .22, w * .3)),
        dec('cloud', right: w * .1, top: h * .24, width: min(h * .15, w * .22)),
        dec('sun', right: w * .04, top: h * .09, width: min(h * .11, w * .16)),
      ]);
    });
  }
}

/// Estrella llena o vacía.
class StarIcon extends StatelessWidget {
  const StarIcon({super.key, required this.on, this.size = 24});
  final bool on;
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _StarPainter(on));
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.on);
  final bool on;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path();
    final c = s.center(Offset.zero), r = s.width / 2 * .92, ri = r * .48;
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5, rr = i.isEven ? r : ri;
      final o = c + Offset(cos(a) * rr, sin(a) * rr);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p.close();
    canvas.drawPath(p, Paint()..color = on ? const Color(0xFFFFC83D) : Colors.white);
    canvas.drawPath(
        p,
        Paint()
          ..color = on ? const Color(0xFFE09A00) : const Color(0xFFC9C2B0)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.width * .08
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.on != on;
}

/// Lluvia de papelitos.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.trigger});
  final int trigger;
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  List<_Bit> bits = [];

  @override
  void didUpdateWidget(Confetti old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && widget.trigger > 0) {
      const cols = [Color(0xFFFF8A3D), Color(0xFFFF6F91), Color(0xFFFFC83D), Color(0xFF3FB6E8), Color(0xFF6BD26B), Color(0xFF8B7CF6)];
      bits = List.generate(60, (_) => _Bit(rng.nextDouble(), rng.nextDouble() * .3, .55 + rng.nextDouble() * .45, pick(cols), rng.nextDouble() * 6));
      a.forward(from: 0);
    }
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: a,
        builder: (_, _) => a.isAnimating ? CustomPaint(size: Size.infinite, painter: _ConfettiPainter(bits, a.value)) : const SizedBox.shrink(),
      ),
    );
  }
}

class _Bit {
  _Bit(this.x, this.delay, this.speed, this.color, this.spin);
  final double x, delay, speed, spin;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t);
  final List<_Bit> bits;
  final double t;
  @override
  void paint(Canvas canvas, Size s) {
    for (final b in bits) {
      final p = ((t - b.delay) / b.speed).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      canvas.save();
      canvas.translate(b.x * s.width, -20 + p * (s.height + 40));
      canvas.rotate(p * b.spin * pi);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -9, 12, 18), const Radius.circular(3)), Paint()..color = b.color);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => true;
}

/// Botón redondo blanco con sombra (volver, repetir).
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.onTap, required this.label});
  final IconData icon;
  final VoidCallback onTap;
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(color: cream, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x2E000000), offset: Offset(0, 5))]),
            child: Icon(icon, color: ink, size: 30),
          ),
        ),
      );
}

/// Botón grande del juego (naranja o verde) con sombra sólida.
class BigButton extends StatelessWidget {
  const BigButton({super.key, required this.label, required this.onTap, this.color = orange, this.shadow = const Color(0xFFC95F1C), this.big = false, this.icon, this.expand = false});
  final String label;
  final VoidCallback? onTap;
  final Color color, shadow;
  final bool big;

  /// Fills the width it is given (label centered), to pair with another button.
  final bool expand;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .55 : 1,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(minHeight: big ? 80 : 60),
            alignment: expand ? Alignment.center : null,
            padding: EdgeInsets.symmetric(horizontal: big ? 44 : (expand ? 14 : 28), vertical: 10),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99), boxShadow: [BoxShadow(color: shadow, offset: const Offset(0, 6))]),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(label, style: TextStyle(color: Colors.white, fontSize: big ? 32 : 24, fontWeight: FontWeight.w800)),
                if (icon != null) ...[const SizedBox(width: 6), Icon(icon, color: Colors.white, size: 28)],
              ]),
            ),
          ),
        ),
      );
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap, this.large = false});
  final String label;
  final VoidCallback onTap;

  /// Same height and text size as [BigButton], filling the width it is given.
  final bool large;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: large ? 60 : 48),
          alignment: large ? Alignment.center : null,
          padding: EdgeInsets.symmetric(horizontal: large ? 14 : 18, vertical: 8),
          decoration: BoxDecoration(
            color: cream,
            border: Border.all(color: ink, width: 2),
            borderRadius: BorderRadius.circular(99),
            boxShadow: large ? const [BoxShadow(color: Color(0x332B2340), offset: Offset(0, 6))] : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: TextStyle(fontSize: large ? 24 : 17, fontWeight: large ? FontWeight.w800 : FontWeight.w700, color: ink)),
          ),
        ),
      );
}

/// Late (crece y se encoge) mientras [on] es true.
class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.child, required this.on});
  final Widget child;
  final bool on;
  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.on || MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: a,
      builder: (_, c) => Transform.scale(scale: 1 + .06 * sin(a.value * 2 * pi).abs(), child: c),
      child: widget.child,
    );
  }
}
