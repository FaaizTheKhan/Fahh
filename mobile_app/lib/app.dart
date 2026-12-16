import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/models/enums.dart';
import 'core/providers/auth_providers.dart';
import 'core/providers/day_night_providers.dart';
import 'core/theme/fahh_theme.dart';
import 'router.dart';

class FahhApp extends ConsumerWidget {
  const FahhApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(modeProvider);
    final isCaptain = mode == AppMode.captain;
    final isNight = ref.watch(isNightProvider);
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: FahhTheme.consumerLight,
      darkTheme: isCaptain ? FahhTheme.captainDark : FahhTheme.senderNight,
      themeMode: (isCaptain || isNight) ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: FahhMotion.modeSwitch,
      themeAnimationCurve: FahhMotion.modeSwitchCurve,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.35,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
