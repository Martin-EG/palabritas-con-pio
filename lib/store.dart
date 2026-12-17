import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data.dart';

/// Foto o video propio para una palabra.
class Media {
  const Media(this.type, this.path);
  final String type; // 'image' | 'video'
  final String path;
  bool get isVideo => type == 'video';
  Map<String, String> toJson() => {'type': type, 'path': path};
}

/// Progreso y ajustes, guardados en el dispositivo.
class Store extends ChangeNotifier {
  static const _key = 'palabritas-v2';
  SharedPreferences? _prefs;

  Map<int, int> done = {};
  int open = 1;
  String voice = '';
  double rate = .8;
  bool mic = true;
  bool simple = false;
  Map<String, Media> media = {};

  int get stars => done.values.fold(0, (a, b) => a + b);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      done = (j['done'] as Map? ?? {}).map((k, v) => MapEntry(int.parse('$k'), v as int));
      open = (j['open'] as int? ?? 1).clamp(1, worlds.length);
      voice = j['voice'] as String? ?? '';
      rate = (j['rate'] as num? ?? .8).toDouble();
      mic = j['mic'] as bool? ?? true;
      simple = j['simple'] as bool? ?? false;
      media = {};
      (j['media'] as Map? ?? {}).forEach((k, v) {
        final m = Media(v['type'] as String, v['path'] as String);
        if (File(m.path).existsSync()) media['$k'] = m;
      });
    } catch (_) {
      // Datos dañados: se empieza de cero sin romper la app.
    }
  }

  Future<void> save() async {
    notifyListeners();
    await _prefs?.setString(_key, jsonEncode({
      'done': done.map((k, v) => MapEntry('$k', v)),
      'open': open,
      'voice': voice,
      'rate': rate,
      'mic': mic,
      'simple': simple,
      'media': media.map((k, v) => MapEntry(k, v.toJson())),
    }));
  }

  /// Guarda las estrellas de un mundo. Devuelve true si se abrió uno nuevo.
  bool complete(int world, int st) {
    done[world] = st > (done[world] ?? 0) ? st : done[world]!;
    final next = (world + 2).clamp(1, worlds.length);
    final moved = next > open;
    if (moved) open = next;
    save();
    return moved;
  }

  void unlockAll() {
    open = worlds.length;
    save();
  }

  void reset() {
    done = {};
    open = 1;
    save();
  }

  /// Copia la foto o el video elegido a la carpeta de la app.
  Future<void> setMedia(String word, String type, String srcPath) async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/media');
    await dir.create(recursive: true);
    final ext = srcPath.contains('.') ? srcPath.substring(srcPath.lastIndexOf('.')) : '';
    final dest = '${dir.path}/${asciiKey(word)}-${DateTime.now().millisecondsSinceEpoch}$ext';
    await File(srcPath).copy(dest);
    await removeMedia(word, notify: false);
    media[word] = Media(type, dest);
    await save();
  }

  Future<void> removeMedia(String word, {bool notify = true}) async {
    final old = media.remove(word);
    if (old != null) {
      try {
        await File(old.path).delete();
      } catch (_) {}
    }
    if (notify) await save();
  }
}
