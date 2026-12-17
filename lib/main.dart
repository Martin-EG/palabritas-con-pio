import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'data.dart';
import 'map_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await app.init();
  runApp(const PalabritasApp());
}

class PalabritasApp extends StatelessWidget {
  const PalabritasApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: orange, brightness: Brightness.light),
      scaffoldBackgroundColor: const Color(0xFF86CF5A),
    );
    return MaterialApp(
      title: 'Palabritas',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        textTheme: GoogleFonts.baloo2TextTheme(base.textTheme).apply(bodyColor: ink, displayColor: ink),
      ),
      home: const MapScreen(),
    );
  }
}
