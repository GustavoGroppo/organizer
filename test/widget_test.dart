import 'package:axis_finance/data/local/app_database.dart';
import 'package:axis_finance/data/state/finance_controller.dart';
import 'package:axis_finance/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'AxisFinanceApp renders all modules and modals cleanly on Desktop and Mobile',
      (WidgetTester tester) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    late AppDatabase db;
    late FinanceController controller;

    await tester.runAsync(() async {
      db = AppDatabase(customPath: inMemoryDatabasePath);
      controller = FinanceController(database: db);
      await controller.initialize();
    });

    expect(controller.isLoading, isFalse);

    // Desktop viewport (PC Trabalho / PC Casa) com DPR 1.0
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(AxisFinanceApp(controller: controller));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    expect(find.text('Áxis Finance'), findsOneWidget);
    expect(find.text('Saldo Líquido do Mês'), findsOneWidget);

    for (final tabLabel in [
      'Lançamentos & Parcelas',
      'Orçamentos',
      'Salário CLT & Folha',
      'Investimentos CDI',
      'Dívidas & Consignado',
      'Cérebro IA',
      'Sincronização & Config',
    ]) {
      await tester.tap(find.text(tabLabel).first);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
    }

    // Mobile Android viewport (390x844) testando TODAS as abas + Modais
    await tester.tap(find.text('Visão Geral').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    for (final mobileNav in ['Gastos', 'Orçamento', 'Dívidas']) {
      await tester.tap(find.text(mobileNav).last);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
    }

    // Abre menu "Mais" no mobile e entra em Salário CLT, Caixinhas CDI, IA e Config
    for (final moreDest in [
      'Salário Bruto CLT, INSS, VR & Convênios',
      'Investimentos & Caixinhas (% CDI)',
      'Cérebro IA (DeepSeek / Gemini / OpenRouter)',
      'Sincronização em Nuvem & Backup',
    ]) {
      await tester.tap(find.text('Mais').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      await tester.tap(find.text(moreDest).first);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
    }

    // Abre o modal de Novo Lançamento (+) pelo FAB no Mobile
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Novo Lançamento'), findsOneWidget);

    // Fecha modal
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    await tester.runAsync(() async {
      await db.close();
    });
  });
}
