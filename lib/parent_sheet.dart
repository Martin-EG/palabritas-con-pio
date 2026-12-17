import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'app.dart';
import 'data.dart';
import 'widgets.dart';

Future<void> showParentSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: cream,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _ParentSheet(),
    );

class _ParentSheet extends StatefulWidget {
  const _ParentSheet();
  @override
  State<_ParentSheet> createState() => _ParentSheetState();
}

class _ParentSheetState extends State<_ParentSheet> {
  int mediaWorld = 0;
  bool sureReset = false;
  String status = '';
  bool? micOk;

  @override
  void initState() {
    super.initState();
    app.listener.available.then((v) {
      if (mounted) setState(() => micOk = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = app.store, v = app.voice;
    final voices = v.voices;
    final current = voices.any((x) => x['name'] == s.voice) ? s.voice : (voices.isNotEmpty ? voices.first['name'] : null);
    const h = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
    const note = TextStyle(fontSize: 14, color: Color(0xFF6B6478));
    final mediaWorlds = [for (var i = 0; i < worlds.length; i++) if (!worlds[i].colors) i];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      maxChildSize: .95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
        children: [
          const Text('Para papás', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.05)),
          const SizedBox(height: 6),
          const Text('Toca el dibujo para oír la palabra. Repítela con tu peque y celebra cada intento: a los 2 años, decirla en voz alta cuenta más que acertar.',
              style: TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          const Text('Voz', style: h),
          if (voices.isEmpty)
            const Text('No encontré voces en español. En iPhone: Ajustes > Accesibilidad > Contenido leído > Voces > Español.', style: note)
          else
            DropdownButton<String>(
              isExpanded: true,
              value: current,
              items: [for (final x in voices) DropdownMenuItem(value: x['name'], child: Text('${x['name']} (${x['locale']})'))],
              onChanged: (n) async {
                if (n == null) return;
                await v.setVoice(n);
                setState(() {});
              },
            ),
          const SizedBox(height: 10),
          const Text('Velocidad de la voz', style: h),
          Slider(
            value: s.rate,
            min: .5,
            max: 1.1,
            divisions: 12,
            onChanged: (x) => setState(() => s.rate = x),
            onChangeEnd: (_) => s.save(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Escuchar al niño con el micrófono', style: h),
            subtitle: Text(
              micOk == false
                  ? 'El micrófono o el reconocimiento de voz no están disponibles o no tienen permiso. Puedes activarlos en Ajustes. Mientras, usa ¡Lo dijo!'
                  : 'Pío escucha después de preguntar. Si no oye nada, toca ¡Lo dijo!',
              style: note,
            ),
            value: s.mic,
            onChanged: (x) => setState(() {
              s.mic = x;
              s.save();
            }),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Pantalla sencilla', style: h),
            subtitle: const Text('Sin palabra escrita: solo el dibujo y ¡Lo dijo!', style: note),
            value: s.simple,
            onChanged: (x) => setState(() {
              s.simple = x;
              s.save();
            }),
          ),
          const SizedBox(height: 8),
          const Text('Fotos y videos', style: h),
          const Text('Toca una palabra para ponerle una foto o un video corto, por ejemplo papá diciendo hola con la mano. Se guardan solo en este dispositivo.',
              style: note),
          DropdownButton<int>(
            isExpanded: true,
            value: mediaWorld,
            items: [for (final i in mediaWorlds) DropdownMenuItem(value: i, child: Text(worlds[i].name))],
            onChanged: (i) => setState(() => mediaWorld = i ?? 0),
          ),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: .78,
            children: [for (final wd in worlds[mediaWorld].words) _tile(wd)],
          ),
          if (status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(status, style: note)),
          const SizedBox(height: 18),
          Wrap(spacing: 10, runSpacing: 10, children: [
            GhostButton(label: 'Probar voz', onTap: () => v.say(['Hola, soy Pío. ¡Vamos a jugar!'])),
            GhostButton(
              label: 'Abrir todos los mundos',
              onTap: () {
                s.unlockAll();
                Navigator.pop(context);
              },
            ),
            GhostButton(
              label: sureReset ? 'Toca otra vez para borrar' : 'Empezar de cero',
              onTap: () {
                if (sureReset) {
                  s.reset();
                  Navigator.pop(context);
                } else {
                  setState(() => sureReset = true);
                }
              },
            ),
            BigButton(label: 'Listo', onTap: () => Navigator.pop(context)),
          ]),
        ],
      ),
    );
  }

  Widget _tile(Word wd) {
    final m = app.store.media[wd.text];
    return GestureDetector(
      onTap: () => _pick(wd),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          border: Border.all(color: m != null ? green : const Color(0xFFCCCCCC), width: 2),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(children: [
          Column(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  color: const Color(0xFFF3EFE4),
                  width: double.infinity,
                  padding: m == null ? const EdgeInsets.all(4) : EdgeInsets.zero,
                  child: m == null ? WordArt(world: worlds[mediaWorld], word: wd, store: app.store) : (m.isVideo ? LoopVideo(path: m.path) : Image.file(File(m.path), fit: BoxFit.cover)),
                ),
              ),
            ),
            Text(wd.text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Text(m == null ? 'Sin foto' : (m.isVideo ? 'Video listo' : 'Foto lista'), style: const TextStyle(fontSize: 12, color: Color(0xFF6B6478))),
          ]),
          if (m != null)
            Positioned(
              right: 0,
              top: 0,
              child: Semantics(
                button: true,
                label: 'Quitar ${wd.text}',
                child: GestureDetector(
                  onTap: () async {
                    await app.store.removeMedia(wd.text);
                    if (mounted) setState(() {});
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 4)]),
                    child: const Icon(Icons.close_rounded, size: 18, color: ink),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Future<void> _pick(Word wd) async {
    final kind = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_rounded), title: const Text('Elegir foto'), onTap: () => Navigator.pop(c, 'image')),
          ListTile(leading: const Icon(Icons.videocam_rounded), title: const Text('Elegir video corto'), onTap: () => Navigator.pop(c, 'video')),
        ]),
      ),
    );
    if (kind == null) return;
    try {
      final picker = ImagePicker();
      final f = kind == 'image'
          ? await picker.pickImage(source: ImageSource.gallery, maxWidth: 900, maxHeight: 900, imageQuality: 85)
          : await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
      if (f == null) return;
      if (kind == 'video' && await File(f.path).length() > 80e6) {
        setState(() => status = 'Ese video es muy grande. Usa uno corto, de menos de 20 segundos.');
        return;
      }
      await app.store.setMedia(wd.text, kind, f.path);
      setState(() => status = '');
    } catch (e) {
      setState(() => status = 'No se pudo usar ese archivo.');
    }
  }
}
