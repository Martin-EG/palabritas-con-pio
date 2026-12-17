import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'app.dart';
import 'data.dart';
import 'level_screen.dart';
import 'parent_sheet.dart';
import 'widgets.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final scroll = ScrollController();
  final wiggle = ValueNotifier<int>(-1);
  double _scale = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent(false));
  }

  int get current => min(app.store.open, worlds.length) - 1;

  void _scrollToCurrent(bool smooth) {
    if (!scroll.hasClients) return;
    final view = scroll.position.viewportDimension;
    final y = (mapPoint(current).dy * _scale - view * .55).clamp(0.0, scroll.position.maxScrollExtent);
    smooth ? scroll.animateTo(y, duration: const Duration(milliseconds: 700), curve: Curves.easeInOut) : scroll.jumpTo(y);
  }

  Future<void> _open(int i) async {
    final s = app.store;
    if (i + 1 > s.open) {
      app.sfx.boop();
      wiggle.value = i;
      Future.delayed(const Duration(milliseconds: 500), () => wiggle.value = -1);
      app.voice.say(['Todavía no. Primero el mundo ${worlds[s.open - 1].name}']);
      return;
    }
    app.sfx.pop();
    final moved = await Navigator.of(context).push<bool>(PageRouteBuilder(
      pageBuilder: (_, _, _) => LevelScreen(worldIndex: i),
      transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: a, child: c),
    ));
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent(true));
    if (moved == true) {
      await Future.delayed(const Duration(milliseconds: 500));
      app.voice.say(['¡Un mundo nuevo!', worlds[app.store.open - 1].name]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF86CF5A),
      body: ListenableBuilder(
        listenable: app.store,
        builder: (context, _) => Stack(children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF5FAE3E), Color(0xFF86CF5A), Color(0xFF86CF5A), Color(0xFF5FAE3E)], stops: [0, .3, .7, 1]),
              ),
              child: LayoutBuilder(builder: (context, c) {
                final w = min(c.maxWidth, 560.0);
                _scale = w / mapWidth;
                return SingleChildScrollView(
                  controller: scroll,
                  child: Center(
                    child: SizedBox(width: w, height: mapHeight * _scale, child: _map(w)),
                  ),
                );
              }),
            ),
          ),
          // Encabezado
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16 + pad.left, 10 + pad.top, 16 + pad.right, 18),
              decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF8FD3F4), Color(0x008FD3F4)])),
              child: Row(children: [
                const Expanded(
                  child: Text('Palabritas',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: cream, height: 1.05, shadows: [Shadow(color: Color(0xFF3A8FC0), offset: Offset(0, 3))])),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: cream, borderRadius: BorderRadius.circular(99), boxShadow: const [BoxShadow(color: Color(0xFF3A8FC0), offset: Offset(0, 4))]),
                  child: Row(children: [
                    const StarIcon(on: true, size: 24),
                    const SizedBox(width: 6),
                    Text('${app.store.stars}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink)),
                  ]),
                ),
                const SizedBox(width: 12),
                Semantics(
                  button: true,
                  label: 'Opciones para papás',
                  child: GestureDetector(
                    onTap: () => showParentSheet(context).then((_) {
                      if (mounted) setState(() {});
                    }),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(color: cream, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0xFF3A8FC0), offset: Offset(0, 4))]),
                      child: const Icon(Icons.tune_rounded, color: ink),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _map(double w) {
    final k = _scale, s = app.store;
    final nodes = <Widget>[];
    for (var i = 0; i < worlds.length; i++) {
      final p = mapPoint(i) * k, wd = worlds[i];
      final locked = i + 1 > s.open, st = s.done[i] ?? 0, r = 48 * k;
      final left = p.dx < 200 * k;
      nodes.add(Positioned(
        left: p.dx - r - 8 * k,
        top: p.dy - r - 76 * k,
        width: 2 * r + 16 * k,
        height: 2 * r + 76 * k + 20 * k,
        child: Semantics(
          button: true,
          label: '${wd.name}${locked ? ', cerrado' : ''}',
          child: GestureDetector(
            onTap: () => _open(i),
            child: Column(children: [
              SizedBox(
                height: 58 * k,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [for (var j = 0; j < 3; j++) Padding(padding: EdgeInsets.only(bottom: j == 1 ? 10 * k : 0), child: StarIcon(on: j < st, size: 24 * k))],
                ),
              ),
              SizedBox(height: 18 * k),
              ValueListenableBuilder(
                valueListenable: wiggle,
                builder: (_, wv, c) => TweenAnimationBuilder<double>(
                  key: ValueKey('w$i$wv'),
                  tween: Tween(begin: 0, end: wv == i ? 1 : 0),
                  duration: const Duration(milliseconds: 450),
                  builder: (_, t, c) => Transform.rotate(angle: sin(t * pi * 4) * .12, child: c),
                  child: c,
                ),
                child: _Pulsing(on: i == current, child: _node(wd, locked, r)),
              ),
            ]),
          ),
        ),
      ));
      nodes.add(Positioned(
        left: left ? p.dx + 60 * k : null,
        right: left ? null : w - p.dx + 60 * k,
        top: p.dy - 14 * k,
        child: IgnorePointer(child: _label(wd.name, 20 * k)),
      ));
    }
    final cp = mapPoint(current) * k;
    final pioH = 118 * k * .85;
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(child: SvgPicture.asset('assets/map/map_bg.svg', fit: BoxFit.fill)),
      Positioned(left: 0, right: 0, bottom: 14 * k, child: Center(child: _label('¡Empieza aquí!', 20 * k))),
      ...nodes,
      AnimatedPositioned(
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOutCubic,
        left: cp.dx + (cp.dx < 200 * k ? -58 * k : 58 * k) - 52 * k * .85,
        top: cp.dy + 6 * k - 66 * k * .85,
        child: IgnorePointer(child: Pio(height: pioH)),
      ),
    ]);
  }

  Widget _label(String t, double size) => Stack(children: [
        Text(t,
            style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w800,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = size * .3
                  ..strokeJoin = StrokeJoin.round
                  ..color = cream)),
        Text(t, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: ink)),
      ]);

  Widget _node(World wd, bool locked, double r) {
    Widget inner;
    if (locked) {
      inner = Icon(Icons.lock_rounded, color: Colors.white, size: r * .8);
    } else if (wd.colors) {
      const cs = [Color(0xFFEE3B3B), Color(0xFF2F7BEA), Color(0xFFFFD02B), Color(0xFF3FBF55)];
      inner = SizedBox(
        width: r,
        height: r,
        child: Wrap(children: [
          for (final c in cs)
            Container(width: r / 2, height: r / 2, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: r * .06))),
        ]),
      );
    } else {
      inner = SvgPicture.asset(Word('', wd.icon).artAsset, width: r * 1.45);
    }
    return Container(
      width: 2 * r,
      height: 2 * r,
      decoration: BoxDecoration(
        color: locked ? const Color(0xFFCFCAC0) : wd.color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: r * .14),
        boxShadow: [BoxShadow(color: const Color(0x2E000000), offset: Offset(0, r * .18), blurRadius: 2)],
      ),
      alignment: Alignment.center,
      child: inner,
    );
  }
}

class _Pulsing extends StatelessWidget {
  const _Pulsing({required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  Widget build(BuildContext context) => Pulse(on: on, child: child);
}
