import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'features/dashboard/presentation/screens/home_screen.dart';
import 'features/peep_protection/presentation/providers/peep_state.dart';
import 'features/video_saver/presentation/providers/video_saver_state.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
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
    return MaterialApp(
      title: 'Screen Shield',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        primaryColor: Colors.amber,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121212),
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}