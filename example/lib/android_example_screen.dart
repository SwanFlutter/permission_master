// ignore_for_file: use_build_context_synchronously

import 'package:material_ui/material_ui.dart';

import 'test_screen.dart';

/// Android-specific example screen (uses TestScreen)
class AndroidExampleScreen extends StatelessWidget {
  const AndroidExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TestScreen();
  }
}
