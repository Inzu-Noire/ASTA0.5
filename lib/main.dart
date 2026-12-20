
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AstaApp());
}

class AstaApp extends StatelessWidget {
  const AstaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ASTA',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080B16),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7957FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AstaHome(),
    );
  }
}

class AstaHome extends StatelessWidget {
  const AstaHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.blur_circular,
                size: 110,
                color: Color(0xFF8295FF),
              ),
              const SizedBox(height: 25),
              const Text(
                'ASTA',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 9,
                  color: Color(0xFF9AAEFF),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Advanced Smart Technology Assistant',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 40),
              const Text(
                'At your service, sir.',
                style: TextStyle(
                  fontSize: 18,
                  color: Color(0xFFB9A2FF),
                ),
              ),
              const SizedBox(height: 35),
              const Icon(
                Icons.mic_none,
                size: 38,
                color: Colors.white70,
              ),
              const SizedBox(height: 10),
              const Text(
                'ASTA is standing by',
                style: TextStyle(color: Colors.white54),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
