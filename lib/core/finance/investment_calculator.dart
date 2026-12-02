import 'dart:math' as math;

class InvestmentYieldSummary {
  final double annualGrossRate; // % a.a.
  final double monthlyGrossRate; // % a.m.
  final double dailyGrossRate; // % por dia útil (252 d.u./ano)
  final double irRatePercent; // 22.5, 20, 17.5, 15 ou 0 (isento)
  final double dailyNetEarnings;
  final double monthlyNetEarnings;
  final double yearlyNetEarnings;
  final double projected12MonthsTotal;
  final double projected24MonthsTotal;
  final double projected60MonthsTotal;

  const InvestmentYieldSummary({
    required this.annualGrossRate,
    required this.monthlyGrossRate,
    required this.dailyGrossRate,
    required this.irRatePercent,
    required this.dailyNetEarnings,
    required this.monthlyNetEarnings,
    required this.yearlyNetEarnings,
    required this.projected12MonthsTotal,
    required this.projected24MonthsTotal,
    required this.projected60MonthsTotal,
  });
}

class InvestmentCalculator {
  InvestmentCalculator._();

  /// Alíquota regressiva de IR para Renda Fixa no Brasil
  static double regressiveIrRate({
    required int holdingDays,
    required bool taxExempt,
  }) {
    if (taxExempt) return 0.0;
    if (holdingDays <= 180) return 22.5;
    if (holdingDays <= 360) return 20.0;
    if (holdingDays <= 720) return 17.5;
    return 15.0;
  }

  static InvestmentYieldSummary calculate({
    required double currentBalance,
    required double monthlyContribution,
    required double cdiAnnualRate, // ex: 14.15
    required double cdiPercentage, // ex: 100, 110, 115
    required bool taxExempt,
    required DateTime startDate,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final holdingDays = math.max(1, now.difference(startDate).inDays);

    final annualEffectiveDecimal = (cdiAnnualRate / 100.0) * (cdiPercentage / 100.0);
    final annualRatePercent = annualEffectiveDecimal * 100.0;

    // Equivalência composta padrão mercado BR: (1 + anual)^(1/12) - 1 e (1 + anual)^(1/252) - 1
    final monthlyDecimal = math.pow(1 + annualEffectiveDecimal, 1 / 12.0) - 1.0;
    final dailyDecimal = math.pow(1 + annualEffectiveDecimal, 1 / 252.0) - 1.0;

    final irPercent = regressiveIrRate(
      holdingDays: holdingDays,
      taxExempt: taxExempt,
    );
    final netMultiplier = 1.0 - (irPercent / 100.0);

    final dailyNet = currentBalance * dailyDecimal * netMultiplier;
    final monthlyNet = currentBalance * monthlyDecimal * netMultiplier;

    // Rendimento líquido em 12 meses sobre o saldo atual + aportes mensais
    final netMonthlyDecimal = monthlyDecimal * netMultiplier;
    final proj12 = projectBalance(
      principal: currentBalance,
      monthlyContribution: monthlyContribution,
      monthlyNetRateDecimal: netMonthlyDecimal,
      months: 12,
    );
    final proj24 = projectBalance(
      principal: currentBalance,
      monthlyContribution: monthlyContribution,
      monthlyNetRateDecimal: netMonthlyDecimal,
      months: 24,
    );
    final proj60 = projectBalance(
      principal: currentBalance,
      monthlyContribution: monthlyContribution,
      monthlyNetRateDecimal: netMonthlyDecimal,
      months: 60,
    );

    final yearlyNetOnlyInterest =
        currentBalance * (math.pow(1 + netMonthlyDecimal, 12) - 1.0);

    return InvestmentYieldSummary(
      annualGrossRate: annualRatePercent,
      monthlyGrossRate: monthlyDecimal * 100.0,
      dailyGrossRate: dailyDecimal * 100.0,
      irRatePercent: irPercent,
      dailyNetEarnings: dailyNet,
      monthlyNetEarnings: monthlyNet,
      yearlyNetEarnings: yearlyNetOnlyInterest,
      projected12MonthsTotal: proj12,
      projected24MonthsTotal: proj24,
      projected60MonthsTotal: proj60,
    );
  }

  static double projectBalance({
    required double principal,
    required double monthlyContribution,
    required double monthlyNetRateDecimal,
    required int months,
  }) {
    double balance = principal;
    for (int i = 0; i < months; i++) {
      balance = (balance * (1 + monthlyNetRateDecimal)) + monthlyContribution;
    }
    return balance;
  }

  /// Gera série mês a mês para gráfico de projeção de patrimônio
  static List<double> buildProjectionSeries({
    required double principal,
    required double monthlyContribution,
    required double monthlyNetRateDecimal,
    required int months,
  }) {
    final points = <double>[principal];
    double balance = principal;
    for (int i = 0; i < months; i++) {
      balance = (balance * (1 + monthlyNetRateDecimal)) + monthlyContribution;
      points.add(balance);
    }
    return points;
  }
}
