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
        accentColor:
            c.monthNetBalance >= 0 ? AxisColors.emerald : AxisColors.rose,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'DESPESAS DO MÊS',
        value: AxisFormat.brl(totalExp),
        subtitle:
            'Fixas ${fixedPct.toStringAsFixed(0)}% • A pagar ${AxisFormat.brlCompact(c.monthExpensesPending)}',
        icon: LucideIcons.receipt,
        accentColor: AxisColors.rose,
        onTap: () => widget.onNavigateTab(1),
      ),
      AxisKpiTile(
        label: 'PROJEÇÃO FECHAMENTO',
        value: AxisFormat.brl(projectedExp),
        subtitle: budgetTarget > 0
            ? (projOver <= 0
                ? 'Sobra est. ${AxisFormat.brlCompact(projOver.abs())} vs meta'
                : 'Risco +${AxisFormat.brlCompact(projOver)} acima da meta')
            : 'Defina metas em Orçamentos',
        icon: LucideIcons.activity,
        accentColor: projOver > 0
            ? AxisColors.rose
            : budgetTarget > 0
                ? AxisColors.sky
                : AxisColors.textMuted,
        onTap: () => widget.onNavigateTab(2),
      ),
      AxisKpiTile(
        label: 'PATRIMÔNIO LÍQUIDO',
        value: AxisFormat.brl(c.netWorth, showSign: true),
        subtitle:
            'CDI +${AxisFormat.brlCompact(c.totalInvestmentMonthlyNetYield)}/m • Dív ${AxisFormat.brlCompact(c.totalAllActiveDebts)}',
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
            padding: const EdgeInsets.only(bottom: 14),
            child: AxisCard(
              backgroundColor: AxisColors.surface2,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(LucideIcons.database,
                      size: 15, color: AxisColors.amber),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Base de exemplo ativa. Limpe quando quiser começar seus lançamentos reais.',
                      style: TextStyle(
                          color: AxisColors.textSecondary, fontSize: 12.5),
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

        // Linha de KPIs de Telemetria
        ResponsiveKpiGrid(
          desktopColumns: 4,
          tabletColumns: 2,
          mobileColumns: 1,
          children: kpis,
        ),
        const SizedBox(height: 14),

        // Linha 1: Fluxo de Caixa 6M + Donut Categorias & Subcategorias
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

        const SizedBox(height: 14),

        // Linha 2: Burn Rate + Projeção Diária  |  Rigidez & Top Drenos
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: _buildDailyBurnDownCard(c)),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: _buildTopDrainsCard(c)),
            ],
          )
        else ...[
          _buildDailyBurnDownCard(c),
          const SizedBox(height: 14),
          _buildTopDrainsCard(c),
        ],

        const SizedBox(height: 14),

        // Linha 3: Padrão Semanal & Meios de Pagamento | Comprometimento 12M
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: _buildBehaviorCard(c)),
              const SizedBox(width: 14),
              Expanded(flex: 6, child: _buildFutureCommitmentCard(c)),
            ],
          )
        else ...[
          _buildBehaviorCard(c),
          const SizedBox(height: 14),
          _buildFutureCommitmentCard(c),
        ],

        const SizedBox(height: 14),

        // Linha 4: Próximos Vencimentos | Consolidado Patrimonial
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: _buildUpcomingBillsCard(c)),
              const SizedBox(width: 14),
              Expanded(flex: 4, child: _buildPortfolioSummaryCard(c)),
            ],
          )
        else ...[
          _buildUpcomingBillsCard(c),
          const SizedBox(height: 14),
          _buildPortfolioSummaryCard(c),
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

    final avgNet = series.isEmpty
        ? 0.0
        : series.fold(0.0, (s, p) => s + (p.income - p.expense)) / series.length;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Fluxo de Caixa — 6 Meses',
            subtitle:
                'Saldo médio: ${AxisFormat.brl(avgNet, showSign: true)}/mês',
            trailing: const Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                _LegendDot(color: AxisColors.emerald, label: 'Entradas'),
                _LegendDot(color: AxisColors.rose, label: 'Saídas'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AxisColors.border,
                    strokeWidth: 0.7,
                    dashArray: [3, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AxisColors.surface2,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final p = series[group.x.toInt()];
                      final kind = rodIndex == 0 ? 'Entradas' : 'Saídas';
                      final net = p.income - p.expense;
                      return BarTooltipItem(
                        '${p.label} • $kind\n${AxisFormat.brl(rod.toY)}\nSaldo: ${AxisFormat.brl(net, showSign: true)}',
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
                barGroups: List.generate(series.length, (i) {
                  final p = series[i];
                  return BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: p.income,
                        width: 8,
                        color: AxisColors.emerald,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2)),
                      ),
                      BarChartRodData(
                        toY: p.expense,
                        width: 8,
                        color: AxisColors.rose.withValues(alpha: 0.9),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const Divider(height: 20),
          // Faixa compacta de resultado líquido por mês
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
                    const SizedBox(height: 2),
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
    final activeTotal =
        activeCatId != null ? (c.monthExpensesByCategory[activeCatId] ?? 0.0) : 0.0;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Distribuição por Categoria',
            subtitle: 'Clique para inspecionar subcategorias',
          ),
          const SizedBox(height: 14),
          if (sortedCategories.isEmpty)
            SizedBox(
              height: 200,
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
                  width: 148,
                  height: 148,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          centerSpaceRadius: 46,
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
                          sections:
                              List.generate(sortedCategories.length, (i) {
                            final entry = sortedCategories[i];
                            final cat = c.categoryById(entry.key);
                            final color = AxisColors.fromHex(
                                cat?.colorHex ?? '#94A3B8');
                            final isSelected = entry.key == activeCatId;
                            return PieChartSectionData(
                              value: entry.value,
                              color: color,
                              radius: isSelected ? 20 : 14,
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
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: sortedCategories.take(5).map((entry) {
                      final cat = c.categoryById(entry.key);
                      final pct =
                          totalExp > 0 ? (entry.value / totalExp) * 100 : 0.0;
                      final selected = entry.key == activeCatId;
                      final color =
                          AxisColors.fromHex(cat?.colorHex ?? '#94A3B8');
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedCategoryId = entry.key),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                    color: color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 7),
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
                                  fontSize: 11,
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
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'DETALHE: ${activeCat.name.toUpperCase()}',
                      style: const TextStyle(
                        color: AxisColors.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AxisFormat.brl(activeTotal),
                    style: const TextStyle(
                      color: AxisColors.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...sortedSubs.take(4).map((se) {
                final sub = se.key == '_sem_sub'
                    ? null
                    : c.subcategoryById(se.key);
                final catTotal =
                    c.monthExpensesByCategory[activeCat.id] ?? 1.0;
                final ratio = (se.value / catTotal).clamp(0.0, 1.0);
                final catColor = AxisColors.fromHex(activeCat.colorHex);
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
                            color: catColor,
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
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 3,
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
    final now = DateTime.now();
    final isCurrentMonth =
        c.selectedMonth.year == now.year && c.selectedMonth.month == now.month;
    final daysInMonth = series.length;
    final currentDay = isCurrentMonth ? now.day.clamp(1, daysInMonth) : daysInMonth;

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

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Ritmo Diário & Projeção do Mês',
            subtitle: idealTotal > 0
                ? (delta <= 0
                    ? 'Tendência ${AxisFormat.brl(delta.abs())} dentro da meta'
                    : 'Projeta estourar meta em ${AxisFormat.brl(delta)}')
                : 'Acumulado diário de saídas',
            trailing: const Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                _LegendDot(color: AxisColors.sky, label: 'Real'),
                _LegendDot(color: AxisColors.amber, label: 'Tendência'),
                _LegendDot(color: AxisColors.textMuted, label: 'Ideal'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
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
                    strokeWidth: 0.7,
                    dashArray: [3, 4],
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
                                    : s.barIndex == 2
                                        ? AxisColors.amber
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
                    color: AxisColors.sky,
                    barWidth: 2.2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AxisColors.sky.withValues(alpha: 0.1),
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
                      color:
                          delta > 0 ? AxisColors.rose : AxisColors.amber,
                      barWidth: 1.8,
                      dashArray: [3, 4],
                      dotData: const FlDotData(show: true),
                    ),
                ],
              ),
            ),
          ),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Rigidez & Maiores Drenos',
            subtitle: 'Onde cortar para sobrar mais todo mês',
            trailing: AxisStatusPill(
              label: '${fixedPct.toStringAsFixed(0)}% fixo',
              color: highRigidity ? AxisColors.amber : AxisColors.emerald,
            ),
          ),
          const SizedBox(height: 12),
          // Barra Fixo/Parcelado vs Variável
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  Expanded(
                    flex: math.max(1, fixedPct.round()),
                    child: Container(
                      color: highRigidity ? AxisColors.amber : AxisColors.sky,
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
                    color: AxisColors.textSecondary,
                    fontSize: 11,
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
              final barColor = AxisColors.fromHex(d.colorHex);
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
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${d.pctOfExpense.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: AxisColors.textMuted,
                            fontSize: 11,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: (d.pctOfExpense / 100).clamp(0.02, 1.0),
                              minHeight: 3,
                              backgroundColor: AxisColors.surface2,
                              valueColor: AlwaysStoppedAnimation(barColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '-20% = ${AxisFormat.brlCompact(annualSave20)}/ano',
                          style: const TextStyle(
                            color: AxisColors.emerald,
                            fontSize: 10,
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
    maxDay *= 1.18;

    final byMethod = c.monthExpensesByPaymentMethod;
    final methodTotal = byMethod.values.fold(0.0, (s, v) => s + v);
    final credit = byMethod['credit'] ?? 0.0;
    final pix = byMethod['pix'] ?? 0.0;
    final debit = byMethod['debit'] ?? 0.0;
    final other = math.max(0.0, methodTotal - credit - pix - debit);

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AxisSectionHeader(
            title: 'Padrão Semanal & Pagamentos',
            subtitle: 'Dias de maior saída e dependência de crédito',
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 138,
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
                    getTooltipColor: (_) => AxisColors.surface2,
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
                      reservedSize: 44,
                      getTitlesWidget: (v, _) => Text(
                        AxisFormat.brlCompact(v),
                        style: const TextStyle(
                          color: AxisColors.textMuted,
                          fontSize: 9.5,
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
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            weekdays[idx].label,
                            style: TextStyle(
                              color: idx >= 4
                                  ? AxisColors.amber
                                  : AxisColors.textMuted,
                              fontSize: 10,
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
                        width: 14,
                        color: i >= 4 ? AxisColors.amber : AxisColors.sky,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(3)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const Divider(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _PaymentChip(
                label: 'Crédito',
                amount: credit,
                total: methodTotal,
                color: AxisColors.amber,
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
                color: AxisColors.sky,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Comprometimento Futuro (12M)',
            subtitle: 'Total já travado nos próximos 12 meses: ${AxisFormat.brlCompact(yearTotal)}',
            trailing: const Wrap(
              spacing: 8,
              children: [
                _LegendDot(color: AxisColors.amber, label: 'Parc.'),
                _LegendDot(color: AxisColors.sky, label: 'Financ.'),
                _LegendDot(color: AxisColors.rose, label: 'Consig.'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 185,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                    color: AxisColors.border,
                    strokeWidth: 0.7,
                    dashArray: [3, 4],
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
                        width: 11,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2)),
                        rodStackItems: [
                          BarChartRodStackItem(
                              0, p.installments, AxisColors.amber),
                          BarChartRodStackItem(
                              p.installments,
                              p.installments + p.financing,
                              AxisColors.sky),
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
            title: 'Próximos Vencimentos',
            subtitle: 'Contas e parcelas em aberto',
            trailing: TextButton(
              onPressed: () => widget.onNavigateTab(1),
              child: const Text('Ver todos'),
            ),
          ),
          const SizedBox(height: 12),
          if (bills.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Nenhuma conta pendente.',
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
                      size: 32,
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
                                    fontSize: 13,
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
                            'Vence ${AxisFormat.dateShort(due)}',
                            style: TextStyle(
                              color: tx.isOverdue
                                  ? AxisColors.rose
                                  : AxisColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AxisFormat.brl(tx.amount),
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => c.toggleTransactionPaid(tx),
                      icon: const Icon(LucideIcons.checkCircle2,
                          size: 17, color: AxisColors.emerald),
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

  Widget _buildPortfolioSummaryCard(FinanceController c) {
    final clt = c.cltResult;
    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AxisSectionHeader(
            title: 'Posição Consolidada',
            subtitle: 'CLT, investimentos e passivos',
            trailing: TextButton(
              onPressed: () => widget.onNavigateTab(6),
              child: const Text('Assistente IA'),
            ),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: LucideIcons.briefcase,
            color: AxisColors.emerald,
            label: 'Salário Líq. + VR/VA',
            value: clt != null
                ? AxisFormat.brl(clt.totalCompensationPackage)
                : 'R\$ 0,00',
            onTap: () => widget.onNavigateTab(3),
          ),
          const Divider(height: 16),
          _SummaryRow(
            icon: LucideIcons.piggyBank,
            color: AxisColors.teal,
            label: 'Investimentos (${c.preferences.cdiAnnualRate.toStringAsFixed(2)}% CDI)',
            value:
                '${AxisFormat.brlCompact(c.totalInvested)} (+${AxisFormat.brlCompact(c.totalInvestmentMonthlyNetYield)}/m)',
            onTap: () => widget.onNavigateTab(4),
          ),
          const Divider(height: 16),
          _SummaryRow(
            icon: LucideIcons.shieldAlert,
            color: AxisColors.rose,
            label: 'Negativadas (Acordo)',
            value:
                '${AxisFormat.brlCompact(c.totalDebtNegativadaFace)} → ${AxisFormat.brlCompact(c.totalDebtNegativadaOffer)}',
            onTap: () => widget.onNavigateTab(5),
          ),
          const Divider(height: 16),
          _SummaryRow(
            icon: LucideIcons.landmark,
            color: AxisColors.sky,
            label: 'Financiamentos + Consignado',
            value:
                AxisFormat.brl(c.totalDebtFinancing + c.totalDebtConsignado),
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
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AxisColors.textSecondary, fontSize: 10.5),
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
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                    color: AxisColors.textSecondary, fontSize: 12.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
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
