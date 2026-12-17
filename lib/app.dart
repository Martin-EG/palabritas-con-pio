import 'store.dart';
import 'voice.dart';

/// Servicios compartidos de la app.
class App {
  final store = Store();
  late final voice = Voice(store);
  final listener = Listener();
  final sfx = Sfx();

  Future<void> init() async {
    await store.load();
    await Future.wait([voice.init(), sfx.init()]);
  }
}

final app = App();
