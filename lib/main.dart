import 'package:flutter/material.dart';

import 'core.dart';
import 'home.dart';

void main() => runApp(const DailyTaskApp());

class DailyTaskApp extends StatelessWidget {
  const DailyTaskApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData.dark(useMaterial3: true);
    return MaterialApp(
      title: 'Daily Task',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: base.colorScheme.copyWith(
          primary: AppColors.primary,
          surface: AppColors.card,
        ),
        textTheme: base.textTheme.apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
        ),
      ),
      home: const HomeShell(),
    );
  }
}
