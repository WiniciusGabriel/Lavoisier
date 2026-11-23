import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'economia_state.dart';
import 'screens/history_screen.dart';
import 'screens/home_patient_screen.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => EconomiaState(),
      child: const LavoisierApp(),
    ),
  );
}

class LavoisierApp extends StatelessWidget {
  const LavoisierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lavoisier Nutrição',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/home': (context) => const HomePatientScreen(),
        '/history': (context) => const HistoryScreen(),
      },
    );
  }
}