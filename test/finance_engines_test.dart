import 'dart:convert';
import 'dart:typed_data';
import 'package:axis_finance/core/finance/clt_calculator.dart';
import 'package:axis_finance/core/finance/csv_importer.dart';
import 'package:axis_finance/core/finance/debt_calculator.dart';
import 'package:axis_finance/core/finance/investment_calculator.dart';
import 'package:axis_finance/core/utils/formatters.dart';
import 'package:axis_finance/data/local/app_database.dart';
import 'package:axis_finance/data/models/finance_models.dart';
import 'package:axis_finance/data/seed/demo_seed.dart';
import 'package:axis_finance/data/state/finance_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CltCalculator', () {
    test('calculates progressive INSS, IRRF, VR/VA and Consignado margin', () {
      final result = CltCalculator.calculate(
        grossSalary: 6800.00,
        dependentsCount: 1,
        vrBenefit: 880.00,
        vrDeduction: 44.00,
        vaBenefit: 320.00,
        healthPlanDeduction: 185.00,
        dentalPlanDeduction: 32.00,
        consignadoMonthlyTotal: 618.50,
      );

      expect(result.grossTotal, 6800.00);
      expect(result.inssDiscount, greaterThan(700));
      expect(result.inssDiscount, lessThan(950));
      expect(result.irrfDiscount, greaterThan(400));
      expect(result.fgtsMonthly, closeTo(544.00, 0.01));
      expect(result.vrNetBenefit, closeTo(836.00, 0.01));
      expect(result.consignadoDiscount, 618.50);
      expect(result.consignadoMaxMargin, greaterThan(1500));
      expect(
        result.consignadoAvailableMargin,
        closeTo(result.consignadoMaxMargin - 618.50, 0.01),
      );
      expect(
        result.totalCompensationPackage,
        closeTo(result.netSalary + 880.00 + 320.00, 0.01),
      );
    });

    test('computes 13th salary installments and vacation with abono & 13th advance', () {
      final res13 = CltCalculator.calculate13thSalary(
        grossSalary: 6000.00,
        monthsWorked: 12,
        dependentsCount: 0,
      );
      expect(res13.proportionalGross, closeTo(6000.00, 0.01));
      expect(res13.firstInstallment, closeTo(3000.00, 0.01));
      expect(res13.inssDiscount, greaterThan(600));
      expect(res13.secondInstallment,
          closeTo(6000.00 - 3000.00 - res13.inssDiscount - res13.irrfDiscount, 0.02));
      expect(res13.fgtsTotal, closeTo(480.00, 0.01));

      final vacFull = CltCalculator.calculateVacation(
        grossSalary: 6000.00,
        vacationDays: 30,
        sellTenDays: false,
      );
      expect(vacFull.vacationGross, closeTo(6000.00, 0.01));
      expect(vacFull.constitutionalOneThird, closeTo(2000.00, 0.01));

      final vacSold = CltCalculator.calculateVacation(
        grossSalary: 6000.00,
        vacationDays: 20,
        sellTenDays: true,
        advance13thFirst: true,
      );
      expect(vacSold.vacationDays, 20);
      expect(vacSold.abonoGross, closeTo(2000.00, 0.01));
      expect(vacSold.abonoOneThird, closeTo(666.67, 0.01));
      expect(vacSold.thirteenthAdvance, closeTo(3000.00, 0.01));
      expect(vacSold.totalNet, greaterThan(vacFull.totalNet));
    });

    test('calculates VR percentage, medical lives + copay, and dental lives', () {
      const profile = PayrollProfileModel(
        id: 'p1',
        title: 'CLT',
        grossSalary: 5000.00,
        vrBenefit: 1000.00,
        vrDeductionPercent: 6.5,
        healthPlanUnitValue: 130.00,
        healthPlanLives: 3,
        healthPlanCopay: 75.50,
        dentalPlanUnitValue: 22.00,
        dentalPlanLives: 3,
        updatedAt: '2026-12-01T00:00:00Z',
      );
      expect(profile.effectiveVrDeduction, closeTo(65.00, 0.01));
      expect(profile.effectiveHealthPlanDeduction, closeTo(465.50, 0.01));
      expect(profile.effectiveDentalPlanDeduction, closeTo(66.00, 0.01));
    });
  });

  group('InvestmentCalculator', () {
    test('applies regressive IR and % of CDI accurately', () {
      final ref = DateTime(2026, 12, 1);
      final cdb = InvestmentCalculator.calculate(
        currentBalance: 10000.0,
        monthlyContribution: 500.0,
        cdiAnnualRate: 14.15,
        cdiPercentage: 110.0,
        taxExempt: false,
        startDate: ref.subtract(const Duration(days: 100)),
        referenceDate: ref,
      );
      expect(cdb.irRatePercent, 22.5);
      expect(cdb.annualGrossRate, closeTo(15.565, 0.01));
      expect(cdb.monthlyNetEarnings, greaterThan(80));
      expect(cdb.projected12MonthsTotal, greaterThan(16000));

      final lci = InvestmentCalculator.calculate(
        currentBalance: 10000.0,
        monthlyContribution: 0,
        cdiAnnualRate: 14.15,
        cdiPercentage: 93.0,
        taxExempt: true,
        startDate: ref.subtract(const Duration(days: 30)),
        referenceDate: ref,
      );
      expect(lci.irRatePercent, 0.0);
    });

    test('supports monthly rate mode and 252 business days vs 365 calendar days', () {
      final ref = DateTime(2026, 12, 1);
      final businessDays = InvestmentCalculator.calculate(
        currentBalance: 10000.0,
        monthlyContribution: 0,
        cdiAnnualRate: 14.15,
        cdiPercentage: 100.0,
        rateMode: 'monthly',
        monthlyRatePercent: 1.0,
        countBusinessDaysOnly: true,
        taxExempt: true,
        startDate: ref.subtract(const Duration(days: 30)),
        referenceDate: ref,
      );
      final calendarDays = InvestmentCalculator.calculate(
        currentBalance: 10000.0,
        monthlyContribution: 0,
        cdiAnnualRate: 14.15,
        cdiPercentage: 100.0,
        rateMode: 'monthly',
        monthlyRatePercent: 1.0,
        countBusinessDaysOnly: false,
        taxExempt: true,
        startDate: ref.subtract(const Duration(days: 30)),
        referenceDate: ref,
      );

      expect(businessDays.monthlyGrossRate, closeTo(1.0, 0.001));
      expect(businessDays.monthlyNetEarnings, closeTo(100.0, 0.01));
      expect(businessDays.dailyNetEarnings, greaterThan(calendarDays.dailyNetEarnings));
    });
  });

  group('DebtCalculator', () {
    test('simulates extra amortization savings and Avalanche vs Snowball', () {
      final sim = DebtCalculator.simulateExtraAmortization(
        currentBalance: 14850.00,
        monthlyInterestPercent: 1.59,
        remainingInstallments: 21,
        currentInstallment: 882.40,
        extraPayment: 3000.00,
        system: 'price',
      );
      expect(sim.newBalance, closeTo(11850.00, 0.01));
      expect(sim.monthsSaved, greaterThanOrEqualTo(4));
      expect(sim.interestSaved, greaterThan(500));

      final debts = [
        (id: 'd1', title: 'Cartão', balance: 4000.0, rateMonthly: 9.0, minPayment: 420.0),
        (id: 'd2', title: 'Parcela', balance: 1500.0, rateMonthly: 1.5, minPayment: 150.0),
      ];
      final avalanche = DebtCalculator.simulatePayoffStrategy(
        debts: debts,
        extraMonthlyBudget: 400,
        avalanche: true,
      );
      final snowball = DebtCalculator.simulatePayoffStrategy(
        debts: debts,
        extraMonthlyBudget: 400,
        avalanche: false,
      );
      expect(avalanche.totalInterestPaid, lessThanOrEqualTo(snowball.totalInterestPaid));
    });
  });

  group('CsvImporter & Formatters', () {
    test('parses Brazilian CSV with semicolons, dates, and duplicates', () {
      const sample = '''Data;Descrição;Valor
02/12/2026;IFOOD *Almoço;-48,90
01/12/2026;SUPERMERCADO EXTRA;-312,45
30/11/2026;PIX RECEBIDO FREELA;1.250,00
''';
      final preview = CsvImporter.parseRawText(sample);
      expect(preview.delimiter, ';');
      expect(preview.rawRows.length, 3);

      final cats = DemoSeedData.defaultCategories();
      final subs = DemoSeedData.defaultSubcategories();
      final candidates = CsvImporter.buildCandidates(
        preview: preview,
        dateColumn: preview.dateColumn,
        descriptionColumn: preview.descriptionColumn,
        amountColumn: preview.amountColumn,
        negativeIsExpense: true,
        treatAllAsExpense: false,
        categories: cats,
        subcategories: subs,
        existingHashes: {},
      );

      expect(candidates.length, 3);
      expect(candidates[0].type, TransactionType.expense);
      expect(candidates[0].amount, closeTo(48.90, 0.01));
      expect(candidates[0].suggestedCategoryId, 'cat_alimentacao');
      expect(candidates[2].type, TransactionType.income);
      expect(candidates[2].amount, closeTo(1250.00, 0.01));
      expect(AxisFormat.parseMoney('R\$ 1.234,56'), closeTo(1234.56, 0.001));
      expect(AxisFormat.parseMoney('−R\$ 35,73'), closeTo(-35.73, 0.001));
      expect(AxisFormat.parseMoney('−R\$\u00A035,73'), closeTo(-35.73, 0.001));
      expect(AxisFormat.parseMoney('+R\$ 1.430,15'), closeTo(1430.15, 0.001));
    });

    test('parses PicPay extrato with Unicode minus (débito), plus (crédito), empty origem/destino, and hora dedup', () {
      const picpaySample = '''data,hora,tipo,"origem / destino",valor,"forma de pagamento"
2026-12-02,17:37,"Pagamento realizado","ITAPEVA XI MULTICARTEIRA FUNDO DE INVEST","−R\$ 35,73","Com cartão"
2026-12-01,13:13,"Compra realizada","Eucompraria Sorocaba Bra","−R\$ 2,98","Com saldo"
2026-12-01,09:14,"Compra realizada","Eucompraria Sorocaba Bra","−R\$ 2,98","Com saldo"
2026-11-30,21:40,"Dinheiro resgatado","Do cofrinho Cofrinho do Cartão","+R\$ 300,00",
2026-11-30,19:59,"Pix recebido","Nathalia Dos Santos Groppo","+R\$ 20,00",
2026-11-30,18:34,"Compra realizada","Delta Supermercados Tatui Bra","−R\$ 17,97","Com saldo"
2026-11-30,07:50,"TED recebido",,"+R\$ 1.430,15",
''';
      final decoded = CsvImporter.decodeBytes(
        Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(picpaySample)]),
      );
      final preview = CsvImporter.parseRawText(decoded);
      expect(preview.detectedPreset, 'PicPay Extrato');
      expect(preview.dateColumn, 0);
      expect(preview.descriptionColumn, 3);
      expect(preview.amountColumn, 4);
      expect(preview.typeColumn, 2);
      expect(preview.timeColumn, 1);
      expect(preview.paymentMethodColumn, 5);

      final cats = DemoSeedData.defaultCategories();
      final subs = DemoSeedData.defaultSubcategories();
      final candidates = CsvImporter.buildCandidates(
        preview: preview,
        dateColumn: preview.dateColumn,
        descriptionColumn: preview.descriptionColumn,
        amountColumn: preview.amountColumn,
        negativeIsExpense: true,
        treatAllAsExpense: false,
        categories: cats,
        subcategories: subs,
        existingHashes: {},
      );

      expect(candidates.length, 7);

      // Negativo (U+2212 −) => débito/despesa, cartão
      expect(candidates[0].type, TransactionType.expense);
      expect(candidates[0].amount, closeTo(35.73, 0.01));
      expect(candidates[0].suggestedPaymentMethod, 'credit');

      // Duas compras iguais no mesmo dia em horários diferentes têm hashes distintos
      expect(candidates[1].type, TransactionType.expense);
      expect(candidates[2].type, TransactionType.expense);
      expect(candidates[1].externalHash, isNot(equals(candidates[2].externalHash)));
      expect(candidates[1].suggestedPaymentMethod, 'debit');

      // Positivos (+) => crédito/receita
      expect(candidates[3].type, TransactionType.income);
      expect(candidates[3].amount, closeTo(300.00, 0.01));
      expect(candidates[4].type, TransactionType.income);
      expect(candidates[4].amount, closeTo(20.00, 0.01));
      expect(candidates[4].suggestedPaymentMethod, 'pix');

      // Supermercado => alimentação
      expect(candidates[5].type, TransactionType.expense);
      expect(candidates[5].suggestedCategoryId, 'cat_alimentacao');

      // TED recebido com "origem / destino" vazia usa "tipo" como descrição e entra como receita (crédito)
      expect(candidates[6].type, TransactionType.income);
      expect(candidates[6].amount, closeTo(1430.15, 0.01));
      expect(candidates[6].description, 'TED recebido');
      expect(candidates[6].suggestedPaymentMethod, 'debit');
    });
  });

  group('AppDatabase & FinanceController', () {
    test('generates installments, resets to blank keeping defaults, and exports JSON', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final db = AppDatabase(customPath: inMemoryDatabasePath);
      final controller = FinanceController(database: db);
      await controller.initialize();

      expect(controller.isDemoMode, isTrue);
      expect(controller.categories, isNotEmpty);
      expect(controller.transactions, isNotEmpty);

      await controller.resetToBlankWithDefaults();
      expect(controller.isDemoMode, isFalse);
      expect(controller.transactions, isEmpty);
      expect(controller.categories, isNotEmpty);

      await controller.addTransactionsFromForm(
        description: 'Monitor Dell',
        amount: 250.00,
        type: TransactionType.expense,
        purchaseDate: DateTime(2026, 12, 1),
        firstDueDate: DateTime(2026, 12, 10),
        isPaid: false,
        categoryId: 'cat_compras',
        subcategoryId: 'sub_eletronicos',
        paymentMethod: 'credit',
        installments: 6,
        isRecurring: false,
      );

      expect(controller.transactions.length, 6);
      expect(controller.installmentGroups.length, 1);
      expect(controller.installmentGroups.first.totalCount, 6);
      expect(controller.installmentGroups.first.remainingAmount, closeTo(1500.0, 0.01));

      final backup = await controller.exportBackupJson();
      expect(backup.contains('Monitor Dell'), isTrue);
      await db.close();
    });

    test('manages custom categories/subcategories and local PIN lock', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final db = AppDatabase(customPath: inMemoryDatabasePath);
      final controller = FinanceController(database: db);
      await controller.initialize();

      // Category & subcategory CRUD
      const customCat = CategoryModel(
        id: 'cat_pets_test',
        name: 'Pets',
        iconKey: 'heart',
        colorHex: '#10B981',
        type: TransactionType.expense,
        updatedAt: '2026-12-01T00:00:00Z',
      );
      await controller.saveCategory(customCat);
      expect(controller.categories.any((c) => c.id == 'cat_pets_test'), isTrue);

      const customSub = SubcategoryModel(
        id: 'sub_racao_test',
        categoryId: 'cat_pets_test',
        name: 'Ração',
        iconKey: 'tag',
        updatedAt: '2026-12-01T00:00:00Z',
      );
      await controller.saveSubcategory(customSub);
      expect(controller.subcategories.any((s) => s.id == 'sub_racao_test'), isTrue);

      await controller.deleteSubcategory('sub_racao_test');
      expect(controller.subcategories.any((s) => s.id == 'sub_racao_test'), isFalse);

      await controller.deleteCategory('cat_pets_test');
      expect(controller.categories.any((c) => c.id == 'cat_pets_test'), isFalse);

      // Local PIN lock lifecycle
      expect(controller.hasAppPin, isFalse);
      expect(controller.isLocked, isFalse);

      await controller.setAppPin('4829');
      expect(controller.hasAppPin, isTrue);

      controller.lockApp();
      expect(controller.isLocked, isTrue);
      expect(controller.unlockWithPin('0000'), isFalse);
      expect(controller.isLocked, isTrue);
      expect(controller.unlockWithPin('4829'), isTrue);
      expect(controller.isLocked, isFalse);

      await controller.setAppPin(null);
      expect(controller.hasAppPin, isFalse);

      await db.close();
    });

    test('preserves sync tombstones on reset and computes telemetry metrics', () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final db = AppDatabase(customPath: inMemoryDatabasePath);
      final controller = FinanceController(database: db);
      await controller.initialize();

      // Demo seed is populated: verify new telemetry metrics
      expect(controller.monthFixedVsVariable.fixed, greaterThanOrEqualTo(0));
      expect(controller.monthExpensesByWeekday.length, 7);
      expect(controller.monthProjectedExpenses, greaterThan(0));
      expect(controller.topSubcategoryDrains, isNotEmpty);
      expect(controller.financialHealthSummary.score, inInclusiveRange(0, 100));
      expect(controller.financialHealthSummary.status, isNotEmpty);

      final initialRawTxCount = (await db.readAllRaw('axis_transactions')).length;
      expect(initialRawTxCount, greaterThan(0));

      await controller.resetToBlankWithDefaults();
      expect(controller.transactions, isEmpty);

      // Tombstones remain with deleted_at set so Supabase sync deletes cloud copies
      final afterRaw = await db.readAllRaw('axis_transactions');
      expect(afterRaw.length, initialRawTxCount);
      expect(afterRaw.every((row) => row['deleted_at'] != null), isTrue);

      await db.close();
    });
  });
}
