import 'dart:math' as math;

class AmortizationSimulation {
  final int remainingMonthsOriginal;
  final int remainingMonthsAfterExtra;
  final int monthsSaved;
  final double totalInterestOriginal;
  final double totalInterestAfterExtra;
  final double interestSaved;
  final double newBalance;

  const AmortizationSimulation({
    required this.remainingMonthsOriginal,
    required this.remainingMonthsAfterExtra,
    required this.monthsSaved,
    required this.totalInterestOriginal,
    required this.totalInterestAfterExtra,
    required this.interestSaved,
    required this.newBalance,
  });
}

class PayoffPlanStep {
  final String debtId;
  final String title;
  final double balance;
  final double interestRateMonthly;
  final int estimatedMonthsToClear;

  const PayoffPlanStep({
    required this.debtId,
    required this.title,
    required this.balance,
    required this.interestRateMonthly,
    required this.estimatedMonthsToClear,
  });
}

class DebtStrategyResult {
  final int totalMonths;
  final double totalInterestPaid;
  final List<PayoffPlanStep> order;

  const DebtStrategyResult({
    required this.totalMonths,
    required this.totalInterestPaid,
    required this.order,
  });
}

class DebtCalculator {
  DebtCalculator._();

  /// Calcula parcela fixa no sistema PRICE
  static double calculatePriceInstallment({
    required double principal,
    required double monthlyInterestPercent,
    required int totalMonths,
  }) {
    if (principal <= 0 || totalMonths <= 0) return 0;
    final i = monthlyInterestPercent / 100.0;
    if (i <= 0) return principal / totalMonths;
    final factor = math.pow(1 + i, totalMonths);
    return principal * (i * factor) / (factor - 1);
  }

  /// Calcula primeira parcela no sistema SAC
  static double calculateSacFirstInstallment({
    required double principal,
    required double monthlyInterestPercent,
    required int totalMonths,
  }) {
    if (principal <= 0 || totalMonths <= 0) return 0;
    final amortization = principal / totalMonths;
    final interest = principal * (monthlyInterestPercent / 100.0);
    return amortization + interest;
  }

  /// Simula economia real de juros e tempo ao fazer uma amortização extraordinária
  static AmortizationSimulation simulateExtraAmortization({
    required double currentBalance,
    required double monthlyInterestPercent,
    required int remainingInstallments,
    required double currentInstallment,
    required double extraPayment,
    required String system, // 'sac' | 'price' | 'fixed'
  }) {
    if (currentBalance <= 0 || remainingInstallments <= 0) {
      return const AmortizationSimulation(
        remainingMonthsOriginal: 0,
        remainingMonthsAfterExtra: 0,
        monthsSaved: 0,
        totalInterestOriginal: 0,
        totalInterestAfterExtra: 0,
        interestSaved: 0,
        newBalance: 0,
      );
    }

    final i = monthlyInterestPercent / 100.0;
    final originalTotalPaid = _simulateOriginalInterest(
      balance: currentBalance,
      rate: i,
      months: remainingInstallments,
      installment: currentInstallment,
      system: system,
    );

    final clampedExtra = extraPayment.clamp(0.0, currentBalance);
    final newBalance = math.max(0.0, currentBalance - clampedExtra);

    if (newBalance == 0) {
      return AmortizationSimulation(
        remainingMonthsOriginal: remainingInstallments,
        remainingMonthsAfterExtra: 0,
        monthsSaved: remainingInstallments,
        totalInterestOriginal: originalTotalPaid,
        totalInterestAfterExtra: 0,
        interestSaved: originalTotalPaid,
        newBalance: 0,
      );
    }

    // Mantém capacidade de pagamento mensal para reduzir prazo (estratégia mais vantajosa no Brasil)
    double bal = newBalance;
    double interestAfter = 0;
    int monthsAfter = 0;
    final sacAmort = currentBalance / remainingInstallments;
    final effectivePayment = system == 'sac'
        ? (sacAmort + (newBalance * i))
        : math.max(currentInstallment, (newBalance * i) + 1.0);

    while (bal > 0.01 && monthsAfter < 600) {
      monthsAfter++;
      final interest = bal * i;
      interestAfter += interest;
      if (system == 'sac') {
        final amort = math.min(bal, sacAmort);
        bal -= amort;
      } else {
        final payment = math.min(bal + interest, effectivePayment);
        bal = bal + interest - payment;
      }
    }

    return AmortizationSimulation(
      remainingMonthsOriginal: remainingInstallments,
      remainingMonthsAfterExtra: monthsAfter,
      monthsSaved: math.max(0, remainingInstallments - monthsAfter),
      totalInterestOriginal: originalTotalPaid,
      totalInterestAfterExtra: interestAfter,
      interestSaved: math.max(0.0, originalTotalPaid - interestAfter),
      newBalance: newBalance,
    );
  }

  static double _simulateOriginalInterest({
    required double balance,
    required double rate,
    required int months,
    required double installment,
    required String system,
  }) {
    if (rate <= 0) return 0;
    if (system == 'sac') {
      final amort = balance / months;
      double totalInterest = 0;
      double bal = balance;
      for (int m = 0; m < months; m++) {
        totalInterest += bal * rate;
        bal -= amort;
      }
      return totalInterest;
    }
    return math.max(0.0, (installment * months) - balance);
  }

  /// Simula redução de juros por Portabilidade de Consignado CLT
  static ({double newInstallment, double monthlySavings, double totalSavings})
      simulatePortability({
    required double currentBalance,
    required double currentInstallment,
    required int remainingInstallments,
    required double newMonthlyRatePercent,
  }) {
    if (remainingInstallments <= 0 || currentBalance <= 0) {
      return (newInstallment: 0, monthlySavings: 0, totalSavings: 0);
    }
    final newInstallment = calculatePriceInstallment(
      principal: currentBalance,
      monthlyInterestPercent: newMonthlyRatePercent,
      totalMonths: remainingInstallments,
    );
    final monthlySavings = currentInstallment - newInstallment;
    return (
      newInstallment: newInstallment,
      monthlySavings: monthlySavings,
      totalSavings: monthlySavings * remainingInstallments,
    );
  }

  /// Compara método Avalanche (maior juros) vs Bola de Neve (menor saldo)
  static DebtStrategyResult simulatePayoffStrategy({
    required List<({String id, String title, double balance, double rateMonthly, double minPayment})>
        debts,
    required double extraMonthlyBudget,
    required bool avalanche, // true = maior juros, false = menor saldo
  }) {
    if (debts.isEmpty) {
      return const DebtStrategyResult(
        totalMonths: 0,
        totalInterestPaid: 0,
        order: [],
      );
    }

    final working = debts
        .where((d) => d.balance > 0)
        .map((d) => _SimDebt(
              id: d.id,
              title: d.title,
              balance: d.balance,
              rate: d.rateMonthly / 100.0,
              minPayment: math.max(d.minPayment, d.balance * (d.rateMonthly / 100.0) + 10),
            ))
        .toList();

    working.sort((a, b) {
      if (avalanche) {
        final rateCmp = b.rate.compareTo(a.rate);
        if (rateCmp != 0) return rateCmp;
        return a.balance.compareTo(b.balance);
      } else {
        return a.balance.compareTo(b.balance);
      }
    });

    final clearedMonths = <String, int>{};
    double totalInterest = 0;
    int month = 0;

    while (working.any((d) => d.balance > 0.01) && month < 360) {
      month++;
      double pool = extraMonthlyBudget;

      // Primeiro aplica juros e pagamento mínimo
      for (final d in working) {
        if (d.balance <= 0.01) {
          pool += d.minPayment; // snowball/avalanche rollover de parcelas já quitadas!
          continue;
        }
        final interest = d.balance * d.rate;
        totalInterest += interest;
        final due = d.balance + interest;
        final paid = math.min(due, d.minPayment);
        d.balance = due - paid;
        if (d.balance <= 0.01) {
          d.balance = 0;
          clearedMonths[d.id] = month;
          pool += (d.minPayment - paid);
        }
      }

      // Depois joga o excedente + parcelas liberadas na dívida prioritária
      for (final d in working) {
        if (d.balance <= 0.01 || pool <= 0) continue;
        final extraApplied = math.min(d.balance, pool);
        d.balance -= extraApplied;
        pool -= extraApplied;
        if (d.balance <= 0.01) {
          d.balance = 0;
          clearedMonths[d.id] = month;
        }
      }
    }

    final steps = working
        .map((d) => PayoffPlanStep(
              debtId: d.id,
              title: d.title,
              balance: debts.firstWhere((x) => x.id == d.id).balance,
              interestRateMonthly: d.rate * 100.0,
              estimatedMonthsToClear: clearedMonths[d.id] ?? month,
            ))
        .toList();

    return DebtStrategyResult(
      totalMonths: month,
      totalInterestPaid: totalInterest,
      order: steps,
    );
  }
}

class _SimDebt {
  final String id;
  final String title;
  double balance;
  final double rate;
  final double minPayment;

  _SimDebt({
    required this.id,
    required this.title,
    required this.balance,
    required this.rate,
    required this.minPayment,
  });
}
