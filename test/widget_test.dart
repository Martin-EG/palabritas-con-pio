import 'package:flutter_test/flutter_test.dart';
import 'package:palabritas/data.dart';
import 'package:palabritas/voice.dart';

void main() {
  test('la comparación acepta pronunciación de niño pequeño', () {
    expect(wordMatches('mamá', 'mamá'), isTrue);
    expect(wordMatches('mama', 'mamá'), isTrue);
    expect(wordMatches('pero', 'perro'), isTrue);
    expect(wordMatches('gato', 'perro'), isFalse);
  });

  test('cada palabra con dibujo tiene su archivo y sílabas', () {
    for (final w in worlds.where((w) => !w.colors)) {
      for (final x in w.words) {
        expect(x.artAsset, startsWith('assets/art/'));
      }
    }
    expect(Word('', 'caballo').syllables, 'ca-ba-llo');
    expect(asciiKey('plátano'), 'platano');
  });
}
