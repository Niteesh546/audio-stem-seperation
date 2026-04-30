import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'presentation/screens/library/library_screen.dart';

class SoundForgeApp extends StatelessWidget {
  const SoundForgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SoundForge',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const LibraryScreen(),
    );
  }
}
