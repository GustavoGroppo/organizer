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
          padding: EdgeInsets.fromLTRB(isWide ? 24 : 16, 16, isWide ? 24 : 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  indicatorColor: AxisColors.emerald,
                  labelColor: AxisColors.textPrimary,
                  unselectedLabelColor: AxisColors.textMuted,
                  tabs: [
                    Tab(text: 'Lançamentos (${c.monthTransactions.length})'),
                    Tab(text: 'Parcelamentos (${c.installmentGroups.length})'),
                  ],
                ),
              ),
              if (isWide) ...[
                OutlinedButton.icon(
                  onPressed: () => showAdaptiveAxisSheet(
                    context: context,
                    maxWidth: 680,
                    child: CategoryManagerDialog(controller: c),
                  ),
                  icon: const Icon(LucideIcons.layers, size: 15),
                  label: const Text('Categorias'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _openCsvModal,
                  icon: const Icon(LucideIcons.upload, size: 15),
                  label: const Text('Subir CSV'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _openAddModal(),
                  icon: const Icon(LucideIcons.plus, size: 16),
                  label: const Text('Novo Lançamento'),
                ),
              ],
            ],
          ),
        ),
        if (!isWide)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _openAddModal(),
                    icon: const Icon(LucideIcons.plus, size: 15),
                    label: const Text('Lançar'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _openCsvModal,
                    icon: const Icon(LucideIcons.upload, size: 15),
                    label: const Text('CSV'),
                  ),
                  const SizedBox(width: 8),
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

    return ListView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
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
              width: isWide ? 210 : double.infinity,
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
        const SizedBox(height: 10),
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
        const SizedBox(height: 14),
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
          ...filtered.map((tx) {
            final cat = c.categoryById(tx.categoryId);
            final sub = c.subcategoryById(tx.subcategoryId);
            final acc = c.accountById(tx.accountId);
            final due = AxisFormat.parseIsoDate(tx.dueDate);
            final isExp = tx.type == TransactionType.expense;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AxisCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => _openAddModal(editing: tx),
                child: Row(
                  children: [
                    CategoryIconBadge(
                      iconKey: sub?.iconKey ?? cat?.iconKey ?? 'receipt',
                      colorHex: cat?.colorHex ?? '#94A3B8',
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                tx.description,
                                style: const TextStyle(
                                  color: AxisColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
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
                                  color: AxisColors.sky,
                                ),
                              if (tx.source == 'csv')
                                const AxisStatusPill(
                                  label: 'CSV',
                                  color: AxisColors.teal,
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${cat?.name ?? "Sem categoria"}${sub != null ? " › ${sub.name}" : ""}'
                            ' • Venc: ${AxisFormat.dateShort(due)}'
                            '${acc != null ? " • ${acc.name}" : ""}',
                            style: const TextStyle(
                                color: AxisColors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AxisFormat.brl(isExp ? -tx.amount : tx.amount,
                              showSign: true),
                          style: TextStyle(
                            color: isExp ? AxisColors.rose : AxisColors.emerald,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () => c.toggleTransactionPaid(tx),
                          borderRadius: BorderRadius.circular(999),
                          child: AxisStatusPill(
                            label: tx.isPaid
                                ? (isExp ? 'Pago' : 'Recebido')
                                : (tx.isOverdue ? 'Atrasado' : 'A pagar'),
                            color: tx.isPaid
                                ? AxisColors.emerald
                                : (tx.isOverdue
                                    ? AxisColors.rose
                                    : AxisColors.amber),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () async {
                        await c.deleteTransaction(tx.id);
                      },
                      icon: const Icon(LucideIcons.trash2,
                          size: 16, color: AxisColors.textMuted),
                      tooltip: 'Excluir',
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 50),
      ],
    );
  }

  Widget _filterChip(String label, String key) {
    final selected = _filterMode == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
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
        padding: EdgeInsets.all(isWide ? 24 : 16),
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
      padding: EdgeInsets.all(isWide ? 24 : 16),
      itemCount: groups.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final g = groups[idx];
        final cat = c.categoryById(g.categoryId);
        final progress = g.totalCount > 0 ? g.paidCount / g.totalCount : 0.0;
        final nextDue = g.nextDueDate != null
            ? AxisFormat.dateShort(AxisFormat.parseIsoDate(g.nextDueDate!))
            : 'Todas pagas';

        return AxisCard(
          padding: const EdgeInsets.all(16),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: 10),
            leading: CategoryIconBadge(
              iconKey: cat?.iconKey ?? 'credit_card',
              colorHex: cat?.colorHex ?? '#F59E0B',
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    g.title,
                    style: const TextStyle(
                      color: AxisColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
                AxisStatusPill(
                  label: '${g.paidCount}/${g.totalCount} pagas',
                  color: g.remainingAmount <= 0
                      ? AxisColors.emerald
                      : AxisColors.amber,
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Parcela: ${AxisFormat.brl(g.installmentAmount)} • Restante: ${AxisFormat.brl(g.remainingAmount)} • Próx. venc.: $nextDue',
                    style: const TextStyle(
                        color: AxisColors.textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: AxisColors.surface2,
                      valueColor: const AlwaysStoppedAnimation(AxisColors.amber),
                    ),
                  ),
                ],
              ),
            ),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (g.remainingAmount > 0)
                    TextButton.icon(
                      onPressed: () => c.payoffInstallmentGroup(g.groupId),
                      icon: const Icon(LucideIcons.checkCircle2, size: 15),
                      label: const Text('Quitar todas restantes'),
                    ),
                  TextButton.icon(
                    onPressed: () => c.deleteInstallmentGroup(g.groupId),
                    icon: const Icon(LucideIcons.trash2,
                        size: 15, color: AxisColors.rose),
                    label: const Text('Excluir parcelamento',
                        style: TextStyle(color: AxisColors.rose)),
                  ),
                ],
              ),
              const Divider(height: 12),
              ...g.items.map((item) {
                final due = AxisFormat.parseIsoDate(item.dueDate);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: IconButton(
                    icon: Icon(
                      item.isPaid
                          ? LucideIcons.checkCircle2
                          : LucideIcons.clock,
                      size: 18,
                      color: item.isPaid
                          ? AxisColors.emerald
                          : (item.isOverdue
                              ? AxisColors.rose
                              : AxisColors.amber),
                    ),
                    onPressed: () => c.toggleTransactionPaid(item),
                  ),
                  title: Text(
                    'Parcela ${item.installmentNumber}/${item.installmentTotal} — Vencimento ${AxisFormat.dateShort(due)}',
                    style: TextStyle(
                      color: item.isPaid
                          ? AxisColors.textMuted
                          : AxisColors.textPrimary,
                      fontSize: 13,
                      decoration:
                          item.isPaid ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  trailing: Text(
                    AxisFormat.brl(item.amount),
                    style: const TextStyle(
                      color: AxisColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
