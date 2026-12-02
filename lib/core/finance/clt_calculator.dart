import 'dart:math' as math;

class InssBracket {
  final double upTo;
  final double rate;

  const InssBracket({required this.upTo, required this.rate});

  Map<String, dynamic> toMap() => {'upTo': upTo, 'rate': rate};

  factory InssBracket.fromMap(Map<String, dynamic> map) => InssBracket(
        upTo: (map['upTo'] as num).toDouble(),
        rate: (map['rate'] as num).toDouble(),
      );
}

class IrrfBracket {
  final double upTo;
  final double rate;
  final double deduction;

  const IrrfBracket({
    required this.upTo,
    required this.rate,
    required this.deduction,
  });
}

class CltCalculationResult {
  final double grossTotal;
  final double inssDiscount;
  final double inssEffectiveRate;
  final List<String> inssSteps;
  final double irrfBaseLegal;
  final double irrfBaseSimplified;
  final bool usedSimplifiedDiscount;
  final double irrfDiscount;
  final double irrfEffectiveRate;
  final double vtDiscount;
  final double vrDiscount;
  final double vaDiscount;
  final double healthPlanDiscount;
  final double dentalPlanDiscount;
  final double consignadoDiscount;
  final double otherDeductions;
  final double totalDiscounts;
  final double netSalary;
  final double vrNetBenefit;
  final double vaNetBenefit;
  final double otherNonTaxableBenefits;
  final double totalCompensationPackage;
  final double fgtsMonthly;
  final double consignadoMaxMargin;
  final double consignadoUsedMargin;
  final double consignadoAvailableMargin;

  const CltCalculationResult({
    required this.grossTotal,
    required this.inssDiscount,
    required this.inssEffectiveRate,
    required this.inssSteps,
    required this.irrfBaseLegal,
    required this.irrfBaseSimplified,
    required this.usedSimplifiedDiscount,
    required this.irrfDiscount,
    required this.irrfEffectiveRate,
    required this.vtDiscount,
    required this.vrDiscount,
    required this.vaDiscount,
    required this.healthPlanDiscount,
    required this.dentalPlanDiscount,
    required this.consignadoDiscount,
    required this.otherDeductions,
    required this.totalDiscounts,
    required this.netSalary,
    required this.vrNetBenefit,
    required this.vaNetBenefit,
    required this.otherNonTaxableBenefits,
    required this.totalCompensationPackage,
    required this.fgtsMonthly,
    required this.consignadoMaxMargin,
    required this.consignadoUsedMargin,
    required this.consignadoAvailableMargin,
  });
}

class ThirteenthSalaryResult {
  final int monthsWorked;
  final double proportionalGross;
  final double firstInstallment;
  final double inssDiscount;
  final double irrfDiscount;
  final double secondInstallment;
  final double totalNet;
  final double fgtsTotal;

  const ThirteenthSalaryResult({
    required this.monthsWorked,
    required this.proportionalGross,
    required this.firstInstallment,
    required this.inssDiscount,
    required this.irrfDiscount,
    required this.secondInstallment,
    required this.totalNet,
    required this.fgtsTotal,
  });
}

class VacationResult {
  final int vacationDays;
  final bool sellTenDays;
  final bool advance13thFirst;
  final double vacationGross;
  final double constitutionalOneThird;
  final double abonoGross;
  final double abonoOneThird;
  final double thirteenthAdvance;
  final double inssDiscount;
  final double irrfDiscount;
  final double totalGross;
  final double totalNet;

  const VacationResult({
    required this.vacationDays,
    required this.sellTenDays,
    required this.advance13thFirst,
    required this.vacationGross,
    required this.constitutionalOneThird,
    required this.abonoGross,
    required this.abonoOneThird,
    required this.thirteenthAdvance,
    required this.inssDiscount,
    required this.irrfDiscount,
    required this.totalGross,
    required this.totalNet,
  });
}

class CltCalculator {
  CltCalculator._();

  static const List<InssBracket> defaultInssBrackets = [
    InssBracket(upTo: 1518.00, rate: 0.075),
    InssBracket(upTo: 2793.88, rate: 0.09),
    InssBracket(upTo: 4190.83, rate: 0.12),
    InssBracket(upTo: 8157.41, rate: 0.14),
  ];

  static const List<IrrfBracket> defaultIrrfBrackets = [
    IrrfBracket(upTo: 2259.20, rate: 0.0, deduction: 0.0),
    IrrfBracket(upTo: 2826.65, rate: 0.075, deduction: 169.44),
    IrrfBracket(upTo: 3751.05, rate: 0.15, deduction: 381.44),
    IrrfBracket(upTo: 4664.68, rate: 0.225, deduction: 662.77),
    IrrfBracket(upTo: double.infinity, rate: 0.275, deduction: 896.00),
  ];

  static const double dependentDeduction = 189.59;
  static const double simplifiedMonthlyDiscount = 564.80;

  static ({double inss, List<String> steps}) computeInss(
    double grossTotal, {
    List<InssBracket> brackets = defaultInssBrackets,
  }) {
    double inss = 0.0;
    double prevLimit = 0.0;
    final steps = <String>[];

    for (final bracket in brackets) {
      if (grossTotal <= prevLimit) break;
      final taxableInBracket = math.min(grossTotal, bracket.upTo) - prevLimit;
      if (taxableInBracket > 0) {
        final sliceTax = taxableInBracket * bracket.rate;
        inss += sliceTax;
        steps.add(
          'Faixa até R\$ ${bracket.upTo.toStringAsFixed(2)} (${(bracket.rate * 100).toStringAsFixed(1)}%): R\$ ${sliceTax.toStringAsFixed(2)}',
        );
      }
      prevLimit = bracket.upTo;
    }
    return (inss: _round2(inss), steps: steps);
  }

  static ({
    double irrf,
    double baseLegal,
    double baseSimplified,
    bool usedSimplified,
  }) computeIrrf({
    required double taxableGross,
    required double inss,
    int dependentsCount = 0,
    double alimonyDeduction = 0,
    List<IrrfBracket> brackets = defaultIrrfBrackets,
  }) {
    final legalDeductions =
        inss + (dependentsCount * dependentDeduction) + alimonyDeduction;
    final baseLegal = math.max(0.0, taxableGross - legalDeductions);
    final baseSimplified = math.max(0.0, taxableGross - simplifiedMonthlyDiscount);

    final irrfLegal = _computeIrrfFromBase(baseLegal, brackets);
    final irrfSimplified = _computeIrrfFromBase(baseSimplified, brackets);

    final useSimplified = irrfSimplified < irrfLegal;
    final irrf = _round2(useSimplified ? irrfSimplified : irrfLegal);
    return (
      irrf: irrf,
      baseLegal: _round2(baseLegal),
      baseSimplified: _round2(baseSimplified),
      usedSimplified: useSimplified,
    );
  }

  static CltCalculationResult calculate({
    required double grossSalary,
    double otherTaxableIncome = 0,
    int dependentsCount = 0,
    double alimonyDeduction = 0,
    double vrBenefit = 0,
    double vrDeduction = 0,
    double vaBenefit = 0,
    double vaDeduction = 0,
    double healthPlanDeduction = 0,
    double dentalPlanDeduction = 0,
    bool vtEnabled = false,
    double vtReceived = 0,
    double otherDeductions = 0,
    double otherNonTaxableBenefits = 0,
    double consignadoMonthlyTotal = 0,
    List<InssBracket> inssBrackets = defaultInssBrackets,
    List<IrrfBracket> irrfBrackets = defaultIrrfBrackets,
  }) {
    final grossTotal = math.max(0.0, grossSalary + otherTaxableIncome);

    final inssRes = computeInss(grossTotal, brackets: inssBrackets);
    final inss = inssRes.inss;

    final irrfRes = computeIrrf(
      taxableGross: grossTotal,
      inss: inss,
      dependentsCount: dependentsCount,
      alimonyDeduction: alimonyDeduction,
      brackets: irrfBrackets,
    );
    final irrf = irrfRes.irrf;

    double vtDiscount = 0.0;
    if (vtEnabled && grossSalary > 0) {
      final sixPercent = grossSalary * 0.06;
      vtDiscount = vtReceived > 0 ? math.min(sixPercent, vtReceived) : sixPercent;
      vtDiscount = _round2(vtDiscount);
    }

    final totalDiscounts = _round2(
      inss +
          irrf +
          vtDiscount +
          vrDeduction +
          vaDeduction +
          healthPlanDeduction +
          dentalPlanDeduction +
          consignadoMonthlyTotal +
          otherDeductions,
    );

    final netSalary = _round2(math.max(0.0, grossTotal - totalDiscounts));

    final netForConsignadoMargin = math.max(0.0, grossTotal - inss - irrf);
    final maxMargin = _round2(netForConsignadoMargin * 0.35);
    final availableMargin =
        _round2(math.max(0.0, maxMargin - consignadoMonthlyTotal));

    final vrNet = _round2(math.max(0.0, vrBenefit - vrDeduction));
    final vaNet = _round2(math.max(0.0, vaBenefit - vaDeduction));
    final packageTotal =
        _round2(netSalary + vrBenefit + vaBenefit + otherNonTaxableBenefits);

    final fgts = _round2(grossTotal * 0.08);

    return CltCalculationResult(
      grossTotal: _round2(grossTotal),
      inssDiscount: inss,
      inssEffectiveRate: grossTotal > 0 ? (inss / grossTotal) * 100 : 0,
      inssSteps: inssRes.steps,
      irrfBaseLegal: irrfRes.baseLegal,
      irrfBaseSimplified: irrfRes.baseSimplified,
      usedSimplifiedDiscount: irrfRes.usedSimplified,
      irrfDiscount: irrf,
      irrfEffectiveRate: grossTotal > 0 ? (irrf / grossTotal) * 100 : 0,
      vtDiscount: vtDiscount,
      vrDiscount: _round2(vrDeduction),
      vaDiscount: _round2(vaDeduction),
      healthPlanDiscount: _round2(healthPlanDeduction),
      dentalPlanDiscount: _round2(dentalPlanDeduction),
      consignadoDiscount: _round2(consignadoMonthlyTotal),
      otherDeductions: _round2(otherDeductions),
      totalDiscounts: totalDiscounts,
      netSalary: netSalary,
      vrNetBenefit: vrNet,
      vaNetBenefit: vaNet,
      otherNonTaxableBenefits: _round2(otherNonTaxableBenefits),
      totalCompensationPackage: packageTotal,
      fgtsMonthly: fgts,
      consignadoMaxMargin: maxMargin,
      consignadoUsedMargin: _round2(consignadoMonthlyTotal),
      consignadoAvailableMargin: availableMargin,
    );
  }

  /// Calculadora completa de 13º Salário CLT (1ª e 2ª parcelas com INSS e IRRF exclusivos)
  static ThirteenthSalaryResult calculate13thSalary({
    required double grossSalary,
    double averageExtras = 0,
    int monthsWorked = 12,
    int dependentsCount = 0,
    double alimonyDeduction = 0,
  }) {
    final safeMonths = monthsWorked.clamp(1, 12);
    final base = math.max(0.0, grossSalary + averageExtras);
    final propGross = _round2(base * (safeMonths / 12.0));
    final first = _round2(propGross / 2.0);

    final inss = computeInss(propGross).inss;
    final irrf = computeIrrf(
      taxableGross: propGross,
      inss: inss,
      dependentsCount: dependentsCount,
      alimonyDeduction: alimonyDeduction,
    ).irrf;

    final second = _round2(math.max(0.0, propGross - first - inss - irrf));
    return ThirteenthSalaryResult(
      monthsWorked: safeMonths,
      proportionalGross: propGross,
      firstInstallment: first,
      inssDiscount: inss,
      irrfDiscount: irrf,
      secondInstallment: second,
      totalNet: _round2(first + second),
      fgtsTotal: _round2(propGross * 0.08),
    );
  }

  /// Calculadora completa de Férias CLT (dias, 1/3 constitucional, abono pecuniário isento e adiantamento 13º)
  static VacationResult calculateVacation({
    required double grossSalary,
    double averageExtras = 0,
    int vacationDays = 30,
    bool sellTenDays = false,
    bool advance13thFirst = false,
    int dependentsCount = 0,
    double alimonyDeduction = 0,
  }) {
    final effectiveDays =
        sellTenDays ? math.min(20, vacationDays.clamp(10, 30)) : vacationDays.clamp(10, 30);
    final base = math.max(0.0, grossSalary + averageExtras);

    final vacGross = _round2(base * (effectiveDays / 30.0));
    final oneThird = _round2(vacGross / 3.0);
    final taxableTotal = _round2(vacGross + oneThird);

    // Abono pecuniário (venda de 10 dias + 1/3 do abono) é isento de INSS e IRRF na CLT
    final abonoGross = sellTenDays ? _round2(base * (10.0 / 30.0)) : 0.0;
    final abonoOneThird = sellTenDays ? _round2(abonoGross / 3.0) : 0.0;

    final advance13th = advance13thFirst ? _round2(base * 0.5) : 0.0;

    final inss = computeInss(taxableTotal).inss;
    final irrf = computeIrrf(
      taxableGross: taxableTotal,
      inss: inss,
      dependentsCount: dependentsCount,
      alimonyDeduction: alimonyDeduction,
    ).irrf;

    final totalGross =
        _round2(taxableTotal + abonoGross + abonoOneThird + advance13th);
    final totalNet = _round2(math.max(0.0, totalGross - inss - irrf));

    return VacationResult(
      vacationDays: effectiveDays,
      sellTenDays: sellTenDays,
      advance13thFirst: advance13thFirst,
      vacationGross: vacGross,
      constitutionalOneThird: oneThird,
      abonoGross: abonoGross,
      abonoOneThird: abonoOneThird,
      thirteenthAdvance: advance13th,
      inssDiscount: inss,
      irrfDiscount: irrf,
      totalGross: totalGross,
      totalNet: totalNet,
    );
  }

  static double _computeIrrfFromBase(double base, List<IrrfBracket> brackets) {
    for (final bracket in brackets) {
      if (base <= bracket.upTo) {
        return math.max(0.0, (base * bracket.rate) - bracket.deduction);
      }
    }
    return 0.0;
  }

  static double _round2(double v) => (v * 100).roundToDouble() / 100.0;
}
