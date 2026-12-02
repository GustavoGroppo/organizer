import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:crypto/crypto.dart';
import '../utils/formatters.dart';
import '../../data/models/finance_models.dart';

class ParsedCsvPreview {
  final List<String> headers;
  final List<List<String>> rawRows;
  final String delimiter;
  final int dateColumn;
  final int descriptionColumn;
  final int amountColumn;
  final int? categoryColumn;
  final String detectedPreset;

  const ParsedCsvPreview({
    required this.headers,
    required this.rawRows,
    required this.delimiter,
    required this.dateColumn,
    required this.descriptionColumn,
    required this.amountColumn,
    this.categoryColumn,
    required this.detectedPreset,
  });
}

class CsvImportCandidate {
  final String dateIso;
  final String description;
  final double amount;
  final TransactionType type;
  final String suggestedCategoryId;
  final String? suggestedSubcategoryId;
  final String externalHash;
  final bool isDuplicate;
  bool selected;

  CsvImportCandidate({
    required this.dateIso,
    required this.description,
    required this.amount,
    required this.type,
    required this.suggestedCategoryId,
    this.suggestedSubcategoryId,
    required this.externalHash,
    required this.isDuplicate,
    this.selected = true,
  });
}

class CsvImporter {
  CsvImporter._();

  /// Decodifica bytes suportando UTF-8 (com BOM) e fallback automático para Latin-1 (Itaú/Bradesco/Santander)
  static String decodeBytes(Uint8List bytes) {
    var contentBytes = bytes;
    // Remove UTF-8 BOM se existir
    if (bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF) {
      contentBytes = bytes.sublist(3);
    }
    try {
      return utf8.decode(contentBytes, allowMalformed: false);
    } catch (_) {
      return latin1.decode(contentBytes);
    }
  }

  static String detectDelimiter(String text) {
    final lines = text
        .split(RegExp(r'\r\n|\r|\n'))
        .where((l) => l.trim().isNotEmpty)
        .take(5)
        .toList();
    if (lines.isEmpty) return ',';
    int commas = 0;
    int semicolons = 0;
    int tabs = 0;
    for (final line in lines) {
      commas += ','.allMatches(line).length;
      semicolons += ';'.allMatches(line).length;
      tabs += '\t'.allMatches(line).length;
    }
    if (semicolons >= commas && semicolons >= tabs && semicolons > 0) return ';';
    if (tabs > commas && tabs > semicolons) return '\t';
    return ',';
  }

  static ParsedCsvPreview parseRawText(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      return const ParsedCsvPreview(
        headers: [],
        rawRows: [],
        delimiter: ',',
        dateColumn: 0,
        descriptionColumn: 1,
        amountColumn: 2,
        detectedPreset: 'Vazio',
      );
    }

    final delimiter = detectDelimiter(normalized);
    final codec = Csv(
      fieldDelimiter: delimiter,
      autoDetect: false,
      skipEmptyLines: true,
    );
    final decoded = codec.decode(normalized);
    if (decoded.isEmpty) {
      return ParsedCsvPreview(
        headers: const [],
        rawRows: const [],
        delimiter: delimiter,
        dateColumn: 0,
        descriptionColumn: 1,
        amountColumn: 2,
        detectedPreset: 'Sem linhas válidas',
      );
    }

    final rows = decoded
        .map((r) => r.map((cell) => cell.toString().trim()).toList())
        .where((r) => r.any((c) => c.isNotEmpty))
        .toList();

    final firstRow = rows.first;
    final looksLikeHeader = _rowLooksLikeHeader(firstRow);
    final headers = looksLikeHeader
        ? firstRow
        : List.generate(firstRow.length, (i) => 'Coluna ${i + 1}');
    final dataRows = looksLikeHeader ? rows.skip(1).toList() : rows;

    final mapping = _autoDetectColumns(headers, dataRows);

    return ParsedCsvPreview(
      headers: headers,
      rawRows: dataRows,
      delimiter: delimiter,
      dateColumn: mapping.dateCol,
      descriptionColumn: mapping.descCol,
      amountColumn: mapping.amountCol,
      categoryColumn: mapping.catCol,
      detectedPreset: mapping.preset,
    );
  }

  static bool _rowLooksLikeHeader(List<String> row) {
    final joined = row.join(' ').toLowerCase();
    const keywords = [
      'data',
      'date',
      'valor',
      'amount',
      'descri',
      'title',
      'hist',
      'lanç',
      'lanc',
      'categ',
      'identif',
    ];
    return keywords.any((k) => joined.contains(k));
  }

  static ({
    int dateCol,
    int descCol,
    int amountCol,
    int? catCol,
    String preset,
  }) _autoDetectColumns(List<String> headers, List<List<String>> rows) {
    final lower = headers.map((h) => h.toLowerCase()).toList();
    String preset = 'CSV Genérico';

    if (lower.contains('identificador') && lower.contains('descrição')) {
      preset = 'Nubank Conta';
    } else if (lower.contains('title') && lower.contains('amount')) {
      preset = 'Nubank Cartão';
    } else if (lower.any((h) => h.contains('histórico')) &&
        lower.any((h) => h.contains('descrição'))) {
      preset = 'Banco Inter / C6';
    } else if (lower.any((h) => h.contains('lançamento'))) {
      preset = 'Itaú / Bradesco / Santander';
    }

    int dateCol = _findCol(lower, ['data', 'date', 'dt']);
    int descCol = _findCol(lower, [
      'descrição',
      'descricao',
      'description',
      'title',
      'título',
      'historico',
      'histórico',
      'estabelecimento',
      'lançamento',
      'lancamento',
      'memo',
    ]);
    int amountCol = _findCol(lower, ['valor', 'amount', 'quantia', 'value', 'total']);
    final catIdx = _findCol(lower, ['categoria', 'category', 'tipo']);

    // Fallback heurístico por conteúdo da primeira linha
    if ((dateCol < 0 || descCol < 0 || amountCol < 0) && rows.isNotEmpty) {
      final sample = rows.first;
      for (int i = 0; i < sample.length; i++) {
        if (dateCol < 0 && parseFlexibleDate(sample[i]) != null) {
          dateCol = i;
        } else if (amountCol < 0 && AxisFormat.parseMoney(sample[i]) != null) {
          amountCol = i;
        } else if (descCol < 0 && sample[i].length > 2) {
          descCol = i;
        }
      }
    }

    final maxIdx = headers.isEmpty ? 0 : headers.length - 1;
    return (
      dateCol: (dateCol >= 0 ? dateCol : 0).clamp(0, maxIdx),
      descCol: (descCol >= 0 ? descCol : (maxIdx >= 1 ? 1 : 0)).clamp(0, maxIdx),
      amountCol: (amountCol >= 0 ? amountCol : maxIdx).clamp(0, maxIdx),
      catCol: catIdx >= 0 ? catIdx : null,
      preset: preset,
    );
  }

  static int _findCol(List<String> lowerHeaders, List<String> candidates) {
    for (final c in candidates) {
      final idx = lowerHeaders.indexWhere((h) => h == c || h.contains(c));
      if (idx >= 0) return idx;
    }
    return -1;
  }

  static DateTime? parseFlexibleDate(String raw) {
    final s = raw.trim().split(' ').first;
    if (s.isEmpty) return null;

    // YYYY-MM-DD
    final iso = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$').firstMatch(s);
    if (iso != null) {
      final y = int.parse(iso.group(1)!);
      final m = int.parse(iso.group(2)!);
      final d = int.parse(iso.group(3)!);
      return DateTime(y, m, d);
    }

    // DD/MM/YYYY ou DD-MM-YYYY
    final br = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{2,4})$').firstMatch(s);
    if (br != null) {
      final d = int.parse(br.group(1)!);
      final m = int.parse(br.group(2)!);
      var y = int.parse(br.group(3)!);
      if (y < 100) y += 2000;
      return DateTime(y, m, d);
    }
    return null;
  }

  static List<CsvImportCandidate> buildCandidates({
    required ParsedCsvPreview preview,
    required int dateColumn,
    required int descriptionColumn,
    required int amountColumn,
    required bool negativeIsExpense,
    required bool treatAllAsExpense,
    required List<CategoryModel> categories,
    required List<SubcategoryModel> subcategories,
    required Set<String> existingHashes,
  }) {
    final result = <CsvImportCandidate>[];

    for (final row in preview.rawRows) {
      if (row.length <= dateColumn ||
          row.length <= descriptionColumn ||
          row.length <= amountColumn) {
        continue;
      }
      final date = parseFlexibleDate(row[dateColumn]);
      final rawMoney = AxisFormat.parseMoney(row[amountColumn]);
      final desc = row[descriptionColumn].trim();

      if (date == null || rawMoney == null || rawMoney == 0 || desc.isEmpty) {
        continue;
      }

      TransactionType type;
      double amount = rawMoney.abs();
      if (treatAllAsExpense) {
        type = TransactionType.expense;
      } else if (negativeIsExpense) {
        type = rawMoney < 0 ? TransactionType.expense : TransactionType.income;
      } else {
        type = rawMoney > 0 ? TransactionType.expense : TransactionType.income;
      }

      final dateIso = AxisFormat.isoDate(date);
      final hash = computeExternalHash(dateIso, desc, amount, type);
      final suggestion = suggestCategory(
        description: desc,
        type: type,
        categories: categories,
        subcategories: subcategories,
      );
      final duplicate = existingHashes.contains(hash);

      result.add(CsvImportCandidate(
        dateIso: dateIso,
        description: desc,
        amount: amount,
        type: type,
        suggestedCategoryId: suggestion.categoryId,
        suggestedSubcategoryId: suggestion.subcategoryId,
        externalHash: hash,
        isDuplicate: duplicate,
        selected: !duplicate,
      ));
    }
    return result;
  }

  static String computeExternalHash(
    String dateIso,
    String description,
    double amount,
    TransactionType type,
  ) {
    final normalized =
        '$dateIso|${description.toLowerCase().trim()}|${amount.toStringAsFixed(2)}|${type.name}';
    return sha1.convert(utf8.encode(normalized)).toString();
  }

  static ({String categoryId, String? subcategoryId}) suggestCategory({
    required String description,
    required TransactionType type,
    required List<CategoryModel> categories,
    required List<SubcategoryModel> subcategories,
  }) {
    final d = description.toLowerCase();
    final filteredCats = categories.where((c) => c.type == type).toList();
    if (filteredCats.isEmpty && categories.isNotEmpty) {
      return (categoryId: categories.first.id, subcategoryId: null);
    }
    if (filteredCats.isEmpty) {
      return (categoryId: 'cat_compras', subcategoryId: null);
    }

    String pickCategoryByName(List<String> keys) {
      for (final k in keys) {
        final match = filteredCats.where(
          (c) => c.name.toLowerCase().contains(k) || c.id.toLowerCase().contains(k),
        );
        if (match.isNotEmpty) return match.first.id;
      }
      return filteredCats.first.id;
    }

    String? pickSub(String catId, List<String> keys) {
      final subs = subcategories.where((s) => s.categoryId == catId).toList();
      for (final k in keys) {
        final match = subs.where((s) => s.name.toLowerCase().contains(k));
        if (match.isNotEmpty) return match.first.id;
      }
      return subs.isNotEmpty ? subs.first.id : null;
    }

    if (type == TransactionType.income) {
      if (d.contains('salário') || d.contains('salario') || d.contains('folha') || d.contains('pagamento')) {
        final c = pickCategoryByName(['receit', 'sal']);
        return (categoryId: c, subcategoryId: pickSub(c, ['salário', 'salario']));
      }
      if (d.contains('rendimento') || d.contains('cdi') || d.contains('dividendo')) {
        final c = pickCategoryByName(['receit']);
        return (categoryId: c, subcategoryId: pickSub(c, ['rendimento']));
      }
      final c = pickCategoryByName(['receit']);
      return (categoryId: c, subcategoryId: pickSub(c, ['extra', 'freelance']));
    }

    // Despesas: regras inteligentes para extratos brasileiros
    if (d.contains('ifood') || d.contains('rappi') || d.contains('uber eats') || d.contains('delivery')) {
      final c = pickCategoryByName(['aliment']);
      return (categoryId: c, subcategoryId: pickSub(c, ['delivery', 'ifood']));
    }
    if (d.contains('mercado') ||
        d.contains('carrefour') ||
        d.contains('assai') ||
        d.contains('atacad') ||
        d.contains('extra') ||
        d.contains('pao de acucar') ||
        d.contains('hortifruti')) {
      final c = pickCategoryByName(['aliment']);
      return (categoryId: c, subcategoryId: pickSub(c, ['supermercado', 'mercado']));
    }
    if (d.contains('restaurante') || d.contains('padaria') || d.contains('cafe') || d.contains('starbucks') || d.contains('bk') || d.contains('mcdonald')) {
      final c = pickCategoryByName(['aliment']);
      return (categoryId: c, subcategoryId: pickSub(c, ['restaurante', 'padaria']));
    }
    if (d.contains('uber') || d.contains('99') || d.contains('posto') || d.contains('shell') || d.contains('ipiranga') || d.contains('sem parar') || d.contains('estaciona')) {
      final c = pickCategoryByName(['transport']);
      if (d.contains('posto') || d.contains('shell') || d.contains('ipiranga')) {
        return (categoryId: c, subcategoryId: pickSub(c, ['combust']));
      }
      return (categoryId: c, subcategoryId: pickSub(c, ['uber', 'app']));
    }
    if (d.contains('drogasil') || d.contains('raia') || d.contains('pacheco') || d.contains('farmacia') || d.contains('droga')) {
      final c = pickCategoryByName(['saúde', 'saude']);
      return (categoryId: c, subcategoryId: pickSub(c, ['farmácia', 'farmacia']));
    }
    if (d.contains('smartfit') || d.contains('bluefit') || d.contains('totalpass') || d.contains('academia')) {
      final c = pickCategoryByName(['saúde', 'saude']);
      return (categoryId: c, subcategoryId: pickSub(c, ['academia']));
    }
    if (d.contains('netflix') || d.contains('spotify') || d.contains('prime') || d.contains('disney') || d.contains('youtube') || d.contains('steam') || d.contains('cinema')) {
      final c = pickCategoryByName(['lazer']);
      return (categoryId: c, subcategoryId: pickSub(c, ['streaming', 'jogos']));
    }
    if (d.contains('enel') || d.contains('cemig') || d.contains('light') || d.contains('cpfl') || d.contains('sabesp') || d.contains('vivo') || d.contains('claro') || d.contains('tim') || d.contains('aluguel') || d.contains('condom')) {
      final c = pickCategoryByName(['moradia']);
      return (categoryId: c, subcategoryId: pickSub(c, ['energia', 'internet', 'aluguel']));
    }
    if (d.contains('amazon') || d.contains('mercado livre') || d.contains('mercadolivre') || d.contains('shopee') || d.contains('shein') || d.contains('magalu')) {
      final c = pickCategoryByName(['compra']);
      return (categoryId: c, subcategoryId: pickSub(c, ['eletrôn', 'roupa', 'casa']));
    }
    if (d.contains('iof') || d.contains('tarifa') || d.contains('juros') || d.contains('anuidade')) {
      final c = pickCategoryByName(['financeiro']);
      return (categoryId: c, subcategoryId: pickSub(c, ['tarifa', 'juros']));
    }
    if (d.contains('acordo') || d.contains('serasa') || d.contains('consignado') || d.contains('financiamento')) {
      final c = pickCategoryByName(['dívida', 'divida']);
      return (categoryId: c, subcategoryId: null);
    }

    final fallback = pickCategoryByName(['compra', 'outro']);
    return (categoryId: fallback, subcategoryId: null);
  }
}
