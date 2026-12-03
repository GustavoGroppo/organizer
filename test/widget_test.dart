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
    expect(find.text('SALDO DO MÊS'), findsOneWidget);

    for (final tabLabel in [
      'Lançamentos',
      'Orçamentos',
      'Folha CLT',
      'Investimentos',
      'Dívidas',
      'Consultor IA',
      'Configurações',
      'Manual de Uso',
    ]) {
      await tester.tap(find.text(tabLabel).first);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
    }

    expect(find.text('Manual de Uso — Áxis Finance'), findsOneWidget);

    // Tablet viewport (780x900)
    await tester.tap(find.text('Visão Geral').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    tester.view.physicalSize = const Size(780, 900);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('SALDO DO MÊS'), findsOneWidget);

    // Mobile viewport (360x844 — largura mínima de celular) testando abas + Modais
    tester.view.physicalSize = const Size(360, 844);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));

    // Testa Gastos + modais CSV e Categorias no 360px
    await tester.tap(find.text('Gastos').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    await tester.tap(find.text('CSV').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Importar Extrato / Fatura CSV'), findsOneWidget);
    await tester.tap(find.text('Testar CSV de Exemplo'));
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    await tester.tap(find.text('Categorias').first);
    await tester.pumpAndSettle(const Duration(milliseconds: 200));
    expect(find.text('Categorias & Subcategorias'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle(const Duration(milliseconds: 150));

    for (final mobileNav in ['Orçamento', 'Dívidas']) {
      await tester.tap(find.text(mobileNav).last);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
    }

    // Abre menu "Mais" no mobile 360px e entra em CLT, Investimentos, IA, Manual e Config
    for (final moreDest in [
      'Folha CLT, 13º & Férias',
      'Investimentos & Caixinhas',
      'Consultor IA Financeiro',
      'Manual de Uso Completo',
      'Configurações, Limpeza & Nuvem',
    ]) {
      await tester.tap(find.text('Mais').last);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
      await tester.tap(find.text(moreDest).first);
      await tester.pumpAndSettle(const Duration(milliseconds: 150));
    }

    // Abre o modal de Novo Lançamento (+) pelo FAB no Mobile 360px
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
