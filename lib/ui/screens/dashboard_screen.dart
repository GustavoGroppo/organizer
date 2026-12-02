import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';

class DashboardScreen extends StatefulWidget {
  final FinanceController controller;
  final void Function(int tabIndex) onNavigateTab;
  final VoidCallback onOpenQuickAdd;

  const DashboardScreen({
    super.key,
    required this.controller,
    required this.onNavigateTab,
    required this.onOpenQuickAdd,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _selectedCategoryId;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 980;

    final catSpending = c.monthExpensesByCategory;
    final sortedCategories = catSpending.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (_selectedCategoryId != null &&
        !catSpending.containsKey(_selectedCategoryId)) {
      _selectedCategoryId = null;
    }
    final activeDrillCatId = _selectedCategoryId ??
        (sortedCategories.isNotEmpty ? sortedCategories.first.key : null);

    final totalExp = c.monthExpenses;
    final budgetPct = c.monthTotalBudget > 0
        ? (totalExp / c.monthTotalBudget) * 100
        : 0.0;

    final kpis = [
      AxisKpiTile(
        label: 'Saldo Líquido do Mês',
        value: AxisFormat.brl(c.monthNetBalance, showSign: true),
        subtitle:
            'Entradas ${AxisFormat.brl(c.monthIncome)} • Saídas ${AxisFormat.brl(c.monthExpenses)}',
        icon: LucideIcons.wallet,
        accentColor:
            c.monthNetBalance >= 0 ? AxisColors.emerald : AxisColors.rose,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'Despesas do Mês',
        value: AxisFormat.brl(c.monthExpenses),
        subtitle:
            'Pagas ${AxisFormat.brl(c.monthExpensesPaid)} • A pagar ${AxisFormat.brl(c.monthExpensesPending)}',
        icon: LucideIcons.receipt,
        accentColor: AxisColors.rose,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'Orçamento Mensal',
        value: c.monthTotalBudget > 0
            ? '${budgetPct.toStringAsFixed(0)}% usado'
            : 'Sem metas',
        subtitle: c.monthTotalBudget > 0
            ? 'Limite ${AxisFormat.brl(c.monthTotalBudget)} • Próx. mês parc. ${AxisFormat.brl(c.nextMonthInstallmentsTotal)}'
            : 'Toque para configurar orçamentos',
        icon: LucideIcons.target,
        accentColor: budgetPct >= 100
            ? AxisColors.rose
            : budgetPct >= 75
                ? AxisColors.amber
                : AxisColors.sky,
        onTap: () => widget.onNavigateTab(2),
      ),
      AxisKpiTile(
        label: 'Patrimônio Real',
        value: AxisFormat.brl(c.netWorth, showSign: true),
        subtitle:
            'Caixinhas ${AxisFormat.brlCompact(c.totalInvested)} − Dívidas ${AxisFormat.brlCompact(c.totalAllActiveDebts)}',
        icon: LucideIcons.trendingUp,
        accentColor: c.netWorth >= 0 ? AxisColors.teal : AxisColors.amber,
        onTap: () => widget.onNavigateTab(4),
      ),
    ];

    return ListView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      children: [
        if (c.isDemoMode)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AxisCard(
              backgroundColor: AxisColors.surface2,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(LucideIcons.sparkles,
                      size: 16, color: AxisColors.amber),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Modo Demonstração ativo com dados de exemplo realistas.',
                      style: TextStyle(
                          color: AxisColors.textPrimary, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Começar do Zero?'),
                          content: const Text(
                            'Isso apagará os lançamentos, dívidas, investimentos e orçamentos de exemplo, mantendo as categorias e subcategorias padrão prontas para uso.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Cancelar'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text('Zerar e Começar'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await c.resetToBlankWithDefaults();
                      }
                    },
                    icon: const Icon(LucideIcons.trash2, size: 14),
                    label: const Text('Zerar Exemplo'),
                  ),
                ],
              ),
            ),
          ),

        // Grid de KPIs
        ResponsiveKpiGrid(
          desktopColumns: 4,
          tabletColumns: 2,
          mobileColumns: 1,
          children: kpis,
        ),
        const SizedBox(height: 16),

        // Linha 1 de Gráficos: Fluxo de Caixa + Categorias/Subcategorias
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: _buildCashflowChartCard(c)),
              const SizedBox(width: 14),
              Expanded(
                flex: 5,
                child: _buildCategoryDonutCard(
                    c, sortedCategories, activeDrillCatId, totalExp),
              ),
            ],
          )
        else ...[
          _buildCashflowChartCard(c),
          const SizedBox(height: 14),
          _buildCategoryDonutCard(
              c, sortedCategories, activeDrillCatId, totalExp),
        ],

        const SizedBox(height: 16),

        // Linha 2 de Gráficos: Ritmo Diário + Comprometimento Futuro 12m
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _buildDailyBurnDownCard(c)),
              const SizedBox(width: 14),
              Expanded(child: _buildFutureCommitmentCard(c)),
            ],
          )
        else ...[
          _buildDailyBurnDownCard(c),
          const SizedBox(height: 14),
          _buildFutureCommitmentCard(c),
        ],

        const SizedBox(height: 16),

        // Próximos Vencimentos + Resumo Dívidas & Caixinhas
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: _buildUpcomingBillsCard(c)),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: _buildBrainSnapshotCard(c)),
            ],
          )
        else ...[
          _buildUpcomingBillsCard(c),
          const SizedBox(height: 14),
          _buildBrainSnapshotCard(c),
        ],
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildCashflowChartCard(FinanceController c) {
    final series = c.cashflowSeries(months: 6);
    double maxY = 1000;
    for (final p in series) {
      maxY = math.max(maxY, math.max(p.income, p.expense));
    }
    maxY *= 1.18;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Fluxo de Caixa (6 Meses)',
            subtitle: 'Receitas recebidas vs Despesas por vencimento',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LegendDot(color: AxisColors.emerald, label: 'Receitas'),
                SizedBox(width: 10),
                _LegendDot(color: AxisColors.rose, label: 'Despesas'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AxisColors.border,
                    strokeWidth: 0.8,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AxisColors.surface2,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final p = series[group.x.toInt()];
                      final kind = rodIndex == 0 ? 'Receita' : 'Despesa';
                      return BarTooltipItem(
                        '${p.label}\n$kind: ${AxisFormat.brl(rod.toY)}',
                        const TextStyle(
                          color: AxisColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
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
                      reservedSize: 54,
                      getTitlesWidget: (v, _) => Text(
                        AxisFormat.brlCompact(v),
                        style: const TextStyle(
                            color: AxisColors.textMuted, fontSize: 10.5),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= series.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            series[idx].label,
                            style: const TextStyle(
                              color: AxisColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(series.length, (i) {
                  final p = series[i];
                  return BarChartGroupData(
                    x: i,
                    barsSpace: 4,
                    barRods: [
                      BarChartRodData(
                        toY: p.income,
                        width: 11,
                        color: AxisColors.emerald,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: p.expense,
                        width: 11,
                        color: AxisColors.rose,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryDonutCard(
    FinanceController c,
    List<MapEntry<String, double>> sortedCategories,
    String? activeCatId,
    double totalExp,
  ) {
    final subMap = activeCatId != null
        ? c.monthExpensesBySubcategory(activeCatId)
        : <String, double>{};
    final sortedSubs = subMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final activeCat = c.categoryById(activeCatId);

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Categorias & Subcategorias',
            subtitle: 'Toque em uma categoria para detalhar subcategorias',
          ),
          const SizedBox(height: 14),
          if (sortedCategories.isEmpty)
            SizedBox(
              height: 190,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Sem despesas lançadas neste mês.',
                      style: TextStyle(color: AxisColors.textMuted),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenQuickAdd,
                      icon: const Icon(LucideIcons.plus, size: 15),
                      label: const Text('Lançar primeira despesa'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 42,
                      sectionsSpace: 2,
                      pieTouchData: PieTouchData(
                        touchCallback: (event, resp) {
                          if (!event.isInterestedForInteractions) return;
                          final idx = resp?.touchedSection?.touchedSectionIndex;
                          if (idx != null &&
                              idx >= 0 &&
                              idx < sortedCategories.length) {
                            setState(() {
                              _selectedCategoryId = sortedCategories[idx].key;
                            });
                          }
                        },
                      ),
                      sections: List.generate(sortedCategories.length, (i) {
                        final entry = sortedCategories[i];
                        final cat = c.categoryById(entry.key);
                        final color = AxisColors.fromHex(
                            cat?.colorHex ?? '#94A3B8');
                        final isSelected = entry.key == activeCatId;
                        return PieChartSectionData(
                          value: entry.value,
                          color: color,
                          radius: isSelected ? 30 : 24,
                          showTitle: false,
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: sortedCategories.take(5).map((entry) {
                      final cat = c.categoryById(entry.key);
                      final pct =
                          totalExp > 0 ? (entry.value / totalExp) * 100 : 0.0;
                      final selected = entry.key == activeCatId;
                      final color = AxisColors.fromHex(
                          cat?.colorHex ?? '#94A3B8');
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedCategoryId = entry.key),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                AxisIcons.resolve(cat?.iconKey ?? 'receipt'),
                                size: 13,
                                color: color,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  cat?.name ?? 'Outros',
                                  style: TextStyle(
                                    color: selected
                                        ? AxisColors.textPrimary
                                        : AxisColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${pct.toStringAsFixed(0)}%',
                                style: const TextStyle(
                                  color: AxisColors.textMuted,
                                  fontSize: 11.5,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
            if (activeCat != null && sortedSubs.isNotEmpty) ...[
              const Divider(height: 22),
              Text(
                'Subcategorias de ${activeCat.name}',
                style: const TextStyle(
                  color: AxisColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...sortedSubs.take(4).map((se) {
                final sub = se.key == '_sem_sub'
                    ? null
                    : c.subcategoryById(se.key);
                final catTotal = c.monthExpensesByCategory[activeCat.id] ?? 1.0;
                final ratio = (se.value / catTotal).clamp(0.0, 1.0);
                final catColor = AxisColors.fromHex(activeCat.colorHex);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            AxisIcons.resolve(sub?.iconKey ?? activeCat.iconKey),
                            size: 13,
                            color: catColor,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              sub?.name ?? 'Geral',
                              style: const TextStyle(
                                  color: AxisColors.textPrimary, fontSize: 12.5),
                            ),
                          ),
                          Text(
                            AxisFormat.brl(se.value),
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 4,
                          backgroundColor: AxisColors.surface2,
                          valueColor: AlwaysStoppedAnimation(catColor),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDailyBurnDownCard(FinanceController c) {
    final series = c.dailyBurnDownSeries();
    double maxY = 500;
    for (final pt in series) {
      maxY = math.max(maxY, math.max(pt.cumulativeSpent, pt.idealPace));
    }
    maxY *= 1.15;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Ritmo de Gastos no Mês',
            subtitle: 'Acumulado diário vs linha ideal do orçamento',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LegendDot(color: AxisColors.sky, label: 'Real'),
                SizedBox(width: 10),
                _LegendDot(color: AxisColors.textMuted, label: 'Meta'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 205,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AxisColors.border,
                    strokeWidth: 0.8,
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AxisColors.surface2,
                    getTooltipItems: (spots) => spots
                        .map((s) => LineTooltipItem(
                              'Dia ${s.x.toInt()}: ${AxisFormat.brl(s.y)}',
                              TextStyle(
                                color: s.barIndex == 0
                                    ? AxisColors.sky
                                    : AxisColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ))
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
                        style: const TextStyle(
                            color: AxisColors.textMuted, fontSize: 10.5),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 5,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'D${v.toInt()}',
                          style: const TextStyle(
                              color: AxisColors.textMuted, fontSize: 10.5),
                        ),
                      ),
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: series
                        .map((p) => FlSpot(p.day.toDouble(), p.cumulativeSpent))
                        .toList(),
                    isCurved: false,
                    color: AxisColors.sky,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AxisColors.sky.withValues(alpha: 0.12),
                    ),
                  ),
                  LineChartBarData(
                    spots: series
                        .map((p) => FlSpot(p.day.toDouble(), p.idealPace))
                        .toList(),
                    isCurved: false,
                    color: AxisColors.textMuted,
                    barWidth: 1.5,
                    dashArray: [5, 5],
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFutureCommitmentCard(FinanceController c) {
    final series = c.futureCommitmentSeries(months: 12);
    double maxY = 500;
    for (final p in series) {
      maxY = math.max(maxY, p.total);
    }
    maxY *= 1.18;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Comprometimento Futuro (12 Meses)',
            subtitle: 'Parcelas + Financiamentos + Consignado CLT + Acordos',
            trailing: Wrap(
              spacing: 8,
              children: [
                _LegendDot(color: AxisColors.amber, label: 'Parc.'),
                _LegendDot(color: AxisColors.sky, label: 'Financ.'),
                _LegendDot(color: AxisColors.rose, label: 'Consig.'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 205,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AxisColors.border,
                    strokeWidth: 0.8,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AxisColors.surface2,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final p = series[group.x.toInt()];
                      return BarTooltipItem(
                        '${p.label}\nTotal: ${AxisFormat.brl(p.total)}',
                        const TextStyle(
                          color: AxisColors.textPrimary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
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
                        style: const TextStyle(
                            color: AxisColors.textMuted, fontSize: 10.5),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= series.length || idx.isOdd) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            series[idx].label,
                            style: const TextStyle(
                                color: AxisColors.textMuted, fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(series.length, (i) {
                  final p = series[i];
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: p.total,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                        rodStackItems: [
                          BarChartRodStackItem(
                              0, p.installments, AxisColors.amber),
                          BarChartRodStackItem(
                              p.installments,
                              p.installments + p.financing,
                              AxisColors.sky),
                          BarChartRodStackItem(
                              p.installments + p.financing,
                              p.installments + p.financing + p.consignado + p.agreements,
                              AxisColors.rose),
                        ],
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingBillsCard(FinanceController c) {
    final bills = c.upcomingDueExpenses.take(6).toList();
    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Próximos Vencimentos & Parcelas',
            subtitle: 'Contas e parcelas em aberto com data para pagar',
            trailing: TextButton(
              onPressed: () => widget.onNavigateTab(1),
              child: const Text('Ver tudo'),
            ),
          ),
          const SizedBox(height: 12),
          if (bills.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'Nenhuma conta pendente no momento.',
                style: TextStyle(color: AxisColors.textMuted),
              ),
            )
          else
            ...bills.map((tx) {
              final cat = c.categoryById(tx.categoryId);
              final due = AxisFormat.parseIsoDate(tx.dueDate);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    CategoryIconBadge(
                      iconKey: cat?.iconKey ?? 'receipt',
                      colorHex: cat?.colorHex ?? '#94A3B8',
                      size: 34,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  tx.description,
                                  style: const TextStyle(
                                    color: AxisColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (tx.isInstallment) ...[
                                const SizedBox(width: 6),
                                AxisStatusPill(
                                  label:
                                      '${tx.installmentNumber}/${tx.installmentTotal}',
                                  color: AxisColors.amber,
                                ),
                              ],
                            ],
                          ),
                          Text(
                            'Vence em ${AxisFormat.dateShort(due)}',
                            style: TextStyle(
                              color: tx.isOverdue
                                  ? AxisColors.rose
                                  : AxisColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      AxisFormat.brl(tx.amount),
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => c.toggleTransactionPaid(tx),
                      icon: const Icon(LucideIcons.checkCircle2,
                          size: 18, color: AxisColors.emerald),
                      tooltip: 'Marcar como pago',
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildBrainSnapshotCard(FinanceController c) {
    final clt = c.cltResult;
    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Radar CLT, CDI & Dívidas',
            subtitle: 'Resumo consolidado do seu patrimônio',
            trailing: TextButton.icon(
              onPressed: () => widget.onNavigateTab(6),
              icon: const Icon(LucideIcons.bot, size: 15),
              label: const Text('Analisar IA'),
            ),
          ),
          const SizedBox(height: 14),
          _RadarRow(
            icon: LucideIcons.briefcase,
            color: AxisColors.emerald,
            label: 'Salário Líquido + VR/VA',
            value: clt != null
                ? AxisFormat.brl(clt.totalCompensationPackage)
                : 'R\$ 0,00',
            onTap: () => widget.onNavigateTab(3),
          ),
          const Divider(height: 18),
          _RadarRow(
            icon: LucideIcons.piggyBank,
            color: AxisColors.teal,
            label:
                'Caixinhas (${c.preferences.cdiAnnualRate.toStringAsFixed(2)}% CDI)',
            value:
                '${AxisFormat.brl(c.totalInvested)} (+${AxisFormat.brl(c.totalInvestmentMonthlyNetYield)}/m)',
            onTap: () => widget.onNavigateTab(4),
          ),
          const Divider(height: 18),
          _RadarRow(
            icon: LucideIcons.shieldAlert,
            color: AxisColors.rose,
            label: 'Dívidas Negativadas (Oferta Acordo)',
            value:
                '${AxisFormat.brl(c.totalDebtNegativadaFace)} → ${AxisFormat.brl(c.totalDebtNegativadaOffer)}',
            onTap: () => widget.onNavigateTab(5),
          ),
          const Divider(height: 18),
          _RadarRow(
            icon: LucideIcons.landmark,
            color: AxisColors.sky,
            label: 'Financiamentos + Consignado CLT',
            value: AxisFormat.brl(c.totalDebtFinancing + c.totalDebtConsignado),
            onTap: () => widget.onNavigateTab(5),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AxisColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _RadarRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _RadarRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 15, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    color: AxisColors.textSecondary, fontSize: 12.5),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: AxisColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
