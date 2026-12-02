import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/finance/clt_calculator.dart';
import '../../core/finance/investment_calculator.dart';
import '../../core/utils/formatters.dart';
import '../models/finance_models.dart';

class AiService {
  static String providerLabel(AiProviderType type) {
    switch (type) {
      case AiProviderType.deepseek:
        return 'DeepSeek';
      case AiProviderType.gemini:
        return 'Google Gemini';
      case AiProviderType.openrouter:
        return 'OpenRouter';
      case AiProviderType.customOpenAi:
        return 'Endpoint Compatível (OpenAI)';
    }
  }

  static Future<String> askFinancialBrain({
    required AiConfigModel config,
    required String userQuestion,
    required String financialContext,
    List<ChatMessageModel> history = const [],
  }) async {
    if (config.apiKey.trim().isEmpty) {
      throw Exception(
        'Configure sua chave de API (${providerLabel(config.provider)}) antes de enviar perguntas à IA.',
      );
    }

    final systemPrompt = '''
Você é o Cérebro Financeiro pessoal do usuário no aplicativo Áxis Finance (Brasil).
Responda sempre em Português do Brasil, de forma objetiva, prática, estruturada com tópicos claros e números reais em R\$.
Analise fluxo de caixa, categorias, orçamentos, parcelas futuras, holerite CLT (INSS/IRRF/VR/convênios), caixinhas CDI, dívidas negativadas (acordos Serasa), financiamentos (SAC/Price) e empréstimo consignado CLT (margem de 35%).
Não invente dados que não estão no contexto abaixo.

CONTEXTO FINANCEIRO ATUAL DO USUÁRIO:
$financialContext
''';

    switch (config.provider) {
      case AiProviderType.gemini:
        return _callGemini(
          apiKey: config.apiKey.trim(),
          model: config.model.trim().isEmpty
              ? AiConfigModel.defaultModelFor(AiProviderType.gemini)
              : config.model.trim(),
          systemPrompt: systemPrompt,
          userQuestion: userQuestion,
          history: history,
        );
      case AiProviderType.deepseek:
        return _callOpenAiCompatible(
          endpoint: 'https://api.deepseek.com/chat/completions',
          apiKey: config.apiKey.trim(),
          model: config.model.trim().isEmpty
              ? AiConfigModel.defaultModelFor(AiProviderType.deepseek)
              : config.model.trim(),
          systemPrompt: systemPrompt,
          userQuestion: userQuestion,
          history: history,
        );
      case AiProviderType.openrouter:
        return _callOpenAiCompatible(
          endpoint: 'https://openrouter.ai/api/v1/chat/completions',
          apiKey: config.apiKey.trim(),
          model: config.model.trim().isEmpty
              ? AiConfigModel.defaultModelFor(AiProviderType.openrouter)
              : config.model.trim(),
          systemPrompt: systemPrompt,
          userQuestion: userQuestion,
          history: history,
          extraHeaders: const {
            'HTTP-Referer': 'https://github.com/GustavoGroppo/organizer',
            'X-Title': 'Axis Finance',
          },
        );
      case AiProviderType.customOpenAi:
        final base = config.customBaseUrl.trim().isEmpty
            ? 'https://api.openai.com/v1/chat/completions'
            : config.customBaseUrl.trim();
        return _callOpenAiCompatible(
          endpoint: base,
          apiKey: config.apiKey.trim(),
          model: config.model.trim().isEmpty ? 'gpt-4o-mini' : config.model.trim(),
          systemPrompt: systemPrompt,
          userQuestion: userQuestion,
          history: history,
        );
    }
  }

  static Future<String> _callOpenAiCompatible({
    required String endpoint,
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userQuestion,
    required List<ChatMessageModel> history,
    Map<String, String> extraHeaders = const {},
  }) async {
    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      for (final msg in history.take(8))
        {
          'role': msg.isUser ? 'user' : 'assistant',
          'content': msg.content,
        },
      {'role': 'user', 'content': userQuestion},
    ];

    final res = await http
        .post(
          Uri.parse(endpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
            ...extraHeaders,
          },
          body: jsonEncode({
            'model': model,
            'messages': messages,
            'temperature': 0.35,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Erro HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Resposta vazia da IA.');
    }
    final content =
        (choices.first as Map<String, dynamic>)['message']?['content'];
    return content?.toString().trim() ?? 'Sem resposta.';
  }

  static Future<String> _callGemini({
    required String apiKey,
    required String model,
    required String systemPrompt,
    required String userQuestion,
    required List<ChatMessageModel> history,
  }) async {
    final cleanModel = model.startsWith('models/') ? model.substring(7) : model;
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$cleanModel:generateContent?key=$apiKey',
    );

    final contents = <Map<String, dynamic>>[
      for (final msg in history.take(8))
        {
          'role': msg.isUser ? 'user' : 'model',
          'parts': [
            {'text': msg.content}
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': userQuestion}
        ],
      },
    ];

    final res = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': systemPrompt}
              ]
            },
            'contents': contents,
            'generationConfig': {'temperature': 0.35},
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Erro Gemini HTTP ${res.statusCode}: ${res.body}');
    }
    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw Exception('Gemini não retornou resposta.');
    }
    final parts = ((candidates.first as Map<String, dynamic>)['content']
        as Map<String, dynamic>?)?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw Exception('Gemini retornou conteúdo vazio.');
    }
    return parts
        .map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
        .join('\n')
        .trim();
  }

  /// Constrói resumo financeiro estruturado para enviar à IA
  static String buildFinancialContext({
    required String monthKey,
    required List<TransactionModel> monthTransactions,
    required List<TransactionModel> allTransactions,
    required List<CategoryModel> categories,
    required List<BudgetModel> monthBudgets,
    required PayrollProfileModel? payroll,
    required CltCalculationResult? cltResult,
    required List<InvestmentModel> investments,
    required List<DebtModel> debts,
    required double cdiAnnualRate,
    required bool maskInstitutions,
  }) {
    final catMap = {for (final c in categories) c.id: c.name};
    double income = 0;
    double expenses = 0;
    double unpaidExpenses = 0;
    final byCategory = <String, double>{};

    for (final t in monthTransactions) {
      if (t.type == TransactionType.income) {
        income += t.amount;
      } else {
        expenses += t.amount;
        if (!t.isPaid) unpaidExpenses += t.amount;
        final cName = catMap[t.categoryId] ?? 'Outros';
        byCategory[cName] = (byCategory[cName] ?? 0) + t.amount;
      }
    }

    final sortedCats = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final buf = StringBuffer();
    buf.writeln('Mês analisado: $monthKey');
    buf.writeln(
      'Receitas no mês: ${AxisFormat.brl(income)} | Despesas no mês: ${AxisFormat.brl(expenses)} (em aberto: ${AxisFormat.brl(unpaidExpenses)}) | Saldo: ${AxisFormat.brl(income - expenses)}',
    );

    if (sortedCats.isNotEmpty) {
      buf.writeln('\nGastos por categoria:');
      for (final e in sortedCats) {
        final bud = monthBudgets
            .where((b) => catMap[b.categoryId] == e.key)
            .fold<double>(0, (s, b) => s + b.limitAmount);
        final budStr = bud > 0 ? ' (Orçamento: ${AxisFormat.brl(bud)})' : '';
        buf.writeln('- ${e.key}: ${AxisFormat.brl(e.value)}$budStr');
      }
    }

    if (payroll != null && cltResult != null && payroll.grossSalary > 0) {
      buf.writeln('\nHolerite CLT:');
      buf.writeln(
        '- Bruto: ${AxisFormat.brl(cltResult.grossTotal)} | INSS: ${AxisFormat.brl(cltResult.inssDiscount)} | IRRF: ${AxisFormat.brl(cltResult.irrfDiscount)} | Consignado em folha: ${AxisFormat.brl(cltResult.consignadoDiscount)} | Convênios: ${AxisFormat.brl(cltResult.healthPlanDiscount + cltResult.dentalPlanDiscount)} | Líquido em conta: ${AxisFormat.brl(cltResult.netSalary)} | VR+VA líquido: ${AxisFormat.brl(cltResult.vrNetBenefit + cltResult.vaNetBenefit)}',
      );
      buf.writeln(
        '- Margem consignável CLT (35%): Máxima ${AxisFormat.brl(cltResult.consignadoMaxMargin)} | Usada ${AxisFormat.brl(cltResult.consignadoUsedMargin)} | Disponível ${AxisFormat.brl(cltResult.consignadoAvailableMargin)}',
      );
    }

    // Parcelas futuras
    final futureMonths = <String, double>{};
    for (final t in allTransactions) {
      if (t.type == TransactionType.expense &&
          !t.isPaid &&
          t.isInstallment &&
          t.monthKey.compareTo(monthKey) > 0) {
        futureMonths[t.monthKey] = (futureMonths[t.monthKey] ?? 0) + t.amount;
      }
    }
    if (futureMonths.isNotEmpty) {
      final keys = futureMonths.keys.toList()..sort();
      buf.writeln('\nParcelas futuras comprometidas:');
      for (final k in keys.take(6)) {
        buf.writeln('- $k: ${AxisFormat.brl(futureMonths[k]!)}');
      }
    }

    // Investimentos
    if (investments.isNotEmpty) {
      double totalInv = 0;
      double totalMonthlyYield = 0;
      buf.writeln('\nInvestimentos (CDI base ${cdiAnnualRate.toStringAsFixed(2)}% a.a.):');
      for (final inv in investments) {
        final summary = InvestmentCalculator.calculate(
          currentBalance: inv.currentBalance,
          monthlyContribution: inv.monthlyContribution,
          cdiAnnualRate: cdiAnnualRate,
          cdiPercentage: inv.cdiPercentage,
          rateMode: inv.rateMode,
          monthlyRatePercent: inv.monthlyRatePercent,
          countBusinessDaysOnly: inv.countBusinessDaysOnly,
          taxExempt: inv.taxExempt,
          startDate: AxisFormat.parseIsoDate(inv.startDate),
        );
        totalInv += inv.currentBalance;
        totalMonthlyYield += summary.monthlyNetEarnings;
        final inst = maskInstitutions ? 'Instituição' : inv.institution;
        final rateDesc = inv.rateMode == 'monthly'
            ? '${inv.monthlyRatePercent.toStringAsFixed(2)}% a.m.'
            : '${inv.cdiPercentage.toStringAsFixed(0)}% do CDI';
        buf.writeln(
          '- ${inv.name} ($inst): Saldo ${AxisFormat.brl(inv.currentBalance)} a $rateDesc (rende ~${AxisFormat.brl(summary.monthlyNetEarnings)}/mês líq.)',
        );
      }
      buf.writeln(
        'Total investido: ${AxisFormat.brl(totalInv)} | Rendimento mensal líquido total: ${AxisFormat.brl(totalMonthlyYield)}',
      );
    }

    // Dívidas
    final activeDebts = debts.where((d) => d.isActive).toList();
    if (activeDebts.isNotEmpty) {
      buf.writeln('\nDívidas Ativas:');
      for (final d in activeDebts) {
        final cred = maskInstitutions ? 'Credor' : d.creditor;
        final kindLabel = switch (d.kind) {
          DebtKind.negativada => 'Negativada',
          DebtKind.financing => 'Financiamento',
          DebtKind.consignado => 'Consignado CLT',
        };
        final extra = d.settlementOffer != null
            ? ' | Oferta acordo: ${AxisFormat.brl(d.settlementOffer!)}'
            : '';
        buf.writeln(
          '- [$kindLabel] ${d.title} ($cred): Saldo ${AxisFormat.brl(d.currentBalance)}, Parcela ${AxisFormat.brl(d.installmentAmount)}, Juros ${d.interestRateMonthly.toStringAsFixed(2)}% a.m., ${d.remainingInstallments} parcelas restantes$extra',
        );
      }
    }

    return buf.toString();
  }

  /// Diagnóstico local instantâneo (funciona mesmo SEM chave de IA conectada!)
  static String buildLocalInstantDiagnosis({
    required double monthIncome,
    required double monthExpenses,
    required List<({String category, double spent, double budget})> budgetStatus,
    required CltCalculationResult? cltResult,
    required List<InvestmentModel> investments,
    required List<DebtModel> debts,
    required double cdiAnnualRate,
  }) {
    final buf = StringBuffer();
    buf.writeln('### Diagnóstico Instantâneo do Cérebro Financeiro\n');

    final balance = monthIncome - monthExpenses;
    final savingsRate = monthIncome > 0 ? (balance / monthIncome) * 100 : 0.0;
    buf.writeln(
      '1. **Fluxo do Mês**: Saldo projetado de **${AxisFormat.brl(balance)}** '
      '(taxa de sobra de **${savingsRate.toStringAsFixed(1)}%**). '
      '${balance >= 0 ? 'Superávit saudável!' : 'Atenção: despesas superam receitas neste mês.'}',
    );

    final overBudget =
        budgetStatus.where((b) => b.budget > 0 && b.spent > b.budget).toList();
    if (overBudget.isNotEmpty) {
      final names = overBudget
          .map((b) =>
              '${b.category} (${AxisFormat.brl(b.spent)} / ${AxisFormat.brl(b.budget)})')
          .join(', ');
      buf.writeln('\n2. **Orçamentos Estourados**: $names.');
    } else if (budgetStatus.any((b) => b.budget > 0)) {
      buf.writeln(
          '\n2. **Orçamentos**: Todas as categorias com orçamento definido estão dentro do limite.');
    }

    if (cltResult != null && cltResult.grossTotal > 0) {
      final marginPct = cltResult.consignadoMaxMargin > 0
          ? (cltResult.consignadoUsedMargin / cltResult.consignadoMaxMargin) * 100
          : 0.0;
      buf.writeln(
        '\n3. **Folha CLT & Consignado**: Seu líquido em conta é **${AxisFormat.brl(cltResult.netSalary)}** '
        '(+ **${AxisFormat.brl(cltResult.vrNetBenefit + cltResult.vaNetBenefit)}** em VR/VA). '
        'Você está usando **${marginPct.toStringAsFixed(0)}%** da sua margem consignável máxima de 35%.',
      );
    }

    final negs = debts
        .where((d) => d.kind == DebtKind.negativada && d.isActive)
        .toList();
    if (negs.isNotEmpty) {
      final totalFace = negs.fold<double>(0, (s, d) => s + d.currentBalance);
      final totalOffer = negs.fold<double>(
        0,
        (s, d) => s + (d.settlementOffer ?? d.currentBalance),
      );
      final totalInv =
          investments.fold<double>(0, (s, i) => s + i.currentBalance);
      buf.writeln(
        '\n4. **Negativadas (${negs.length})**: Dívida total cobrada de **${AxisFormat.brl(totalFace)}**, '
        'mas quitável por **${AxisFormat.brl(totalOffer)}** via acordos. '
        '${totalInv >= totalOffer ? 'Você já tem reserva em Caixinhas suficiente para negociar e limpar o nome mantendo reserva!' : 'Direcione parte da sobra mensal para quitar primeiro os acordos com maior desconto.'}',
      );
    }

    if (investments.isNotEmpty) {
      double netMonth = 0;
      for (final inv in investments) {
        netMonth += InvestmentCalculator.calculate(
          currentBalance: inv.currentBalance,
          monthlyContribution: inv.monthlyContribution,
          cdiAnnualRate: cdiAnnualRate,
          cdiPercentage: inv.cdiPercentage,
          rateMode: inv.rateMode,
          monthlyRatePercent: inv.monthlyRatePercent,
          countBusinessDaysOnly: inv.countBusinessDaysOnly,
          taxExempt: inv.taxExempt,
          startDate: AxisFormat.parseIsoDate(inv.startDate),
        ).monthlyNetEarnings;
      }
      buf.writeln(
        '\n5. **Rendimento CDI**: Suas caixinhas e aplicações rendem cerca de **${AxisFormat.brl(netMonth)}/mês líquidos** já descontando IR regressivo.',
      );
    }

    return buf.toString();
  }
}
