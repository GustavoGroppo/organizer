import 'package:fl_chart/fl_chart.dart';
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

class _PayrollScreenState extends State<PayrollScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _grossCtrl;
  late TextEditingController _otherTaxCtrl;
  late TextEditingController _dependentsCtrl;
  late TextEditingController _alimonyCtrl;
  late TextEditingController _vrBenefitCtrl;
  late TextEditingController _vrDedCtrl;
  late TextEditingController _vaBenefitCtrl;
  late TextEditingController _vaDedCtrl;
  late TextEditingController _healthCtrl;
  late TextEditingController _dentalCtrl;
  late TextEditingController _vtRecCtrl;
  late TextEditingController _otherDedCtrl;
  late TextEditingController _otherNonTaxCtrl;

  bool _vtEnabled = false;
  bool _autoConsignado = true;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _syncFromModel(widget.controller.payroll);
      _loaded = true;
    }
  }

  void _syncFromModel(PayrollProfileModel? p) {
    String fmt(double v) => v == 0 ? '' : v.toStringAsFixed(2).replaceAll('.', ',');
    _titleCtrl = TextEditingController(text: p?.title ?? 'Salário CLT Principal');
    _grossCtrl = TextEditingController(text: fmt(p?.grossSalary ?? 0));
    _otherTaxCtrl = TextEditingController(text: fmt(p?.otherTaxableIncome ?? 0));
    _dependentsCtrl = TextEditingController(text: '${p?.dependentsCount ?? 0}');
    _alimonyCtrl = TextEditingController(text: fmt(p?.alimonyDeduction ?? 0));
    _vrBenefitCtrl = TextEditingController(text: fmt(p?.vrBenefit ?? 0));
    _vrDedCtrl = TextEditingController(text: fmt(p?.vrDeduction ?? 0));
    _vaBenefitCtrl = TextEditingController(text: fmt(p?.vaBenefit ?? 0));
    _vaDedCtrl = TextEditingController(text: fmt(p?.vaDeduction ?? 0));
    _healthCtrl = TextEditingController(text: fmt(p?.healthPlanDeduction ?? 0));
    _dentalCtrl = TextEditingController(text: fmt(p?.dentalPlanDeduction ?? 0));
    _vtRecCtrl = TextEditingController(text: fmt(p?.vtReceived ?? 0));
    _otherDedCtrl = TextEditingController(text: fmt(p?.otherDeductions ?? 0));
    _otherNonTaxCtrl =
        TextEditingController(text: fmt(p?.otherNonTaxableBenefits ?? 0));
    _vtEnabled = p?.vtEnabled ?? false;
    _autoConsignado = p?.autoIncludeConsignado ?? true;
  }

  double _val(TextEditingController c) => AxisFormat.parseMoney(c.text) ?? 0.0;

  PayrollProfileModel _buildDraftModel() {
    final existing = widget.controller.payroll;
    return PayrollProfileModel(
      id: existing?.id ?? 'payroll_main',
      title: _titleCtrl.text.trim().isEmpty
          ? 'Salário CLT Principal'
          : _titleCtrl.text.trim(),
      grossSalary: _val(_grossCtrl),
      otherTaxableIncome: _val(_otherTaxCtrl),
      dependentsCount: int.tryParse(_dependentsCtrl.text.trim()) ?? 0,
      alimonyDeduction: _val(_alimonyCtrl),
      vrBenefit: _val(_vrBenefitCtrl),
      vrDeduction: _val(_vrDedCtrl),
      vaBenefit: _val(_vaBenefitCtrl),
      vaDeduction: _val(_vaDedCtrl),
      healthPlanDeduction: _val(_healthCtrl),
      dentalPlanDeduction: _val(_dentalCtrl),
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
      vrDeduction: draft.vrDeduction,
      vaBenefit: draft.vaBenefit,
      vaDeduction: draft.vaDeduction,
      healthPlanDeduction: draft.healthPlanDeduction,
      dentalPlanDeduction: draft.dentalPlanDeduction,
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
        const SnackBar(content: Text('Holerite CLT salvo e atualizado!')),
      );
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _grossCtrl.dispose();
    _otherTaxCtrl.dispose();
    _dependentsCtrl.dispose();
    _alimonyCtrl.dispose();
    _vrBenefitCtrl.dispose();
    _vrDedCtrl.dispose();
    _vaBenefitCtrl.dispose();
    _vaDedCtrl.dispose();
    _healthCtrl.dispose();
    _dentalCtrl.dispose();
    _vtRecCtrl.dispose();
    _otherDedCtrl.dispose();
    _otherNonTaxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 940;
    final calc = _liveCalculate();
    final marginUsedPct = calc.consignadoMaxMargin > 0
        ? (calc.consignadoUsedMargin / calc.consignadoMaxMargin).clamp(0.0, 1.0)
        : 0.0;

    final formCard = AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Dados da Folha CLT',
            subtitle:
                'Cálculo automático de INSS progressivo, IRRF, convênios, VR/VA e Consignado',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Descrição da Renda / Empresa'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _moneyField(_grossCtrl, 'Salário Bruto (R\$)'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _moneyField(_otherTaxCtrl, 'Adicionais / HE (R\$)'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _dependentsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nº Dependentes IR'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _moneyField(_alimonyCtrl, 'Pensão Alimentícia (R\$)'),
              ),
            ],
          ),
          const Divider(height: 24),
          const Text(
            'Benefícios (VR / VA / Auxílios)',
            style: TextStyle(
                color: AxisColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _moneyField(_vrBenefitCtrl, 'VR Recebido (R\$)')),
              const SizedBox(width: 10),
              Expanded(child: _moneyField(_vrDedCtrl, 'Desconto VR em Folha')),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _moneyField(_vaBenefitCtrl, 'VA Recebido (R\$)')),
              const SizedBox(width: 10),
              Expanded(child: _moneyField(_vaDedCtrl, 'Desconto VA em Folha')),
            ],
          ),
          const SizedBox(height: 10),
          _moneyField(_otherNonTaxCtrl, 'Outros Benefícios Líquidos (Home Office etc.)'),
          const Divider(height: 24),
          const Text(
            'Convênios & Descontos em Folha',
            style: TextStyle(
                color: AxisColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _moneyField(_healthCtrl, 'Convênio Médico (R\$)')),
              const SizedBox(width: 10),
              Expanded(child: _moneyField(_dentalCtrl, 'Convênio Odonto (R\$)')),
            ],
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Desconto Vale Transporte (6% do bruto)',
                style: TextStyle(fontSize: 13)),
            value: _vtEnabled,
            onChanged: (v) => setState(() => _vtEnabled = v),
          ),
          if (_vtEnabled) ...[
            _moneyField(_vtRecCtrl, 'Valor total do VT recebido (teto do desconto)'),
            const SizedBox(height: 10),
          ],
          _moneyField(_otherDedCtrl, 'Outros descontos (Seguro vida / Previdência)'),
          const SizedBox(height: 6),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Integrar Empréstimo Consignado CLT ativo',
                style: TextStyle(fontSize: 13)),
            subtitle: Text(
              'Desconto atual em dívidas consignadas: ${AxisFormat.brl(widget.controller.activeConsignadoMonthlyTotal)}',
              style: const TextStyle(color: AxisColors.textMuted, fontSize: 11.5),
            ),
            value: _autoConsignado,
            onChanged: (v) => setState(() => _autoConsignado = v),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _savePayroll,
              icon: const Icon(LucideIcons.check, size: 16),
              label: const Text('Salvar Holerite CLT'),
            ),
          ),
        ],
      ),
    );

    final summaryCard = Column(
      children: [
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AxisSectionHeader(
                title: 'Demonstrativo Líquido CLT',
                subtitle: 'Resumo exato do que cai na conta e benefícios',
                trailing: ElevatedButton.icon(
                  onPressed: calc.netSalary <= 0
                      ? null
                      : () async {
                          await _savePayroll();
                          await widget.controller.postSalaryAndVrToMonth();
                          if (context.mounted) {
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AxisKpiTile(
                      label: 'Salário Líquido em Conta',
                      value: AxisFormat.brl(calc.netSalary),
                      subtitle:
                          'Descontos totais: ${AxisFormat.brl(calc.totalDiscounts)}',
                      icon: LucideIcons.banknote,
                      accentColor: AxisColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AxisKpiTile(
                      label: 'Pacote Total (Líq + VR/VA)',
                      value: AxisFormat.brl(calc.totalCompensationPackage),
                      subtitle:
                          'VR+VA: ${AxisFormat.brl(calc.vrNetBenefit + calc.vaNetBenefit)} líq.',
                      icon: LucideIcons.wallet,
                      accentColor: AxisColors.teal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (calc.grossTotal > 0) ...[
                SizedBox(
                  height: 155,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 145,
                        child: PieChart(
                          PieChartData(
                            centerSpaceRadius: 36,
                            sectionsSpace: 2,
                            sections: [
                              PieChartSectionData(
                                value: calc.netSalary,
                                color: AxisColors.emerald,
                                radius: 22,
                                showTitle: false,
                              ),
                              PieChartSectionData(
                                value: calc.inssDiscount + calc.irrfDiscount,
                                color: AxisColors.amber,
                                radius: 22,
                                showTitle: false,
                              ),
                              PieChartSectionData(
                                value: calc.healthPlanDiscount +
                                    calc.dentalPlanDiscount +
                                    calc.vtDiscount +
                                    calc.vrDiscount +
                                    calc.vaDiscount +
                                    calc.otherDeductions,
                                color: AxisColors.sky,
                                radius: 22,
                                showTitle: false,
                              ),
                              if (calc.consignadoDiscount > 0)
                                PieChartSectionData(
                                  value: calc.consignadoDiscount,
                                  color: AxisColors.rose,
                                  radius: 22,
                                  showTitle: false,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _HolLine('Salário Líquido', calc.netSalary,
                                AxisColors.emerald),
                            _HolLine(
                                'INSS (${calc.inssEffectiveRate.toStringAsFixed(1)}%)',
                                calc.inssDiscount,
                                AxisColors.amber),
                            _HolLine(
                                'IRRF (${calc.irrfEffectiveRate.toStringAsFixed(1)}%)',
                                calc.irrfDiscount,
                                AxisColors.amber),
                            _HolLine(
                                'Convênios / VR / VT',
                                calc.healthPlanDiscount +
                                    calc.dentalPlanDiscount +
                                    calc.vtDiscount +
                                    calc.vrDiscount +
                                    calc.vaDiscount +
                                    calc.otherDeductions,
                                AxisColors.sky),
                            if (calc.consignadoDiscount > 0)
                              _HolLine('Consignado CLT', calc.consignadoDiscount,
                                  AxisColors.rose),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 20),
                Text(
                  calc.usedSimplifiedDiscount
                      ? 'IRRF calculado com Desconto Simplificado Mensal (R\$ 564,80) por ser mais vantajoso que as deduções legais.'
                      : 'IRRF calculado pelas Deduções Legais (INSS + Dependentes + Pensão) por ser mais vantajoso.',
                  style: const TextStyle(
                      color: AxisColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 8),
                ...calc.inssSteps.map(
                  (s) => Text(
                    '• $s',
                    style: const TextStyle(
                        color: AxisColors.textMuted, fontSize: 11.5),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AxisSectionHeader(
                title: 'Margem Consignável CLT & FGTS',
                subtitle: 'Limite legal de 35% para empréstimo consignado em folha',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Margem usada: ${AxisFormat.brl(calc.consignadoUsedMargin)} / ${AxisFormat.brl(calc.consignadoMaxMargin)}',
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Livre: ${AxisFormat.brl(calc.consignadoAvailableMargin)}',
                    style: const TextStyle(
                      color: AxisColors.emerald,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: marginUsedPct,
                  minHeight: 7,
                  backgroundColor: AxisColors.surface2,
                  valueColor: AlwaysStoppedAnimation(
                    marginUsedPct > 0.8 ? AxisColors.rose : AxisColors.sky,
                  ),
                ),
              ),
              const Divider(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text('Depósito FGTS mensal (8%)',
                        style: TextStyle(color: AxisColors.textSecondary, fontSize: 12.5)),
                  ),
                  Text(
                    AxisFormat.brl(calc.fgtsMonthly),
                    style: const TextStyle(
                      color: AxisColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text('Adicional de Férias (1/3 sobre bruto)',
                        style: TextStyle(color: AxisColors.textSecondary, fontSize: 12.5)),
                  ),
                  Text(
                    AxisFormat.brl(calc.grossTotal / 3),
                    style: const TextStyle(
                      color: AxisColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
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
      padding: EdgeInsets.all(isWide ? 24 : 16),
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: formCard),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: summaryCard),
            ],
          )
        else ...[
          summaryCard,
          const SizedBox(height: 16),
          formCard,
        ],
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _moneyField(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, hintText: '0,00'),
      onChanged: (_) => setState(() {}),
    );
  }
}

class _HolLine extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _HolLine(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style:
                  const TextStyle(color: AxisColors.textSecondary, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            AxisFormat.brl(value),
            style: const TextStyle(
              color: AxisColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
