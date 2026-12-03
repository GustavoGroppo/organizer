import 'package:intl/intl.dart';

class AxisFormat {
  AxisFormat._();

  static final NumberFormat _brl = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  static final NumberFormat _brlCompact = NumberFormat.compactCurrency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 1,
  );

  static final NumberFormat _percent = NumberFormat.decimalPattern('pt_BR');

  static String brl(double value, {bool showSign = false}) {
    final formatted = _brl.format(value.abs());
    if (value < 0) {
      return '-$formatted';
    }
    if (showSign && value > 0) {
      return '+$formatted';
    }
    return formatted;
  }

  static String brlCompact(double value) => _brlCompact.format(value);

  static String percent(double value, {int decimals = 2}) {
    _percent.minimumFractionDigits = decimals;
    _percent.maximumFractionDigits = decimals;
    return '${_percent.format(value)}%';
  }

  static String dateShort(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  static String dateDayMonth(DateTime date) {
    return DateFormat('dd/MM').format(date);
  }

  static String monthYearLabel(DateTime date) {
    const months = [
      'Janeiro',
      'Fevereiro',
      'Março',
      'Abril',
      'Maio',
      'Junho',
      'Julho',
      'Agosto',
      'Setembro',
      'Outubro',
      'Novembro',
      'Dezembro',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  static String monthShort(DateTime date) {
    const months = [
      'Jan',
      'Fev',
      'Mar',
      'Abr',
      'Mai',
      'Jun',
      'Jul',
      'Ago',
      'Set',
      'Out',
      'Nov',
      'Dez',
    ];
    return '${months[date.month - 1]}/${date.year.toString().substring(2)}';
  }

  static String monthKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    return '${date.year}-$m';
  }

  static DateTime parseMonthKey(String key) {
    final parts = key.split('-');
    if (parts.length == 2) {
      final y = int.tryParse(parts[0]) ?? DateTime.now().year;
      final m = int.tryParse(parts[1]) ?? DateTime.now().month;
      return DateTime(y, m, 1);
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  static String isoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseIsoDate(String raw) {
    return DateTime.tryParse(raw) ?? DateTime.now();
  }

  /// Parses Brazilian or US money string into double (e.g. "1.234,56" -> 1234.56, "-45.90" -> -45.90, "−R$ 35,73" -> -35.73)
  static double? parseMoney(String raw) {
    var cleaned = raw
        .replaceAll('\u2212', '-') // Unicode minus (−) usado por bancos como PicPay
        .replaceAll('\u2012', '-')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\uFE63', '-')
        .replaceAll('\uFF0D', '-')
        .replaceAll('R\$', '')
        .replaceAll('BRL', '')
        .replaceAll(RegExp(r'[\s\u00A0\u200B-\u200F\u202F\uFEFF]+'), '')
        .trim();
    if (cleaned.isEmpty) return null;

    var isNeg = false;
    if (cleaned.startsWith('(') && cleaned.endsWith(')')) {
      isNeg = true;
      cleaned = cleaned.substring(1, cleaned.length - 1);
    }
    if (cleaned.startsWith('-')) {
      isNeg = true;
      cleaned = cleaned.substring(1);
    } else if (cleaned.endsWith('-')) {
      isNeg = true;
      cleaned = cleaned.substring(0, cleaned.length - 1);
    } else if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }
    if (cleaned.isEmpty) return null;

    final hasComma = cleaned.contains(',');
    final hasDot = cleaned.contains('.');

    if (hasComma && hasDot) {
      // Decide decimal separator by last occurrence
      if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
        // Brazilian format: 1.234,56
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        // US format: 1,234.56
        cleaned = cleaned.replaceAll(',', '');
      }
    } else if (hasComma) {
      cleaned = cleaned.replaceAll(',', '.');
    }
    final parsed = double.tryParse(cleaned);
    if (parsed == null) return null;
    return isNeg ? -parsed : parsed;
  }
}
