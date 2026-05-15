import 'package:flutter/material.dart';

import '../screens/splash/splash_screen.dart';
import '../theme/zanzo_theme.dart';

class ZanzoApp extends StatelessWidget {
  const ZanzoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zanzo',
      theme: ZanzoTheme.light(),
      darkTheme: ZanzoTheme.dark(),
      home: const SplashScreen(),
    );
  }
}
