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
  final double upTo; // use double.infinity (or high sentinel) for last bracket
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
  final double netSalary; // Cai na conta corrente
  final double vrNetBenefit;
  final double vaNetBenefit;
  final double otherNonTaxableBenefits;
  final double totalCompensationPackage; // Líquido + VR + VA + Benefícios
  final double fgtsMonthly; // 8% depositado pelo empregador
  final double consignadoMaxMargin; // 35% do líquido base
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

class CltCalculator {
  CltCalculator._();

  /// Tabela INSS progressiva (referência 2025/2026) — editável pelo usuário se desejar
  static const List<InssBracket> defaultInssBrackets = [
    InssBracket(upTo: 1518.00, rate: 0.075),
    InssBracket(upTo: 2793.88, rate: 0.09),
    InssBracket(upTo: 4190.83, rate: 0.12),
    InssBracket(upTo: 8157.41, rate: 0.14),
  ];

  /// Tabela IRRF progressiva mensal (referência vigente com desconto simplificado)
  static const List<IrrfBracket> defaultIrrfBrackets = [
    IrrfBracket(upTo: 2259.20, rate: 0.0, deduction: 0.0),
    IrrfBracket(upTo: 2826.65, rate: 0.075, deduction: 169.44),
    IrrfBracket(upTo: 3751.05, rate: 0.15, deduction: 381.44),
    IrrfBracket(upTo: 4664.68, rate: 0.225, deduction: 662.77),
    IrrfBracket(upTo: double.infinity, rate: 0.275, deduction: 896.00),
  ];

  static const double dependentDeduction = 189.59;
  static const double simplifiedMonthlyDiscount = 564.80;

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

    // 1. Cálculo Progressivo do INSS (faixa por faixa)
    double inss = 0.0;
    double prevLimit = 0.0;
    final steps = <String>[];

    for (final bracket in inssBrackets) {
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
    inss = _round2(inss);

    // 2. Cálculo do IRRF (compara Deduções Legais vs Desconto Simplificado Mensal)
    final legalDeductions =
        inss + (dependentsCount * dependentDeduction) + alimonyDeduction;
    final baseLegal = math.max(0.0, grossTotal - legalDeductions);
    final baseSimplified = math.max(0.0, grossTotal - simplifiedMonthlyDiscount);

    final irrfLegal = _computeIrrfFromBase(baseLegal, irrfBrackets);
    final irrfSimplified = _computeIrrfFromBase(baseSimplified, irrfBrackets);

    final useSimplified = irrfSimplified < irrfLegal;
    final irrf = _round2(useSimplified ? irrfSimplified : irrfLegal);

    // 3. Vale Transporte (até 6% do salário base, limitado ao recebido se informado)
    double vtDiscount = 0.0;
    if (vtEnabled && grossSalary > 0) {
      final sixPercent = grossSalary * 0.06;
      vtDiscount = vtReceived > 0 ? math.min(sixPercent, vtReceived) : sixPercent;
      vtDiscount = _round2(vtDiscount);
    }

    // 4. Demais descontos em folha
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

    // Margem consignável CLT (35% sobre remuneração líquida base: Bruto - INSS - IRRF)
    final netForConsignadoMargin = math.max(0.0, grossTotal - inss - irrf);
    final maxMargin = _round2(netForConsignadoMargin * 0.35);
    final availableMargin =
        _round2(math.max(0.0, maxMargin - consignadoMonthlyTotal));

    // Benefícios líquidos (VR + VA + outros)
    final vrNet = _round2(math.max(0.0, vrBenefit - vrDeduction));
    final vaNet = _round2(math.max(0.0, vaBenefit - vaDeduction));
    final packageTotal =
        _round2(netSalary + vrBenefit + vaBenefit + otherNonTaxableBenefits);

    final fgts = _round2(grossTotal * 0.08);

    return CltCalculationResult(
      grossTotal: _round2(grossTotal),
      inssDiscount: inss,
      inssEffectiveRate: grossTotal > 0 ? (inss / grossTotal) * 100 : 0,
      inssSteps: steps,
      irrfBaseLegal: _round2(baseLegal),
      irrfBaseSimplified: _round2(baseSimplified),
      usedSimplifiedDiscount: useSimplified,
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
