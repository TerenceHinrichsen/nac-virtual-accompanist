import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

class NacAccompanistApp extends StatelessWidget {
  const NacAccompanistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NAC Virtual Accompanist',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B3A5C), // NAC-inspired navy blue
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
