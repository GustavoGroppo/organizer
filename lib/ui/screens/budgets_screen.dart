import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';
import '../widgets/category_manager_dialog.dart';

class BudgetsScreen extends StatefulWidget {
  final FinanceController controller;

  const BudgetsScreen({super.key, required this.controller});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  Future<void> _openBudgetForm({BudgetModel? existing}) async {
    final c = widget.controller;
    final expCats =
        c.categories.where((cat) => cat.type == TransactionType.expense).toList();
    if (expCats.isEmpty) return;

    var catId = existing?.categoryId ?? expCats.first.id;
    String? subId = existing?.subcategoryId;
    final limitCtrl = TextEditingController(
      text: existing != null
          ? existing.limitAmount.toStringAsFixed(2).replaceAll('.', ',')
          : '',
    );
    var rollover = existing?.rollover ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final subs = c.subcategoriesFor(catId);
          return AlertDialog(
            title: Text(existing == null ? 'Novo Orçamento' : 'Editar Orçamento'),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: expCats.any((e) => e.id == catId)
                        ? catId
                        : expCats.first.id,
                    decoration: const InputDecoration(labelText: 'Categoria'),
                    items: expCats
                        .map((e) =>
                            DropdownMenuItem(value: e.id, child: Text(e.name)))
                        .toList(),
                    onChanged: existing != null
                        ? null
                        : (v) {
                            if (v != null) {
                              setLocal(() {
                                catId = v;
                                subId = null;
                              });
                            }
                          },
                  ),
                  if (subs.isNotEmpty) ...[
                    const SizedBox(height: AxisSpace.md),
                    DropdownButtonFormField<String?>(
                      initialValue:
                          subs.any((s) => s.id == subId) ? subId : null,
                      decoration: const InputDecoration(
                        labelText: 'Subcategoria (opcional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Toda a categoria'),
                        ),
                        ...subs.map((s) => DropdownMenuItem<String?>(
                              value: s.id,
                              child: Text(s.name),
                            )),
                      ],
                      onChanged: existing != null
                          ? null
                          : (v) => setLocal(() => subId = v),
                    ),
                  ],
                  const SizedBox(height: AxisSpace.md),
                  TextField(
                    controller: limitCtrl,
                    style: AxisTheme.mono(size: 13),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Teto Mensal (R\$)',
                      hintText: 'Ex: 1200,00',
                    ),
                  ),
                  const SizedBox(height: AxisSpace.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Acumular saldo restante (Rollover)',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: rollover,
                    onChanged: (v) => setLocal(() => rollover = v),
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
                onPressed: () {
                  final amt = AxisFormat.parseMoney(limitCtrl.text);
                  if (amt == null || amt <= 0) return;
                  Navigator.of(ctx).pop(true);
                },
                child: const Text('Salvar Meta'),
              ),
            ],
          );
        },
      ),
    );

    if (saved == true) {
      final amt = AxisFormat.parseMoney(limitCtrl.text) ?? 0;
      if (amt > 0) {
        await c.saveBudget(
          categoryId: catId,
          subcategoryId: subId,
          limitAmount: amt,
          rollover: rollover,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 860;
    final monthBudgets = c.monthBudgets;
    final expByCat = c.monthExpensesByCategory;

    final now = DateTime.now();
    final isCurrentMonth = c.selectedMonth.year == now.year &&
        c.selectedMonth.month == now.month;
    final daysInMonth =
        DateTime(c.selectedMonth.year, c.selectedMonth.month + 1, 0).day;
    final remainingDays = isCurrentMonth
        ? math.max(1, daysInMonth - now.day + 1)
        : daysInMonth;

    final totalBudget = c.monthTotalBudget;
    final totalSpentInBudgets = monthBudgets
        .where((b) => b.subcategoryId == null)
        .fold<double>(0, (s, b) => s + (expByCat[b.categoryId] ?? 0));
    final totalRemaining = totalBudget - totalSpentInBudgets;

    // Distribuição 50 / 30 / 20 real do mês
    double needsSpent = 0;
    double wantsSpent = 0;
    double debtSpent = 0;
    for (final tx in c.monthTransactions) {
      if (tx.type != TransactionType.expense) continue;
      final group = c.categoryById(tx.categoryId)?.budgetGroup ?? 'wants';
      if (group == 'needs') {
        needsSpent += tx.amount;
      } else if (group == 'debt') {
        debtSpent += tx.amount;
      } else {
        wantsSpent += tx.amount;
      }
    }
    final baseIncome = math.max(c.monthIncome, 1.0);
    final usedPct = totalBudget > 0 ? (totalSpentInBudgets / totalBudget) * 100 : 0.0;

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisSectionHeader(
          title: 'Orçamentos — ${AxisFormat.monthYearLabel(c.selectedMonth)}',
          subtitle:
              'Defina tetos mensais por categoria ou subcategoria e acompanhe o ritmo diário',
          trailing: Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.sm,
            children: [
              OutlinedButton.icon(
                onPressed: () => showAdaptiveAxisSheet(
                  context: context,
                  maxWidth: 680,
                  child: CategoryManagerDialog(controller: c),
                ),
                icon: const Icon(LucideIcons.layers, size: 15),
                label: const Text('Categorias'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final copied = await c.copyBudgetsFromPreviousMonth();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(copied > 0
                          ? '$copied orçamentos copiados do mês anterior.'
                          : 'Nenhum orçamento novo encontrado no mês anterior.'),
                    ),
                  );
                },
                icon: const Icon(LucideIcons.repeat, size: 15),
                label: const Text('Copiar Mês Anterior'),
              ),
              ElevatedButton.icon(
                onPressed: () => _openBudgetForm(),
                icon: const Icon(LucideIcons.plus, size: 15),
                label: const Text('Novo Orçamento'),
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
              label: 'Total Orçado no Mês',
              value: AxisFormat.brl(totalBudget),
              subtitle: '${monthBudgets.length} metas configuradas',
              emphasizeValue: true,
            ),
            AxisKpiTile(
              label: 'Gasto nas Categorias Orçadas',
              value: AxisFormat.brl(totalSpentInBudgets),
              subtitle: totalBudget > 0
                  ? '${usedPct.toStringAsFixed(0)}% do limite'
                  : 'Configure um orçamento',
              deltaText: totalBudget > 0
                  ? '${usedPct.toStringAsFixed(0)}%'
                  : null,
              deltaPositive: totalRemaining >= 0,
            ),
            AxisKpiTile(
              label: 'Disponível por Dia ($remainingDays d)',
              value: AxisFormat.brl(math.max(0, totalRemaining / remainingDays)),
              subtitle: 'Saldo restante no período',
              deltaText: AxisFormat.brl(totalRemaining, showSign: true),
              deltaPositive: totalRemaining >= 0,
            ),
          ],
        ),
        const SizedBox(height: AxisSpace.lg),
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AxisSectionHeader(
                title: 'Distribuição 50 / 30 / 20 sobre a Receita',
                subtitle:
                    'Necessidades (50%) • Desejos/Estilo de Vida (30%) • Dívidas & Reserva (20%)',
              ),
              const SizedBox(height: AxisSpace.md),
              _RuleBar(
                label: 'Necessidades (Moradia, Alimentação, Saúde, Transporte)',
                actualPct: (needsSpent / baseIncome) * 100,
                targetPct: c.preferences.budgetRuleNeeds,
                amount: needsSpent,
                color: AxisColors.accent,
              ),
              const SizedBox(height: AxisSpace.md),
              _RuleBar(
                label: 'Desejos & Estilo de Vida (Lazer, Compras, Educação)',
                actualPct: (wantsSpent / baseIncome) * 100,
                targetPct: c.preferences.budgetRuleWants,
                amount: wantsSpent,
                color: AxisColors.slate,
              ),
              const SizedBox(height: AxisSpace.md),
              _RuleBar(
                label: 'Dívidas & Parcelas (vs Meta 20% Quitação/Reserva)',
                actualPct: (debtSpent / baseIncome) * 100,
                targetPct: c.preferences.budgetRuleSavings,
                amount: debtSpent,
                color: (debtSpent / baseIncome) * 100 >
                        c.preferences.budgetRuleSavings
                    ? AxisColors.rose
                    : AxisColors.amber,
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        if (monthBudgets.isNotEmpty) ...[
          _buildBudgetComparisonCard(c, monthBudgets, expByCat),
          const SizedBox(height: AxisSpace.lg),
        ],
        if (monthBudgets.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.target,
            title: 'Nenhum orçamento para este mês',
            message:
                'Crie metas por categoria para receber alertas de ritmo de gastos.',
            actionLabel: 'Criar Primeiro Orçamento',
            onAction: () => _openBudgetForm(),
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
                      Text('METAS POR CATEGORIA', style: AxisTheme.capsLabel()),
                      const Spacer(),
                      Text(
                        '${monthBudgets.length} ativas',
                        style: AxisTheme.mono(
                          size: 11.5,
                          color: AxisColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AxisColors.border),
                for (var i = 0; i < monthBudgets.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _buildBudgetRow(c, monthBudgets[i], expByCat, remainingDays),
                ],
              ],
            ),
          ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildBudgetRow(
    FinanceController c,
    BudgetModel b,
    Map<String, double> expByCat,
    int remainingDays,
  ) {
    final cat = c.categoryById(b.categoryId);
    final sub = c.subcategoryById(b.subcategoryId);
    final spent = b.subcategoryId == null
        ? (expByCat[b.categoryId] ?? 0.0)
        : (c.monthExpensesBySubcategory(b.categoryId)[b.subcategoryId!] ?? 0.0);
    final pct = b.limitAmount > 0 ? spent / b.limitAmount : 0.0;
    final color = pct >= 1.0
        ? AxisColors.rose
        : pct >= 0.75
            ? AxisColors.amber
            : AxisColors.emerald;
    final remaining = b.limitAmount - spent;

    return Padding(
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIconBadge(
                iconKey: sub?.iconKey ?? cat?.iconKey ?? 'target',
                colorHex: cat?.colorHex ?? '#7B8797',
                size: 32,
              ),
              const SizedBox(width: AxisSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AxisSpace.sm,
                      runSpacing: AxisSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${cat?.name ?? "Categoria"}${sub != null ? " › ${sub.name}" : ""}',
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                        AxisStatusPill(
                          label: pct >= 1.0
                              ? 'Estourado (${(pct * 100).toStringAsFixed(0)}%)'
                              : pct >= 0.75
                                  ? 'Atenção (${(pct * 100).toStringAsFixed(0)}%)'
                                  : '${(pct * 100).toStringAsFixed(0)}% usado',
                          color: color,
                        ),
                      ],
                    ),
                    const SizedBox(height: AxisSpace.xs),
                    Text(
                      '${AxisFormat.brl(spent)} / ${AxisFormat.brl(b.limitAmount)}',
                      style: AxisTheme.mono(
                        size: 12,
                        color: AxisColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _openBudgetForm(existing: b),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(LucideIcons.pencil, size: 15),
                tooltip: 'Editar',
              ),
              IconButton(
                onPressed: () => c.deleteBudget(b.id),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 15,
                  color: AxisColors.textMuted,
                ),
                tooltip: 'Excluir',
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AxisRadius.sm),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: AxisColors.surface2,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: AxisSpace.xs),
          Text(
            remaining >= 0
                ? 'Restam ${AxisFormat.brl(remaining)} (${AxisFormat.brl(remaining / remainingDays)}/dia)'
                : 'Excedeu em ${AxisFormat.brl(remaining.abs())}',
            style: AxisTheme.mono(
              size: 11.5,
              color: remaining >= 0 ? AxisColors.textMuted : AxisColors.rose,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetComparisonCard(
    FinanceController c,
    List<BudgetModel> monthBudgets,
    Map<String, double> expByCat,
  ) {
    final items = monthBudgets.take(8).toList();
    double maxY = 500;
    final rows = <({String label, double limit, double spent})>[];
    for (final b in items) {
      final cat = c.categoryById(b.categoryId);
      final sub = c.subcategoryById(b.subcategoryId);
      final spent = b.subcategoryId == null
          ? (expByCat[b.categoryId] ?? 0.0)
          : (c.monthExpensesBySubcategory(b.categoryId)[b.subcategoryId!] ?? 0.0);
      final rawLabel = sub?.name ?? cat?.name ?? 'Cat.';
      final shortLabel =
          rawLabel.length > 9 ? '${rawLabel.substring(0, 8)}…' : rawLabel;
      rows.add((label: shortLabel, limit: b.limitAmount, spent: spent));
      maxY = math.max(maxY, math.max(b.limitAmount, spent));
    }
    maxY *= 1.18;

    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AxisSectionHeader(
            title: 'Orçado vs Realizado',
            subtitle: 'Teto planejado vs gasto real por categoria',
          ),
          const SizedBox(height: AxisSpace.lg),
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
                    strokeWidth: 0.6,
                    dashArray: [3, 4],
                  ),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => AxisColors.surface3,
                    getTooltipItem: (group, _, rod, rodIndex) {
                      final r = rows[group.x.toInt()];
                      final kind = rodIndex == 0 ? 'Orçado' : 'Real';
                      return BarTooltipItem(
                        '${r.label}\n$kind: ${AxisFormat.brl(rod.toY)}',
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
                      reservedSize: 50,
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
                        if (idx < 0 || idx >= rows.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: AxisSpace.xs),
                          child: Text(
                            rows[idx].label,
                            style: const TextStyle(
                              color: AxisColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(rows.length, (i) {
                  final r = rows[i];
                  final ratio = r.limit > 0 ? r.spent / r.limit : 0.0;
                  final actualColor = ratio >= 1.0
                      ? AxisColors.rose
                      : ratio >= 0.75
                          ? AxisColors.amber
                          : AxisColors.emerald;
                  return BarChartGroupData(
                    x: i,
                    barsSpace: 3,
                    barRods: [
                      BarChartRodData(
                        toY: r.limit,
                        width: 8,
                        color: AxisColors.surface3,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AxisRadius.sm)),
                      ),
                      BarChartRodData(
                        toY: r.spent,
                        width: 8,
                        color: actualColor,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AxisRadius.sm)),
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
}

class _RuleBar extends StatelessWidget {
  final String label;
  final double actualPct;
  final double targetPct;
  final double amount;
  final Color color;

  const _RuleBar({
    required this.label,
    required this.actualPct,
    required this.targetPct,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.xs,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AxisColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              Text(
                '${AxisFormat.brl(amount)} • ${actualPct.toStringAsFixed(0)}% (meta ${targetPct.toStringAsFixed(0)}%)',
                style: AxisTheme.mono(
                  size: 12,
                  weight: FontWeight.w600,
                  color: AxisColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AxisRadius.sm),
          child: LinearProgressIndicator(
            value: (actualPct / 100).clamp(0.0, 1.0),
            minHeight: 4,
            backgroundColor: AxisColors.surface2,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
