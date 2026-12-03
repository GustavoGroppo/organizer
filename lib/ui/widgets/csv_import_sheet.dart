import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/finance/csv_importer.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import 'axis_components.dart';

class CsvImportSheet extends StatefulWidget {
  final FinanceController controller;

  const CsvImportSheet({super.key, required this.controller});

  @override
  State<CsvImportSheet> createState() => _CsvImportSheetState();
}

class _CsvImportSheetState extends State<CsvImportSheet> {
  final _pasteController = TextEditingController();
  ParsedCsvPreview? _preview;
  List<CsvImportCandidate> _candidates = [];

  int _dateCol = 0;
  int _descCol = 1;
  int _amountCol = 2;
  bool _negativeIsExpense = true;
  bool _treatAllAsExpense = false;
  String? _targetAccountId;
  bool _importing = false;
  String? _fileName;

  @override
  void initState() {
    super.initState();
    _targetAccountId = widget.controller.accounts.isNotEmpty
        ? widget.controller.accounts.first.id
        : null;
  }

  @override
  void dispose() {
    _pasteController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final text = CsvImporter.decodeBytes(bytes);
    _fileName = file.name;
    _loadCsvText(text);
  }

  void _loadSampleNubankCsv() {
    const sample = '''Data,Valor,Identificador,Descrição
02/12/2026,-89.90,abc1,IFOOD *Restaurante Central
01/12/2026,-245.50,abc2,SUPERMERCADO CARREFOUR
30/11/2026,-42.30,abc3,UBER *TRIP
29/11/2026,-59.90,abc4,DROGASIL FARMACIA
28/11/2026,950.00,abc5,Transferência Recebida PIX Freela
27/11/2026,-55.90,abc6,NETFLIX.COM
''';
    _fileName = 'extrato_exemplo_nubank.csv';
    _pasteController.text = sample;
    _loadCsvText(sample);
  }

  void _loadCsvText(String text) {
    final parsed = CsvImporter.parseRawText(text);
    setState(() {
      _preview = parsed;
      _dateCol = parsed.dateColumn;
      _descCol = parsed.descriptionColumn;
      _amountCol = parsed.amountColumn;
      if (parsed.detectedPreset == 'Nubank Cartão') {
        // Na fatura Nubank valores positivos são compras!
        _negativeIsExpense = false;
        _treatAllAsExpense = true;
      } else {
        // Extrato padrão: positivo = crédito/receita, negativo = débito/despesa
        _negativeIsExpense = true;
        _treatAllAsExpense = false;
      }
    });
    _rebuildCandidates();
  }

  void _rebuildCandidates() {
    final prev = _preview;
    if (prev == null || prev.rawRows.isEmpty) {
      setState(() => _candidates = []);
      return;
    }

    final existingHashes = widget.controller.transactions
        .map((t) =>
            t.externalHash ??
            CsvImporter.computeExternalHash(
                t.date, t.description, t.amount, t.type))
        .toSet();

    final list = CsvImporter.buildCandidates(
      preview: prev,
      dateColumn: _dateCol,
      descriptionColumn: _descCol,
      amountColumn: _amountCol,
      negativeIsExpense: _negativeIsExpense,
      treatAllAsExpense: _treatAllAsExpense,
      categories: widget.controller.categories,
      subcategories: widget.controller.subcategories,
      existingHashes: existingHashes,
    );
    setState(() => _candidates = list);
  }

  Future<void> _confirmImport() async {
    setState(() => _importing = true);
    try {
      final count = await widget.controller.importCsvCandidates(
        _candidates,
        accountId: _targetAccountId,
      );
      if (mounted) {
        Navigator.of(context).pop(count);
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _candidates.where((c) => c.selected).length;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 680),
      child: Padding(
        padding: const EdgeInsets.all(AxisSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Importar Extrato / Fatura CSV',
                      style: TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Compatível com PicPay, Nubank, Itaú, Inter, C6, Bradesco, Santander e CSV genérico',
                      style: TextStyle(
                        color: AxisColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.sm,
            children: [
              ElevatedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(LucideIcons.upload, size: 15),
                label: Text(
                  _fileName == null ? 'Escolher Arquivo .CSV' : _fileName!,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _loadSampleNubankCsv,
                icon: const Icon(LucideIcons.fileText, size: 15),
                label: const Text('Testar CSV de Exemplo'),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          if (_preview == null) ...[
            TextField(
              controller: _pasteController,
              style: AxisTheme.mono(size: 12.5),
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Ou cole aqui o texto do CSV',
                hintText: 'Data,Valor,Descrição\n02/12/2026,-59.90,Mercado...',
              ),
            ),
            const SizedBox(height: AxisSpace.md),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () {
                  if (_pasteController.text.trim().isNotEmpty) {
                    _loadCsvText(_pasteController.text);
                  }
                },
                child: const Text('Processar Texto Colado'),
              ),
            ),
          ] else ...[
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AxisCard(
                      padding: const EdgeInsets.all(AxisSpace.md),
                      backgroundColor: AxisColors.surface2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              spacing: AxisSpace.sm,
                              runSpacing: AxisSpace.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              alignment: WrapAlignment.spaceBetween,
                              children: [
                                AxisStatusPill(
                                  label: 'Formato: ${_preview!.detectedPreset}',
                                  color: AxisColors.emerald,
                                ),
                                AxisStatusPill(
                                  label: '${_candidates.length} linhas',
                                  color: AxisColors.accent,
                                ),
                                TextButton(
                                  onPressed: () => setState(() {
                                    _preview = null;
                                    _candidates = [];
                                    _fileName = null;
                                  }),
                                  child: const Text('Trocar CSV'),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AxisSpace.md),
                  if (_preview!.headers.isNotEmpty)
                    Wrap(
                      spacing: AxisSpace.md,
                      runSpacing: AxisSpace.md,
                      children: [
                        SizedBox(
                          width: 150,
                          child: DropdownButtonFormField<int>(
                            key: ValueKey('date_${_preview.hashCode}_$_dateCol'),
                            initialValue: _dateCol,
                            isExpanded: true,
                            decoration:
                                const InputDecoration(labelText: 'Coluna Data'),
                            items: List.generate(
                              _preview!.headers.length,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(
                                  _preview!.headers[i],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            onChanged: (v) {
                              if (v != null) {
                                _dateCol = v;
                                _rebuildCandidates();
                              }
                            },
                          ),
                        ),
                        SizedBox(
                          width: 170,
                          child: DropdownButtonFormField<int>(
                            key: ValueKey('desc_${_preview.hashCode}_$_descCol'),
                            initialValue: _descCol,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Coluna Descrição'),
                            items: List.generate(
                              _preview!.headers.length,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(
                                  _preview!.headers[i],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            onChanged: (v) {
                              if (v != null) {
                                _descCol = v;
                                _rebuildCandidates();
                              }
                            },
                          ),
                        ),
                        SizedBox(
                          width: 150,
                          child: DropdownButtonFormField<int>(
                            key: ValueKey(
                                'amount_${_preview.hashCode}_$_amountCol'),
                            initialValue: _amountCol,
                            isExpanded: true,
                            decoration: const InputDecoration(
                                labelText: 'Coluna Valor'),
                            items: List.generate(
                              _preview!.headers.length,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(
                                  _preview!.headers[i],
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            onChanged: (v) {
                              if (v != null) {
                                _amountCol = v;
                                _rebuildCandidates();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: AxisSpace.sm),
                  Wrap(
                    spacing: AxisSpace.md,
                    runSpacing: AxisSpace.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: const Text('Positivo = Crédito • Negativo = Débito'),
                        selected: _negativeIsExpense && !_treatAllAsExpense,
                        onSelected: (v) {
                          _negativeIsExpense = true;
                          _treatAllAsExpense = false;
                          _rebuildCandidates();
                        },
                      ),
                      FilterChip(
                        label: const Text('Tudo como Despesa (Fatura)'),
                        selected: _treatAllAsExpense,
                        onSelected: (v) {
                          _treatAllAsExpense = v;
                          _rebuildCandidates();
                        },
                      ),
                      SizedBox(
                        width: 190,
                        child: DropdownButtonFormField<String?>(
                          initialValue: _targetAccountId,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Conta destino'),
                          items: widget.controller.accounts
                              .map((a) => DropdownMenuItem<String?>(
                                    value: a.id,
                                    child: Text(
                                      a.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _targetAccountId = v),
                        ),
                      ),
                    ],
                  ),
                    ],
                  ),
                ),
                const SizedBox(height: AxisSpace.md),
                if (_candidates.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: AxisSpace.xl),
                      child: Text(
                        'Nenhuma linha com data e valor reconhecíveis. Ajuste o mapeamento das colunas acima.',
                        style: TextStyle(color: AxisColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  AxisCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var idx = 0; idx < _candidates.length; idx++) ...[
                          if (idx > 0)
                            const Divider(height: 1, color: AxisColors.border),
                          _buildCandidateRow(idx),
                        ],
                      ],
                    ),
                  ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AxisSpace.md),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: (selectedCount == 0 || _importing)
                    ? null
                    : _confirmImport,
                icon: const Icon(LucideIcons.check, size: 16),
                label: Text(_importing
                    ? 'Importando...'
                    : 'Importar $selectedCount lançamentos selecionados'),
              ),
            ),
          ],
        ],
      ),
    ),
  );
  }

  Widget _buildCandidateRow(int idx) {
    final item = _candidates[idx];
    final matchingCats =
        widget.controller.categories.where((c) => c.type == item.type).toList();
    final selectedCatId =
        matchingCats.any((c) => c.id == item.suggestedCategoryId)
            ? item.suggestedCategoryId
            : (matchingCats.isNotEmpty ? matchingCats.first.id : null);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AxisSpace.md,
        vertical: AxisSpace.sm,
      ),
      child: Row(
        children: [
          Checkbox(
            value: item.selected,
            onChanged: (v) => setState(() => item.selected = v ?? false),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.description,
                        style: const TextStyle(
                          color: AxisColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (item.isDuplicate)
                      const Padding(
                        padding: EdgeInsets.only(left: AxisSpace.xs),
                        child: AxisStatusPill(
                          label: 'Duplicado',
                          color: AxisColors.amber,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AxisSpace.xs),
                Wrap(
                  spacing: AxisSpace.sm,
                  runSpacing: AxisSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      AxisFormat.dateShort(
                          AxisFormat.parseIsoDate(item.dateIso)),
                      style: AxisTheme.mono(
                        size: 11.5,
                        color: AxisColors.textMuted,
                      ),
                    ),
                    AxisStatusPill(
                      label: item.type == TransactionType.income
                          ? 'Crédito'
                          : 'Débito',
                      color: item.type == TransactionType.income
                          ? AxisColors.emerald
                          : AxisColors.rose,
                    ),
                    SizedBox(
                      width: 140,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(
                          '${idx}_${item.externalHash}_${item.type.name}_$selectedCatId',
                        ),
                        initialValue: selectedCatId,
                        isExpanded: true,
                        isDense: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: AxisSpace.sm,
                            vertical: AxisSpace.xs,
                          ),
                        ),
                        items: matchingCats
                            .map((c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Text(
                                    c.name,
                                    style: const TextStyle(fontSize: 11.5),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _candidates[idx] = CsvImportCandidate(
                                dateIso: item.dateIso,
                                description: item.description,
                                amount: item.amount,
                                type: item.type,
                                suggestedCategoryId: v,
                                suggestedSubcategoryId: null,
                                suggestedPaymentMethod:
                                    item.suggestedPaymentMethod,
                                externalHash: item.externalHash,
                                isDuplicate: item.isDuplicate,
                                selected: item.selected,
                              );
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AxisSpace.sm),
          Text(
            AxisFormat.brl(
              item.type == TransactionType.expense
                  ? -item.amount
                  : item.amount,
              showSign: true,
            ),
            style: AxisTheme.mono(
              size: 12.5,
              weight: FontWeight.w600,
              color: item.type == TransactionType.expense
                  ? AxisColors.rose
                  : AxisColors.emerald,
            ),
          ),
        ],
      ),
    );
  }
}
