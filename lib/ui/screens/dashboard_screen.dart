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
                  ? 'Dados zerados localmente e no Supabase!'
                  : 'Dados zerados! Pronto para seus lançamentos.',
            ),
          ),
        );
      }
    }
  }

  Widget _symmetricPair(bool isWide, Widget left, Widget right) {
    if (!isWide) {
      return Column(
        children: [
          left,
          const SizedBox(height: 14),
          right,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 14),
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
        label: 'SALDO LÍQUIDO',
        value: AxisFormat.brl(c.monthNetBalance, showSign: true),
        subtitle: c.monthIncome > 0
            ? 'Poupança ${c.monthSavingsRate.toStringAsFixed(0)}% • Rec ${AxisFormat.brlCompact(c.monthIncome)}'
            : 'Entradas ${AxisFormat.brlCompact(c.monthIncome)}',
        icon: LucideIcons.wallet,
        centerAligned: true,
        accentColor:
            c.monthNetBalance >= 0 ? AxisColors.emerald : AxisColors.rose,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'DESPESAS DO MÊS',
        value: AxisFormat.brl(totalExp),
        subtitle:
            'Fixas ${fixedPct.toStringAsFixed(0)}% • Pendente ${AxisFormat.brlCompact(c.monthExpensesPending)}',
        icon: LucideIcons.receipt,
        centerAligned: true,
        accentColor: totalExp > budgetTarget && budgetTarget > 0
            ? AxisColors.rose
            : AxisColors.neonBlue,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'PROJEÇÃO FECHAMENTO',
        value: AxisFormat.brl(projectedExp),
        subtitle: budgetTarget > 0
            ? (projOver <= 0
                ? 'Dentro da meta (-${AxisFormat.brlCompact(projOver.abs())})'
                : 'Risco +${AxisFormat.brlCompact(projOver)} acima da meta')
            : 'Defina metas em Orçamentos',
        icon: LucideIcons.activity,
        centerAligned: true,
        accentColor: projOver > 0
            ? AxisColors.rose
            : budgetTarget > 0
                ? AxisColors.emerald
                : AxisColors.neonBlue,
        onTap: () => widget.onNavigateTab(2),
      ),
      AxisKpiTile(
        label: 'PATRIMÔNIO LÍQUIDO',
        value: AxisFormat.brl(c.netWorth, showSign: true),
        subtitle:
            'CDI +${AxisFormat.brlCompact(c.totalInvestmentMonthlyNetYield)}/m • Dív ${AxisFormat.brlCompact(c.totalAllActiveDebts)}',
        icon: LucideIcons.trendingUp,
        centerAligned: true,
        accentColor: c.netWorth >= 0 ? AxisColors.emerald : AxisColors.rose,
        onTap: () => widget.onNavigateTab(4),
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (c.isDemoMode)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: AxisCard(
                    backgroundColor: AxisColors.surface2,
                    borderColor: AxisColors.neonBlueBorder,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.database,
                            size: 15, color: AxisColors.neonBlue),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Base de exemplo ativa. Limpe quando quiser começar seus lançamentos reais.',
                            style: TextStyle(
                                color: AxisColors.textSecondary,
                                fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: () => _confirmWipeData(c),
                          icon: const Icon(LucideIcons.trash2, size: 13),
                          label: const Text('Limpar Exemplo'),
                        ),
                      ],
                    ),
                  ),
                ),

              // 4 KPIs Centralizados
              ResponsiveKpiGrid(
                desktopColumns: 4,
                tabletColumns: 2,
                mobileColumns: 1,
                children: kpis,
              ),
              const SizedBox(height: 14),

              // Linha 1 (Simétrica): Fluxo de Caixa (Curvas Área) | Saúde Financeira (0-100)
              _symmetricPair(
                isWide,
                _buildCashflowChartCard(c),
                _buildExecutiveHealthCard(c),
              ),
              const SizedBox(height: 14),

              // Linha 2 (Simétrica): Ritmo Diário & Tendência | Distribuição por Categoria
              _symmetricPair(
                isWide,
                _buildDailyBurnDownCard(c),
                _buildCategoryDonutCard(
                    c, sortedCategories, activeDrillCatId, totalExp),
              ),
              const SizedBox(height: 14),

              // Linha 3 (Simétrica): Rigidez & Maiores Drenos | Padrão Semanal & Pagamentos
              _symmetricPair(
                isWide,
                _buildTopDrainsCard(c),
                _buildBehaviorCard(c),
              ),
              const SizedBox(height: 14),

              // Linha 4 (Simétrica): Comprometimento 12M | Agenda & Posição
              _symmetricPair(
                isWide,
                _buildFutureCommitmentCard(c),
                _buildBillsAndPositionCard(c),
              ),
              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCashflowChartCard(FinanceController c) {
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
      topAccentColor: AxisColors.neonBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisCenteredHeader(
            title: 'Fluxo de Caixa — 6 Meses',
            subtitle:
                'Saldo médio: ${AxisFormat.brl(avgNet, showSign: true)}/mês',
            legend: const Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 4,
              children: [
                _LegendDot(color: AxisColors.emerald, label: 'Entradas'),
                _LegendDot(color: AxisColors.rose, label: 'Saídas'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              height: 205,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AxisColors.border,
                      strokeWidth: 0.5,
                      dashArray: [3, 4],
                    ),
                    getDrawingVerticalLine: (_) => const FlLine(
                      color: AxisColors.surface2,
                      strokeWidth: 0.5,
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
                          '${p.label} • ${isInc ? "Entradas" : "Saídas"}\n${AxisFormat.brl(s.y)}',
                          TextStyle(
                            color:
                                isInc ? AxisColors.emerald : AxisColors.rose,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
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
                        reservedSize: 50,
                        getTitlesWidget: (v, _) => Text(
                          AxisFormat.brlCompact(v),
                          style: const TextStyle(
                            color: AxisColors.textMuted,
                            fontSize: 10,
                            fontFeatures: [FontFeature.tabularFigures()],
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
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              series[idx].label,
                              style: const TextStyle(
                                color: AxisColors.textSecondary,
                                fontSize: 10.5,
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
                      isCurved: true,
                      curveSmoothness: 0.22,
                      color: AxisColors.emerald,
                      barWidth: 2,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AxisColors.emerald.withValues(alpha: 0.14),
                            AxisColors.emerald.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    LineChartBarData(
                      spots: List.generate(
                        series.length,
                        (i) => FlSpot(i.toDouble(), series[i].expense),
                      ),
                      isCurved: true,
                      curveSmoothness: 0.22,
                      color: AxisColors.rose,
                      barWidth: 2,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AxisColors.rose.withValues(alpha: 0.12),
                            AxisColors.rose.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 22),
          Row(
            children: series.map((p) {
              final net = p.income - p.expense;
              final positive = net >= 0;
              return Expanded(
                child: Column(
                  children: [
                    Text(
                      p.label,
                      style: const TextStyle(
                          color: AxisColors.textMuted, fontSize: 10),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AxisFormat.brlCompact(net),
                        style: TextStyle(
                          color: positive ? AxisColors.emerald : AxisColors.rose,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildExecutiveHealthCard(FinanceController c) {
    final h = c.financialHealthSummary;
    final scoreColor = h.score >= 70
        ? AxisColors.emerald
        : h.score >= 50
            ? AxisColors.neonBlue
            : AxisColors.rose;

    final savingsOk = h.savingsRate >= 15;
    final budgetOk = h.budgetUsagePct <= 100 && h.budgetUsagePct > 0;
    final fixedOk = h.fixedPct <= 60;
    final reserveOk = h.emergencyMonths >= 3;

    return AxisCard(
      topAccentColor: scoreColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisCenteredHeader(
            title: 'Índice de Saúde Financeira',
            subtitle: 'Equilíbrio de caixa, orçamento e reserva',
            legend: AxisStatusPill(
              label: 'Nível: ${h.status}',
              color: scoreColor,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: SizedBox(
              width: 150,
              height: 150,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      startDegreeOffset: 270,
                      centerSpaceRadius: 58,
                      sectionsSpace: 0,
                      sections: [
                        PieChartSectionData(
                          value: h.score.toDouble(),
                          color: scoreColor,
                          radius: 9,
                          showTitle: false,
                        ),
                        PieChartSectionData(
                          value: math.max(0.0, 100.0 - h.score),
                          color: AxisColors.surface3,
                          radius: 7,
                          showTitle: false,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${h.score}',
                        style: TextStyle(
                          color: scoreColor,
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'DE 100',
                        style: TextStyle(
                          color: AxisColors.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _HealthMetricBox(
                    label: 'POUPANÇA MÊS',
                    value: '${h.savingsRate.toStringAsFixed(0)}%',
                    hint: savingsOk ? 'Meta >= 15%' : 'Abaixo de 15%',
                    isGood: h.savingsRate >= 10,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HealthMetricBox(
                    label: 'USO DO TETO',
                    value: '${h.budgetUsagePct.toStringAsFixed(0)}%',
                    hint: budgetOk ? 'Dentro do teto' : 'Acima do limite',
                    isGood: h.budgetUsagePct <= 100,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _HealthMetricBox(
                    label: 'CUSTO FIXO',
                    value: '${h.fixedPct.toStringAsFixed(0)}%',
                    hint: fixedOk ? 'Estrutura leve' : 'Rigidez alta',
                    isGood: h.fixedPct <= 65,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _HealthMetricBox(
                    label: 'RESERVA CDI',
                    value: '${h.emergencyMonths.toStringAsFixed(1)}m',
                    hint: reserveOk ? 'Reserva sólida' : 'Meta: 3–6 meses',
                    isGood: h.emergencyMonths >= 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyBurnDownCard(FinanceController c) {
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
      topAccentColor: AxisColors.neonBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisCenteredHeader(
            title: 'Ritmo Diário & Projeção 30d',
            subtitle: idealTotal > 0
                ? (delta <= 0
                    ? 'Projeção favorável: -${AxisFormat.brl(delta.abs())} abaixo da meta'
                    : 'Alerta: projeta estourar em +${AxisFormat.brl(delta)}')
                : 'Acumulado diário de saídas no mês',
            legend: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                const _LegendDot(color: AxisColors.neonBlue, label: 'Real'),
                _LegendDot(
                  color: trendColor,
                  label: delta > 0 ? 'Tendência (Estouro)' : 'Tendência (OK)',
                ),
                const _LegendDot(color: AxisColors.textMuted, label: 'Meta'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              height: 210,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AxisColors.border,
                      strokeWidth: 0.5,
                      dashArray: [3, 4],
                    ),
                    getDrawingVerticalLine: (_) => const FlLine(
                      color: AxisColors.surface2,
                      strokeWidth: 0.5,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AxisColors.surface3,
                      getTooltipItems: (spots) => spots
                          .map((s) => LineTooltipItem(
                                'Dia ${s.x.toInt()}: ${AxisFormat.brl(s.y)}',
                                TextStyle(
                                  color: s.barIndex == 0
                                      ? AxisColors.neonBlue
                                      : s.barIndex == 2
                                          ? trendColor
                                          : AxisColors.textSecondary,
                                  fontSize: 11,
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
                        reservedSize: 50,
                        getTitlesWidget: (v, _) => Text(
                          AxisFormat.brlCompact(v),
                          style: const TextStyle(
                            color: AxisColors.textMuted,
                            fontSize: 10,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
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
                                color: AxisColors.textMuted, fontSize: 10),
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: realSpots,
                      isCurved: false,
                      color: AxisColors.neonBlue,
                      barWidth: 2.0,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AxisColors.neonBlue.withValues(alpha: 0.16),
                            AxisColors.neonBlue.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    LineChartBarData(
                      spots: series
                          .map((p) => FlSpot(p.day.toDouble(), p.idealPace))
                          .toList(),
                      isCurved: false,
                      color: AxisColors.textMuted,
                      barWidth: 1.1,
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
    final activeTotal = activeCatId != null
        ? (c.monthExpensesByCategory[activeCatId] ?? 0.0)
        : 0.0;

    return AxisCard(
      topAccentColor: AxisColors.neonBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AxisCenteredHeader(
            title: 'Distribuição por Categoria',
            subtitle: 'Selecione uma fatia para detalhar subcategorias',
          ),
          const SizedBox(height: 16),
          if (sortedCategories.isEmpty)
            SizedBox(
              height: 210,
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
            Center(
              child: SizedBox(
                width: 152,
                height: 152,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 54,
                        sectionsSpace: 2,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, resp) {
                            if (!event.isInterestedForInteractions) return;
                            final idx =
                                resp?.touchedSection?.touchedSectionIndex;
                            if (idx != null &&
                                idx >= 0 &&
                                idx < sortedCategories.length) {
                              setState(() {
                                _selectedCategoryId =
                                    sortedCategories[idx].key;
                              });
                            }
                          },
                        ),
                        sections: List.generate(sortedCategories.length, (i) {
                          final entry = sortedCategories[i];
                          final cat = c.categoryById(entry.key);
                          final color =
                              AxisColors.fromHex(cat?.colorHex ?? '#00C2FF')
                                  .withValues(alpha: 0.85);
                          final isSelected = entry.key == activeCatId;
                          return PieChartSectionData(
                            value: entry.value,
                            color: color,
                            radius: isSelected ? 15 : 10,
                            showTitle: false,
                          );
                        }),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          activeCat?.name ?? 'Total',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AxisColors.textMuted,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          AxisFormat.brlCompact(activeTotal),
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: sortedCategories.take(6).map((entry) {
                  final cat = c.categoryById(entry.key);
                  final pct =
                      totalExp > 0 ? (entry.value / totalExp) * 100 : 0.0;
                  final selected = entry.key == activeCatId;
                  final color =
                      AxisColors.fromHex(cat?.colorHex ?? '#00C2FF');
                  return InkWell(
                    onTap: () =>
                        setState(() => _selectedCategoryId = entry.key),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: selected
                            ? AxisColors.neonBlueSoft
                            : AxisColors.surface2,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? AxisColors.neonBlueBorder
                              : AxisColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                                color: color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${cat?.name ?? "Outros"} ${pct.toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: selected
                                  ? AxisColors.textPrimary
                                  : AxisColors.textSecondary,
                              fontSize: 11,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (activeCat != null && sortedSubs.isNotEmpty) ...[
              const Divider(height: 20),
              ...sortedSubs.take(3).map((se) {
                final sub = se.key == '_sem_sub'
                    ? null
                    : c.subcategoryById(se.key);
                final catTotal =
                    c.monthExpensesByCategory[activeCat.id] ?? 1.0;
                final ratio = (se.value / catTotal).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            AxisIcons.resolve(
                                sub?.iconKey ?? activeCat.iconKey),
                            size: 12,
                            color: AxisColors.neonBlue,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              sub?.name ?? 'Geral',
                              style: const TextStyle(
                                  color: AxisColors.textPrimary, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            AxisFormat.brl(se.value),
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 2.5,
                          backgroundColor: AxisColors.surface2,
                          valueColor: const AlwaysStoppedAnimation(
                              AxisColors.neonBlue),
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
      topAccentColor: highRigidity ? AxisColors.rose : AxisColors.emerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisCenteredHeader(
            title: 'Rigidez & Maiores Drenos',
            subtitle: 'Economia anual estimada cortando 20% dos maiores gastos',
            legend: AxisStatusPill(
              label: highRigidity
                  ? 'Fixo alto (${fixedPct.toStringAsFixed(0)}%)'
                  : 'Rigidez controlada (${fixedPct.toStringAsFixed(0)}%)',
              color: highRigidity ? AxisColors.rose : AxisColors.emerald,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 5,
              child: Row(
                children: [
                  Expanded(
                    flex: math.max(1, fixedPct.round()),
                    child: Container(
                      color:
                          highRigidity ? AxisColors.rose : AxisColors.neonBlue,
                    ),
                  ),
                  Expanded(
                    flex: math.max(1, (100 - fixedPct).round()),
                    child: Container(color: AxisColors.emerald),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Fixo/Parc.: ${AxisFormat.brlCompact(split.fixed)}',
                  style: const TextStyle(
                    color: AxisColors.textSecondary,
                    fontSize: 11,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'Variável: ${AxisFormat.brlCompact(split.variable)}',
                  style: const TextStyle(
                    color: AxisColors.emerald,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 20),
          if (drains.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'Sem despesas no mês selecionado.',
                  style: TextStyle(color: AxisColors.textMuted, fontSize: 12.5),
                ),
              ),
            )
          else
            ...drains.map((d) {
              final annualSave20 = d.amount * 0.20 * 12;
              final isHeavy = d.pctOfExpense >= 25;
              final barColor = isHeavy ? AxisColors.rose : AxisColors.neonBlue;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${d.label} (${d.categoryName})',
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AxisFormat.brl(d.amount),
                          style: TextStyle(
                            color: isHeavy
                                ? AxisColors.rose
                                : AxisColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: (d.pctOfExpense / 100).clamp(0.03, 1.0),
                              minHeight: 2.5,
                              backgroundColor: AxisColors.surface2,
                              valueColor: AlwaysStoppedAnimation(barColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '-20% = +${AxisFormat.brlCompact(annualSave20)}/ano',
                          style: const TextStyle(
                            color: AxisColors.emerald,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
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

  Widget _buildBehaviorCard(FinanceController c) {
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
      topAccentColor: AxisColors.neonBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AxisCenteredHeader(
            title: 'Gastos por Dia da Semana & Pagamentos',
            subtitle: 'Concentração semanal e uso de cartão',
            legend: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              children: [
                _LegendDot(color: AxisColors.neonBlue, label: 'Seg–Qui'),
                _LegendDot(color: AxisColors.rose, label: 'Sex–Dom'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              height: 165,
              child: BarChart(
                BarChartData(
                  maxY: maxDay,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AxisColors.border,
                      strokeWidth: 0.5,
                      dashArray: [3, 4],
                    ),
                    getDrawingVerticalLine: (_) => const FlLine(
                      color: AxisColors.surface2,
                      strokeWidth: 0.5,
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
                          const TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 11,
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
                        reservedSize: 48,
                        getTitlesWidget: (v, _) => Text(
                          AxisFormat.brlCompact(v),
                          style: const TextStyle(
                            color: AxisColors.textMuted,
                            fontSize: 10,
                            fontFeatures: [FontFeature.tabularFigures()],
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
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              weekdays[idx].label,
                              style: TextStyle(
                                color: idx >= 4
                                    ? AxisColors.rose
                                    : AxisColors.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(weekdays.length, (i) {
                    final w = weekdays[i];
                    final c = i >= 4 ? AxisColors.rose : AxisColors.neonBlue;
                    return BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: w.amount,
                          width: 9,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              c.withValues(alpha: 0.9),
                              c.withValues(alpha: 0.14),
                            ],
                          ),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(2)),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
          const Divider(height: 22),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                _PaymentChip(
                  label: 'Crédito',
                  amount: credit,
                  total: methodTotal,
                  color: AxisColors.rose,
                ),
                _PaymentChip(
                  label: 'Pix',
                  amount: pix,
                  total: methodTotal,
                  color: AxisColors.emerald,
                ),
                _PaymentChip(
                  label: 'Débito',
                  amount: debit,
                  total: methodTotal,
                  color: AxisColors.neonBlue,
                ),
                if (other > 0)
                  _PaymentChip(
                    label: 'Outros',
                    amount: other,
                    total: methodTotal,
                    color: AxisColors.textMuted,
                  ),
              ],
            ),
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
      topAccentColor: yearTotal > 0 ? AxisColors.rose : AxisColors.emerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AxisCenteredHeader(
            title: 'Comprometimento Futuro (12M)',
            subtitle: 'Total comprometido: ${AxisFormat.brl(yearTotal)}',
            legend: const Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                _LegendDot(color: AxisColors.neonBlue, label: 'Parcelas'),
                _LegendDot(color: AxisColors.teal, label: 'Financiamentos'),
                _LegendDot(color: AxisColors.rose, label: 'Consignado/Acordo'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SizedBox(
              height: 205,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: true,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AxisColors.border,
                      strokeWidth: 0.5,
                      dashArray: [3, 4],
                    ),
                    getDrawingVerticalLine: (_) => const FlLine(
                      color: AxisColors.surface2,
                      strokeWidth: 0.5,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AxisColors.surface3,
                      getTooltipItem: (group, _, __, ___) {
                        final p = series[group.x.toInt()];
                        return BarTooltipItem(
                          '${p.label}\nTotal: ${AxisFormat.brl(p.total)}',
                          const TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 11,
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
                        reservedSize: 48,
                        getTitlesWidget: (v, _) => Text(
                          AxisFormat.brlCompact(v),
                          style: const TextStyle(
                            color: AxisColors.textMuted,
                            fontSize: 10,
                            fontFeatures: [FontFeature.tabularFigures()],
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
                            padding: const EdgeInsets.only(top: 5),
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
                          width: 8,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(2)),
                          rodStackItems: [
                            BarChartRodStackItem(
                              0,
                              p.installments,
                              AxisColors.neonBlue.withValues(alpha: 0.85),
                            ),
                            BarChartRodStackItem(
                              p.installments,
                              p.installments + p.financing,
                              AxisColors.teal.withValues(alpha: 0.85),
                            ),
                            BarChartRodStackItem(
                              p.installments + p.financing,
                              p.installments +
                                  p.financing +
                                  p.consignado +
                                  p.agreements,
                              AxisColors.rose.withValues(alpha: 0.85),
                            ),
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
      topAccentColor: AxisColors.neonBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AxisCenteredHeader(
            title: 'Agenda & Posição Consolidada',
            subtitle: 'Vencimentos próximos, CLT, CDI e dívidas',
          ),
          const SizedBox(height: 14),
          _SummaryRow(
            icon: LucideIcons.briefcase,
            color: AxisColors.emerald,
            label: 'Pacote CLT (Líq + VR/VA)',
            value: clt != null
                ? AxisFormat.brl(clt.totalCompensationPackage)
                : 'R\$ 0,00',
            onTap: () => widget.onNavigateTab(3),
          ),
          _SummaryRow(
            icon: LucideIcons.piggyBank,
            color: AxisColors.emerald,
            label:
                'Caixinhas (${c.preferences.cdiAnnualRate.toStringAsFixed(2)}% CDI)',
            value:
                '${AxisFormat.brlCompact(c.totalInvested)} (+${AxisFormat.brlCompact(c.totalInvestmentMonthlyNetYield)}/m)',
            onTap: () => widget.onNavigateTab(4),
          ),
          _SummaryRow(
            icon: LucideIcons.shieldAlert,
            color: AxisColors.rose,
            label: 'Dívidas Ativas (Totais)',
            value: AxisFormat.brl(c.totalAllActiveDebts),
            onTap: () => widget.onNavigateTab(5),
          ),
          const Divider(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'PRÓXIMOS VENCIMENTOS',
                  style: TextStyle(
                    color: AxisColors.neonBlue,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigateTab(1),
                child: const Text('Ver todos'),
              ),
            ],
          ),
          if (bills.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Nenhuma conta pendente.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AxisColors.textMuted, fontSize: 12.5),
              ),
            )
          else
            ...bills.map((tx) {
              final cat = c.categoryById(tx.categoryId);
              final due = AxisFormat.parseIsoDate(tx.dueDate);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    CategoryIconBadge(
                      iconKey: cat?.iconKey ?? 'receipt',
                      colorHex: cat?.colorHex ?? '#00C2FF',
                      size: 30,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tx.description,
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Vence ${AxisFormat.dateShort(due)}',
                            style: TextStyle(
                              color: tx.isOverdue
                                  ? AxisColors.rose
                                  : AxisColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      AxisFormat.brl(tx.amount),
                      style: const TextStyle(
                        color: AxisColors.rose,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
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

class _HealthMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final String hint;
  final bool isGood;

  const _HealthMetricBox({
    required this.label,
    required this.value,
    required this.hint,
    required this.isGood,
  });

  @override
  Widget build(BuildContext context) {
    final color = isGood ? AxisColors.emerald : AxisColors.rose;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AxisColors.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AxisColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AxisColors.textMuted,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.65,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AxisColors.textSecondary, fontSize: 10.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

class _PaymentChip extends StatelessWidget {
  final String label;
  final double amount;
  final double total;
  final Color color;

  const _PaymentChip({
    required this.label,
    required this.amount,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (amount / total) * 100 : 0.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label ${pct.toStringAsFixed(0)}% (${AxisFormat.brlCompact(amount)})',
          style: const TextStyle(
            color: AxisColors.textSecondary,
            fontSize: 11,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _SummaryRow({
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
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    color: AxisColors.textSecondary, fontSize: 12),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 185),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
