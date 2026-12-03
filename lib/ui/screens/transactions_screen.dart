import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';
import '../widgets/category_manager_dialog.dart';
import '../widgets/csv_import_sheet.dart';
import '../widgets/quick_transaction_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  final FinanceController controller;

  const TransactionsScreen({super.key, required this.controller});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _search = '';
  String _filterMode = 'all'; // all, expense, income, pending, installment, csv
  String? _filterCategoryId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openAddModal({TransactionModel? editing}) async {
    await showAdaptiveAxisSheet(
      context: context,
      child: QuickTransactionSheet(
        controller: widget.controller,
        editing: editing,
      ),
    );
  }

  Future<void> _openCsvModal() async {
    final imported = await showAdaptiveAxisSheet<int>(
      context: context,
      maxWidth: 780,
      child: CsvImportSheet(controller: widget.controller),
    );
    if (imported != null && imported > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$imported lançamentos importados via CSV!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 820;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            isWide ? AxisSpace.xl : AxisSpace.lg,
            AxisSpace.lg,
            isWide ? AxisSpace.xl : AxisSpace.lg,
            AxisSpace.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: AxisColors.border,
                  indicatorColor: AxisColors.accent,
                  labelColor: AxisColors.textPrimary,
                  unselectedLabelColor: AxisColors.textMuted,
                  tabs: [
                    Tab(text: 'Lançamentos (${c.monthTransactions.length})'),
                    Tab(text: 'Parcelamentos (${c.installmentGroups.length})'),
                  ],
                ),
              ),
              if (isWide) ...[
                const SizedBox(width: AxisSpace.md),
                OutlinedButton.icon(
                  onPressed: () => showAdaptiveAxisSheet(
                    context: context,
                    maxWidth: 680,
                    child: CategoryManagerDialog(controller: c),
                  ),
                  icon: const Icon(LucideIcons.layers, size: 15),
                  label: const Text('Categorias'),
                ),
                const SizedBox(width: AxisSpace.sm),
                OutlinedButton.icon(
                  onPressed: _openCsvModal,
                  icon: const Icon(LucideIcons.upload, size: 15),
                  label: const Text('Subir CSV'),
                ),
                const SizedBox(width: AxisSpace.sm),
                ElevatedButton.icon(
                  onPressed: () => _openAddModal(),
                  icon: const Icon(LucideIcons.plus, size: 15),
                  label: const Text('Novo Lançamento'),
                ),
              ],
            ],
          ),
        ),
        if (!isWide)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AxisSpace.lg,
              vertical: AxisSpace.xs,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AxisSpace.sm,
                runSpacing: AxisSpace.sm,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _openAddModal(),
                    icon: const Icon(LucideIcons.plus, size: 15),
                    label: const Text('Lançar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _openCsvModal,
                    icon: const Icon(LucideIcons.upload, size: 15),
                    label: const Text('CSV'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showAdaptiveAxisSheet(
                      context: context,
                      maxWidth: 680,
                      child: CategoryManagerDialog(controller: c),
                    ),
                    icon: const Icon(LucideIcons.layers, size: 15),
                    label: const Text('Categorias'),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildTransactionsListTab(c, isWide),
              _buildInstallmentsTab(c, isWide),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsListTab(FinanceController c, bool isWide) {
    final filtered = c.monthTransactions.where((tx) {
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        final catName = c.categoryById(tx.categoryId)?.name.toLowerCase() ?? '';
        final subName =
            c.subcategoryById(tx.subcategoryId)?.name.toLowerCase() ?? '';
        if (!tx.description.toLowerCase().contains(q) &&
            !catName.contains(q) &&
            !subName.contains(q)) {
          return false;
        }
      }
      if (_filterCategoryId != null && tx.categoryId != _filterCategoryId) {
        return false;
      }
      switch (_filterMode) {
        case 'expense':
          return tx.type == TransactionType.expense;
        case 'income':
          return tx.type == TransactionType.income;
        case 'pending':
          return !tx.isPaid;
        case 'installment':
          return tx.isInstallment;
        case 'csv':
          return tx.source == 'csv';
        default:
          return true;
      }
    }).toList();

    final filteredNet = filtered.fold<double>(
      0,
      (s, tx) => s + (tx.type == TransactionType.income ? tx.amount : -tx.amount),
    );

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        Wrap(
          spacing: AxisSpace.md,
          runSpacing: AxisSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: isWide ? 280 : double.infinity,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Buscar despesa, categoria ou subcategoria...',
                  prefixIcon: Icon(LucideIcons.search, size: 16),
                ),
                onChanged: (v) => setState(() => _search = v.trim()),
              ),
            ),
            SizedBox(
              width: isWide ? 220 : double.infinity,
              child: DropdownButtonFormField<String?>(
                initialValue: _filterCategoryId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Filtrar Categoria',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Todas as categorias'),
                  ),
                  ...c.categories.map((cat) => DropdownMenuItem<String?>(
                        value: cat.id,
                        child: Text(cat.name),
                      )),
                ],
                onChanged: (v) => setState(() => _filterCategoryId = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: AxisSpace.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip('Todas', 'all'),
              _filterChip('Despesas', 'expense'),
              _filterChip('Receitas', 'income'),
              _filterChip('Em Aberto', 'pending'),
              _filterChip('Parceladas', 'installment'),
              _filterChip('Via CSV', 'csv'),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        if (filtered.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.receipt,
            title: 'Nenhum lançamento encontrado neste mês',
            message:
                'Adicione uma despesa, parcela ou suba seu extrato bancário por CSV.',
            actionLabel: 'Novo Lançamento',
            onAction: () => _openAddModal(),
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
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AxisSpace.sm,
                      runSpacing: AxisSpace.xs,
                      children: [
                        Text(
                          '${filtered.length} LANÇAMENTOS',
                          style: AxisTheme.capsLabel(),
                        ),
                        Text(
                          'Líquido: ${AxisFormat.brl(filteredNet, showSign: true)}',
                          style: AxisTheme.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: filteredNet >= 0
                                ? AxisColors.emerald
                                : AxisColors.rose,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: AxisColors.border),
                for (var i = 0; i < filtered.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _buildTransactionRow(c, filtered[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildTransactionRow(FinanceController c, TransactionModel tx) {
    final cat = c.categoryById(tx.categoryId);
    final sub = c.subcategoryById(tx.subcategoryId);
    final acc = c.accountById(tx.accountId);
    final due = AxisFormat.parseIsoDate(tx.dueDate);
    final isExp = tx.type == TransactionType.expense;

    return InkWell(
      onTap: () => _openAddModal(editing: tx),
      borderRadius: BorderRadius.circular(AxisRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AxisSpace.lg,
          vertical: AxisSpace.md,
        ),
        child: Row(
          children: [
            CategoryIconBadge(
              iconKey: sub?.iconKey ?? cat?.iconKey ?? 'receipt',
              colorHex: cat?.colorHex ?? '#7B8797',
              size: 32,
            ),
            const SizedBox(width: AxisSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AxisSpace.xs,
                    runSpacing: AxisSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        tx.description,
                        style: const TextStyle(
                          color: AxisColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      if (tx.isInstallment)
                        AxisStatusPill(
                          label:
                              '${tx.installmentNumber}/${tx.installmentTotal}',
                          color: AxisColors.amber,
                        ),
                      if (tx.isRecurring)
                        const AxisStatusPill(
                          label: 'Fixa',
                          color: AxisColors.slate,
                        ),
                      if (tx.source == 'csv')
                        const AxisStatusPill(
                          label: 'CSV',
                          color: AxisColors.accent,
                        ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.xs),
                  Text.rich(
                    TextSpan(
                      style: const TextStyle(
                        color: AxisColors.textMuted,
                        fontSize: 11.5,
                      ),
                      children: [
                        TextSpan(
                          text:
                              '${cat?.name ?? "Sem categoria"}${sub != null ? " › ${sub.name}" : ""}',
                        ),
                        const TextSpan(text: '  •  '),
                        TextSpan(
                          text: AxisFormat.dateShort(due),
                          style: AxisTheme.mono(
                            size: 11,
                            color: AxisColors.textMuted,
                          ),
                        ),
                        if (acc != null) TextSpan(text: '  •  ${acc.name}'),
                      ],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AxisSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AxisFormat.brl(isExp ? -tx.amount : tx.amount, showSign: true),
                  style: AxisTheme.mono(
                    size: 13,
                    weight: FontWeight.w600,
                    color: isExp ? AxisColors.rose : AxisColors.emerald,
                  ),
                ),
                const SizedBox(height: AxisSpace.xs),
                InkWell(
                  onTap: () => c.toggleTransactionPaid(tx),
                  borderRadius: BorderRadius.circular(AxisRadius.sm),
                  child: AxisStatusPill(
                    label: tx.isPaid
                        ? (isExp ? 'Pago' : 'Recebido')
                        : (tx.isOverdue ? 'Atrasado' : 'A pagar'),
                    color: tx.isPaid
                        ? AxisColors.emerald
                        : (tx.isOverdue ? AxisColors.rose : AxisColors.amber),
                  ),
                ),
              ],
            ),
            const SizedBox(width: AxisSpace.xs),
            IconButton(
              onPressed: () async => c.deleteTransaction(tx.id),
              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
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
      ),
    );
  }

  Widget _filterChip(String label, String key) {
    final selected = _filterMode == key;
    return Padding(
      padding: const EdgeInsets.only(right: AxisSpace.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filterMode = key),
      ),
    );
  }

  Widget _buildInstallmentsTab(FinanceController c, bool isWide) {
    final groups = c.installmentGroups;
    if (groups.isEmpty) {
      return ListView(
        padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
        children: [
          AxisEmptyState(
            icon: LucideIcons.calendar,
            title: 'Nenhuma compra parcelada cadastrada',
            message:
                'Ao lançar uma despesa, ative "Despesa Parcelada" para gerar todas as parcelas com suas datas de vencimento.',
            actionLabel: 'Lançar Parcelamento',
            onAction: () => _openAddModal(),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      itemCount: groups.length,
      separatorBuilder: (_, _) => const SizedBox(height: AxisSpace.md),
      itemBuilder: (_, idx) {
        final g = groups[idx];
        final cat = c.categoryById(g.categoryId);
        final progress = g.totalCount > 0 ? g.paidCount / g.totalCount : 0.0;
        final nextDue = g.nextDueDate != null
            ? AxisFormat.dateShort(AxisFormat.parseIsoDate(g.nextDueDate!))
            : 'Todas pagas';

        return AxisCard(
          padding: const EdgeInsets.all(AxisSpace.lg),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: AxisSpace.sm),
            leading: CategoryIconBadge(
              iconKey: cat?.iconKey ?? 'credit_card',
              colorHex: cat?.colorHex ?? '#C99A2E',
              size: 32,
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    g.title,
                    style: const TextStyle(
                      color: AxisColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: AxisSpace.sm),
                AxisStatusPill(
                  label: '${g.paidCount}/${g.totalCount} pagas',
                  color: g.remainingAmount <= 0
                      ? AxisColors.emerald
                      : AxisColors.amber,
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: AxisSpace.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Parcela: ${AxisFormat.brl(g.installmentAmount)} • Restante: ${AxisFormat.brl(g.remainingAmount)} • Próx.: $nextDue',
                    style: AxisTheme.mono(
                      size: 11.5,
                      color: AxisColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AxisSpace.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AxisRadius.sm),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      backgroundColor: AxisColors.surface2,
                      valueColor: AlwaysStoppedAnimation(
                        g.remainingAmount <= 0
                            ? AxisColors.emerald
                            : AxisColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            children: [
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AxisSpace.sm,
                children: [
                  if (g.remainingAmount > 0)
                    TextButton.icon(
                      onPressed: () => c.payoffInstallmentGroup(g.groupId),
                      icon: const Icon(LucideIcons.checkCircle2, size: 15),
                      label: const Text('Quitar todas restantes'),
                    ),
                  TextButton.icon(
                    onPressed: () => c.deleteInstallmentGroup(g.groupId),
                    icon: const Icon(
                      LucideIcons.trash2,
                      size: 15,
                      color: AxisColors.rose,
                    ),
                    label: const Text(
                      'Excluir parcelamento',
                      style: TextStyle(color: AxisColors.rose),
                    ),
                  ),
                ],
              ),
              const Divider(height: 1, color: AxisColors.border),
              for (var j = 0; j < g.items.length; j++) ...[
                if (j > 0) const Divider(height: 1, color: AxisColors.border),
                _buildInstallmentItemRow(c, g.items[j]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildInstallmentItemRow(FinanceController c, TransactionModel item) {
    final due = AxisFormat.parseIsoDate(item.dueDate);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AxisSpace.sm),
      child: Row(
        children: [
          IconButton(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
            icon: Icon(
              item.isPaid ? LucideIcons.checkCircle2 : LucideIcons.clock,
              size: 16,
              color: item.isPaid
                  ? AxisColors.emerald
                  : (item.isOverdue ? AxisColors.rose : AxisColors.amber),
            ),
            onPressed: () => c.toggleTransactionPaid(item),
          ),
          const SizedBox(width: AxisSpace.sm),
          Expanded(
            child: Text(
              'Parcela ${item.installmentNumber}/${item.installmentTotal} — ${AxisFormat.dateShort(due)}',
              style: TextStyle(
                color: item.isPaid
                    ? AxisColors.textMuted
                    : AxisColors.textPrimary,
                fontSize: 12.5,
                decoration: item.isPaid ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          Text(
            AxisFormat.brl(item.amount),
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
