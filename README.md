![Palabritas con Pío: Pío y Coco en el camino junto a tarjetas de palabras](docs/banner.png)

# Palabritas con Pío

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

Los dibujos salen del juego web para que las dos versiones sean iguales. El banner de este README (`docs/banner.png`) se arma en `tool/banner.html` con esos mismos dibujos; el comando para regenerarlo está al inicio de ese archivo. El icono de la app (Pío en el pasto) sale de `tool/icon/*.svg`; `sh tool/icon/render.sh` lo vuelve a generar en todos los tamaños de iOS y Android, incluido el icono adaptable de Android.

Para regenerar los dibujos:

```bash
node tool/export_art.js ../primeras-palabras/palabritas/index.html
python3 tool/make_sounds.py
```

## Compilar

### Requisitos comunes

- Flutter 3.44 o superior (`flutter --version`).
- Descargar las dependencias una vez:

```bash
flutter pub get
```

`flutter doctor` dice qué falta en tu equipo.

### iOS

Necesitas una Mac con Xcode y CocoaPods. La voz (`flutter_tts`) todavía usa CocoaPods; los demás paquetes usan Swift Package Manager, que ya está activado en `pubspec.yaml`.

1. Instala CocoaPods:

```bash
brew install cocoapods
```

2. CocoaPods necesita la terminal en UTF-8. Si ves un aviso de codificación, agrega esto a tu `~/.zshrc`:

```bash
export LANG=en_US.UTF-8
```

3. Prueba en el simulador:

```bash
open -a Simulator
flutter run
```

Para compilar solo la app del simulador:

```bash
flutter build ios --simulator --debug
```

**En un iPhone real:**

1. Abre `ios/Runner.xcworkspace` en Xcode.
2. En **Runner > Signing & Capabilities**, elige tu equipo (Team). Con una cuenta de Apple gratuita basta para tu propio iPhone.
3. Si Xcode dice que el identificador ya existe, cambia el **Bundle Identifier** (`io.github.martineg.palabritas`) por uno tuyo.
4. Conecta el iPhone, acepta "Confiar en este equipo" y corre `flutter run`. La primera vez, en el iPhone ve a **Ajustes > General > VPN y gestión de dispositivos** y confía en tu certificado de desarrollador.

**Para App Store o TestFlight** necesitas una cuenta de Apple Developer de pago:

```bash
flutter build ipa
```

El archivo queda en `build/ios/ipa/`. Se sube con Xcode (Organizer) o con la app Transporter.

La versión mínima de iOS es 15.0 (en `ios/Podfile` y en el proyecto de Xcode).

### Android

Necesitas el SDK de Android y Java. La forma más simple es instalar Android Studio, que trae los dos.

1. Instala Android Studio y, desde su asistente o con las herramientas de línea de comandos, el SDK: **Android SDK Platform 36**, **Build-Tools 36** y **Platform-Tools**.

```bash
brew install --cask android-studio android-commandlinetools
sdkmanager --sdk_root=$HOME/Library/Android/sdk "platform-tools" "platforms;android-36" "build-tools;36.0.0" "cmdline-tools;latest"
```

2. Acepta las licencias del SDK y dile a Flutter dónde está:

```bash
yes | sdkmanager --sdk_root=$HOME/Library/Android/sdk --licenses
flutter config --android-sdk $HOME/Library/Android/sdk
```

Si `sdkmanager` pide Java, usa el que trae Android Studio:

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
```

3. Crea un emulador (por ejemplo, un Pixel 8 con Android 16) y ábrelo:

```bash
sdkmanager --sdk_root=$HOME/Library/Android/sdk "emulator" "system-images;android-36;google_apis_playstore;arm64-v8a"
avdmanager create avd -n Palabritas_Pixel -k "system-images;android-36;google_apis_playstore;arm64-v8a" -d pixel_8
$HOME/Library/Android/sdk/emulator/emulator -avd Palabritas_Pixel
```

Usa una imagen con Google Play (`google_apis_playstore`), porque trae la voz de Google en español. En Mac con Intel cambia `arm64-v8a` por `x86_64`.

4. Corre la app:

```bash
flutter run
```

La primera compilación tarda varios minutos, porque Gradle descarga sus dependencias.

**Si no se oye a Pío en el emulador:** sube el volumen multimedia con los botones del emulador mientras la app está abierta. El emulador también usa la salida de sonido que tenía tu Mac al abrirse.

**En un teléfono Android real:** activa **Opciones de desarrollador > Depuración por USB**, conéctalo y corre `flutter run`.

**Para compartir o publicar:**

```bash
flutter build apk --release        # APK para instalar directo
flutter build appbundle --release  # .aab para Google Play
```

Quedan en `build/app/outputs/`. Ahora la versión release se firma con la llave de depuración (`signingConfig` en `android/app/build.gradle.kts`). Sirve para probar, pero para Google Play necesitas crear tu propia llave de firma y configurarla ahí. La guía de Flutter es [Build and release an Android app](https://docs.flutter.dev/deployment/android).

### Pruebas

```bash
flutter analyze
flutter test
```

## Permisos

- **iOS:** micrófono, reconocimiento de voz y fotos (en `ios/Runner/Info.plist`).
- **Android:** micrófono e internet (el reconocimiento de voz de Google lo usa), en `android/app/src/main/AndroidManifest.xml`.

Si falta una voz en español en el iPhone: Ajustes > Accesibilidad > Contenido leído > Voces > Español.
