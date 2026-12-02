import 'dart:convert';
import 'package:http/http.dart' as http;

class BcbRateSnapshot {
  final double cdiAnnual;
  final double selicAnnual;
  final String referenceDate;

  const BcbRateSnapshot({
    required this.cdiAnnual,
    required this.selicAnnual,
    required this.referenceDate,
  });
}

class BcbRateService {
  /// Série 4389 = CDI anualizado (% a.a.), Série 432 = Meta Selic (% a.a.)
  static Future<BcbRateSnapshot> fetchLatestRates() async {
    final cdiUri = Uri.parse(
      'https://api.bcb.gov.br/dados/serie/bcdata.sgs.4389/dados/ultimos/1?formato=json',
    );
    final selicUri = Uri.parse(
      'https://api.bcb.gov.br/dados/serie/bcdata.sgs.432/dados/ultimos/1?formato=json',
    );

    final responses = await Future.wait([
      http.get(cdiUri).timeout(const Duration(seconds: 8)),
      http.get(selicUri).timeout(const Duration(seconds: 8)),
    ]);

    double cdi = 14.15;
    double selic = 14.25;
    String refDate = '';

    if (responses[0].statusCode == 200) {
      final list = jsonDecode(responses[0].body) as List<dynamic>;
      if (list.isNotEmpty) {
        final item = list.first as Map<String, dynamic>;
        cdi = double.tryParse(item['valor'].toString()) ?? cdi;
        refDate = item['data']?.toString() ?? '';
      }
    } else {
      throw Exception('BCB CDI retornou status ${responses[0].statusCode}');
    }

    if (responses[1].statusCode == 200) {
      final list = jsonDecode(responses[1].body) as List<dynamic>;
      if (list.isNotEmpty) {
        final item = list.first as Map<String, dynamic>;
        selic = double.tryParse(item['valor'].toString()) ?? selic;
        if (refDate.isEmpty) {
          refDate = item['data']?.toString() ?? '';
        }
      }
    }

    return BcbRateSnapshot(
      cdiAnnual: cdi,
      selicAnnual: selic,
      referenceDate: refDate,
    );
  }
}
