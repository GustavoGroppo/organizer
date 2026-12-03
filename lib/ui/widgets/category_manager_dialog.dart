import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/icon_registry.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import 'axis_components.dart';

class CategoryManagerDialog extends StatefulWidget {
  final FinanceController controller;

  const CategoryManagerDialog({super.key, required this.controller});

  @override
  State<CategoryManagerDialog> createState() => _CategoryManagerDialogState();
}

class _CategoryManagerDialogState extends State<CategoryManagerDialog> {
  static const _uuid = Uuid();
  String? _expandedCatId;

  Future<void> _openCategoryForm({CategoryModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var type = existing?.type ?? TransactionType.expense;
    var iconKey = existing?.iconKey ?? 'receipt';
    var colorHex = existing?.colorHex ?? AxisColors.categoryPaletteHex.first;
    var group = existing?.budgetGroup ?? 'wants';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Nova Categoria' : 'Editar Categoria'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nome da categoria'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<TransactionType>(
                          initialValue: type,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Tipo'),
                          items: const [
                            DropdownMenuItem(
                              value: TransactionType.expense,
                              child: Text('Despesa'),
                            ),
                            DropdownMenuItem(
                              value: TransactionType.income,
                              child: Text('Receita'),
                            ),
                          ],
                          onChanged: (v) => setLocal(
                              () => type = v ?? TransactionType.expense),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: group,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Grupo 50/30/20'),
                          items: const [
                            DropdownMenuItem(
                              value: 'needs',
                              child: Text('Necessidades (50%)'),
                            ),
                            DropdownMenuItem(
                              value: 'wants',
                              child: Text('Desejos (30%)'),
                            ),
                            DropdownMenuItem(
                              value: 'debt',
                              child: Text('Dívidas / Parcelas'),
                            ),
                            DropdownMenuItem(
                              value: 'savings',
                              child: Text('Reserva / Invest.'),
                            ),
                          ],
                          onChanged: (v) => setLocal(() => group = v ?? 'wants'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Text('COR', style: AxisTheme.capsLabel()),
                  const SizedBox(height: AxisSpace.sm),
                  Wrap(
                    spacing: AxisSpace.sm,
                    runSpacing: AxisSpace.sm,
                    children: AxisColors.categoryPaletteHex.map((hex) {
                      final color = AxisColors.fromHex(hex);
                      final sel = hex == colorHex;
                      return InkWell(
                        onTap: () => setLocal(() => colorHex = hex),
                        borderRadius: BorderRadius.circular(AxisRadius.sm),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(AxisRadius.sm),
                            border: Border.all(
                              color: sel
                                  ? AxisColors.textPrimary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Text('ÍCONE', style: AxisTheme.capsLabel()),
                  const SizedBox(height: AxisSpace.sm),
                  Wrap(
                    spacing: AxisSpace.sm,
                    runSpacing: AxisSpace.sm,
                    children: AxisIcons.categoryIcons.map((opt) {
                      final sel = opt.key == iconKey;
                      final activeColor = AxisColors.fromHex(colorHex);
                      return InkWell(
                        onTap: () => setLocal(() => iconKey = opt.key),
                        borderRadius: BorderRadius.circular(AxisRadius.md),
                        child: Tooltip(
                          message: opt.label,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: sel
                                  ? activeColor.withValues(alpha: 0.16)
                                  : AxisColors.surface2,
                              borderRadius: BorderRadius.circular(AxisRadius.md),
                              border: Border.all(
                                color: sel ? activeColor : AxisColors.border,
                              ),
                            ),
                            child: Icon(
                              opt.icon,
                              size: 16,
                              color: sel ? activeColor : AxisColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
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

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final model = existing != null
          ? existing.copyWith(
              name: nameCtrl.text.trim(),
              type: type,
              iconKey: iconKey,
              colorHex: colorHex,
              budgetGroup: group,
              updatedAt: nowIso,
            )
          : CategoryModel(
              id: 'cat_${_uuid.v4().substring(0, 8)}',
              name: nameCtrl.text.trim(),
              type: type,
              iconKey: iconKey,
              colorHex: colorHex,
              budgetGroup: group,
              sortOrder: widget.controller.categories.length + 1,
              updatedAt: nowIso,
            );
      await widget.controller.saveCategory(model);
      if (mounted) setState(() {});
    }
  }

  Future<void> _openSubcategoryForm(String categoryId,
      {SubcategoryModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var iconKey = existing?.iconKey ?? 'receipt';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title:
              Text(existing == null ? 'Nova Subcategoria' : 'Editar Subcategoria'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Nome da subcategoria'),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Wrap(
                    spacing: AxisSpace.sm,
                    runSpacing: AxisSpace.sm,
                    children: AxisIcons.categoryIcons.map((opt) {
                      final sel = opt.key == iconKey;
                      return InkWell(
                        onTap: () => setLocal(() => iconKey = opt.key),
                        borderRadius: BorderRadius.circular(AxisRadius.md),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: sel
                                ? AxisColors.accentSoft
                                : AxisColors.surface2,
                            borderRadius: BorderRadius.circular(AxisRadius.md),
                            border: Border.all(
                              color:
                                  sel ? AxisColors.accent : AxisColors.border,
                            ),
                          ),
                          child: Icon(
                            opt.icon,
                            size: 16,
                            color: sel
                                ? AxisColors.accent
                                : AxisColors.textSecondary,
                          ),
                        ),
                      );
                    }).toList(),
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

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final sub = existing != null
          ? existing.copyWith(
              name: nameCtrl.text.trim(),
              iconKey: iconKey,
              updatedAt: nowIso,
            )
          : SubcategoryModel(
              id: 'sub_${_uuid.v4().substring(0, 8)}',
              categoryId: categoryId,
              name: nameCtrl.text.trim(),
              iconKey: iconKey,
              updatedAt: nowIso,
            );
      await widget.controller.saveSubcategory(sub);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = widget.controller.categories;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 680),
      child: Padding(
        padding: const EdgeInsets.all(AxisSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Categorias & Subcategorias',
                        style: TextStyle(
                          color: AxisColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Personalize ícones, cores e subníveis para seus relatórios',
                        style:
                            TextStyle(color: AxisColors.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AxisSpace.sm),
                ElevatedButton.icon(
                  onPressed: () => _openCategoryForm(),
                  icon: const Icon(LucideIcons.plus, size: 15),
                  label: const Text('Categoria'),
                ),
                const SizedBox(width: AxisSpace.xs),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
              ],
            ),
            const SizedBox(height: AxisSpace.md),
            Flexible(
              child: SingleChildScrollView(
                child: AxisCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var idx = 0; idx < cats.length; idx++) ...[
                        if (idx > 0)
                          const Divider(height: 1, color: AxisColors.border),
                        _buildCategoryRow(cats, cats[idx]),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryRow(List<CategoryModel> cats, CategoryModel cat) {
    final subs = widget.controller.subcategoriesFor(cat.id);
    final expanded = _expandedCatId == cat.id;
    final sameTypeCount = cats.where((c) => c.type == cat.type).length;
    return Padding(
      padding: const EdgeInsets.all(AxisSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIconBadge(
                iconKey: cat.iconKey,
                colorHex: cat.colorHex,
                size: 32,
              ),
              const SizedBox(width: AxisSpace.sm),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() {
                    _expandedCatId = expanded ? null : cat.id;
                  }),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cat.name,
                        style: const TextStyle(
                          color: AxisColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        '${cat.type == TransactionType.income ? "Receita" : "Despesa"} • ${subs.length} sub',
                        style: AxisTheme.mono(
                          size: 11.5,
                          color: AxisColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await _openSubcategoryForm(cat.id);
                  if (mounted) {
                    setState(() => _expandedCatId = cat.id);
                  }
                },
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.sm,
                    vertical: AxisSpace.xs,
                  ),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(LucideIcons.plus, size: 13.5),
                label: const Text('Sub'),
              ),
              IconButton(
                onPressed: () => _openCategoryForm(existing: cat),
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
                icon: const Icon(LucideIcons.pencil, size: 14.5),
                tooltip: 'Editar categoria',
              ),
              if (sameTypeCount > 1)
                IconButton(
                  onPressed: () async {
                    for (final s in subs) {
                      await widget.controller.deleteSubcategory(s.id);
                    }
                    await widget.controller.deleteCategory(cat.id);
                    if (mounted) setState(() {});
                  },
                  constraints:
                      const BoxConstraints(minWidth: 28, minHeight: 28),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    LucideIcons.trash2,
                    size: 14.5,
                    color: AxisColors.rose,
                  ),
                  tooltip: 'Excluir categoria',
                ),
              IconButton(
                onPressed: () => setState(() {
                  _expandedCatId = expanded ? null : cat.id;
                }),
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: EdgeInsets.zero,
                icon: Icon(
                  expanded
                      ? LucideIcons.chevronLeft
                      : LucideIcons.chevronRight,
                  size: 15.5,
                ),
              ),
            ],
          ),
          if (expanded) ...[
            const Divider(
              height: AxisSpace.lg,
              color: AxisColors.border,
            ),
            if (subs.isEmpty)
              const Text(
                'Nenhuma subcategoria ainda. Clique em "+ Sub" acima.',
                style: TextStyle(
                  color: AxisColors.textMuted,
                  fontSize: 12,
                ),
              )
            else
              Wrap(
                spacing: AxisSpace.sm,
                runSpacing: AxisSpace.sm,
                children: subs
                    .map(
                      (s) => Chip(
                        avatar: Icon(
                          AxisIcons.resolve(s.iconKey),
                          size: 14,
                        ),
                        label: Text(s.name),
                        onDeleted: () async {
                          await widget.controller.deleteSubcategory(s.id);
                          if (mounted) setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
          ],
        ],
      ),
    );
  }
}
