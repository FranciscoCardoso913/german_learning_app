import 'package:flutter/material.dart';

import 'data/app_database.dart';
import 'screens/home_screen.dart';

class GermanLearningApp extends StatelessWidget {
  const GermanLearningApp({super.key, required this.database});

  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF1F5E5B);

    return MaterialApp(
      title: 'German Learning',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: HomeScreen(database: database),
    );
  }
}
