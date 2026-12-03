import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/finance/clt_calculator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';

class PayrollScreen extends StatefulWidget {
  final FinanceController controller;

  const PayrollScreen({super.key, required this.controller});

  @override
  State<PayrollScreen> createState() => _PayrollScreenState();
}

class _PayrollScreenState extends State<PayrollScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  late TextEditingController _titleCtrl;
  late TextEditingController _grossCtrl;
  late TextEditingController _otherTaxCtrl;
  late TextEditingController _dependentsCtrl;
  late TextEditingController _alimonyCtrl;

  // VR em percentual + VA
  late TextEditingController _vrBenefitCtrl;
  late TextEditingController _vrPctCtrl;
  late TextEditingController _vaBenefitCtrl;
  late TextEditingController _vaDedCtrl;

  // Convênio Médico (Unitário x Vidas + Coparticipação) e Odonto (Unitário x Vidas)
  late TextEditingController _healthUnitCtrl;
  late TextEditingController _healthLivesCtrl;
  late TextEditingController _healthCopayCtrl;
  late TextEditingController _dentalUnitCtrl;
  late TextEditingController _dentalLivesCtrl;

  late TextEditingController _vtRecCtrl;
  late TextEditingController _otherDedCtrl;
  late TextEditingController _otherNonTaxCtrl;

  // Calculadoras 13º e Férias
  final _extrasAvgCtrl = TextEditingController(text: '0,00');
  int _months13th = 12;
  int _vacationDays = 30;
  bool _sellTenDays = false;
  bool _advance13thInVacation = false;

  bool _vtEnabled = false;
  bool _autoConsignado = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _syncFromModel(widget.controller.payroll);
      _loaded = true;
    }
  }

  void _syncFromModel(PayrollProfileModel? p) {
    String fmt(double v) =>
        v == 0 ? '' : v.toStringAsFixed(2).replaceAll('.', ',');
    _titleCtrl =
        TextEditingController(text: p?.title ?? 'Salário CLT Principal');
    _grossCtrl = TextEditingController(text: fmt(p?.grossSalary ?? 0));
    _otherTaxCtrl =
        TextEditingController(text: fmt(p?.otherTaxableIncome ?? 0));
    _dependentsCtrl =
        TextEditingController(text: '${p?.dependentsCount ?? 0}');
    _alimonyCtrl =
        TextEditingController(text: fmt(p?.alimonyDeduction ?? 0));

    _vrBenefitCtrl = TextEditingController(text: fmt(p?.vrBenefit ?? 0));
    _vrPctCtrl = TextEditingController(
      text: (p?.vrDeductionPercent ?? 0) == 0
          ? ''
          : (p!.vrDeductionPercent).toStringAsFixed(1).replaceAll('.', ','),
    );
    _vaBenefitCtrl = TextEditingController(text: fmt(p?.vaBenefit ?? 0));
    _vaDedCtrl = TextEditingController(text: fmt(p?.vaDeduction ?? 0));

    _healthUnitCtrl =
        TextEditingController(text: fmt(p?.healthPlanUnitValue ?? 0));
    _healthLivesCtrl =
        TextEditingController(text: '${p?.healthPlanLives ?? 1}');
    _healthCopayCtrl =
        TextEditingController(text: fmt(p?.healthPlanCopay ?? 0));
    _dentalUnitCtrl =
        TextEditingController(text: fmt(p?.dentalPlanUnitValue ?? 0));
    _dentalLivesCtrl =
        TextEditingController(text: '${p?.dentalPlanLives ?? 1}');

    _vtRecCtrl = TextEditingController(text: fmt(p?.vtReceived ?? 0));
    _otherDedCtrl = TextEditingController(text: fmt(p?.otherDeductions ?? 0));
    _otherNonTaxCtrl =
        TextEditingController(text: fmt(p?.otherNonTaxableBenefits ?? 0));
    _vtEnabled = p?.vtEnabled ?? false;
    _autoConsignado = p?.autoIncludeConsignado ?? true;
  }

  double _val(TextEditingController c) => AxisFormat.parseMoney(c.text) ?? 0.0;
  int _intVal(TextEditingController c, {int min = 0}) {
    final v = int.tryParse(c.text.trim()) ?? min;
    return v < min ? min : v;
  }

  PayrollProfileModel _buildDraftModel() {
    final existing = widget.controller.payroll;
    final vrBen = _val(_vrBenefitCtrl);
    final vrPct = _val(_vrPctCtrl);
    final vrDed = vrBen * (vrPct / 100.0);

    final healthUnit = _val(_healthUnitCtrl);
    final healthLives = _intVal(_healthLivesCtrl, min: 1);
    final healthCopay = _val(_healthCopayCtrl);
    final healthTotal = (healthUnit * healthLives) + healthCopay;

    final dentalUnit = _val(_dentalUnitCtrl);
    final dentalLives = _intVal(_dentalLivesCtrl, min: 1);
    final dentalTotal = dentalUnit * dentalLives;

    return PayrollProfileModel(
      id: existing?.id ?? 'payroll_main',
      title: _titleCtrl.text.trim().isEmpty
          ? 'Salário CLT Principal'
          : _titleCtrl.text.trim(),
      grossSalary: _val(_grossCtrl),
      otherTaxableIncome: _val(_otherTaxCtrl),
      dependentsCount: _intVal(_dependentsCtrl, min: 0),
      alimonyDeduction: _val(_alimonyCtrl),
      vrBenefit: vrBen,
      vrDeduction: vrDed,
      vrDeductionPercent: vrPct,
      vaBenefit: _val(_vaBenefitCtrl),
      vaDeduction: _val(_vaDedCtrl),
      healthPlanDeduction: healthTotal,
      healthPlanUnitValue: healthUnit,
      healthPlanLives: healthLives,
      healthPlanCopay: healthCopay,
      dentalPlanDeduction: dentalTotal,
      dentalPlanUnitValue: dentalUnit,
      dentalPlanLives: dentalLives,
      vtEnabled: _vtEnabled,
      vtReceived: _val(_vtRecCtrl),
      otherDeductions: _val(_otherDedCtrl),
      otherNonTaxableBenefits: _val(_otherNonTaxCtrl),
      autoIncludeConsignado: _autoConsignado,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  CltCalculationResult _liveCalculate() {
    final draft = _buildDraftModel();
    return CltCalculator.calculate(
      grossSalary: draft.grossSalary,
      otherTaxableIncome: draft.otherTaxableIncome,
      dependentsCount: draft.dependentsCount,
      alimonyDeduction: draft.alimonyDeduction,
      vrBenefit: draft.vrBenefit,
      vrDeduction: draft.effectiveVrDeduction,
      vaBenefit: draft.vaBenefit,
      vaDeduction: draft.vaDeduction,
      healthPlanDeduction: draft.effectiveHealthPlanDeduction,
      dentalPlanDeduction: draft.effectiveDentalPlanDeduction,
      vtEnabled: draft.vtEnabled,
      vtReceived: draft.vtReceived,
      otherDeductions: draft.otherDeductions,
      otherNonTaxableBenefits: draft.otherNonTaxableBenefits,
      consignadoMonthlyTotal:
          _autoConsignado ? widget.controller.activeConsignadoMonthlyTotal : 0,
    );
  }

  Future<void> _savePayroll() async {
    await widget.controller.savePayroll(_buildDraftModel());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Holerite CLT salvo!')),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleCtrl.dispose();
    _grossCtrl.dispose();
    _otherTaxCtrl.dispose();
    _dependentsCtrl.dispose();
    _alimonyCtrl.dispose();
    _vrBenefitCtrl.dispose();
    _vrPctCtrl.dispose();
    _vaBenefitCtrl.dispose();
    _vaDedCtrl.dispose();
    _healthUnitCtrl.dispose();
    _healthLivesCtrl.dispose();
    _healthCopayCtrl.dispose();
    _dentalUnitCtrl.dispose();
    _dentalLivesCtrl.dispose();
    _vtRecCtrl.dispose();
    _otherDedCtrl.dispose();
    _otherNonTaxCtrl.dispose();
    _extrasAvgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 940;
    final calc = _liveCalculate();
    final draft = _buildDraftModel();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            isWide ? AxisSpace.xl : AxisSpace.lg,
            AxisSpace.md,
            isWide ? AxisSpace.xl : AxisSpace.lg,
            AxisSpace.xs,
          ),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: AxisColors.border,
            indicatorColor: AxisColors.accent,
            labelColor: AxisColors.textPrimary,
            unselectedLabelColor: AxisColors.textMuted,
            tabs: const [
              Tab(text: 'Holerite Mensal'),
              Tab(text: '13º Salário'),
              Tab(text: 'Férias CLT'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildMonthlyPayrollTab(isWide, draft, calc),
              _build13thTab(isWide, draft),
              _buildVacationTab(isWide, draft),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyPayrollTab(
    bool isWide,
    PayrollProfileModel draft,
    CltCalculationResult calc,
  ) {
    final marginUsedPct = calc.consignadoMaxMargin > 0
        ? (calc.consignadoUsedMargin / calc.consignadoMaxMargin).clamp(0.0, 1.0)
        : 0.0;

    final formCard = AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Folha Salarial CLT',
            subtitle:
                'INSS progressivo, IRRF, VR em %, convênios por vidas e coparticipação',
          ),
          const SizedBox(height: AxisSpace.lg),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Empresa / Fonte'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AxisSpace.md),
          Row(
            children: [
              Expanded(child: _moneyField(_grossCtrl, 'Salário Bruto (R\$)')),
              const SizedBox(width: AxisSpace.md),
              Expanded(
                  child: _moneyField(_otherTaxCtrl, 'Adicionais / HE (R\$)')),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dependentsCtrl,
                  style: AxisTheme.mono(size: 13),
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Dependentes IR'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AxisSpace.md),
              Expanded(child: _moneyField(_alimonyCtrl, 'Pensão (R\$)')),
            ],
          ),
          const Divider(height: AxisSpace.xl, color: AxisColors.border),
          Text(
            'VALE REFEIÇÃO (VR) & VALE ALIMENTAÇÃO (VA)',
            style: AxisTheme.capsLabel(),
          ),
          const SizedBox(height: AxisSpace.md),
          Row(
            children: [
              Expanded(child: _moneyField(_vrBenefitCtrl, 'VR Recebido (R\$)')),
              const SizedBox(width: AxisSpace.md),
              Expanded(
                child: _moneyField(_vrPctCtrl, 'Desconto VR (%)'),
              ),
            ],
          ),
          if (draft.vrBenefit > 0)
            Padding(
              padding: const EdgeInsets.only(top: AxisSpace.xs),
              child: Text(
                'Desconto em folha do VR: ${AxisFormat.brl(draft.effectiveVrDeduction)} (${draft.vrDeductionPercent.toStringAsFixed(1)}%)',
                style: AxisTheme.mono(size: 11.5, color: AxisColors.textMuted),
              ),
            ),
          const SizedBox(height: AxisSpace.md),
          Row(
            children: [
              Expanded(child: _moneyField(_vaBenefitCtrl, 'VA Recebido (R\$)')),
              const SizedBox(width: AxisSpace.md),
              Expanded(child: _moneyField(_vaDedCtrl, 'Desconto VA (R\$)')),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          _moneyField(_otherNonTaxCtrl, 'Outros Benefícios Líquidos (R\$)'),
          const Divider(height: AxisSpace.xl, color: AxisColors.border),
          Text(
            'CONVÊNIO MÉDICO & ODONTOLÓGICO',
            style: AxisTheme.capsLabel(),
          ),
          const SizedBox(height: AxisSpace.md),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 430) {
                return Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child:
                          _moneyField(_healthUnitCtrl, 'Médico: Unitário (R\$)'),
                    ),
                    const SizedBox(width: AxisSpace.sm),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _healthLivesCtrl,
                        style: AxisTheme.mono(size: 13),
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Vidas / Dep.'),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: AxisSpace.sm),
                    Expanded(
                      flex: 3,
                      child: _moneyField(_healthCopayCtrl, 'Coparticipação'),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _moneyField(
                            _healthUnitCtrl, 'Médico: Unitário (R\$)'),
                      ),
                      const SizedBox(width: AxisSpace.sm),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _healthLivesCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Vidas / Dep.'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  _moneyField(_healthCopayCtrl, 'Coparticipação Médica (R\$)'),
                ],
              );
            },
          ),
          if (draft.effectiveHealthPlanDeduction > 0)
            Padding(
              padding: const EdgeInsets.only(top: AxisSpace.xs),
              child: Text(
                'Total Convênio Médico: ${AxisFormat.brl(draft.effectiveHealthPlanDeduction)} (${draft.healthPlanLives}x ${AxisFormat.brl(draft.healthPlanUnitValue)} + ${AxisFormat.brl(draft.healthPlanCopay)} copart.)',
                style: AxisTheme.mono(size: 11.5, color: AxisColors.textMuted),
              ),
            ),
          const SizedBox(height: AxisSpace.md),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _moneyField(_dentalUnitCtrl, 'Odonto: Unitário (R\$)'),
              ),
              const SizedBox(width: AxisSpace.sm),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _dentalLivesCtrl,
                  style: AxisTheme.mono(size: 13),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Vidas / Dep.'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          if (draft.effectiveDentalPlanDeduction > 0)
            Padding(
              padding: const EdgeInsets.only(top: AxisSpace.xs),
              child: Text(
                'Total Convênio Odonto: ${AxisFormat.brl(draft.effectiveDentalPlanDeduction)} (${draft.dentalPlanLives}x ${AxisFormat.brl(draft.dentalPlanUnitValue)})',
                style: AxisTheme.mono(size: 11.5, color: AxisColors.textMuted),
              ),
            ),
          const Divider(height: AxisSpace.xl, color: AxisColors.border),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Vale Transporte (6% do bruto)',
              style: TextStyle(fontSize: 13),
            ),
            value: _vtEnabled,
            onChanged: (v) => setState(() => _vtEnabled = v),
          ),
          if (_vtEnabled) ...[
            _moneyField(_vtRecCtrl, 'VT Recebido (teto do desconto)'),
            const SizedBox(height: AxisSpace.md),
          ],
          _moneyField(_otherDedCtrl, 'Outros descontos (R\$)'),
          const SizedBox(height: AxisSpace.xs),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Integrar Consignado CLT ativo',
              style: TextStyle(fontSize: 13),
            ),
            subtitle: Text(
              'Parcelas ativas: ${AxisFormat.brl(widget.controller.activeConsignadoMonthlyTotal)}',
              style: AxisTheme.mono(size: 11.5, color: AxisColors.textMuted),
            ),
            value: _autoConsignado,
            onChanged: (v) => setState(() => _autoConsignado = v),
          ),
          const SizedBox(height: AxisSpace.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _savePayroll,
              icon: const Icon(LucideIcons.check, size: 15),
              label: const Text('Salvar Holerite'),
            ),
          ),
        ],
      ),
    );

    final benefitsAndPlansDiscount = calc.healthPlanDiscount +
        calc.dentalPlanDiscount +
        calc.vtDiscount +
        calc.vrDiscount +
        calc.vaDiscount +
        calc.otherDeductions;

    final breakdownRows = <({String label, double value, Color color})>[
      (label: 'Salário Líquido', value: calc.netSalary, color: AxisColors.emerald),
      (label: 'INSS', value: calc.inssDiscount, color: AxisColors.amber),
      (label: 'IRRF', value: calc.irrfDiscount, color: AxisColors.amber),
      (
        label: 'Convênios / VR / VT / Outros',
        value: benefitsAndPlansDiscount,
        color: AxisColors.slate,
      ),
      if (calc.consignadoDiscount > 0)
        (
          label: 'Consignado CLT',
          value: calc.consignadoDiscount,
          color: AxisColors.rose,
        ),
    ];

    final summaryCard = Column(
      children: [
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AxisSectionHeader(
                title: 'Resumo Líquido',
                subtitle: 'Valor exato que entra na conta e benefícios',
                trailing: ElevatedButton.icon(
                  onPressed: calc.netSalary <= 0
                      ? null
                      : () async {
                          await _savePayroll();
                          await widget.controller.postSalaryAndVrToMonth();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Salário e VR lançados em ${AxisFormat.monthYearLabel(widget.controller.selectedMonth)}!',
                                ),
                              ),
                            );
                          }
                        },
                  icon: const Icon(LucideIcons.arrowDownLeft, size: 15),
                  label: const Text('Lançar no Mês'),
                ),
              ),
              const SizedBox(height: AxisSpace.md),
              ResponsiveKpiGrid(
                desktopColumns: 2,
                tabletColumns: 2,
                mobileColumns: 1,
                children: [
                  AxisKpiTile(
                    label: 'Salário Líquido em Conta',
                    value: AxisFormat.brl(calc.netSalary),
                    subtitle: 'Descontos: ${AxisFormat.brl(calc.totalDiscounts)}',
                    emphasizeValue: true,
                  ),
                  AxisKpiTile(
                    label: 'Pacote Total (Líq + VR/VA)',
                    value: AxisFormat.brl(calc.totalCompensationPackage),
                    subtitle:
                        'VR+VA líq.: ${AxisFormat.brl(calc.vrNetBenefit + calc.vaNetBenefit)}',
                    deltaText: calc.grossTotal > 0
                        ? '${((calc.netSalary / calc.grossTotal) * 100).toStringAsFixed(0)}% líq.'
                        : null,
                    deltaPositive: true,
                  ),
                ],
              ),
              if (calc.grossTotal > 0) ...[
                const SizedBox(height: AxisSpace.lg),
                Text('COMPOSIÇÃO DO BRUTO', style: AxisTheme.capsLabel()),
                const SizedBox(height: AxisSpace.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AxisRadius.sm),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        for (var i = 0; i < breakdownRows.length; i++)
                          if (breakdownRows[i].value > 0)
                            Expanded(
                              flex: (((breakdownRows[i].value /
                                              calc.grossTotal) *
                                          1000)
                                      .round())
                                  .clamp(1, 1000),
                              child: Container(
                                margin: EdgeInsets.only(
                                  right: i < breakdownRows.length - 1 ? 1.5 : 0,
                                ),
                                color: breakdownRows[i].color,
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AxisSpace.md),
                for (var i = 0; i < breakdownRows.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _HolLine(
                    breakdownRows[i].label,
                    breakdownRows[i].value,
                    calc.grossTotal > 0
                        ? (breakdownRows[i].value / calc.grossTotal) * 100
                        : 0,
                    breakdownRows[i].color,
                  ),
                ],
                const Divider(height: AxisSpace.lg, color: AxisColors.border),
                Text(
                  calc.usedSimplifiedDiscount
                      ? 'IRRF com Desconto Simplificado (R\$ 564,80).'
                      : 'IRRF pelas Deduções Legais (INSS + Dep. + Pensão).',
                  style: const TextStyle(
                    color: AxisColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.md),
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MARGEM CONSIGNÁVEL (35%) & FGTS',
                style: AxisTheme.capsLabel(),
              ),
              const SizedBox(height: AxisSpace.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Usada: ${AxisFormat.brl(calc.consignadoUsedMargin)} / ${AxisFormat.brl(calc.consignadoMaxMargin)}',
                      style: AxisTheme.mono(
                        size: 12,
                        color: AxisColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    'Livre: ${AxisFormat.brl(calc.consignadoAvailableMargin)}',
                    style: AxisTheme.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: AxisColors.emerald,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AxisSpace.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AxisRadius.sm),
                child: LinearProgressIndicator(
                  value: marginUsedPct,
                  minHeight: 4,
                  backgroundColor: AxisColors.surface2,
                  valueColor: AlwaysStoppedAnimation(
                    marginUsedPct > 0.8 ? AxisColors.rose : AxisColors.accent,
                  ),
                ),
              ),
              const Divider(height: AxisSpace.xl, color: AxisColors.border),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Depósito FGTS mensal (8%)',
                      style: TextStyle(color: AxisColors.textMuted, fontSize: 12),
                    ),
                  ),
                  Text(
                    AxisFormat.brl(calc.fgtsMonthly),
                    style: AxisTheme.mono(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AxisColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: formCard),
              const SizedBox(width: AxisSpace.lg),
              Expanded(flex: 6, child: summaryCard),
            ],
          )
        else ...[
          summaryCard,
          const SizedBox(height: AxisSpace.lg),
          formCard,
        ],
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _build13thTab(bool isWide, PayrollProfileModel draft) {
    final res = CltCalculator.calculate13thSalary(
      grossSalary: draft.grossSalary,
      averageExtras: _val(_extrasAvgCtrl),
      monthsWorked: _months13th,
      dependentsCount: draft.dependentsCount,
      alimonyDeduction: draft.alimonyDeduction,
    );

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AxisSectionHeader(
                title: 'Calculadora de 13º Salário CLT',
                subtitle:
                    'Calcula 1ª parcela (sem descontos) e 2ª parcela (com INSS e IRRF exclusivos)',
              ),
              const SizedBox(height: AxisSpace.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final sliderCol = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Meses trabalhados no ano: $_months13th/12',
                        style: AxisTheme.mono(
                          size: 12,
                          color: AxisColors.textSecondary,
                        ),
                      ),
                      Slider(
                        value: _months13th.toDouble(),
                        min: 1,
                        max: 12,
                        divisions: 11,
                        activeColor: AxisColors.accent,
                        label: '$_months13th meses',
                        onChanged: (v) =>
                            setState(() => _months13th = v.round()),
                      ),
                    ],
                  );
                  final extrasField = _moneyField(
                    _extrasAvgCtrl,
                    'Média de Extras/Comissões (R\$)',
                  );
                  if (constraints.maxWidth >= 520) {
                    return Row(
                      children: [
                        Expanded(child: sliderCol),
                        const SizedBox(width: AxisSpace.md),
                        Expanded(child: extrasField),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      sliderCol,
                      const SizedBox(height: AxisSpace.md),
                      extrasField,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        ResponsiveKpiGrid(
          desktopColumns: 3,
          tabletColumns: 3,
          mobileColumns: 1,
          children: [
            AxisKpiTile(
              label: '1ª Parcela (até 30/Nov)',
              value: AxisFormat.brl(res.firstInstallment),
              subtitle: '50% do bruto proporcional',
            ),
            AxisKpiTile(
              label: '2ª Parcela (até 20/Dez)',
              value: AxisFormat.brl(res.secondInstallment),
              subtitle:
                  'INSS ${AxisFormat.brl(res.inssDiscount)} • IRRF ${AxisFormat.brl(res.irrfDiscount)}',
            ),
            AxisKpiTile(
              label: 'Total Líquido do 13º',
              value: AxisFormat.brl(res.totalNet),
              subtitle:
                  'Bruto: ${AxisFormat.brl(res.proportionalGross)} • FGTS: ${AxisFormat.brl(res.fgtsTotal)}',
              emphasizeValue: true,
            ),
          ],
        ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildVacationTab(bool isWide, PayrollProfileModel draft) {
    final res = CltCalculator.calculateVacation(
      grossSalary: draft.grossSalary,
      averageExtras: _val(_extrasAvgCtrl),
      vacationDays: _vacationDays,
      sellTenDays: _sellTenDays,
      advance13thFirst: _advance13thInVacation,
      dependentsCount: draft.dependentsCount,
      alimonyDeduction: draft.alimonyDeduction,
    );

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AxisSectionHeader(
                title: 'Calculadora de Férias CLT',
                subtitle:
                    'Inclui 1/3 constitucional, venda de 10 dias (abono isento) e adiantamento do 13º',
              ),
              const SizedBox(height: AxisSpace.md),
              Wrap(
                spacing: AxisSpace.sm,
                runSpacing: AxisSpace.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Dias de descanso:',
                    style: TextStyle(
                      color: AxisColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  for (final d in [10, 15, 20, 30])
                    ChoiceChip(
                      label: Text('$d dias'),
                      selected: _vacationDays == d,
                      onSelected: (_) => setState(() => _vacationDays = d),
                    ),
                ],
              ),
              const SizedBox(height: AxisSpace.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Vender 10 dias (Abono Pecuniário — isento de IR/INSS)',
                  style: TextStyle(fontSize: 13),
                ),
                value: _sellTenDays,
                onChanged: (v) => setState(() {
                  _sellTenDays = v;
                  if (v && _vacationDays > 20) _vacationDays = 20;
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Adiantar 1ª parcela do 13º nas férias',
                  style: TextStyle(fontSize: 13),
                ),
                value: _advance13thInVacation,
                onChanged: (v) => setState(() => _advance13thInVacation = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        ResponsiveKpiGrid(
          desktopColumns: 3,
          tabletColumns: 3,
          mobileColumns: 1,
          children: [
            AxisKpiTile(
              label: 'Férias (${res.vacationDays}d) + 1/3',
              value: AxisFormat.brl(
                  res.vacationGross + res.constitutionalOneThird),
              subtitle:
                  'Base ${AxisFormat.brl(res.vacationGross)} + 1/3 ${AxisFormat.brl(res.constitutionalOneThird)}',
            ),
            AxisKpiTile(
              label: 'Descontos (INSS + IRRF)',
              value: AxisFormat.brl(res.inssDiscount + res.irrfDiscount),
              subtitle:
                  'INSS ${AxisFormat.brl(res.inssDiscount)} • IRRF ${AxisFormat.brl(res.irrfDiscount)}',
            ),
            AxisKpiTile(
              label: 'Líquido das Férias',
              value: AxisFormat.brl(res.totalNet),
              subtitle: res.sellTenDays
                  ? 'Inclui abono isento: ${AxisFormat.brl(res.abonoGross + res.abonoOneThird)}'
                  : (res.advance13thFirst
                      ? 'Inclui 13º: ${AxisFormat.brl(res.thirteenthAdvance)}'
                      : 'Valor líquido a cair na conta'),
              emphasizeValue: true,
            ),
          ],
        ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _moneyField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: AxisTheme.mono(size: 13),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, hintText: '0,00'),
      onChanged: (_) => setState(() {}),
    );
  }
}

class _HolLine extends StatelessWidget {
  final String label;
  final double value;
  final double pct;
  final Color color;

  const _HolLine(this.label, this.value, this.pct, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AxisSpace.sm),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AxisRadius.sm),
            ),
          ),
          const SizedBox(width: AxisSpace.sm),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AxisColors.textSecondary,
                fontSize: 12.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AxisSpace.sm),
          Text(
            '${pct.toStringAsFixed(1)}%',
            style: AxisTheme.mono(size: 11, color: AxisColors.textMuted),
          ),
          const SizedBox(width: AxisSpace.md),
          Text(
            AxisFormat.brl(value),
            style: AxisTheme.mono(
              size: 12.5,
              weight: FontWeight.w600,
              color: AxisColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
