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
                          value: type,
                          decoration: const InputDecoration(labelText: 'Tipo'),
                          items: const [
                            DropdownMenuItem(
                                value: TransactionType.expense,
                                child: Text('Despesa')),
                            DropdownMenuItem(
                                value: TransactionType.income,
                                child: Text('Receita')),
                          ],
                          onChanged: (v) =>
                              setLocal(() => type = v ?? TransactionType.expense),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: group,
                          decoration: const InputDecoration(labelText: 'Grupo 50/30/20'),
                          items: const [
                            DropdownMenuItem(value: 'needs', child: Text('Necessidades (50%)')),
                            DropdownMenuItem(value: 'wants', child: Text('Desejos (30%)')),
                            DropdownMenuItem(value: 'debt', child: Text('Dívidas / Parcelas')),
                            DropdownMenuItem(value: 'savings', child: Text('Reserva / Invest.')),
                          ],
                          onChanged: (v) => setLocal(() => group = v ?? 'wants'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Cor',
                      style: TextStyle(fontSize: 12.5, color: AxisColors.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AxisColors.categoryPaletteHex.map((hex) {
                      final color = AxisColors.fromHex(hex);
                      final sel = hex == colorHex;
                      return InkWell(
                        onTap: () => setLocal(() => colorHex = hex),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: sel ? Colors.white : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text('Ícone',
                      style: TextStyle(fontSize: 12.5, color: AxisColors.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: AxisIcons.categoryIcons.map((opt) {
                      final sel = opt.key == iconKey;
                      final activeColor = AxisColors.fromHex(colorHex);
                      return InkWell(
                        onTap: () => setLocal(() => iconKey = opt.key),
                        borderRadius: BorderRadius.circular(8),
                        child: Tooltip(
                          message: opt.label,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: sel
                                  ? activeColor.withValues(alpha: 0.18)
                                  : AxisColors.surface2,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: sel ? activeColor : AxisColors.border,
                              ),
                            ),
                            child: Icon(
                              opt.icon,
                              size: 17,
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
          title: Text(existing == null ? 'Nova Subcategoria' : 'Editar Subcategoria'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nome da subcategoria'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: AxisIcons.categoryIcons.map((opt) {
                      final sel = opt.key == iconKey;
                      return InkWell(
                        onTap: () => setLocal(() => iconKey = opt.key),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: sel ? AxisColors.emeraldSoft : AxisColors.surface2,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: sel ? AxisColors.emerald : AxisColors.border,
                            ),
                          ),
                          child: Icon(
                            opt.icon,
                            size: 16,
                            color: sel ? AxisColors.emerald : AxisColors.textSecondary,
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
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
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
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Personalize ícones, cores e subníveis para seus relatórios',
                      style: TextStyle(color: AxisColors.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openCategoryForm(),
                icon: const Icon(LucideIcons.plus, size: 15),
                label: const Text('Categoria'),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                itemCount: cats.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final cat = cats[idx];
                  final subs = widget.controller.subcategoriesFor(cat.id);
                  final expanded = _expandedCatId == cat.id;
                  final sameTypeCount = cats.where((c) => c.type == cat.type).length;
                  return AxisCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CategoryIconBadge(
                              iconKey: cat.iconKey,
                              colorHex: cat.colorHex,
                              size: 34,
                            ),
                            const SizedBox(width: 12),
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
                                      ),
                                    ),
                                    Text(
                                      '${cat.type == TransactionType.income ? "Receita" : "Despesa"} • ${subs.length} subcategorias',
                                      style: const TextStyle(
                                          color: AxisColors.textMuted, fontSize: 12),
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
                              icon: const Icon(LucideIcons.plus, size: 14),
                              label: const Text('Sub'),
                            ),
                            IconButton(
                              onPressed: () => _openCategoryForm(existing: cat),
                              icon: const Icon(LucideIcons.pencil, size: 15),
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
                                icon: const Icon(LucideIcons.trash2,
                                    size: 15, color: AxisColors.rose),
                                tooltip: 'Excluir categoria',
                              ),
                            IconButton(
                              onPressed: () => setState(() {
                                _expandedCatId = expanded ? null : cat.id;
                              }),
                              icon: Icon(
                                expanded
                                    ? LucideIcons.chevronLeft
                                    : LucideIcons.chevronRight,
                                size: 16,
                              ),
                            ),
                          ],
                        ),
                        if (expanded) ...[
                          const Divider(height: 18),
                          if (subs.isEmpty)
                            const Text(
                              'Nenhuma subcategoria ainda. Clique em "+ Sub" acima.',
                              style: TextStyle(
                                  color: AxisColors.textMuted, fontSize: 12),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: subs
                                  .map(
                                    (s) => Chip(
                                      avatar: Icon(AxisIcons.resolve(s.iconKey),
                                          size: 14),
                                      label: Text(s.name),
                                      onDeleted: () async {
                                        await widget.controller
                                            .deleteSubcategory(s.id);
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
                },
              ),
            ),
        ],
      ),
    );
  }
}
