import 'package:flutter/material.dart';

import '../screens/settings/settings_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../shared/settings/app_settings.dart';
import '../theme/zanzo_theme.dart';

class ZanzoApp extends StatelessWidget {
  const ZanzoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AppSettingsController.instance.settings,
      builder: (context, settings, _) {
        return MaterialApp(
          title: 'Zanzo',
          theme: ZanzoTheme.light(),
          darkTheme: ZanzoTheme.dark(),
          themeMode: settings.themeMode,
          routes: {
            '/': (context) => const SplashScreen(),
            '/app': (context) => const SettingsScreen(),
          },
          initialRoute: '/',
        );
      },
    );
  }
}
