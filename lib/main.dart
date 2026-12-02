import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'core/theme/app_theme.dart';
import 'data/state/finance_controller.dart';
import 'ui/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  final controller = FinanceController();
  controller.initialize();
  runApp(AxisFinanceApp(controller: controller));
}

class AxisFinanceApp extends StatelessWidget {
  final FinanceController controller;

  const AxisFinanceApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Áxis Finance — Cérebro Financeiro',
      debugShowCheckedModeBanner: false,
      theme: AxisTheme.buildDarkTheme(),
      darkTheme: AxisTheme.buildDarkTheme(),
      themeMode: ThemeMode.dark,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [
        Locale('pt', 'BR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AppShell(controller: controller),
    );
  }
}
