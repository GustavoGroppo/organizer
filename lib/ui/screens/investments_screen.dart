import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';
import '../../core/finance/investment_calculator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';

class InvestmentsScreen extends StatefulWidget {
  final FinanceController controller;

  const InvestmentsScreen({super.key, required this.controller});

  @override
  State<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends State<InvestmentsScreen> {
  static const _uuid = Uuid();
  int _projectionYears = 2;
  bool _fetchingBcb = false;

  Future<void> _editCdiDialog() async {
    final c = widget.controller;
    final cdiCtrl = TextEditingController(
        text: c.preferences.cdiAnnualRate.toStringAsFixed(2).replaceAll('.', ','));
    final selicCtrl = TextEditingController(
        text: c.preferences.selicAnnualRate.toStringAsFixed(2).replaceAll('.', ','));

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Taxa Base CDI / Selic'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: cdiCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'CDI Anual (% a.a.)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: selicCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Selic Meta (% a.a.)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Salvar Taxas'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final newCdi = AxisFormat.parseMoney(cdiCtrl.text);
      final newSelic = AxisFormat.parseMoney(selicCtrl.text);
      if (newCdi != null && newCdi > 0) {
        await c.savePreferences(c.preferences.copyWith(
          cdiAnnualRate: newCdi,
          selicAnnualRate: newSelic ?? c.preferences.selicAnnualRate,
        ));
      }
    }
  }

  Future<void> _openInvestmentForm({InvestmentModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final instCtrl = TextEditingController(text: existing?.institution ?? '');
    final balCtrl = TextEditingController(
        text: existing != null
            ? existing.currentBalance.toStringAsFixed(2).replaceAll('.', ',')
            : '');
    final contribCtrl = TextEditingController(
        text: existing != null
            ? existing.monthlyContribution
                .toStringAsFixed(2)
                .replaceAll('.', ',')
            : '0,00');
    final cdiPctCtrl = TextEditingController(
        text: (existing?.cdiPercentage ?? 100).toStringAsFixed(0));
    final monthlyRateCtrl = TextEditingController(
        text: (existing?.monthlyRatePercent ?? 1.05)
            .toStringAsFixed(2)
            .replaceAll('.', ','));
    final goalCtrl = TextEditingController(
        text: existing != null && existing.goalAmount > 0
            ? existing.goalAmount.toStringAsFixed(2).replaceAll('.', ',')
            : '');
    var type = existing?.type ?? 'caixinha';
    var rateMode = existing?.rateMode ?? 'cdi';
    var countBusinessDaysOnly = existing?.countBusinessDaysOnly ?? true;
    var taxExempt = existing?.taxExempt ?? false;
    var startDate = existing != null
        ? AxisFormat.parseIsoDate(existing.startDate)
        : DateTime.now();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null
              ? 'Nova Caixinha / Aplicação'
              : 'Editar Aplicação'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nome (ex: Caixinha Reserva)'),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: instCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Banco / Corretora'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: type,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Tipo'),
                          items: const [
                            DropdownMenuItem(
                              value: 'caixinha',
                              child: Text('Caixinha / Cofrinho'),
                            ),
                            DropdownMenuItem(value: 'cdb', child: Text('CDB')),
                            DropdownMenuItem(
                              value: 'lci_lca',
                              child: Text('LCI / LCA'),
                            ),
                            DropdownMenuItem(
                              value: 'tesouro',
                              child: Text('Tesouro Selic'),
                            ),
                            DropdownMenuItem(
                              value: 'poupanca',
                              child: Text('Poupança'),
                            ),
                          ],
                          onChanged: (v) => setLocal(() {
                            type = v ?? 'caixinha';
                            if (type == 'lci_lca' || type == 'poupanca') {
                              taxExempt = true;
                            }
                          }),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Text('MODO DE RENDIMENTO', style: AxisTheme.capsLabel()),
                  const SizedBox(height: AxisSpace.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'cdi', label: Text('% do CDI')),
                        ButtonSegment(
                          value: 'monthly',
                          label: Text('% ao Mês'),
                        ),
                      ],
                      selected: {rateMode},
                      onSelectionChanged: (s) =>
                          setLocal(() => rateMode = s.first),
                    ),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: balCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Saldo Atual (R\$)'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: rateMode == 'cdi'
                            ? TextField(
                                controller: cdiPctCtrl,
                                style: AxisTheme.mono(size: 13),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Rendimento (% CDI)'),
                              )
                            : TextField(
                                controller: monthlyRateCtrl,
                                style: AxisTheme.mono(size: 13),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Taxa (% ao mês)'),
                              ),
                      ),
                    ],
                  ),
                  if (rateMode == 'cdi') ...[
                    const SizedBox(height: AxisSpace.sm),
                    Wrap(
                      spacing: AxisSpace.sm,
                      runSpacing: AxisSpace.xs,
                      children: [90, 100, 102, 105, 110, 115, 120]
                          .map((pct) => ActionChip(
                                label: Text(
                                  '$pct% CDI',
                                  style: AxisTheme.mono(
                                    size: 11.5,
                                    color: AxisColors.textSecondary,
                                  ),
                                ),
                                onPressed: () =>
                                    setLocal(() => cdiPctCtrl.text = '$pct'),
                              ))
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: AxisSpace.md),
                  Text(
                    'CONTAGEM DOS DIAS NO RENDIMENTO DIÁRIO',
                    style: AxisTheme.capsLabel(),
                  ),
                  const SizedBox(height: AxisSpace.sm),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: true,
                          label: Text('Dias Úteis (252/ano)'),
                        ),
                        ButtonSegment(
                          value: false,
                          label: Text('Todos os Dias (365/ano)'),
                        ),
                      ],
                      selected: {countBusinessDaysOnly},
                      onSelectionChanged: (s) =>
                          setLocal(() => countBusinessDaysOnly = s.first),
                    ),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: contribCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Aporte Mensal (R\$)'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: TextField(
                          controller: goalCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Meta (opcional)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Isento de Imposto de Renda (LCI/LCA)',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: taxExempt,
                    onChanged: (v) => setLocal(() => taxExempt = v),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: startDate,
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now(),
                          locale: const Locale('pt', 'BR'),
                        );
                        if (picked != null) setLocal(() => startDate = picked);
                      },
                      icon: const Icon(LucideIcons.calendar, size: 15),
                      label: Text(
                        'Aplicado desde ${AxisFormat.dateShort(startDate)}',
                        style: AxisTheme.mono(
                          size: 12,
                          color: AxisColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final model = InvestmentModel(
        id: existing?.id ?? _uuid.v4(),
        name: nameCtrl.text.trim(),
        institution: instCtrl.text.trim(),
        type: type,
        currentBalance: AxisFormat.parseMoney(balCtrl.text) ?? 0,
        monthlyContribution: AxisFormat.parseMoney(contribCtrl.text) ?? 0,
        cdiPercentage: AxisFormat.parseMoney(cdiPctCtrl.text) ?? 100,
        rateMode: rateMode,
        monthlyRatePercent: AxisFormat.parseMoney(monthlyRateCtrl.text) ?? 0,
        countBusinessDaysOnly: countBusinessDaysOnly,
        taxExempt: taxExempt,
        startDate: AxisFormat.isoDate(startDate),
        goalAmount: AxisFormat.parseMoney(goalCtrl.text) ?? 0,
        updatedAt: nowIso,
      );
      await widget.controller.saveInvestment(model);
    }
  }

  Future<void> _quickAporte(InvestmentModel inv) async {
    final ctrl = TextEditingController();
    final delta = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Aporte / Resgate — ${inv.name}'),
        content: TextField(
          controller: ctrl,
          style: AxisTheme.mono(size: 13),
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true, signed: true),
          decoration: const InputDecoration(
            labelText: 'Valor (negativo para resgate)',
            hintText: 'Ex: 500,00 ou -200,00',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(AxisFormat.parseMoney(ctrl.text)),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );

    if (delta != null && delta != 0) {
      await widget.controller.saveInvestment(
        inv.copyWith(currentBalance: math.max(0.0, inv.currentBalance + delta)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 900;
    final cdiRate = c.preferences.cdiAnnualRate;

    double totalMonthlyContrib = 0;
    double totalDailyNet = 0;
    double totalMonthlyNet = 0;
    double totalProjected = 0;

    final summaries = <String, InvestmentYieldSummary>{};
    for (final inv in c.investments) {
      final sum = InvestmentCalculator.calculate(
        currentBalance: inv.currentBalance,
        monthlyContribution: inv.monthlyContribution,
        cdiAnnualRate: cdiRate,
        cdiPercentage: inv.cdiPercentage,
        rateMode: inv.rateMode,
        monthlyRatePercent: inv.monthlyRatePercent,
        countBusinessDaysOnly: inv.countBusinessDaysOnly,
        taxExempt: inv.taxExempt,
        startDate: AxisFormat.parseIsoDate(inv.startDate),
      );
      summaries[inv.id] = sum;
      totalMonthlyContrib += inv.monthlyContribution;
      totalDailyNet += sum.dailyNetEarnings;
      totalMonthlyNet += sum.monthlyNetEarnings;
    }

    final months = _projectionYears * 12;
    final aggSeries = List<double>.filled(months + 1, 0);
    for (final inv in c.investments) {
      final sum = summaries[inv.id]!;
      final netMonthlyDec =
          (sum.monthlyGrossRate / 100.0) * (1.0 - (sum.irRatePercent / 100.0));
      final series = InvestmentCalculator.buildProjectionSeries(
        principal: inv.currentBalance,
        monthlyContribution: inv.monthlyContribution,
        monthlyNetRateDecimal: netMonthlyDec,
        months: months,
      );
      for (int i = 0; i <= months; i++) {
        aggSeries[i] += series[i];
      }
    }
    totalProjected = aggSeries.isNotEmpty ? aggSeries.last : 0;

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisSectionHeader(
          title: 'Investimentos & Caixinhas',
          subtitle:
              'CDI: ${cdiRate.toStringAsFixed(2)}% a.a. • Selic: ${c.preferences.selicAnnualRate.toStringAsFixed(2)}% a.a.',
          trailing: Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.sm,
            children: [
              OutlinedButton.icon(
                onPressed: _fetchingBcb
                    ? null
                    : () async {
                        setState(() => _fetchingBcb = true);
                        try {
                          await c.updateCdiFromBancoCentral();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'CDI atualizado: ${c.preferences.cdiAnnualRate.toStringAsFixed(2)}% a.a.',
                                ),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content: Text(
                                      'Não foi possível consultar BCB: $e')),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _fetchingBcb = false);
                        }
                      },
                icon: const Icon(LucideIcons.refreshCw, size: 14),
                label: Text(_fetchingBcb ? 'Buscando...' : 'Atualizar BCB'),
              ),
              OutlinedButton.icon(
                onPressed: _editCdiDialog,
                icon: const Icon(LucideIcons.percent, size: 14),
                label: const Text('Taxas'),
              ),
              ElevatedButton.icon(
                onPressed: () => _openInvestmentForm(),
                icon: const Icon(LucideIcons.plus, size: 15),
                label: const Text('Nova Caixinha'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        ResponsiveKpiGrid(
          desktopColumns: 4,
          tabletColumns: 2,
          mobileColumns: 1,
          children: [
            AxisKpiTile(
              label: 'Total Investido',
              value: AxisFormat.brl(c.totalInvested),
              subtitle: 'Aporte: ${AxisFormat.brl(totalMonthlyContrib)}/mês',
              emphasizeValue: true,
            ),
            AxisKpiTile(
              label: 'Rendimento Diário (Líq.)',
              value: AxisFormat.brl(totalDailyNet),
              subtitle: 'Conforme dias úteis/corridos de cada ativo',
              deltaText: totalDailyNet > 0 ? 'Líquido/dia' : null,
              deltaPositive: true,
            ),
            AxisKpiTile(
              label: 'Rendimento Mensal (Líq.)',
              value: AxisFormat.brl(totalMonthlyNet),
              subtitle: 'Após IR regressivo ou isenção',
              deltaText: c.totalInvested > 0
                  ? '${((totalMonthlyNet / c.totalInvested) * 100).toStringAsFixed(2)}% a.m.'
                  : null,
              deltaPositive: true,
            ),
            AxisKpiTile(
              label: 'Projeção em $_projectionYears ano(s)',
              value: AxisFormat.brl(totalProjected),
              subtitle: 'Com juros compostos + aportes',
            ),
          ],
        ),
        const SizedBox(height: AxisSpace.lg),
        if (c.investments.isNotEmpty) ...[
          AxisCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AxisSectionHeader(
                  title: 'Projeção Composta',
                  subtitle: 'Evolução líquida estimada do patrimônio',
                  trailing: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1a')),
                      ButtonSegment(value: 2, label: Text('2a')),
                      ButtonSegment(value: 5, label: Text('5a')),
                    ],
                    selected: {_projectionYears},
                    onSelectionChanged: (s) =>
                        setState(() => _projectionYears = s.first),
                  ),
                ),
                const SizedBox(height: AxisSpace.lg),
                SizedBox(
                  height: 195,
                  child: LineChart(
                    LineChartData(
                      minY: aggSeries.first * 0.9,
                      maxY: aggSeries.last * 1.08,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: AxisColors.border,
                          strokeWidth: 0.6,
                          dashArray: [3, 4],
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => AxisColors.surface3,
                          getTooltipItems: (spots) => spots
                              .map(
                                (s) => LineTooltipItem(
                                  'Mês ${s.x.toInt()}: ${AxisFormat.brl(s.y)}',
                                  AxisTheme.mono(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: AxisColors.textPrimary,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 52,
                            getTitlesWidget: (v, _) => Text(
                              AxisFormat.brlCompact(v),
                              style: AxisTheme.mono(
                                size: 10,
                                color: AxisColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: math.max(3, (months / 6).floorToDouble()),
                            getTitlesWidget: (v, _) => Padding(
                              padding: const EdgeInsets.only(top: AxisSpace.xs),
                              child: Text(
                                'M${v.toInt()}',
                                style: AxisTheme.mono(
                                  size: 10,
                                  color: AxisColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: List.generate(
                            aggSeries.length,
                            (i) => FlSpot(i.toDouble(), aggSeries[i]),
                          ),
                          isCurved: true,
                          curveSmoothness: 0.2,
                          color: AxisColors.accent,
                          barWidth: 1.8,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AxisColors.accentSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AxisSpace.lg),
        ],
        if (c.investments.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.piggyBank,
            title: 'Nenhuma caixinha cadastrada',
            message:
                'Adicione sua caixinha (% do CDI ou taxa mensal) para acompanhar o rendimento diário e mensal.',
            actionLabel: 'Adicionar Caixinha',
            onAction: () => _openInvestmentForm(),
          )
        else
          AxisCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.lg,
                    vertical: AxisSpace.md,
                  ),
                  child: Row(
                    children: [
                      Text('ATIVOS & CAIXINHAS', style: AxisTheme.capsLabel()),
                      const Spacer(),
                      Text(
                        '${c.investments.length} ativos',
                        style: AxisTheme.mono(
                          size: 11.5,
                          color: AxisColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AxisColors.border),
                for (var i = 0; i < c.investments.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _buildInvestmentRow(c, c.investments[i], summaries[c.investments[i].id]!),
                ],
              ],
            ),
          ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildInvestmentRow(
    FinanceController c,
    InvestmentModel inv,
    InvestmentYieldSummary sum,
  ) {
    final goalPct = inv.goalAmount > 0
        ? (inv.currentBalance / inv.goalAmount).clamp(0.0, 1.0)
        : null;
    final rateLabel = inv.rateMode == 'monthly'
        ? '${inv.monthlyRatePercent.toStringAsFixed(2)}% a.m.'
        : '${inv.cdiPercentage.toStringAsFixed(0)}% CDI';
    final dayLabel =
        inv.countBusinessDaysOnly ? 'Dias úteis' : 'Todos os dias';

    return Padding(
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.name,
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AxisSpace.xs),
                    Text(
                      '${inv.institution} • $rateLabel • $dayLabel • ${inv.taxExempt ? "Isento IR" : "IR ${sum.irRatePercent.toStringAsFixed(1)}%"}',
                      style: AxisTheme.mono(
                        size: 11.5,
                        color: AxisColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AxisSpace.md),
              Text(
                AxisFormat.brl(inv.currentBalance),
                style: AxisTheme.mono(
                  size: 15,
                  weight: FontWeight.w600,
                  color: AxisColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          Wrap(
            spacing: AxisSpace.lg,
            runSpacing: AxisSpace.xs,
            children: [
              Text(
                'Dia: +${AxisFormat.brl(sum.dailyNetEarnings)}',
                style: AxisTheme.mono(
                  size: 12,
                  color: AxisColors.emerald,
                ),
              ),
              Text(
                'Mês: +${AxisFormat.brl(sum.monthlyNetEarnings)}',
                style: AxisTheme.mono(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AxisColors.emerald,
                ),
              ),
              Text(
                '12 meses: ${AxisFormat.brl(sum.projected12MonthsTotal)}',
                style: AxisTheme.mono(
                  size: 12,
                  color: AxisColors.textSecondary,
                ),
              ),
            ],
          ),
          if (goalPct != null) ...[
            const SizedBox(height: AxisSpace.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AxisRadius.sm),
              child: LinearProgressIndicator(
                value: goalPct,
                minHeight: 4,
                backgroundColor: AxisColors.surface2,
                valueColor: const AlwaysStoppedAnimation(AxisColors.accent),
              ),
            ),
          ],
          const SizedBox(height: AxisSpace.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _quickAporte(inv),
                icon: const Icon(LucideIcons.plus, size: 14),
                label: const Text('Aporte / Resgate'),
              ),
              const SizedBox(width: AxisSpace.xs),
              IconButton(
                onPressed: () => _openInvestmentForm(existing: inv),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(LucideIcons.pencil, size: 15),
                tooltip: 'Editar',
              ),
              IconButton(
                onPressed: () => c.deleteInvestment(inv.id),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 15,
                  color: AxisColors.rose,
                ),
                tooltip: 'Excluir',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
