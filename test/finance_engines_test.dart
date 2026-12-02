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
  });
}
