![Palabritas con Pío: Pío y Coco en el camino junto a tarjetas de palabras](docs/banner.png)

# Palabritas con Pío (Flutter)

App para Android y iOS que enseña las primeras palabras en español a niños pequeños. Es la versión nativa del juego web Palabritas: un mapa de mundos, Pío y Coco presentan cada palabra con un dibujo y sus sílabas, el niño intenta decirla y después juega a encontrar el dibujo correcto.

## Qué tiene

- **Mapa** con 9 mundos que se van abriendo, con hasta 3 estrellas por mundo.
- **Aprender:** escena con paisaje, un globo con el dibujo y la palabra en sílabas ("ma-má"), y la pregunta de Pío: "¿Puedes decir mamá?".
- **Escuchar al niño:** el micrófono reconoce la palabra con una comparación flexible para pronunciación de niño pequeño. Si no oye nada, pregunta una vez más. Un adulto siempre puede tocar **¡Lo dijo!**.
- **Jugar:** "¿Dónde está el perro?" con dos opciones grandes.
- **Menú para papás:** voz y velocidad, micrófono, pantalla sencilla (sin texto), fotos o videos propios por palabra, abrir todos los mundos y empezar de cero.
- Todo se guarda en el dispositivo. No hay cuentas ni servidores.

## Estructura

```
lib/
  main.dart          arranque y tema
  app.dart           servicios compartidos
  data.dart          mundos, palabras, sílabas y geometría del mapa
  store.dart         progreso, ajustes, fotos y videos (shared_preferences + carpeta de la app)
  voice.dart         voz (flutter_tts), micrófono (speech_to_text) y sonidos
  widgets.dart       dibujos, personajes, escena, confeti y botones
  map_screen.dart    mapa
  level_screen.dart  aprender, jugar y final
  parent_sheet.dart  menú para papás
assets/              SVG de palabras, personajes, escena y mapa; sonidos WAV
tool/                scripts que generan los assets
```

## Ilustraciones

Los dibujos salen del juego web para que las dos versiones sean iguales. El banner de este README (`docs/banner.png`) se arma en `tool/banner.html` con esos mismos dibujos; el comando para regenerarlo está al inicio de ese archivo.

Para regenerar los dibujos:

```bash
node tool/export_art.js ../primeras-palabras/palabritas/index.html
python3 tool/make_sounds.py
```

## Ejecutar

Requisitos: Flutter 3.44 o superior. Para iOS: Xcode y CocoaPods. Para Android: Android Studio con el SDK de Android.

```bash
flutter pub get
flutter run
```

## Permisos

- **iOS:** micrófono, reconocimiento de voz y fotos (en `ios/Runner/Info.plist`).
- **Android:** micrófono e internet (el reconocimiento de voz de Google lo usa), en `android/app/src/main/AndroidManifest.xml`.

Si falta una voz en español en el iPhone: Ajustes > Accesibilidad > Contenido leído > Voces > Español.
