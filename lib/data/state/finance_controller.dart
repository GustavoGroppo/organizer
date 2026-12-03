import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../core/finance/clt_calculator.dart';
import '../../core/finance/csv_importer.dart';
import '../../core/finance/investment_calculator.dart';
import '../../core/utils/formatters.dart';
import '../local/app_database.dart';
import '../models/finance_models.dart';
import '../services/ai_service.dart';
import '../services/bcb_rate_service.dart';
import '../services/supabase_sync_service.dart';

class InstallmentGroupSummary {
  final String groupId;
  final String title;
  final String categoryId;
  final String? subcategoryId;
  final int paidCount;
  final int totalCount;
  final double installmentAmount;
  final double totalAmount;
  final double remainingAmount;
  final String? nextDueDate;
  final List<TransactionModel> items;

  const InstallmentGroupSummary({
    required this.groupId,
    required this.title,
    required this.categoryId,
    this.subcategoryId,
    required this.paidCount,
    required this.totalCount,
    required this.installmentAmount,
    required this.totalAmount,
    required this.remainingAmount,
    this.nextDueDate,
    required this.items,
  });
}

class MonthlyCashflowPoint {
  final String monthKey;
  final String label;
  final double income;
  final double expense;

  const MonthlyCashflowPoint({
    required this.monthKey,
    required this.label,
    required this.income,
    required this.expense,
  });
}

class FutureCommitmentPoint {
  final String monthKey;
  final String label;
  final double installments;
  final double financing;
  final double consignado;
  final double agreements;

  double get total => installments + financing + consignado + agreements;

  const FutureCommitmentPoint({
    required this.monthKey,
    required this.label,
    required this.installments,
    required this.financing,
    required this.consignado,
    required this.agreements,
  });
}

class FinanceController extends ChangeNotifier {
  final AppDatabase db;
  static const _uuid = Uuid();

  FinanceController({AppDatabase? database}) : db = database ?? AppDatabase();

  bool isLoading = true;
  bool isDemoMode = false;
  bool isSyncing = false;
  bool isAiBusy = false;
  bool isLocked = false;
  String _pinHash = '';
  String? syncError;
  String? lastSyncStatus;

  bool get hasAppPin => _pinHash.isNotEmpty;

  DateTime selectedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  List<CategoryModel> categories = [];
  List<SubcategoryModel> subcategories = [];
  List<AccountModel> accounts = [];
  List<TransactionModel> transactions = [];
  List<BudgetModel> budgets = [];
  PayrollProfileModel? payroll;
  List<InvestmentModel> investments = [];
  List<DebtModel> debts = [];
  AppPreferencesModel preferences = AppPreferencesModel(
    updatedAt: DateTime.now().toUtc().toIso8601String(),
  );

  AiConfigModel aiConfig = const AiConfigModel();
  SupabaseConfigModel supabaseConfig = const SupabaseConfigModel();
  final List<ChatMessageModel> chatMessages = [];

  Timer? _autoSyncTimer;

  String get selectedMonthKey => AxisFormat.monthKey(selectedMonth);

  Future<void> initialize() async {
    isLoading = true;
    notifyListeners();
    await _loadLocalPreferences();
    isLocked = _pinHash.isNotEmpty;
    await reloadFromDb();
    isLoading = false;
    notifyListeners();

    if (supabaseConfig.isAuthenticated) {
      unawaited(syncNow(silent: true));
    }
  }

  Future<void> _loadLocalPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _pinHash = prefs.getString('axis_pin_hash') ?? '';
      final providerName = prefs.getString('ai_provider') ?? 'deepseek';
      final provider = AiProviderType.values.firstWhere(
        (e) => e.name == providerName,
        orElse: () => AiProviderType.deepseek,
      );
      aiConfig = AiConfigModel(
        provider: provider,
        apiKey: prefs.getString('ai_api_key_${provider.name}') ??
            prefs.getString('ai_api_key') ??
            '',
        model: prefs.getString('ai_model_${provider.name}') ??
            AiConfigModel.defaultModelFor(provider),
        customBaseUrl: prefs.getString('ai_custom_url') ?? '',
        maskInstitutionNames: prefs.getBool('ai_mask_institutions') ?? false,
      );

      supabaseConfig = SupabaseConfigModel(
        url: prefs.getString('sb_url') ?? '',
        anonKey: prefs.getString('sb_anon_key') ?? '',
        email: prefs.getString('sb_email') ?? '',
        userId: prefs.getString('sb_user_id') ?? '',
        accessToken: prefs.getString('sb_access_token') ?? '',
        refreshToken: prefs.getString('sb_refresh_token') ?? '',
        lastSyncedAt: prefs.getString('sb_last_synced'),
      );
    } catch (_) {
      // Em ambiente de teste sem SharedPreferences mockado, mantém defaults
    }
  }

  Future<void> reloadFromDb() async {
    categories = await db.getCategories();
    subcategories = await db.getSubcategories();
    accounts = await db.getAccounts();
    transactions = await db.getTransactions();
    budgets = await db.getBudgets();
    payroll = await db.getPayrollProfile();
    investments = await db.getInvestments();
    debts = await db.getDebts();
    preferences = await db.getPreferences();
    isDemoMode = await db.isDemoMode();
    notifyListeners();
  }

  void setMonth(DateTime month) {
    selectedMonth = DateTime(month.year, month.month, 1);
    notifyListeners();
  }

  void previousMonth() {
    setMonth(DateTime(selectedMonth.year, selectedMonth.month - 1, 1));
  }

  void nextMonth() {
    setMonth(DateTime(selectedMonth.year, selectedMonth.month + 1, 1));
  }

  // ==================== AGGREGATIONS & METRICS ====================

  CategoryModel? categoryById(String? id) {
    if (id == null) return null;
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  SubcategoryModel? subcategoryById(String? id) {
    if (id == null) return null;
    for (final s in subcategories) {
      if (s.id == id) return s;
    }
    return null;
  }

  AccountModel? accountById(String? id) {
    if (id == null) return null;
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<SubcategoryModel> subcategoriesFor(String categoryId) {
    return subcategories.where((s) => s.categoryId == categoryId).toList();
  }

  List<TransactionModel> get monthTransactions {
    final key = selectedMonthKey;
    return transactions.where((t) => t.monthKey == key).toList();
  }

  double get monthIncome => monthTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (s, t) => s + t.amount);

  double get monthExpenses => monthTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (s, t) => s + t.amount);

  double get monthExpensesPaid => monthTransactions
      .where((t) => t.type == TransactionType.expense && t.isPaid)
      .fold(0.0, (s, t) => s + t.amount);

  double get monthExpensesPending => monthTransactions
      .where((t) => t.type == TransactionType.expense && !t.isPaid)
      .fold(0.0, (s, t) => s + t.amount);

  double get monthNetBalance => monthIncome - monthExpenses;

  double get monthTotalBudget => monthBudgets
      .where((b) => b.subcategoryId == null)
      .fold(0.0, (s, b) => s + b.limitAmount);

  List<BudgetModel> get monthBudgets {
    final key = selectedMonthKey;
    return budgets.where((b) => b.monthKey == key).toList();
  }

  Map<String, double> get monthExpensesByCategory {
    final map = <String, double>{};
    for (final t in monthTransactions) {
      if (t.type == TransactionType.expense) {
        map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
      }
    }
    return map;
  }

  Map<String, double> monthExpensesBySubcategory(String categoryId) {
    final map = <String, double>{};
    for (final t in monthTransactions) {
      if (t.type == TransactionType.expense && t.categoryId == categoryId) {
        final key = t.subcategoryId ?? '_sem_sub';
        map[key] = (map[key] ?? 0) + t.amount;
      }
    }
    return map;
  }

  List<TransactionModel> get upcomingDueExpenses {
    final list = transactions
        .where((t) => t.type == TransactionType.expense && !t.isPaid)
        .toList();
    list.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return list;
  }

  double get nextMonthInstallmentsTotal {
    final next = DateTime(selectedMonth.year, selectedMonth.month + 1, 1);
    final nextKey = AxisFormat.monthKey(next);
    return transactions
        .where((t) =>
            t.type == TransactionType.expense &&
            t.isInstallment &&
            t.monthKey == nextKey)
        .fold(0.0, (s, t) => s + t.amount);
  }

  List<MonthlyCashflowPoint> cashflowSeries({int months = 6}) {
    final points = <MonthlyCashflowPoint>[];
    for (int i = months - 1; i >= 0; i--) {
      final dt = DateTime(selectedMonth.year, selectedMonth.month - i, 1);
      final key = AxisFormat.monthKey(dt);
      double inc = 0;
      double exp = 0;
      for (final t in transactions) {
        if (t.monthKey == key) {
          if (t.type == TransactionType.income) {
            inc += t.amount;
          } else {
            exp += t.amount;
          }
        }
      }
      points.add(MonthlyCashflowPoint(
        monthKey: key,
        label: AxisFormat.monthShort(dt),
        income: inc,
        expense: exp,
      ));
    }
    return points;
  }

  /// Série acumulada dia 1..último dia do mês para gráfico de ritmo de gastos vs orçamento
  List<({int day, double cumulativeSpent, double idealPace})>
      dailyBurnDownSeries() {
    final daysInMonth =
        DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final budgetTarget = monthTotalBudget > 0 ? monthTotalBudget : monthIncome;
    final dailyIdeal = budgetTarget > 0 ? budgetTarget / daysInMonth : 0.0;

    final byDay = <int, double>{};
    for (final t in monthTransactions) {
      if (t.type == TransactionType.expense) {
        final dt = DateTime.tryParse(t.dueDate);
        if (dt != null) {
          byDay[dt.day] = (byDay[dt.day] ?? 0) + t.amount;
        }
      }
    }

    double running = 0;
    final list = <({int day, double cumulativeSpent, double idealPace})>[];
    for (int d = 1; d <= daysInMonth; d++) {
      running += byDay[d] ?? 0;
      list.add((
        day: d,
        cumulativeSpent: running,
        idealPace: dailyIdeal * d,
      ));
    }
    return list;
  }

  double get monthSavingsRate => monthIncome > 0
      ? ((monthIncome - monthExpenses) / monthIncome) * 100.0
      : 0.0;

  /// Projeção inteligente de fechamento de despesas no mês atual
  double get monthProjectedExpenses {
    final now = DateTime.now();
    final isCurrentMonth =
        selectedMonth.year == now.year && selectedMonth.month == now.month;
    if (!isCurrentMonth) return monthExpenses;

    final daysInMonth =
        DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final elapsedDays = now.day.clamp(1, daysInMonth);
    final remainingDays = daysInMonth - elapsedDays;

    double realizedOrScheduledFixed = 0;
    double variableSoFar = 0;
    double futureScheduled = 0;

    for (final t in monthTransactions) {
      if (t.type != TransactionType.expense) continue;
      final dt = DateTime.tryParse(t.dueDate);
      final day = dt?.day ?? elapsedDays;
      if (day <= elapsedDays || t.isPaid) {
        if (t.isRecurring || t.isInstallment) {
          realizedOrScheduledFixed += t.amount;
        } else {
          variableSoFar += t.amount;
        }
      } else {
        futureScheduled += t.amount;
      }
    }

    final dailyVariablePace = variableSoFar / elapsedDays;
    return realizedOrScheduledFixed +
        variableSoFar +
        futureScheduled +
        (dailyVariablePace * remainingDays);
  }

  /// Fixo/Parcelado vs Variável no mês
  ({double fixed, double variable}) get monthFixedVsVariable {
    double fixed = 0;
    double variable = 0;
    for (final t in monthTransactions) {
      if (t.type != TransactionType.expense) continue;
      if (t.isRecurring || t.isInstallment) {
        fixed += t.amount;
      } else {
        variable += t.amount;
      }
    }
    return (fixed: fixed, variable: variable);
  }

  /// Meios de pagamento no mês (credit, pix, debit, cash)
  Map<String, double> get monthExpensesByPaymentMethod {
    final map = <String, double>{};
    for (final t in monthTransactions) {
      if (t.type == TransactionType.expense) {
        final key = t.paymentMethod;
        map[key] = (map[key] ?? 0) + t.amount;
      }
    }
    return map;
  }

  /// Gastos agrupados por dia da semana (1=Seg .. 7=Dom)
  List<({int weekday, String label, double amount})>
      get monthExpensesByWeekday {
    const labels = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];
    final totals = List<double>.filled(7, 0.0);
    for (final t in monthTransactions) {
      if (t.type != TransactionType.expense) continue;
      final dt = DateTime.tryParse(t.dueDate) ?? DateTime.tryParse(t.date);
      if (dt != null) {
        totals[dt.weekday - 1] += t.amount;
      }
    }
    return List.generate(
      7,
      (i) => (weekday: i + 1, label: labels[i], amount: totals[i]),
    );
  }

  /// Top subcategorias/categorias que mais consomem recursos no mês
  List<
      ({
        String label,
        String categoryName,
        String colorHex,
        double amount,
        double pctOfExpense,
      })> get topSubcategoryDrains {
    final byKey = <String, ({String label, String catName, String color, double sum})>{};
    for (final t in monthTransactions) {
      if (t.type != TransactionType.expense) continue;
      final cat = categoryById(t.categoryId);
      final sub = subcategoryById(t.subcategoryId);
      final key = '${t.categoryId}|${t.subcategoryId ?? ""}';
      final label = sub?.name ?? cat?.name ?? 'Outros';
      final catName = cat?.name ?? 'Outros';
      final color = cat?.colorHex ?? '#64748B';
      final prev = byKey[key];
      byKey[key] = (
        label: label,
        catName: catName,
        color: color,
        sum: (prev?.sum ?? 0) + t.amount,
      );
    }
    final total = monthExpenses;
    final list = byKey.values
        .map((v) => (
              label: v.label,
              categoryName: v.catName,
              colorHex: v.color,
              amount: v.sum,
              pctOfExpense: total > 0 ? (v.sum / total) * 100.0 : 0.0,
            ))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  /// Score Executivo de Saúde Financeira (0..100) + indicadores estruturais
  ({
    int score,
    String status,
    double savingsRate,
    double budgetUsagePct,
    double fixedPct,
    double emergencyMonths,
  }) get financialHealthSummary {
    final savingsRate = monthSavingsRate;
    final budgetUsagePct = monthTotalBudget > 0
        ? (monthExpenses / monthTotalBudget) * 100.0
        : (monthIncome > 0 ? (monthExpenses / monthIncome) * 100.0 : 0.0);
    final split = monthFixedVsVariable;
    final expTotal = split.fixed + split.variable;
    final fixedPct = expTotal > 0 ? (split.fixed / expTotal) * 100.0 : 0.0;
    final emergencyMonths = monthExpenses > 0
        ? (totalInvested / monthExpenses)
        : (totalInvested > 0 ? 6.0 : 0.0);

    int score = 50;
    if (monthIncome > 0) {
      if (savingsRate >= 20) {
        score += 22;
      } else if (savingsRate >= 10) {
        score += 14;
      } else if (savingsRate >= 0) {
        score += 5;
      } else {
        score -= 20;
      }
    }

    if (budgetUsagePct > 0) {
      if (budgetUsagePct <= 85) {
        score += 14;
      } else if (budgetUsagePct <= 100) {
        score += 8;
      } else {
        score -= 16;
      }
    }

    if (expTotal > 0) {
      if (fixedPct <= 55) {
        score += 8;
      } else if (fixedPct <= 70) {
        score += 3;
      } else {
        score -= 10;
      }
    }

    if (emergencyMonths >= 6) {
      score += 12;
    } else if (emergencyMonths >= 3) {
      score += 8;
    } else if (emergencyMonths >= 1) {
      score += 4;
    }

    if (totalAllActiveDebts > 0 && totalAllActiveDebts > totalInvested * 2) {
      score -= 8;
    }

    final clamped = score.clamp(0, 100);
    final status = clamped >= 75
        ? 'Excelente'
        : clamped >= 55
            ? 'Saudável'
            : clamped >= 35
                ? 'Atenção'
                : 'Crítico';

    return (
      score: clamped,
      status: status,
      savingsRate: savingsRate,
      budgetUsagePct: budgetUsagePct,
      fixedPct: fixedPct,
      emergencyMonths: emergencyMonths,
    );
  }

  List<FutureCommitmentPoint> futureCommitmentSeries({int months = 12}) {
    final list = <FutureCommitmentPoint>[];
    final activeFin =
        debts.where((d) => d.kind == DebtKind.financing && d.isActive).toList();
    final activeCons =
        debts.where((d) => d.kind == DebtKind.consignado && d.isActive).toList();
    final activeNeg = debts
        .where((d) =>
            d.kind == DebtKind.negativada &&
            d.isActive &&
            d.status == 'agreement')
        .toList();

    for (int m = 0; m < months; m++) {
      final dt = DateTime(selectedMonth.year, selectedMonth.month + m, 1);
      final key = AxisFormat.monthKey(dt);

      final inst = transactions
          .where((t) =>
              t.type == TransactionType.expense &&
              !t.isPaid &&
              t.isInstallment &&
              t.monthKey == key)
          .fold(0.0, (s, t) => s + t.amount);

      double fin = 0;
      for (final f in activeFin) {
        if (m < f.remainingInstallments) fin += f.installmentAmount;
      }
      double cons = 0;
      for (final c in activeCons) {
        if (m < c.remainingInstallments) cons += c.installmentAmount;
      }
      double agr = 0;
      for (final a in activeNeg) {
        if (m < a.remainingInstallments) agr += a.installmentAmount;
      }

      list.add(FutureCommitmentPoint(
        monthKey: key,
        label: AxisFormat.monthShort(dt),
        installments: inst,
        financing: fin,
        consignado: cons,
        agreements: agr,
      ));
    }
    return list;
  }

  List<InstallmentGroupSummary> get installmentGroups {
    final grouped = <String, List<TransactionModel>>{};
    for (final t in transactions) {
      if (t.installmentGroupId != null && (t.installmentTotal ?? 0) > 1) {
        grouped.putIfAbsent(t.installmentGroupId!, () => []).add(t);
      }
    }
    final summaries = <InstallmentGroupSummary>[];
    for (final entry in grouped.entries) {
      final items = [...entry.value]
        ..sort((a, b) =>
            (a.installmentNumber ?? 0).compareTo(b.installmentNumber ?? 0));
      final first = items.first;
      final paidCount = items.where((i) => i.isPaid).length;
      final remaining =
          items.where((i) => !i.isPaid).fold(0.0, (s, i) => s + i.amount);
      final nextUnpaid = items.where((i) => !i.isPaid).toList();
      summaries.add(InstallmentGroupSummary(
        groupId: entry.key,
        title: first.description,
        categoryId: first.categoryId,
        subcategoryId: first.subcategoryId,
        paidCount: paidCount,
        totalCount: first.installmentTotal ?? items.length,
        installmentAmount: first.amount,
        totalAmount: items.fold(0.0, (s, i) => s + i.amount),
        remainingAmount: remaining,
        nextDueDate: nextUnpaid.isNotEmpty ? nextUnpaid.first.dueDate : null,
        items: items,
      ));
    }
    summaries.sort((a, b) {
      if (a.nextDueDate == null && b.nextDueDate == null) return 0;
      if (a.nextDueDate == null) return 1;
      if (b.nextDueDate == null) return -1;
      return a.nextDueDate!.compareTo(b.nextDueDate!);
    });
    return summaries;
  }

  double get activeConsignadoMonthlyTotal => debts
      .where((d) => d.kind == DebtKind.consignado && d.isActive)
      .fold(0.0, (s, d) => s + d.installmentAmount);

  CltCalculationResult? get cltResult {
    final p = payroll;
    if (p == null) return null;
    return CltCalculator.calculate(
      grossSalary: p.grossSalary,
      otherTaxableIncome: p.otherTaxableIncome,
      dependentsCount: p.dependentsCount,
      alimonyDeduction: p.alimonyDeduction,
      vrBenefit: p.vrBenefit,
      vrDeduction: p.effectiveVrDeduction,
      vaBenefit: p.vaBenefit,
      vaDeduction: p.vaDeduction,
      healthPlanDeduction: p.effectiveHealthPlanDeduction,
      dentalPlanDeduction: p.effectiveDentalPlanDeduction,
      vtEnabled: p.vtEnabled,
      vtReceived: p.vtReceived,
      otherDeductions: p.otherDeductions,
      otherNonTaxableBenefits: p.otherNonTaxableBenefits,
      consignadoMonthlyTotal:
          p.autoIncludeConsignado ? activeConsignadoMonthlyTotal : 0,
    );
  }

  double get totalInvested =>
      investments.fold(0.0, (s, i) => s + i.currentBalance);

  double get totalInvestmentMonthlyNetYield {
    double sum = 0;
    for (final inv in investments) {
      sum += InvestmentCalculator.calculate(
        currentBalance: inv.currentBalance,
        monthlyContribution: inv.monthlyContribution,
        cdiAnnualRate: preferences.cdiAnnualRate,
        cdiPercentage: inv.cdiPercentage,
        rateMode: inv.rateMode,
        monthlyRatePercent: inv.monthlyRatePercent,
        countBusinessDaysOnly: inv.countBusinessDaysOnly,
        taxExempt: inv.taxExempt,
        startDate: AxisFormat.parseIsoDate(inv.startDate),
      ).monthlyNetEarnings;
    }
    return sum;
  }

  List<DebtModel> debtsByKind(DebtKind kind) =>
      debts.where((d) => d.kind == kind).toList();

  double get totalDebtNegativadaFace => debts
      .where((d) => d.kind == DebtKind.negativada && d.isActive)
      .fold(0.0, (s, d) => s + d.currentBalance);

  double get totalDebtNegativadaOffer => debts
      .where((d) => d.kind == DebtKind.negativada && d.isActive)
      .fold(0.0, (s, d) => s + (d.settlementOffer ?? d.currentBalance));

  double get totalDebtFinancing => debts
      .where((d) => d.kind == DebtKind.financing && d.isActive)
      .fold(0.0, (s, d) => s + d.currentBalance);

  double get totalDebtConsignado => debts
      .where((d) => d.kind == DebtKind.consignado && d.isActive)
      .fold(0.0, (s, d) => s + d.currentBalance);

  double get totalAllActiveDebts =>
      totalDebtNegativadaFace + totalDebtFinancing + totalDebtConsignado;

  double get netWorth => totalInvested - totalAllActiveDebts;

  // ==================== MUTATIONS ====================

  Future<void> addTransactionsFromForm({
    required String description,
    required double amount,
    required TransactionType type,
    required DateTime purchaseDate,
    required DateTime firstDueDate,
    required bool isPaid,
    required String categoryId,
    String? subcategoryId,
    String? accountId,
    required String paymentMethod,
    required int installments,
    required bool isRecurring,
    String notes = '',
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final safeInstallments = math.max(1, installments);
    final groupId = safeInstallments > 1 ? _uuid.v4() : null;
    final batch = <Map<String, dynamic>>[];

    for (int i = 1; i <= safeInstallments; i++) {
      final due = DateTime(
        firstDueDate.year,
        firstDueDate.month + (i - 1),
        math.min(firstDueDate.day, 28),
      );
      final dueIso = AxisFormat.isoDate(due);
      final paid = safeInstallments == 1 ? isPaid : (i == 1 && isPaid);
      final tx = TransactionModel(
        id: _uuid.v4(),
        description: description.trim(),
        amount: amount,
        type: type,
        date: AxisFormat.isoDate(purchaseDate),
        dueDate: dueIso,
        paidDate: paid ? dueIso : null,
        isPaid: paid,
        categoryId: categoryId,
        subcategoryId: subcategoryId,
        accountId: accountId,
        paymentMethod: paymentMethod,
        installmentGroupId: groupId,
        installmentNumber: safeInstallments > 1 ? i : null,
        installmentTotal: safeInstallments > 1 ? safeInstallments : null,
        isRecurring: isRecurring,
        source: 'manual',
        notes: notes.trim(),
        updatedAt: nowIso,
      );
      batch.add(tx.toMap());
    }

    await db.upsertBatch('axis_transactions', batch);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> updateTransaction(TransactionModel tx) async {
    final updated = tx.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_transactions', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> toggleTransactionPaid(TransactionModel tx) async {
    final now = DateTime.now();
    final newPaid = !tx.isPaid;
    final updated = tx.copyWith(
      isPaid: newPaid,
      paidDate: newPaid ? AxisFormat.isoDate(now) : null,
      updatedAt: now.toUtc().toIso8601String(),
    );
    await db.upsert('axis_transactions', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteTransaction(String id) async {
    await db.softDelete('axis_transactions', id);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteInstallmentGroup(String groupId) async {
    await db.softDeleteInstallmentGroup(groupId);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> payoffInstallmentGroup(String groupId) async {
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();
    final todayIso = AxisFormat.isoDate(now);
    final items =
        transactions.where((t) => t.installmentGroupId == groupId && !t.isPaid);
    final batch = items
        .map((t) => t
            .copyWith(
              isPaid: true,
              paidDate: todayIso,
              updatedAt: nowIso,
            )
            .toMap())
        .toList();
    if (batch.isNotEmpty) {
      await db.upsertBatch('axis_transactions', batch);
      await reloadFromDb();
      _scheduleAutoSync();
    }
  }

  Future<int> importCsvCandidates(
    List<CsvImportCandidate> candidates, {
    String? accountId,
    String paymentMethod = 'debit',
  }) async {
    final selected = candidates.where((c) => c.selected).toList();
    if (selected.isEmpty) return 0;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final batch = selected
        .map((c) => TransactionModel(
              id: _uuid.v4(),
              description: c.description,
              amount: c.amount,
              type: c.type,
              date: c.dateIso,
              dueDate: c.dateIso,
              paidDate: c.dateIso,
              isPaid: true,
              categoryId: c.suggestedCategoryId,
              subcategoryId: c.suggestedSubcategoryId,
              accountId: accountId,
              paymentMethod: c.suggestedPaymentMethod ?? paymentMethod,
              source: 'csv',
              externalHash: c.externalHash,
              updatedAt: nowIso,
            ).toMap())
        .toList();
    await db.upsertBatch('axis_transactions', batch);
    await reloadFromDb();
    _scheduleAutoSync();
    return batch.length;
  }

  // Categories & Subcategories CRUD
  Future<void> saveCategory(CategoryModel cat) async {
    final updated = cat.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_categories', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteCategory(String id) async {
    await db.softDelete('axis_categories', id);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> saveSubcategory(SubcategoryModel sub) async {
    final updated = sub.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_subcategories', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteSubcategory(String id) async {
    await db.softDelete('axis_subcategories', id);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  // Accounts
  Future<void> saveAccount(AccountModel acc) async {
    final map = acc.toMap();
    map['updated_at'] = DateTime.now().toUtc().toIso8601String();
    await db.upsert('axis_accounts', map);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  // Budgets
  Future<void> saveBudget({
    required String categoryId,
    String? subcategoryId,
    required double limitAmount,
    bool rollover = false,
  }) async {
    final existing = monthBudgets.where(
      (b) => b.categoryId == categoryId && b.subcategoryId == subcategoryId,
    );
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final model = existing.isNotEmpty
        ? existing.first.copyWith(
            limitAmount: limitAmount,
            rollover: rollover,
            updatedAt: nowIso,
          )
        : BudgetModel(
            id: _uuid.v4(),
            monthKey: selectedMonthKey,
            categoryId: categoryId,
            subcategoryId: subcategoryId,
            limitAmount: limitAmount,
            rollover: rollover,
            updatedAt: nowIso,
          );
    await db.upsert('axis_budgets', model.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteBudget(String id) async {
    await db.softDelete('axis_budgets', id);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<int> copyBudgetsFromPreviousMonth() async {
    final prev = DateTime(selectedMonth.year, selectedMonth.month - 1, 1);
    final prevKey = AxisFormat.monthKey(prev);
    final prevBudgets = budgets.where((b) => b.monthKey == prevKey).toList();
    if (prevBudgets.isEmpty) return 0;

    final nowIso = DateTime.now().toUtc().toIso8601String();
    final currentMap = {
      for (final b in monthBudgets) '${b.categoryId}|${b.subcategoryId ?? ""}': b,
    };
    final batch = <Map<String, dynamic>>[];
    for (final pb in prevBudgets) {
      final k = '${pb.categoryId}|${pb.subcategoryId ?? ""}';
      if (!currentMap.containsKey(k)) {
        batch.add(BudgetModel(
          id: _uuid.v4(),
          monthKey: selectedMonthKey,
          categoryId: pb.categoryId,
          subcategoryId: pb.subcategoryId,
          limitAmount: pb.limitAmount,
          rollover: pb.rollover,
          updatedAt: nowIso,
        ).toMap());
      }
    }
    if (batch.isNotEmpty) {
      await db.upsertBatch('axis_budgets', batch);
      await reloadFromDb();
      _scheduleAutoSync();
    }
    return batch.length;
  }

  // Payroll CLT
  Future<void> savePayroll(PayrollProfileModel profile) async {
    final updated =
        profile.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_payroll_profiles', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> postSalaryAndVrToMonth() async {
    final calc = cltResult;
    if (calc == null || calc.netSalary <= 0) return;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final payDay = AxisFormat.isoDate(
      DateTime(selectedMonth.year, selectedMonth.month, 5),
    );
    final vrDay = AxisFormat.isoDate(
      DateTime(selectedMonth.year, selectedMonth.month, 1),
    );
    final batch = <Map<String, dynamic>>[];

    final hasSalary = monthTransactions.any(
      (t) => t.source == 'payroll' && t.subcategoryId == 'sub_salario',
    );
    if (!hasSalary) {
      batch.add(TransactionModel(
        id: _uuid.v4(),
        description: 'Salário Líquido CLT (${payroll?.title ?? "Folha"})',
        amount: calc.netSalary,
        type: TransactionType.income,
        date: payDay,
        dueDate: payDay,
        paidDate: payDay,
        isPaid: true,
        categoryId: 'cat_receitas',
        subcategoryId: 'sub_salario',
        accountId: 'acc_principal',
        paymentMethod: 'payroll',
        source: 'payroll',
        updatedAt: nowIso,
      ).toMap());
    }

    final totalVrVa = (payroll?.vrBenefit ?? 0) + (payroll?.vaBenefit ?? 0);
    final hasVr = monthTransactions.any(
      (t) => t.source == 'payroll' && t.subcategoryId == 'sub_vr',
    );
    if (totalVrVa > 0 && !hasVr) {
      batch.add(TransactionModel(
        id: _uuid.v4(),
        description: 'Benefício VR / VA Mensal',
        amount: totalVrVa,
        type: TransactionType.income,
        date: vrDay,
        dueDate: vrDay,
        paidDate: vrDay,
        isPaid: true,
        categoryId: 'cat_receitas',
        subcategoryId: 'sub_vr',
        accountId: 'acc_vr',
        paymentMethod: 'benefit',
        source: 'payroll',
        updatedAt: nowIso,
      ).toMap());
    }

    if (batch.isNotEmpty) {
      await db.upsertBatch('axis_transactions', batch);
      await reloadFromDb();
      _scheduleAutoSync();
    }
  }

  // Investments & CDI
  Future<void> saveInvestment(InvestmentModel inv) async {
    final updated =
        inv.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_investments', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteInvestment(String id) async {
    await db.softDelete('axis_investments', id);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> updateCdiFromBancoCentral() async {
    final snap = await BcbRateService.fetchLatestRates();
    final updated = preferences.copyWith(
      cdiAnnualRate: snap.cdiAnnual,
      selicAnnualRate: snap.selicAnnual,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await db.upsert('axis_preferences', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> savePreferences(AppPreferencesModel newPrefs) async {
    final updated =
        newPrefs.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_preferences', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  // Debts (Negativadas, Financiamentos, Consignado CLT)
  Future<void> saveDebt(DebtModel debt) async {
    final updated =
        debt.copyWith(updatedAt: DateTime.now().toUtc().toIso8601String());
    await db.upsert('axis_debts', updated.toMap());
    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> registerDebtInstallmentPaid(DebtModel debt, {bool alsoLogExpense = true}) async {
    if (!debt.isActive) return;
    final nextPaid = math.min(debt.totalInstallments, debt.paidInstallments + 1);
    final isNowDone = nextPaid >= debt.totalInstallments;
    final remainingCount = math.max(1, debt.totalInstallments - debt.paidInstallments);
    final reduction = debt.currentBalance / remainingCount;
    final newBalance = isNowDone
        ? 0.0
        : math.max(0.0, debt.currentBalance - reduction);

    final updated = debt.copyWith(
      paidInstallments: nextPaid,
      currentBalance: (newBalance * 100).roundToDouble() / 100.0,
      status: isNowDone ? 'paid_off' : debt.status,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    await db.upsert('axis_debts', updated.toMap());

    if (alsoLogExpense && debt.installmentAmount > 0 && debt.kind != DebtKind.consignado) {
      final today = AxisFormat.isoDate(DateTime.now());
      final subId = switch (debt.kind) {
        DebtKind.negativada => 'sub_acordo',
        DebtKind.financing => 'sub_financiamento',
        DebtKind.consignado => 'sub_consignado',
      };
      await db.upsert(
        'axis_transactions',
        TransactionModel(
          id: _uuid.v4(),
          description: '${debt.title} ($nextPaid/${debt.totalInstallments})',
          amount: debt.installmentAmount,
          type: TransactionType.expense,
          date: today,
          dueDate: today,
          paidDate: today,
          isPaid: true,
          categoryId: 'cat_dividas',
          subcategoryId: subId,
          accountId: 'acc_principal',
          paymentMethod: 'boleto',
          source: 'debt',
          updatedAt: DateTime.now().toUtc().toIso8601String(),
        ).toMap(),
      );
    }

    await reloadFromDb();
    _scheduleAutoSync();
  }

  Future<void> deleteDebt(String id) async {
    await db.softDelete('axis_debts', id);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  // ==================== AI BRAIN ====================

  Future<void> saveAiConfig(AiConfigModel config) async {
    aiConfig = config;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('ai_provider', config.provider.name);
      await prefs.setString('ai_api_key_${config.provider.name}', config.apiKey);
      await prefs.setString('ai_api_key', config.apiKey);
      await prefs.setString('ai_model_${config.provider.name}', config.model);
      await prefs.setString('ai_custom_url', config.customBaseUrl);
      await prefs.setBool('ai_mask_institutions', config.maskInstitutionNames);
    } catch (_) {}
  }

  Future<void> switchAiProvider(AiProviderType provider) async {
    String savedKey = '';
    String savedModel = AiConfigModel.defaultModelFor(provider);
    try {
      final prefs = await SharedPreferences.getInstance();
      savedKey = prefs.getString('ai_api_key_${provider.name}') ?? '';
      savedModel = prefs.getString('ai_model_${provider.name}') ??
          AiConfigModel.defaultModelFor(provider);
    } catch (_) {}

    await saveAiConfig(aiConfig.copyWith(
      provider: provider,
      apiKey: savedKey,
      model: savedModel,
    ));
  }

  void runLocalInstantDiagnosis() {
    final expByCat = monthExpensesByCategory;
    final budgetStats = monthBudgets.map((b) {
      final name = categoryById(b.categoryId)?.name ?? 'Categoria';
      return (
        category: name,
        spent: expByCat[b.categoryId] ?? 0.0,
        budget: b.limitAmount,
      );
    }).toList();

    final report = AiService.buildLocalInstantDiagnosis(
      monthIncome: monthIncome,
      monthExpenses: monthExpenses,
      budgetStatus: budgetStats,
      cltResult: cltResult,
      investments: investments,
      debts: debts,
      cdiAnnualRate: preferences.cdiAnnualRate,
    );

    chatMessages.add(ChatMessageModel(
      id: _uuid.v4(),
      isUser: false,
      content: report,
      timestamp: DateTime.now(),
      providerLabel: 'Motor Local Áxis',
    ));
    notifyListeners();
  }

  Future<void> askAi(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty) return;

    chatMessages.add(ChatMessageModel(
      id: _uuid.v4(),
      isUser: true,
      content: trimmed,
      timestamp: DateTime.now(),
    ));
    isAiBusy = true;
    notifyListeners();

    try {
      final contextStr = AiService.buildFinancialContext(
        monthKey: selectedMonthKey,
        monthTransactions: monthTransactions,
        allTransactions: transactions,
        categories: categories,
        monthBudgets: monthBudgets,
        payroll: payroll,
        cltResult: cltResult,
        investments: investments,
        debts: debts,
        cdiAnnualRate: preferences.cdiAnnualRate,
        maskInstitutions: aiConfig.maskInstitutionNames,
      );

      final answer = await AiService.askFinancialBrain(
        config: aiConfig,
        userQuestion: trimmed,
        financialContext: contextStr,
        history: chatMessages.where((m) => !m.isUser || m.content != trimmed).toList(),
      );

      chatMessages.add(ChatMessageModel(
        id: _uuid.v4(),
        isUser: false,
        content: answer,
        timestamp: DateTime.now(),
        providerLabel: '${AiService.providerLabel(aiConfig.provider)} (${aiConfig.model})',
      ));
    } catch (e) {
      chatMessages.add(ChatMessageModel(
        id: _uuid.v4(),
        isUser: false,
        content: 'Não foi possível consultar a IA: $e',
        timestamp: DateTime.now(),
        providerLabel: 'Aviso',
      ));
    } finally {
      isAiBusy = false;
      notifyListeners();
    }
  }

  void clearChat() {
    chatMessages.clear();
    notifyListeners();
  }

  // ==================== SUPABASE CLOUD SYNC ====================

  Future<void> _persistSupabaseConfig(SupabaseConfigModel cfg) async {
    supabaseConfig = cfg;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('sb_url', cfg.url);
      await prefs.setString('sb_anon_key', cfg.anonKey);
      await prefs.setString('sb_email', cfg.email);
      await prefs.setString('sb_user_id', cfg.userId);
      await prefs.setString('sb_access_token', cfg.accessToken);
      await prefs.setString('sb_refresh_token', cfg.refreshToken);
      if (cfg.lastSyncedAt != null) {
        await prefs.setString('sb_last_synced', cfg.lastSyncedAt!);
      }
    } catch (_) {}
  }

  Future<void> signInSupabase({
    required String url,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final cfg = await SupabaseSyncService.signIn(
      url: url,
      anonKey: anonKey,
      email: email,
      password: password,
    );
    await _persistSupabaseConfig(cfg);
    await syncNow();
  }

  Future<void> signUpSupabase({
    required String url,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final cfg = await SupabaseSyncService.signUp(
      url: url,
      anonKey: anonKey,
      email: email,
      password: password,
    );
    await _persistSupabaseConfig(cfg);
    await syncNow();
  }

  Future<void> disconnectSupabase() async {
    await _persistSupabaseConfig(SupabaseConfigModel(
      url: supabaseConfig.url,
      anonKey: supabaseConfig.anonKey,
      email: supabaseConfig.email,
    ));
    lastSyncStatus = 'Desconectado da nuvem';
    notifyListeners();
  }

  Future<void> syncNow({bool silent = false}) async {
    if (!supabaseConfig.isAuthenticated || isSyncing) return;
    isSyncing = true;
    syncError = null;
    if (!silent) notifyListeners();

    try {
      final outcome = await SupabaseSyncService.syncAll(
        db: db,
        config: supabaseConfig,
      );
      await _persistSupabaseConfig(outcome.updatedConfig);
      await reloadFromDb();
      lastSyncStatus =
          'Sincronizado (+${outcome.result.pulledCount} recebidos / +${outcome.result.pushedCount} enviados)';
    } catch (e) {
      syncError = e.toString();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  void _scheduleAutoSync() {
    if (!supabaseConfig.isAuthenticated) return;
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(const Duration(seconds: 3), () {
      unawaited(syncNow(silent: true));
    });
  }

  // ==================== BACKUP & DEMO RESET ====================

  Future<void> resetToBlankWithDefaults() async {
    if (supabaseConfig.isAuthenticated && !isSyncing) {
      try {
        await syncNow(silent: true);
      } catch (_) {}
    }
    await db.resetToBlankWithDefaults();
    await reloadFromDb();
    if (supabaseConfig.isAuthenticated && !isSyncing) {
      await syncNow(silent: true);
    } else {
      _scheduleAutoSync();
    }
  }

  Future<void> restoreDemoData() async {
    await db.restoreDemoData();
    await reloadFromDb();
  }

  Future<String> exportBackupJson() => db.exportSnapshotJson();

  Future<void> importBackupJson(String jsonStr) async {
    await db.importSnapshotJson(jsonStr);
    await reloadFromDb();
    _scheduleAutoSync();
  }

  // ==================== SEGURANÇA / BLOQUEIO PIN ====================

  String _hashPin(String pin) =>
      sha256.convert(utf8.encode('axis_lock_v1:${pin.trim()}')).toString();

  Future<void> setAppPin(String? newPin) async {
    final cleaned = newPin?.trim() ?? '';
    _pinHash = cleaned.isEmpty ? '' : _hashPin(cleaned);
    isLocked = false;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_pinHash.isEmpty) {
        await prefs.remove('axis_pin_hash');
      } else {
        await prefs.setString('axis_pin_hash', _pinHash);
      }
    } catch (_) {}
  }

  bool unlockWithPin(String candidate) {
    if (_pinHash.isEmpty) {
      isLocked = false;
      notifyListeners();
      return true;
    }
    if (_hashPin(candidate) == _pinHash) {
      isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockApp() {
    if (_pinHash.isEmpty) return;
    isLocked = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }
}
