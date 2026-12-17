import 'dart:math';

import 'package:flutter/material.dart';

/// Una palabra del juego.
class Word {
  const Word(this.article, this.text, {this.color, this.question});

  /// Artículo ("el", "la", "los") o vacío.
  final String article;
  final String text;

  /// Solo en el mundo de colores.
  final Color? color;

  /// Pregunta propia del juego ("¿Quién dice hola?").
  final String? question;

  String get full => article.isEmpty ? text : '$article $text';
  String get artAsset => 'assets/art/${asciiKey(text)}.svg';
  String get syllables => syllableMap[text] ?? text;
}

class World {
  const World(this.name, this.color, this.icon, this.words, {this.colors = false});
  final String name;
  final Color color;

  /// Palabra cuyo dibujo se usa en el mapa ('' = círculos de colores).
  final String icon;
  final List<Word> words;
  final bool colors;
}

String asciiKey(String s) {
  const from = 'áéíóúüñÁÉÍÓÚÜÑ';
  const to = 'aeiouunAEIOUUN';
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i] : c);
  }
  return b.toString();
}

const worlds = <World>[
  World('Mis primeras palabras', Color(0xFFFF9EC0), 'bebé', [
    Word('', 'mamá'),
    Word('', 'papá'),
    Word('', 'hola', question: '¿Quién dice hola?'),
    Word('', 'agua', question: '¿Dónde está el agua?'),
    Word('', 'más', question: '¿Cuál es más?'),
    Word('', 'bebé', question: '¿Dónde está el bebé?'),
    Word('', 'adiós', question: '¿Quién dice adiós?'),
  ]),
  World('La granja', Color(0xFFF7A15B), 'vaca', [
    Word('el', 'perro'), Word('el', 'gato'), Word('la', 'vaca'),
    Word('el', 'pato'), Word('el', 'cerdo'), Word('el', 'caballo'),
  ]),
  World('La comida', Color(0xFFFF6F91), 'manzana', [
    Word('la', 'manzana'), Word('el', 'plátano'), Word('la', 'leche'),
    Word('el', 'pan'), Word('el', 'jugo'), Word('la', 'galleta'),
  ]),
  World('Mi casa', Color(0xFF8B7CF6), 'casa', [
    Word('la', 'cama'), Word('la', 'silla'), Word('la', 'puerta'),
    Word('el', 'zapato'), Word('la', 'pelota'), Word('el', 'libro'),
  ]),
  World('Mi cuerpo', Color(0xFFFFB43D), 'nariz', [
    Word('los', 'ojos'), Word('la', 'nariz'), Word('la', 'boca'),
    Word('la', 'mano'), Word('el', 'pie'), Word('la', 'oreja'),
  ]),
  World('¡A pasear!', Color(0xFF3FB6E8), 'carro', [
    Word('el', 'carro'), Word('el', 'autobús'), Word('el', 'tren'),
    Word('el', 'avión'), Word('el', 'barco'), Word('la', 'bici'),
  ]),
  World('El cielo y el jardín', Color(0xFF5FAE3E), 'árbol', [
    Word('el', 'sol'), Word('la', 'luna'), Word('la', 'estrella'),
    Word('la', 'flor'), Word('el', 'árbol'), Word('la', 'lluvia'),
  ]),
  World('Animales salvajes', Color(0xFFE0794A), 'león', [
    Word('el', 'león'), Word('el', 'elefante'), Word('el', 'mono'),
    Word('la', 'jirafa'), Word('el', 'oso'), Word('el', 'pez'),
  ]),
  World('Colores', Color(0xFFE84D6B), '', colors: true, [
    Word('', 'rojo', color: Color(0xFFEE3B3B)),
    Word('', 'azul', color: Color(0xFF2F7BEA)),
    Word('', 'amarillo', color: Color(0xFFFFD02B)),
    Word('', 'verde', color: Color(0xFF3FBF55)),
    Word('', 'naranja', color: Color(0xFFFF8A1F)),
    Word('', 'morado', color: Color(0xFF9B5DE5)),
  ]),
];

/// "el perro" o, en colores, "el rojo".
String askName(World w, Word x) => w.colors ? 'el ${x.text}' : x.full;
String questionFor(World w, Word x) => x.question ?? '¿Dónde está ${askName(w, x)}?';

const syllableMap = {
  'mamá': 'ma-má', 'papá': 'pa-pá', 'hola': 'ho-la', 'agua': 'a-gua', 'bebé': 'be-bé',
  'adiós': 'a-diós', 'perro': 'pe-rro', 'gato': 'ga-to', 'vaca': 'va-ca', 'pato': 'pa-to',
  'cerdo': 'cer-do', 'caballo': 'ca-ba-llo', 'manzana': 'man-za-na', 'plátano': 'plá-ta-no',
  'leche': 'le-che', 'jugo': 'ju-go', 'galleta': 'ga-lle-ta', 'cama': 'ca-ma', 'silla': 'si-lla',
  'puerta': 'puer-ta', 'zapato': 'za-pa-to', 'pelota': 'pe-lo-ta', 'libro': 'li-bro',
  'ojos': 'o-jos', 'nariz': 'na-riz', 'boca': 'bo-ca', 'mano': 'ma-no', 'oreja': 'o-re-ja',
  'carro': 'ca-rro', 'autobús': 'au-to-bús', 'avión': 'a-vión', 'barco': 'bar-co', 'bici': 'bi-ci',
  'luna': 'lu-na', 'estrella': 'es-tre-lla', 'árbol': 'ár-bol', 'lluvia': 'llu-via', 'león': 'le-ón',
  'elefante': 'e-le-fan-te', 'mono': 'mo-no', 'jirafa': 'ji-ra-fa', 'oso': 'o-so', 'rojo': 'ro-jo',
  'azul': 'a-zul', 'amarillo': 'a-ma-ri-llo', 'verde': 'ver-de', 'naranja': 'na-ran-ja',
  'morado': 'mo-ra-do',
};

/// Geometría del mapa (igual que el fondo exportado en assets/map/map_bg.svg).
const mapWidth = 400.0;
const mapStep = 190.0;
final mapHeight = worlds.length * mapStep + 260;
Offset mapPoint(int i) => Offset(
      const [110.0, 290.0, 120.0, 280.0, 110.0, 290.0, 130.0, 270.0][i % 8],
      mapHeight - 150 - i * mapStep,
    );

final rng = Random();
T pick<T>(List<T> a) => a[rng.nextInt(a.length)];

const ink = Color(0xFF2B2340);
const orange = Color(0xFFFF8A3D);
const cream = Color(0xFFFFFDF7);
const green = Color(0xFF43B85C);
