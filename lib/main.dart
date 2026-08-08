import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_state.dart';
import 'features/dashboard/presentation/screens/home_screen.dart';
import 'features/peep_protection/presentation/providers/peep_state.dart';
import 'features/video_saver/presentation/providers/video_saver_state.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeState()),
        ChangeNotifierProvider(create: (_) => PeepState()),
        ChangeNotifierProvider(create: (_) => VideoSaverState()),
      ],
      child: const ScreenShieldApp(),
    ),
  );
}

class ScreenShieldApp extends StatelessWidget {
  const ScreenShieldApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeState>().themeMode;
    return MaterialApp(
      title: 'Screen Shield',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const HomeScreen(),
    );
  }
}