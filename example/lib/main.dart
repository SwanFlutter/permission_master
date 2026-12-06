import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_master_example/android_example_screen.dart';
import 'package:permission_master_example/test_screen.dart';
import 'package:permission_master_example/web_example_screen.dart';
import 'package:permission_master_example/windows_example_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Permission Master Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: kIsWeb
          ? const WebExampleScreen()
          : switch (defaultTargetPlatform) {
              TargetPlatform.android => const AndroidExampleScreen(),
              TargetPlatform.windows => const WindowsExampleScreen(),
              _ => const TestScreen(),
            },
    );
  }
}
