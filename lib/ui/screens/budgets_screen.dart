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
                    value: expCats.any((e) => e.id == catId)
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
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String?>(
                      value: subs.any((s) => s.id == subId) ? subId : null,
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: limitCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Teto Mensal (R\$)',
                      hintText: 'Ex: 1200,00',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Acumular saldo restante (Rollover)',
                        style: TextStyle(fontSize: 13)),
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

    return ListView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      children: [
        AxisSectionHeader(
          title: 'Orçamentos — ${AxisFormat.monthYearLabel(c.selectedMonth)}',
          subtitle:
              'Defina tetos mensais por categoria ou subcategoria e acompanhe o ritmo diário',
          trailing: Wrap(
            spacing: 8,
            runSpacing: 8,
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
                icon: const Icon(LucideIcons.plus, size: 16),
                label: const Text('Novo Orçamento'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        ResponsiveKpiGrid(
          desktopColumns: 3,
          tabletColumns: 3,
          mobileColumns: 1,
          children: [
            AxisKpiTile(
              label: 'Total Orçado no Mês',
              value: AxisFormat.brl(totalBudget),
              subtitle: '${monthBudgets.length} metas configuradas',
              icon: LucideIcons.target,
              accentColor: AxisColors.sky,
            ),
            AxisKpiTile(
              label: 'Gasto nas Categorias Orçadas',
              value: AxisFormat.brl(totalSpentInBudgets),
              subtitle: totalBudget > 0
                  ? '${((totalSpentInBudgets / totalBudget) * 100).toStringAsFixed(0)}% do limite'
                  : 'Configure um orçamento',
              icon: LucideIcons.pieChart,
              accentColor: totalRemaining < 0 ? AxisColors.rose : AxisColors.amber,
            ),
            AxisKpiTile(
              label: 'Disponível por Dia ($remainingDays d)',
              value: AxisFormat.brl(math.max(0, totalRemaining / remainingDays)),
              subtitle:
                  'Saldo restante total: ${AxisFormat.brl(totalRemaining, showSign: true)}',
              icon: LucideIcons.calendar,
              accentColor:
                  totalRemaining >= 0 ? AxisColors.emerald : AxisColors.rose,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Regra 50 / 30 / 20
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AxisSectionHeader(
                title: 'Distribuição 50 / 30 / 20 sobre a Receita',
                subtitle:
                    'Necessidades (50%) • Desejos/Estilo de Vida (30%) • Dívidas & Reserva (20%)',
              ),
              const SizedBox(height: 14),
              _RuleBar(
                label: 'Necessidades (Moradia, Alimentação, Saúde, Transporte)',
                actualPct: (needsSpent / baseIncome) * 100,
                targetPct: c.preferences.budgetRuleNeeds,
                amount: needsSpent,
                color: AxisColors.sky,
              ),
              const SizedBox(height: 10),
              _RuleBar(
                label: 'Desejos & Estilo de Vida (Lazer, Compras, Educação)',
                actualPct: (wantsSpent / baseIncome) * 100,
                targetPct: c.preferences.budgetRuleWants,
                amount: wantsSpent,
                color: AxisColors.amber,
              ),
              const SizedBox(height: 10),
              _RuleBar(
                label: 'Dívidas & Parcelas (vs Meta 20% Quitação/Reserva)',
                actualPct: (debtSpent / baseIncome) * 100,
                targetPct: c.preferences.budgetRuleSavings,
                amount: debtSpent,
                color: AxisColors.rose,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (monthBudgets.isNotEmpty) ...[
          _buildBudgetComparisonCard(c, monthBudgets, expByCat),
          const SizedBox(height: 16),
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
          ...monthBudgets.map((b) {
            final cat = c.categoryById(b.categoryId);
            final sub = c.subcategoryById(b.subcategoryId);
            final spent = b.subcategoryId == null
                ? (expByCat[b.categoryId] ?? 0.0)
                : (c.monthExpensesBySubcategory(b.categoryId)[b.subcategoryId!] ??
                    0.0);
            final pct = b.limitAmount > 0 ? spent / b.limitAmount : 0.0;
            final color = pct >= 1.0
                ? AxisColors.rose
                : pct >= 0.75
                    ? AxisColors.amber
                    : AxisColors.emerald;
            final remaining = b.limitAmount - spent;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AxisCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CategoryIconBadge(
                          iconKey: sub?.iconKey ?? cat?.iconKey ?? 'target',
                          colorHex: cat?.colorHex ?? '#10B981',
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${cat?.name ?? "Categoria"}${sub != null ? " › ${sub.name}" : ""}',
                                    style: const TextStyle(
                                      color: AxisColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14.5,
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
                              const SizedBox(height: 2),
                              Text(
                                '${AxisFormat.brl(spent)} gastos de ${AxisFormat.brl(b.limitAmount)}',
                                style: const TextStyle(
                                  color: AxisColors.textSecondary,
                                  fontSize: 12.5,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _openBudgetForm(existing: b),
                          icon: const Icon(LucideIcons.pencil, size: 15),
                        ),
                        IconButton(
                          onPressed: () => c.deleteBudget(b.id),
                          icon: const Icon(LucideIcons.trash2,
                              size: 15, color: AxisColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: pct.clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: AxisColors.surface2,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      remaining >= 0
                          ? 'Restam ${AxisFormat.brl(remaining)} (${AxisFormat.brl(remaining / remainingDays)}/dia)'
                          : 'Excedeu em ${AxisFormat.brl(remaining.abs())}',
                      style: TextStyle(
                        color: remaining >= 0
                            ? AxisColors.textMuted
                            : AxisColors.rose,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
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
      topAccentColor: AxisColors.neonBlue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AxisCenteredHeader(
            title: 'Orçado vs Realizado (Comparativo)',
            subtitle: 'Teto planejado (azul) contra gasto real (verde OK / vermelho estouro)',
          ),
          const SizedBox(height: 16),
          SizedBox(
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
                    getTooltipItem: (group, _, rod, rodIndex) {
                      final r = rows[group.x.toInt()];
                      final kind = rodIndex == 0 ? 'Orçado' : 'Gasto Real';
                      return BarTooltipItem(
                        '${r.label}\n$kind: ${AxisFormat.brl(rod.toY)}',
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
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= rows.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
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
                        width: 7,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AxisColors.neonBlue.withValues(alpha: 0.7),
                            AxisColors.neonBlue.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2)),
                      ),
                      BarChartRodData(
                        toY: r.spent,
                        width: 7,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            actualColor.withValues(alpha: 0.9),
                            actualColor.withValues(alpha: 0.2),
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
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                label,
                style: const TextStyle(
                    color: AxisColors.textSecondary, fontSize: 12.5),
              ),
              Text(
                '${AxisFormat.brl(amount)} • ${actualPct.toStringAsFixed(0)}% (meta ${targetPct.toStringAsFixed(0)}%)',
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
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (actualPct / 100).clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AxisColors.surface2,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}
