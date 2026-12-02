import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import 'axis_components.dart';
import 'category_manager_dialog.dart';

class QuickTransactionSheet extends StatefulWidget {
  final FinanceController controller;
  final TransactionType initialType;
  final TransactionModel? editing;

  const QuickTransactionSheet({
    super.key,
    required this.controller,
    this.initialType = TransactionType.expense,
    this.editing,
  });

  @override
  State<QuickTransactionSheet> createState() => _QuickTransactionSheetState();
}

class _QuickTransactionSheetState extends State<QuickTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  late TransactionType _type;
  late TextEditingController _descController;
  late TextEditingController _amountController;
  late TextEditingController _notesController;
  late TextEditingController _installmentsController;

  String? _categoryId;
  String? _subcategoryId;
  String? _accountId;
  String _paymentMethod = 'pix';
  late DateTime _purchaseDate;
  late DateTime _firstDueDate;
  bool _isPaid = true;
  bool _isInstallment = false;
  bool _amountIsTotal = true; // true = divide pelo número de parcelas; false = valor de cada parcela
  bool _isRecurring = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final edit = widget.editing;
    _type = edit?.type ?? widget.initialType;
    _descController = TextEditingController(text: edit?.description ?? '');
    _amountController = TextEditingController(
      text: edit != null ? edit.amount.toStringAsFixed(2).replaceAll('.', ',') : '',
    );
    _notesController = TextEditingController(text: edit?.notes ?? '');
    _installmentsController = TextEditingController(text: '2');

    if (edit != null) {
      _categoryId = edit.categoryId;
      _subcategoryId = edit.subcategoryId;
      _accountId = edit.accountId;
      _paymentMethod = edit.paymentMethod;
      _purchaseDate = AxisFormat.parseIsoDate(edit.date);
      _firstDueDate = AxisFormat.parseIsoDate(edit.dueDate);
      _isPaid = edit.isPaid;
      _isRecurring = edit.isRecurring;
    } else {
      final now = DateTime.now();
      final baseMonth = widget.controller.selectedMonth;
      final defaultDay = now.day.clamp(1, 28);
      _purchaseDate = DateTime(baseMonth.year, baseMonth.month, defaultDay);
      _firstDueDate = _purchaseDate;
      _selectDefaultCategory();
      _accountId = widget.controller.accounts.isNotEmpty
          ? widget.controller.accounts.first.id
          : null;
    }
  }

  void _selectDefaultCategory() {
    final matching = widget.controller.categories
        .where((c) => c.type == _type)
        .toList();
    if (matching.isNotEmpty) {
      _categoryId = matching.first.id;
      final subs = widget.controller.subcategoriesFor(_categoryId!);
      _subcategoryId = subs.isNotEmpty ? subs.first.id : null;
    } else {
      _categoryId = null;
      _subcategoryId = null;
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    _installmentsController.dispose();
    super.dispose();
  }

  double get _parsedAmount =>
      AxisFormat.parseMoney(_amountController.text) ?? 0.0;

  int get _installmentCount =>
      (int.tryParse(_installmentsController.text.trim()) ?? 2).clamp(2, 60);

  double get _perInstallmentValue {
    if (!_isInstallment) return _parsedAmount;
    return _amountIsTotal
        ? (_parsedAmount / _installmentCount)
        : _parsedAmount;
  }

  Future<void> _pickDate(bool isDue) async {
    final initial = isDue ? _firstDueDate : _purchaseDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2018),
      lastDate: DateTime(2035),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) {
      setState(() {
        if (isDue) {
          _firstDueDate = picked;
        } else {
          _purchaseDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) return;
    setState(() => _saving = true);

    try {
      if (widget.editing != null) {
        final updated = widget.editing!.copyWith(
          description: _descController.text.trim(),
          amount: _parsedAmount,
          type: _type,
          date: AxisFormat.isoDate(_purchaseDate),
          dueDate: AxisFormat.isoDate(_firstDueDate),
          isPaid: _isPaid,
          paidDate: _isPaid ? AxisFormat.isoDate(_firstDueDate) : null,
          categoryId: _categoryId!,
          subcategoryId: _subcategoryId,
          accountId: _accountId,
          paymentMethod: _paymentMethod,
          isRecurring: _isRecurring,
          notes: _notesController.text.trim(),
        );
        await widget.controller.updateTransaction(updated);
      } else {
        await widget.controller.addTransactionsFromForm(
          description: _descController.text.trim(),
          amount: _isInstallment ? _perInstallmentValue : _parsedAmount,
          type: _type,
          purchaseDate: _purchaseDate,
          firstDueDate: _firstDueDate,
          isPaid: _isPaid,
          categoryId: _categoryId!,
          subcategoryId: _subcategoryId,
          accountId: _accountId,
          paymentMethod: _paymentMethod,
          installments: _isInstallment ? _installmentCount : 1,
          isRecurring: _isRecurring,
          notes: _notesController.text.trim(),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = widget.controller.categories
        .where((c) => c.type == _type)
        .toList();
    final subs = _categoryId != null
        ? widget.controller.subcategoriesFor(_categoryId!)
        : <SubcategoryModel>[];
    final isEditing = widget.editing != null;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isEditing ? 'Editar Lançamento' : 'Novo Lançamento',
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Seletor Despesa vs Receita
              Row(
                children: [
                  Expanded(
                    child: _TypeToggleButton(
                      label: 'Despesa',
                      icon: LucideIcons.arrowUpRight,
                      selected: _type == TransactionType.expense,
                      color: AxisColors.rose,
                      onTap: () {
                        setState(() {
                          _type = TransactionType.expense;
                          _selectDefaultCategory();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TypeToggleButton(
                      label: 'Receita',
                      icon: LucideIcons.arrowDownLeft,
                      selected: _type == TransactionType.income,
                      color: AxisColors.emerald,
                      onTap: () {
                        setState(() {
                          _type = TransactionType.income;
                          _isInstallment = false;
                          _selectDefaultCategory();
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Descrição e Valor
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _descController,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        hintText: 'Ex: Supermercado, Notebook, Uber...',
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Informe a descrição' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: _isInstallment
                            ? (_amountIsTotal ? 'Valor Total (R\$)' : 'Valor da Parcela')
                            : 'Valor (R\$)',
                        hintText: '0,00',
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) {
                        final val = AxisFormat.parseMoney(v ?? '');
                        if (val == null || val <= 0) {
                          return 'Valor inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Categoria e Subcategoria
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Categoria & Subcategoria',
                      style: TextStyle(
                        color: AxisColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      await showAdaptiveAxisSheet(
                        context: context,
                        maxWidth: 680,
                        child: CategoryManagerDialog(controller: widget.controller),
                      );
                      setState(() {
                        if (!cats.any((c) => c.id == _categoryId)) {
                          _selectDefaultCategory();
                        }
                      });
                    },
                    icon: const Icon(LucideIcons.slidersHorizontal, size: 13),
                    label: const Text('Gerenciar'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: cats.map((cat) {
                  final selected = cat.id == _categoryId;
                  final color = AxisColors.fromHex(cat.colorHex);
                  return InkWell(
                    onTap: () {
                      setState(() {
                        _categoryId = cat.id;
                        final newSubs =
                            widget.controller.subcategoriesFor(cat.id);
                        _subcategoryId =
                            newSubs.isNotEmpty ? newSubs.first.id : null;
                      });
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected
                            ? color.withValues(alpha: 0.16)
                            : AxisColors.surface2,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? color : AxisColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            AxisIcons.resolve(cat.iconKey),
                            size: 14,
                            color: selected ? color : AxisColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cat.name,
                            style: TextStyle(
                              color: selected
                                  ? AxisColors.textPrimary
                                  : AxisColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              if (subs.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: subs.any((s) => s.id == _subcategoryId)
                      ? _subcategoryId
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Subcategoria',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Sem subcategoria específica',
                          overflow: TextOverflow.ellipsis),
                    ),
                    ...subs.map(
                      (s) => DropdownMenuItem<String?>(
                        value: s.id,
                        child: Row(
                          children: [
                            Icon(AxisIcons.resolve(s.iconKey), size: 15),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(s.name,
                                    overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _subcategoryId = v),
                ),
              ],
              const SizedBox(height: 14),

              // Conta e Forma de pagamento
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: widget.controller.accounts
                              .any((a) => a.id == _accountId)
                          ? _accountId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Conta / Cartão'),
                      items: widget.controller.accounts
                          .map((a) => DropdownMenuItem<String?>(
                                value: a.id,
                                child: Text(a.name,
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _accountId = v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _paymentMethod,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Pagamento'),
                      items: const [
                        DropdownMenuItem(value: 'pix', child: Text('Pix')),
                        DropdownMenuItem(value: 'credit', child: Text('Cartão de Crédito', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'debit', child: Text('Cartão de Débito', overflow: TextOverflow.ellipsis)),
                        DropdownMenuItem(value: 'boleto', child: Text('Boleto')),
                        DropdownMenuItem(value: 'benefit', child: Text('VR / VA')),
                        DropdownMenuItem(value: 'cash', child: Text('Dinheiro')),
                      ],
                      onChanged: (v) =>
                          setState(() => _paymentMethod = v ?? 'pix'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Datas
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(false),
                      icon: const Icon(LucideIcons.calendar, size: 15),
                      label: Text('Compra: ${AxisFormat.dateShort(_purchaseDate)}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(true),
                      icon: const Icon(LucideIcons.clock, size: 15),
                      label: Text(
                        _isInstallment
                            ? '1º Venc.: ${AxisFormat.dateShort(_firstDueDate)}'
                            : 'Vencimento: ${AxisFormat.dateShort(_firstDueDate)}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Opções de Parcelamento, Recorrência e Status Pago
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Já foi pago / recebido?',
                    style: TextStyle(fontSize: 13.5, color: AxisColors.textPrimary)),
                subtitle: Text(
                  _isInstallment
                      ? 'Se ativo, apenas a 1ª parcela será marcada como paga'
                      : 'Desmarque para deixar como pendente a pagar',
                  style: const TextStyle(fontSize: 11.5, color: AxisColors.textMuted),
                ),
                value: _isPaid,
                onChanged: (v) => setState(() => _isPaid = v),
              ),

              if (!isEditing && _type == TransactionType.expense) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Despesa Parcelada (com datas futuras)',
                      style: TextStyle(fontSize: 13.5, color: AxisColors.textPrimary)),
                  subtitle: const Text(
                    'Gera automaticamente todas as parcelas mês a mês com vencimento',
                    style: TextStyle(fontSize: 11.5, color: AxisColors.textMuted),
                  ),
                  value: _isInstallment,
                  onChanged: (v) => setState(() {
                    _isInstallment = v;
                    if (v) _isRecurring = false;
                  }),
                ),
                if (_isInstallment) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: AxisColors.surface2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AxisColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _installmentsController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Nº de Parcelas',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(value: true, label: Text('Total')),
                                  ButtonSegment(value: false, label: Text('Por parcela')),
                                ],
                                selected: {_amountIsTotal},
                                onSelectionChanged: (s) =>
                                    setState(() => _amountIsTotal = s.first),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          children: [2, 3, 6, 10, 12, 18, 24]
                              .map(
                                (n) => ActionChip(
                                  label: Text('${n}x'),
                                  onPressed: () {
                                    setState(() {
                                      _installmentsController.text = '$n';
                                    });
                                  },
                                ),
                              )
                              .toList(),
                        ),
                        if (_parsedAmount > 0) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Serão criadas $_installmentCount parcelas de ${AxisFormat.brl(_perInstallmentValue)} '
                            '(total ${AxisFormat.brl(_perInstallmentValue * _installmentCount)}), '
                            'começando em ${AxisFormat.dateShort(_firstDueDate)}.',
                            style: const TextStyle(
                              color: AxisColors.emerald,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (!_isInstallment)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Despesa Fixa / Assinatura Mensal',
                        style: TextStyle(fontSize: 13.5, color: AxisColors.textPrimary)),
                    value: _isRecurring,
                    onChanged: (v) => setState(() => _isRecurring = v),
                  ),
              ],

              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Observações (opcional)',
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: Icon(
                    isEditing ? LucideIcons.check : LucideIcons.plus,
                    size: 17,
                  ),
                  label: Text(_saving
                      ? 'Salvando...'
                      : isEditing
                          ? 'Salvar Alterações'
                          : _isInstallment
                              ? 'Lançar Parcelamento ($_installmentCount×)'
                              : 'Salvar Lançamento'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeToggleButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : AxisColors.surface2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : AxisColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16, color: selected ? color : AxisColors.textSecondary),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                color: selected ? AxisColors.textPrimary : AxisColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
