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

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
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
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Compatível com Nubank, Itaú, Inter, C6, Bradesco, Santander e CSV genérico',
                      style: TextStyle(color: AxisColors.textMuted, fontSize: 12),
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
          const SizedBox(height: 14),

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(LucideIcons.upload, size: 16),
                label: Text(_fileName == null ? 'Escolher Arquivo .CSV' : _fileName!),
              ),
              OutlinedButton.icon(
                onPressed: _loadSampleNubankCsv,
                icon: const Icon(LucideIcons.fileText, size: 15),
                label: const Text('Testar CSV de Exemplo'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_preview == null) ...[
            TextField(
              controller: _pasteController,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Ou cole aqui o texto do CSV',
                hintText: 'Data,Valor,Descrição\n02/12/2026,-59.90,Mercado...',
              ),
            ),
            const SizedBox(height: 10),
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
            AxisCard(
              padding: const EdgeInsets.all(12),
              backgroundColor: AxisColors.surface2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AxisStatusPill(
                        label: 'Formato: ${_preview!.detectedPreset}',
                        color: AxisColors.emerald,
                      ),
                      const SizedBox(width: 8),
                      AxisStatusPill(
                        label: '${_candidates.length} linhas válidas',
                        color: AxisColors.sky,
                      ),
                      const Spacer(),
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
                  const SizedBox(height: 10),
                  if (_preview!.headers.isNotEmpty)
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: 150,
                          child: DropdownButtonFormField<int>(
                            value: _dateCol,
                            decoration: const InputDecoration(labelText: 'Coluna Data'),
                            items: List.generate(
                              _preview!.headers.length,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(_preview!.headers[i], overflow: TextOverflow.ellipsis),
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
                            value: _descCol,
                            decoration: const InputDecoration(labelText: 'Coluna Descrição'),
                            items: List.generate(
                              _preview!.headers.length,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(_preview!.headers[i], overflow: TextOverflow.ellipsis),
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
                            value: _amountCol,
                            decoration: const InputDecoration(labelText: 'Coluna Valor'),
                            items: List.generate(
                              _preview!.headers.length,
                              (i) => DropdownMenuItem(
                                value: i,
                                child: Text(_preview!.headers[i], overflow: TextOverflow.ellipsis),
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
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilterChip(
                        label: const Text('Negativo = Despesa'),
                        selected: _negativeIsExpense && !_treatAllAsExpense,
                        onSelected: (v) {
                          _negativeIsExpense = v;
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
                          value: _targetAccountId,
                          decoration: const InputDecoration(labelText: 'Conta destino'),
                          items: widget.controller.accounts
                              .map((a) => DropdownMenuItem<String?>(
                                    value: a.id,
                                    child: Text(a.name),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _targetAccountId = v),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _candidates.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhuma linha com data e valor reconhecíveis. Ajuste o mapeamento das colunas acima.',
                        style: TextStyle(color: AxisColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      itemCount: _candidates.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, idx) {
                        final item = _candidates[idx];
                        final matchingCats = widget.controller.categories
                            .where((c) => c.type == item.type)
                            .toList();
                        return AxisCard(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          child: Row(
                            children: [
                              Checkbox(
                                value: item.selected,
                                onChanged: (v) =>
                                    setState(() => item.selected = v ?? false),
                              ),
                              Expanded(
                                flex: 3,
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
                                            padding: EdgeInsets.only(left: 6),
                                            child: AxisStatusPill(
                                              label: 'Duplicado',
                                              color: AxisColors.amber,
                                            ),
                                          ),
                                      ],
                                    ),
                                    Text(
                                      AxisFormat.dateShort(
                                          AxisFormat.parseIsoDate(item.dateIso)),
                                      style: const TextStyle(
                                          color: AxisColors.textMuted, fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 135,
                                child: DropdownButtonFormField<String>(
                                  value: matchingCats.any((c) =>
                                          c.id == item.suggestedCategoryId)
                                      ? item.suggestedCategoryId
                                      : (matchingCats.isNotEmpty
                                          ? matchingCats.first.id
                                          : null),
                                  isDense: true,
                                  decoration: const InputDecoration(
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                  ),
                                  items: matchingCats
                                      .map((c) => DropdownMenuItem(
                                            value: c.id,
                                            child: Text(
                                              c.name,
                                              style: const TextStyle(fontSize: 12),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() {
                                        final newItem = CsvImportCandidate(
                                          dateIso: item.dateIso,
                                          description: item.description,
                                          amount: item.amount,
                                          type: item.type,
                                          suggestedCategoryId: v,
                                          suggestedSubcategoryId: null,
                                          externalHash: item.externalHash,
                                          isDuplicate: item.isDuplicate,
                                          selected: item.selected,
                                        );
                                        _candidates[idx] = newItem;
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                AxisFormat.brl(
                                  item.type == TransactionType.expense
                                      ? -item.amount
                                      : item.amount,
                                  showSign: true,
                                ),
                                style: TextStyle(
                                  color: item.type == TransactionType.expense
                                      ? AxisColors.rose
                                      : AxisColors.emerald,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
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
    );
  }
}
