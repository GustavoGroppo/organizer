import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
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

  Future<void> _confirmWipeData(FinanceController c) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar dados e começar do zero?'),
        content: Text(
          c.supabaseConfig.isAuthenticated
              ? 'Apaga lançamentos, orçamentos, investimentos, dívidas e zera a folha CLT neste dispositivo e no Supabase, mantendo suas categorias e subcategorias.'
              : 'Apaga lançamentos, orçamentos, investimentos, dívidas e zera a folha CLT, mantendo suas categorias e subcategorias.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Limpar Tudo'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await c.resetToBlankWithDefaults();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              c.supabaseConfig.isAuthenticated
                  ? 'Dados zerados localmente e no Supabase.'
                  : 'Dados zerados.',
            ),
          ),
        );
      }
    }
  }

  Widget _pair(bool isWide, Widget left, Widget right) {
    if (!isWide) {
      return Column(
        children: [
          left,
          const SizedBox(height: AxisSpace.md),
          right,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: AxisSpace.md),
          Expanded(child: right),
        ],
      ),
    );
  }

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
    final budgetTarget =
        c.monthTotalBudget > 0 ? c.monthTotalBudget : c.monthIncome;
    final projectedExp = c.monthProjectedExpenses;
    final projOver = budgetTarget > 0 ? projectedExp - budgetTarget : 0.0;
    final fixedSplit = c.monthFixedVsVariable;
    final fixedPct =
        totalExp > 0 ? (fixedSplit.fixed / totalExp) * 100.0 : 0.0;

    final kpis = [
      AxisKpiTile(
        label: 'Saldo do mês',
        value: AxisFormat.brl(c.monthNetBalance, showSign: true),
        emphasizeValue: true,
        deltaText: c.monthIncome > 0
            ? '${c.monthSavingsRate.toStringAsFixed(0)}%'
            : null,
        deltaPositive: c.monthIncome > 0 ? c.monthSavingsRate >= 0 : null,
        subtitle: 'Rec ${AxisFormat.brlCompact(c.monthIncome)}',
        icon: LucideIcons.wallet,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'Despesas do mês',
        value: AxisFormat.brl(totalExp),
        deltaText: budgetTarget > 0
            ? '${((totalExp / budgetTarget) * 100).toStringAsFixed(0)}%'
            : null,
        deltaPositive:
            budgetTarget > 0 ? totalExp <= budgetTarget : null,
        subtitle:
            'Fixas ${fixedPct.toStringAsFixed(0)}% • Pendente ${AxisFormat.brlCompact(c.monthExpensesPending)}',
        icon: LucideIcons.receipt,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'Projeção do mês',
        value: AxisFormat.brl(projectedExp),
        deltaText: budgetTarget > 0
            ? (projOver <= 0
                ? '-${AxisFormat.brlCompact(projOver.abs())}'
                : '+${AxisFormat.brlCompact(projOver)}')
            : null,
        deltaPositive: budgetTarget > 0 ? projOver <= 0 : null,
        subtitle: budgetTarget > 0
            ? 'Meta ${AxisFormat.brlCompact(budgetTarget)}'
            : 'Sem meta definida',
        icon: LucideIcons.activity,
        onTap: () => widget.onNavigateTab(2),
      ),
      AxisKpiTile(
        label: 'Patrimônio líquido',
        value: AxisFormat.brl(c.netWorth, showSign: true),
        deltaText: c.totalInvestmentMonthlyNetYield > 0
            ? '+${AxisFormat.brlCompact(c.totalInvestmentMonthlyNetYield)}/m'
            : null,
        deltaPositive: c.totalInvestmentMonthlyNetYield > 0 ? true : null,
        subtitle: 'Dívidas ${AxisFormat.brlCompact(c.totalAllActiveDebts)}',
        icon: LucideIcons.trendingUp,
        onTap: () => widget.onNavigateTab(4),
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (c.isDemoMode) ...[
                AxisCard(
                  backgroundColor: AxisColors.surface2,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.lg,
                    vertical: AxisSpace.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.database,
                          size: 15, color: AxisColors.textMuted),
                      const SizedBox(width: AxisSpace.sm),
                      const Expanded(
                        child: Text(
                          'Dados de exemplo ativos. Limpe quando quiser iniciar sua base.',
                          style: TextStyle(
                            color: AxisColors.textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      OutlinedButton.icon(
                        onPressed: () => _confirmWipeData(c),
                        icon: const Icon(LucideIcons.trash2, size: 13),
                        label: const Text('Limpar exemplo'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AxisSpace.md),
              ],

              ResponsiveKpiGrid(
                desktopColumns: 4,
                tabletColumns: 2,
                mobileColumns: 1,
                children: kpis,
              ),
              const SizedBox(height: AxisSpace.md),

              _pair(
                isWide,
                _buildCashflowCard(c),
                _buildHealthCard(c),
              ),
              const SizedBox(height: AxisSpace.md),

              _pair(
                isWide,
                _buildDailyPaceCard(c),
                _buildCategoryBreakdownCard(
                  c,
                  sortedCategories,
                  activeDrillCatId,
                  totalExp,
                ),
              ),
              const SizedBox(height: AxisSpace.md),

              _pair(
                isWide,
                _buildTopDrainsCard(c),
                _buildWeekdayAndMethodsCard(c),
              ),
              const SizedBox(height: AxisSpace.md),

              _pair(
                isWide,
                _buildFutureCommitmentCard(c),
                _buildBillsAndPositionCard(c),
              ),
              const SizedBox(height: AxisSpace.xxl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCashflowCard(FinanceController c) {
    final series = c.cashflowSeries(months: 6);
    double maxY = 1000;
    for (final p in series) {
      maxY = math.max(maxY, math.max(p.income, p.expense));
    }
    maxY *= 1.18;

    final avgNet = series.isEmpty
        ? 0.0
        : series.fold(0.0, (s, p) => s + (p.income - p.expense)) /
            series.length;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Fluxo de caixa (6 meses)',
            subtitle:
                'Saldo médio: ${AxisFormat.brl(avgNet, showSign: true)}/mês',
            trailing: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LegendDot(color: AxisColors.emerald, label: 'Receitas'),
                SizedBox(width: AxisSpace.md),
                _LegendDot(color: AxisColors.rose, label: 'Despesas'),
              ],
            ),
          ),
          const SizedBox(height: AxisSpace.lg),
          Padding(
            padding: const EdgeInsets.only(right: AxisSpace.sm),
            child: SizedBox(
              height: 196,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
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
                      getTooltipItems: (spots) => spots.map((s) {
                        final idx = s.x.toInt().clamp(0, series.length - 1);
                        final p = series[idx];
                        final isInc = s.barIndex == 0;
                        return LineTooltipItem(
                          '${p.label} • ${isInc ? "Receitas" : "Despesas"}\n${AxisFormat.brl(s.y)}',
                          AxisTheme.mono(
                            size: 11,
                            weight: FontWeight.w600,
                            color:
                                isInc ? AxisColors.emerald : AxisColors.rose,
                          ),
                        );
                      }).toList(),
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
                            weight: FontWeight.w400,
                            color: AxisColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx < 0 || idx >= series.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: AxisSpace.xs),
                            child: Text(
                              series[idx].label,
                              style: AxisTheme.mono(
                                size: 10,
                                weight: FontWeight.w500,
                                color: AxisColors.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: List.generate(
                        series.length,
                        (i) => FlSpot(i.toDouble(), series[i].income),
                      ),
                      isCurved: false,
                      color: AxisColors.emerald,
                      barWidth: 1.8,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AxisColors.emerald.withValues(alpha: 0.08),
                      ),
                    ),
                    LineChartBarData(
                      spots: List.generate(
                        series.length,
                        (i) => FlSpot(i.toDouble(), series[i].expense),
                      ),
                      isCurved: false,
                      color: AxisColors.rose,
                      barWidth: 1.8,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AxisColors.rose.withValues(alpha: 0.06),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: AxisSpace.xl),
          Row(
            children: series.map((p) {
              final net = p.income - p.expense;
              final positive = net >= 0;
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      p.label.toUpperCase(),
                      style: AxisTheme.capsLabel(size: 9.5),
                    ),
                    const SizedBox(height: AxisSpace.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AxisFormat.brlCompact(net),
                        style: AxisTheme.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color:
                              positive ? AxisColors.emerald : AxisColors.rose,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthCard(FinanceController c) {
    final h = c.financialHealthSummary;
    final scoreColor = h.score >= 70
        ? AxisColors.emerald
        : h.score >= 50
            ? AxisColors.accent
            : AxisColors.rose;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Saúde financeira',
            subtitle: 'Caixa, orçamento, rigidez fixa e reserva',
            trailing: AxisStatusPill(
              label: '${h.score}/100 • ${h.status}',
              color: scoreColor,
            ),
          ),
          const SizedBox(height: AxisSpace.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${h.score}',
                style: AxisTheme.mono(
                  size: 28,
                  weight: FontWeight.w600,
                  color: scoreColor,
                ),
              ),
              const SizedBox(width: AxisSpace.xs),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '/ 100 pts',
                  style: AxisTheme.mono(
                    size: 12,
                    weight: FontWeight.w400,
                    color: AxisColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AxisRadius.sm),
            child: LinearProgressIndicator(
              value: (h.score / 100.0).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AxisColors.surface2,
              valueColor: AlwaysStoppedAnimation(scoreColor),
            ),
          ),
          const SizedBox(height: AxisSpace.lg),
          const Divider(height: 1),
          _MetricTableRow(
            label: 'Taxa de poupança',
            benchmark: 'Meta >= 15%',
            value: '${h.savingsRate.toStringAsFixed(0)}%',
            isGood: h.savingsRate >= 10,
          ),
          const Divider(height: 1),
          _MetricTableRow(
            label: 'Uso do orçamento',
            benchmark: 'Teto <= 100%',
            value: '${h.budgetUsagePct.toStringAsFixed(0)}%',
            isGood: h.budgetUsagePct <= 100,
          ),
          const Divider(height: 1),
          _MetricTableRow(
            label: 'Comprometimento fixo',
            benchmark: 'Ideal <= 60%',
            value: '${h.fixedPct.toStringAsFixed(0)}%',
            isGood: h.fixedPct <= 65,
          ),
          const Divider(height: 1),
          _MetricTableRow(
            label: 'Cobertura em reserva CDI',
            benchmark: 'Meta >= 3 meses',
            value: '${h.emergencyMonths.toStringAsFixed(1)} meses',
            isGood: h.emergencyMonths >= 2,
          ),
        ],
      ),
    );
  }

  Widget _buildDailyPaceCard(FinanceController c) {
    final series = c.dailyBurnDownSeries();
    final now = DateTime.now();
    final isCurrentMonth =
        c.selectedMonth.year == now.year && c.selectedMonth.month == now.month;
    final daysInMonth = series.length;
    final currentDay =
        isCurrentMonth ? now.day.clamp(1, daysInMonth) : daysInMonth;

    final realSpots = series
        .where((p) => p.day <= currentDay)
        .map((p) => FlSpot(p.day.toDouble(), p.cumulativeSpent))
        .toList();

    final projectedEnd = c.monthProjectedExpenses;
    final currentSpent =
        realSpots.isNotEmpty ? realSpots.last.y : c.monthExpenses;

    final projectionSpots = isCurrentMonth && currentDay < daysInMonth
        ? [
            FlSpot(currentDay.toDouble(), currentSpent),
            FlSpot(daysInMonth.toDouble(), projectedEnd),
          ]
        : <FlSpot>[];

    double maxY = 500;
    for (final pt in series) {
      maxY = math.max(maxY, math.max(pt.cumulativeSpent, pt.idealPace));
    }
    maxY = math.max(maxY, projectedEnd) * 1.15;

    final idealTotal = series.isNotEmpty ? series.last.idealPace : 0.0;
    final delta = idealTotal > 0 ? projectedEnd - idealTotal : 0.0;
    final trendColor = delta > 0 ? AxisColors.rose : AxisColors.emerald;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Ritmo diário vs meta',
            subtitle: idealTotal > 0
                ? (delta <= 0
                    ? 'Tendência -${AxisFormat.brl(delta.abs())} abaixo da meta'
                    : 'Projeção +${AxisFormat.brl(delta)} acima da meta')
                : 'Acumulado diário de despesas',
            trailing: Wrap(
              spacing: AxisSpace.md,
              children: [
                const _LegendDot(color: AxisColors.accent, label: 'Real'),
                _LegendDot(color: trendColor, label: 'Tendência'),
                const _LegendDot(color: AxisColors.textMuted, label: 'Meta'),
              ],
            ),
          ),
          const SizedBox(height: AxisSpace.lg),
          Padding(
            padding: const EdgeInsets.only(right: AxisSpace.sm),
            child: SizedBox(
              height: 210,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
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
                          .map((s) => LineTooltipItem(
                                'Dia ${s.x.toInt()}: ${AxisFormat.brl(s.y)}',
                                AxisTheme.mono(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: s.barIndex == 0
                                      ? AxisColors.accent
                                      : s.barIndex == 2
                                          ? trendColor
                                          : AxisColors.textSecondary,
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
                          style: AxisTheme.mono(
                            size: 10,
                            weight: FontWeight.w400,
                            color: AxisColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 5,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: AxisSpace.xs),
                          child: Text(
                            'D${v.toInt()}',
                            style: AxisTheme.mono(
                              size: 10,
                              weight: FontWeight.w400,
                              color: AxisColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: realSpots,
                      isCurved: false,
                      color: AxisColors.accent,
                      barWidth: 2.0,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AxisColors.accent.withValues(alpha: 0.08),
                      ),
                    ),
                    LineChartBarData(
                      spots: series
                          .map((p) => FlSpot(p.day.toDouble(), p.idealPace))
                          .toList(),
                      isCurved: false,
                      color: AxisColors.textMuted,
                      barWidth: 1.2,
                      dashArray: [4, 4],
                      dotData: const FlDotData(show: false),
                    ),
                    if (projectionSpots.isNotEmpty)
                      LineChartBarData(
                        spots: projectionSpots,
                        isCurved: false,
                        color: trendColor,
                        barWidth: 1.8,
                        dashArray: [3, 4],
                        dotData: const FlDotData(show: true),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdownCard(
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
    final maxCat =
        sortedCategories.isNotEmpty ? sortedCategories.first.value : 1.0;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Despesas por categoria',
            subtitle: 'Toque para detalhar subcategorias',
            trailing: Text(
              AxisFormat.brl(totalExp),
              style: AxisTheme.mono(
                size: 13,
                weight: FontWeight.w600,
                color: AxisColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AxisSpace.md),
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
                    const SizedBox(height: AxisSpace.md),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenQuickAdd,
                      icon: const Icon(LucideIcons.plus, size: 15),
                      label: const Text('Lançar despesa'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            ...sortedCategories.take(6).map((entry) {
              final cat = c.categoryById(entry.key);
              final pct = totalExp > 0 ? (entry.value / totalExp) * 100 : 0.0;
              final barRatio =
                  maxCat > 0 ? (entry.value / maxCat).clamp(0.02, 1.0) : 0.0;
              final selected = entry.key == activeCatId;
              final color = AxisColors.fromHex(cat?.colorHex ?? '#3DA5C4');

              return InkWell(
                onTap: () => setState(() => _selectedCategoryId = entry.key),
                borderRadius: BorderRadius.circular(AxisRadius.sm),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.sm,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AxisColors.accentSoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AxisRadius.sm),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius:
                                  BorderRadius.circular(AxisRadius.sm),
                            ),
                          ),
                          const SizedBox(width: AxisSpace.sm),
                          Expanded(
                            child: Text(
                              cat?.name ?? 'Outros',
                              style: TextStyle(
                                color: selected
                                    ? AxisColors.textPrimary
                                    : AxisColors.textSecondary,
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            AxisFormat.brl(entry.value),
                            style: AxisTheme.mono(
                              size: 12,
                              weight: FontWeight.w600,
                              color: AxisColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: AxisSpace.sm),
                          SizedBox(
                            width: 34,
                            child: Text(
                              '${pct.toStringAsFixed(0)}%',
                              textAlign: TextAlign.right,
                              style: AxisTheme.mono(
                                size: 11,
                                weight: FontWeight.w400,
                                color: AxisColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AxisSpace.xs),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AxisRadius.sm),
                        child: LinearProgressIndicator(
                          value: barRatio,
                          minHeight: 4,
                          backgroundColor: AxisColors.surface2,
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            if (activeCat != null && sortedSubs.isNotEmpty) ...[
              const Divider(height: AxisSpace.lg),
              Text(
                'SUBCATEGORIAS • ${activeCat.name.toUpperCase()}',
                style: AxisTheme.capsLabel(size: 10.5),
              ),
              const SizedBox(height: AxisSpace.sm),
              ...sortedSubs.take(4).map((se) {
                final sub = se.key == '_sem_sub'
                    ? null
                    : c.subcategoryById(se.key);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AxisSpace.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          sub?.name ?? 'Geral',
                          style: const TextStyle(
                            color: AxisColors.textSecondary,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        AxisFormat.brl(se.value),
                        style: AxisTheme.mono(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AxisColors.textPrimary,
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

  Widget _buildTopDrainsCard(FinanceController c) {
    final drains = c.topSubcategoryDrains.take(5).toList();
    final split = c.monthFixedVsVariable;
    final total = split.fixed + split.variable;
    final fixedRatio = total > 0 ? (split.fixed / total) : 0.0;
    final fixedPct = fixedRatio * 100;
    final highRigidity = fixedPct > 65;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Maiores gastos e rigidez',
            subtitle: 'Fixo/parcelado vs variável e economia anual (-20%)',
            trailing: AxisStatusPill(
              label: '${fixedPct.toStringAsFixed(0)}% fixo',
              color: highRigidity ? AxisColors.amber : AxisColors.textSecondary,
            ),
          ),
          const SizedBox(height: AxisSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AxisRadius.sm),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: math.max(1, fixedPct.round()),
                    child: Container(
                      color: highRigidity ? AxisColors.amber : AxisColors.accent,
                    ),
                  ),
                  Expanded(
                    flex: math.max(1, (100 - fixedPct).round()),
                    child: Container(color: AxisColors.surface3),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AxisSpace.xs),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AxisSpace.sm,
              runSpacing: AxisSpace.xs,
              children: [
                Text(
                  'Fixo/Parc.: ${AxisFormat.brlCompact(split.fixed)}',
                  style: AxisTheme.mono(
                    size: 11,
                    weight: FontWeight.w400,
                    color: AxisColors.textSecondary,
                  ),
                ),
                Text(
                  'Variável: ${AxisFormat.brlCompact(split.variable)}',
                  style: AxisTheme.mono(
                    size: 11,
                    weight: FontWeight.w400,
                    color: AxisColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AxisSpace.md),
          const Divider(height: 1),
          if (drains.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AxisSpace.xl),
              child: Center(
                child: Text(
                  'Sem despesas no mês selecionado.',
                  style: TextStyle(color: AxisColors.textMuted, fontSize: 12.5),
                ),
              ),
            )
          else
            ...List.generate(drains.length, (idx) {
              final d = drains[idx];
              final annualSave20 = d.amount * 0.20 * 12;
              return Container(
                padding: const EdgeInsets.symmetric(vertical: AxisSpace.sm),
                decoration: BoxDecoration(
                  border: idx == drains.length - 1
                      ? null
                      : const Border(
                          bottom:
                              BorderSide(color: AxisColors.border, width: 1),
                        ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${d.label} • ${d.categoryName}',
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '-20% = ${AxisFormat.brlCompact(annualSave20)}/ano',
                            style: AxisTheme.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: AxisColors.emerald,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AxisSpace.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AxisFormat.brl(d.amount),
                          style: AxisTheme.mono(
                            size: 12.5,
                            weight: FontWeight.w600,
                            color: AxisColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${d.pctOfExpense.toStringAsFixed(0)}%',
                          style: AxisTheme.mono(
                            size: 10.5,
                            weight: FontWeight.w400,
                            color: AxisColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildWeekdayAndMethodsCard(FinanceController c) {
    final weekdays = c.monthExpensesByWeekday;
    double maxDay = 100;
    for (final w in weekdays) {
      maxDay = math.max(maxDay, w.amount);
    }
    maxDay *= 1.2;

    final byMethod = c.monthExpensesByPaymentMethod;
    final methodTotal = byMethod.values.fold(0.0, (s, v) => s + v);
    final credit = byMethod['credit'] ?? 0.0;
    final pix = byMethod['pix'] ?? 0.0;
    final debit = byMethod['debit'] ?? 0.0;
    final other = math.max(0.0, methodTotal - credit - pix - debit);

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AxisSectionHeader(
            title: 'Gastos por dia da semana',
            subtitle: 'Distribuição semanal e meios de pagamento',
          ),
          const SizedBox(height: AxisSpace.lg),
          Padding(
            padding: const EdgeInsets.only(right: AxisSpace.sm),
            child: SizedBox(
              height: 168,
              child: BarChart(
                BarChartData(
                  maxY: maxDay,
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
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AxisColors.surface3,
                      getTooltipItem: (group, _, rod, _) {
                        final w = weekdays[group.x.toInt()];
                        return BarTooltipItem(
                          '${w.label}: ${AxisFormat.brl(rod.toY)}',
                          AxisTheme.mono(
                            size: 11,
                            weight: FontWeight.w600,
                            color: AxisColors.textPrimary,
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
                        reservedSize: 48,
                        getTitlesWidget: (v, _) => Text(
                          AxisFormat.brlCompact(v),
                          style: AxisTheme.mono(
                            size: 10,
                            weight: FontWeight.w400,
                            color: AxisColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx < 0 || idx >= weekdays.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: AxisSpace.xs),
                            child: Text(
                              weekdays[idx].label,
                              style: AxisTheme.mono(
                                size: 10,
                                weight: FontWeight.w500,
                                color: idx >= 4
                                    ? AxisColors.amber
                                    : AxisColors.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(weekdays.length, (i) {
                    final w = weekdays[i];
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: w.amount,
                          width: 12,
                          color: i >= 4
                              ? AxisColors.amber.withValues(alpha: 0.85)
                              : AxisColors.accent,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AxisRadius.sm),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
          const Divider(height: AxisSpace.xl),
          Wrap(
            spacing: AxisSpace.lg,
            runSpacing: AxisSpace.sm,
            children: [
              _PaymentSummaryItem(
                label: 'Crédito',
                amount: credit,
                total: methodTotal,
              ),
              _PaymentSummaryItem(
                label: 'Pix',
                amount: pix,
                total: methodTotal,
              ),
              _PaymentSummaryItem(
                label: 'Débito',
                amount: debit,
                total: methodTotal,
              ),
              if (other > 0)
                _PaymentSummaryItem(
                  label: 'Outros',
                  amount: other,
                  total: methodTotal,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFutureCommitmentCard(FinanceController c) {
    final series = c.futureCommitmentSeries(months: 12);
    double maxY = 500;
    double yearTotal = 0;
    for (final p in series) {
      maxY = math.max(maxY, p.total);
      yearTotal += p.total;
    }
    maxY *= 1.18;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Comprometimento futuro (12 meses)',
            subtitle: 'Total em 12 meses: ${AxisFormat.brl(yearTotal)}',
            trailing: const Wrap(
              spacing: AxisSpace.md,
              children: [
                _LegendDot(color: AxisColors.accent, label: 'Parc.'),
                _LegendDot(color: AxisColors.slate, label: 'Financ.'),
                _LegendDot(color: AxisColors.rose, label: 'Consig.'),
              ],
            ),
          ),
          const SizedBox(height: AxisSpace.lg),
          Padding(
            padding: const EdgeInsets.only(right: AxisSpace.sm),
            child: SizedBox(
              height: 205,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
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
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AxisColors.surface3,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final p = series[group.x.toInt()];
                        return BarTooltipItem(
                          '${p.label}\n${AxisFormat.brl(p.total)}',
                          AxisTheme.mono(
                            size: 11,
                            weight: FontWeight.w600,
                            color: AxisColors.textPrimary,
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
                        reservedSize: 48,
                        getTitlesWidget: (v, _) => Text(
                          AxisFormat.brlCompact(v),
                          style: AxisTheme.mono(
                            size: 10,
                            weight: FontWeight.w400,
                            color: AxisColors.textMuted,
                          ),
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
                            padding: const EdgeInsets.only(top: AxisSpace.xs),
                            child: Text(
                              series[idx].label,
                              style: AxisTheme.mono(
                                size: 10,
                                weight: FontWeight.w400,
                                color: AxisColors.textMuted,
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
                      barRods: [
                        BarChartRodData(
                          toY: p.total,
                          width: 10,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AxisRadius.sm),
                          ),
                          rodStackItems: [
                            BarChartRodStackItem(
                                0, p.installments, AxisColors.accent),
                            BarChartRodStackItem(
                                p.installments,
                                p.installments + p.financing,
                                AxisColors.slate),
                            BarChartRodStackItem(
                                p.installments + p.financing,
                                p.installments +
                                    p.financing +
                                    p.consignado +
                                    p.agreements,
                                AxisColors.rose),
                          ],
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillsAndPositionCard(FinanceController c) {
    final bills = c.upcomingDueExpenses.take(4).toList();
    final clt = c.cltResult;
    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisSectionHeader(
            title: 'Próximos vencimentos',
            subtitle: 'Contas a vencer e resumo patrimonial',
            trailing: TextButton(
              onPressed: () => widget.onNavigateTab(1),
              child: const Text('Ver todos'),
            ),
          ),
          const SizedBox(height: AxisSpace.md),
          const Divider(height: 1),
          _SummaryRow(
            label: 'Salário líq. + VR/VA (CLT)',
            value: clt != null
                ? AxisFormat.brl(clt.totalCompensationPackage)
                : 'R\$ 0,00',
            valueColor: AxisColors.textPrimary,
            onTap: () => widget.onNavigateTab(3),
          ),
          const Divider(height: 1),
          _SummaryRow(
            label:
                'Investido (${c.preferences.cdiAnnualRate.toStringAsFixed(2)}% CDI)',
            value:
                '${AxisFormat.brlCompact(c.totalInvested)} (+${AxisFormat.brlCompact(c.totalInvestmentMonthlyNetYield)}/m)',
            valueColor: AxisColors.emerald,
            onTap: () => widget.onNavigateTab(4),
          ),
          const Divider(height: 1),
          _SummaryRow(
            label: 'Dívidas ativas',
            value: AxisFormat.brl(c.totalAllActiveDebts),
            valueColor: c.totalAllActiveDebts > 0
                ? AxisColors.rose
                : AxisColors.emerald,
            onTap: () => widget.onNavigateTab(5),
          ),
          const Divider(height: AxisSpace.lg),
          Text(
            'CONTAS EM ABERTO',
            style: AxisTheme.capsLabel(size: 10.5),
          ),
          const SizedBox(height: AxisSpace.xs),
          if (bills.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AxisSpace.md),
              child: Text(
                'Nenhuma conta pendente.',
                style: TextStyle(color: AxisColors.textMuted, fontSize: 12.5),
              ),
            )
          else
            ...List.generate(bills.length, (i) {
              final tx = bills[i];
              final due = AxisFormat.parseIsoDate(tx.dueDate);
              return Container(
                padding: const EdgeInsets.symmetric(vertical: AxisSpace.xs),
                decoration: BoxDecoration(
                  border: i == bills.length - 1
                      ? null
                      : const Border(
                          bottom:
                              BorderSide(color: AxisColors.border, width: 1),
                        ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.description,
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontWeight: FontWeight.w500,
                              fontSize: 12.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Venc. ${AxisFormat.dateShort(due)}',
                            style: AxisTheme.mono(
                              size: 11,
                              weight: FontWeight.w400,
                              color: tx.isOverdue
                                  ? AxisColors.rose
                                  : AxisColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AxisSpace.sm),
                    Text(
                      AxisFormat.brl(tx.amount),
                      style: AxisTheme.mono(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: tx.isOverdue
                            ? AxisColors.rose
                            : AxisColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: () => c.toggleTransactionPaid(tx),
                      icon: const Icon(LucideIcons.checkCircle2,
                          size: 16, color: AxisColors.emerald),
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
}

class _MetricTableRow extends StatelessWidget {
  final String label;
  final String benchmark;
  final String value;
  final bool isGood;

  const _MetricTableRow({
    required this.label,
    required this.benchmark,
    required this.value,
    required this.isGood,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AxisSpace.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AxisColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  benchmark,
                  style: const TextStyle(
                    color: AxisColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: AxisTheme.mono(
              size: 13,
              weight: FontWeight.w600,
              color: isGood ? AxisColors.emerald : AxisColors.rose,
            ),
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
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AxisRadius.sm),
          ),
        ),
        const SizedBox(width: AxisSpace.xs),
        Text(
          label,
          style: const TextStyle(color: AxisColors.textSecondary, fontSize: 11),
        ),
      ],
    );
  }
}

class _PaymentSummaryItem extends StatelessWidget {
  final String label;
  final double amount;
  final double total;

  const _PaymentSummaryItem({
    required this.label,
    required this.amount,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (amount / total) * 100 : 0.0;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(color: AxisColors.textMuted, fontSize: 11.5),
          ),
          TextSpan(
            text:
                '${pct.toStringAsFixed(0)}% (${AxisFormat.brlCompact(amount)})',
            style: AxisTheme.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: AxisColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final VoidCallback onTap;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AxisSpace.sm),
        child: Row(
          children: [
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
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 185),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: AxisTheme.mono(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: valueColor,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
