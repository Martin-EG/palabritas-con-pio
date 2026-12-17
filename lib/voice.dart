import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'store.dart';

/// Parte de una frase: texto, texto lento o pausa.
class Slow {
  const Slow(this.text);
  final String text;
}

class Pause {
  const Pause(this.ms);
  final int ms;
}

/// Voz de Pío (texto a voz) con frases por partes y pausas.
class Voice {
  Voice(this.store);
  final Store store;
  final _tts = FlutterTts();
  int _sid = 0;
  final talking = ValueNotifier(false);
  List<Map<String, String>> voices = [];

  Future<void> init() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      if (Platform.isIOS) {
        await _tts.setSharedInstance(true);
        await _audioForSpeech();
      }
      await _loadVoices();
      await _applyVoice();
    } catch (e) {
      debugPrint('TTS init: $e');
    }
  }

  /// Suena por el altavoz aunque el iPhone esté en silencio, y convive con el micrófono.
  Future<void> _audioForSpeech() => _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playAndRecord,
        [
          IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
        ],
        IosTextToSpeechAudioMode.defaultMode,
      );

  Future<void> _loadVoices() async {
    final raw = await _tts.getVoices;
    final list = <Map<String, String>>[];
    if (raw is List) {
      for (final v in raw) {
        if (v is Map) {
          final name = '${v['name'] ?? ''}', locale = '${v['locale'] ?? ''}';
          if (locale.toLowerCase().startsWith('es')) list.add({'name': name, 'locale': locale});
        }
      }
    }
    int rank(Map<String, String> v) {
      final l = v['locale']!.toLowerCase().replaceAll('_', '-');
      var r = l.startsWith('es-mx') ? 0 : (l.startsWith('es-us') || l.startsWith('es-419')) ? 10 : l.startsWith('es-es') ? 20 : 30;
      final n = v['name']!.toLowerCase();
      if (n.contains('paulina') || n.contains('mónica') || n.contains('monica') || n.contains('enhanced') || n.contains('premium')) r -= 5;
      return r;
    }

    list.sort((a, b) => rank(a) - rank(b));
    voices = list;
  }

  Future<void> _applyVoice() async {
    final v = voices.where((v) => v['name'] == store.voice).firstOrNull ?? voices.firstOrNull;
    if (v != null) {
      await _tts.setVoice(v);
      await _tts.setLanguage(v['locale']!);
    } else {
      await _tts.setLanguage('es-MX');
    }
    await _tts.setPitch(1.15);
  }

  Future<void> setVoice(String name) async {
    store.voice = name;
    await store.save();
    await _applyVoice();
  }

  /// Velocidad del juego (0.5–1.1) a la escala de flutter_tts, donde 0.5 es normal.
  double _rate(bool slow) => (store.rate * .5 * (slow ? .62 : 1)).clamp(.18, .6);

  /// Detiene lo que esté diciendo y cancela las frases pendientes.
  Future<void> hush() async {
    _sid++;
    talking.value = false;
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// Dice las partes en orden. Devuelve false si otra frase la interrumpió.
  Future<bool> say(List<Object> parts) async {
    await hush();
    final id = _sid;
    for (final p in parts) {
      if (id != _sid) return false;
      if (p is Pause) {
        await Future.delayed(Duration(milliseconds: p.ms));
        continue;
      }
      final slow = p is Slow;
      final text = p is Slow ? p.text : '$p';
      try {
        await _tts.setSpeechRate(_rate(slow));
        if (id != _sid) return false;
        talking.value = true;
        await _tts.speak(text).timeout(Duration(milliseconds: 4000 + text.length * 260));
      } catch (_) {
        // Si el motor de voz falla, el juego sigue.
      } finally {
        if (id == _sid) talking.value = false;
      }
    }
    return id == _sid;
  }

  /// Después de usar el micrófono, iOS puede bajar el volumen: se restaura.
  Future<void> afterListening() async {
    if (Platform.isIOS) {
      try {
        await _audioForSpeech();
      } catch (_) {}
    }
  }
}

enum Heard { match, other, silence, unavailable }

/// Escucha al niño con el micrófono y compara con la palabra.
class Listener {
  final _stt = SpeechToText();
  bool _ready = false, _tried = false;
  String? _locale;

  Future<bool> get available async {
    if (_tried) return _ready;
    _tried = true;
    try {
      _ready = await _stt.initialize(onError: (_) {}, onStatus: (_) {});
      if (_ready) {
        final locales = await _stt.locales();
        String? find(String p) => locales.where((l) => l.localeId.toLowerCase().replaceAll('_', '-').startsWith(p)).map((l) => l.localeId).firstOrNull;
        _locale = find('es-mx') ?? find('es-us') ?? find('es');
      }
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  Future<void> stop() async {
    try {
      if (_stt.isListening) await _stt.cancel();
    } catch (_) {}
  }

  Future<Heard> listen(String word) async {
    if (!await available) return Heard.unavailable;
    final done = Completer<Heard>();
    var heard = false;
    void finish(Heard h) {
      if (!done.isCompleted) done.complete(h);
    }

    try {
      await _stt.listen(
        listenOptions: SpeechListenOptions(
          localeId: _locale,
          listenFor: const Duration(seconds: 7),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
          cancelOnError: true,
        ),
        onResult: (SpeechRecognitionResult r) {
          final all = [r.recognizedWords, ...r.alternates.map((a) => a.recognizedWords)];
          if (all.any((t) => t.trim().isNotEmpty)) heard = true;
          if (all.any((t) => wordMatches(t, word))) {
            finish(Heard.match);
            _stt.stop();
          } else if (r.finalResult) {
            finish(heard ? Heard.other : Heard.silence);
          }
        },
        onSoundLevelChange: (level) {
          if (level > 6) heard = true;
        },
      );
    } catch (_) {
      return Heard.unavailable;
    }
    // Termina al cerrar el micrófono aunque no haya resultado final.
    Timer.periodic(const Duration(milliseconds: 300), (t) {
      if (done.isCompleted) return t.cancel();
      if (!_stt.isListening && t.tick > 3) {
        t.cancel();
        finish(heard ? Heard.other : Heard.silence);
      }
    });
    return done.future.timeout(const Duration(seconds: 11), onTimeout: () {
      stop();
      return heard ? Heard.other : Heard.silence;
    });
  }
}

String _norm(String t) {
  const from = 'áéíóúü', to = 'aeiouu';
  var s = t.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    s = s.replaceAll(from[i], to[i]);
  }
  return s.replaceAll(RegExp(r'[^a-zñ ]'), ' ').trim();
}

int _lev(String a, String b) {
  final m = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    var p = m[0];
    m[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final t = m[j];
      m[j] = [m[j] + 1, m[j - 1] + 1, p + (a[i - 1] == b[j - 1] ? 0 : 1)].reduce((x, y) => x < y ? x : y);
      p = t;
    }
  }
  return m[b.length];
}

/// Comparación flexible: a los 2 años la pronunciación no es perfecta.
bool wordMatches(String said, String word) {
  final w = _norm(word);
  if (w.isEmpty) return false;
  final maxDist = (w.length ~/ 3).clamp(1, 9);
  return _norm(said).split(RegExp(r'\s+')).any((x) =>
      x == w ||
      (x.length > 1 && _lev(x, w) <= maxDist) ||
      (w.length > 3 && x.length > 2 && w.startsWith(x.substring(0, 3))));
}

/// Sonidos cortos.
class Sfx {
  final _players = <String, AudioPlayer>{};

  Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        respectSilence: false,
      ).build());
    } catch (_) {}
  }

  Future<void> _play(String name) async {
    try {
      final p = _players.putIfAbsent(name, () => AudioPlayer()..setPlayerMode(PlayerMode.lowLatency));
      await p.stop();
      await p.play(AssetSource('sounds/$name.wav'), volume: .8);
    } catch (_) {}
  }

  void yay() => _play('yay');
  void boop() => _play('boop');
  void pop() => _play('pop');
}
