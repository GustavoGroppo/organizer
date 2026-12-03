import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/finance_models.dart';
import '../../data/services/ai_service.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';

class AiBrainScreen extends StatefulWidget {
  final FinanceController controller;
  final VoidCallback onOpenSettings;

  const AiBrainScreen({
    super.key,
    required this.controller,
    required this.onOpenSettings,
  });

  @override
  State<AiBrainScreen> createState() => _AiBrainScreenState();
}

class _AiBrainScreenState extends State<AiBrainScreen> {
  final _promptCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  static const _quickPrompts = [
    'Analise meus gastos deste mês e aponte exatamente onde posso economizar.',
    'Monte um plano prático para quitar minhas dívidas negativadas e reduzir juros.',
    'Vale mais a pena amortizar meu financiamento/consignado ou deixar na caixinha CDI?',
    'Minha margem consignável CLT e parcelas futuras estão saudáveis?',
  ];

  @override
  void dispose() {
    _promptCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty || widget.controller.isAiBusy) return;
    _promptCtrl.clear();
    await widget.controller.askAi(text);
    await Future.delayed(const Duration(milliseconds: 100));
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _openQuickApiConfig() async {
    final c = widget.controller;
    var provider = c.aiConfig.provider;
    final keyCtrl = TextEditingController(text: c.aiConfig.apiKey);
    final modelCtrl = TextEditingController(text: c.aiConfig.model);
    final urlCtrl = TextEditingController(text: c.aiConfig.customBaseUrl);
    var mask = c.aiConfig.maskInstitutionNames;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Conectar API de Inteligência Artificial'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<AiProviderType>(
                    initialValue: provider,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Provedor de IA'),
                    items: const [
                      DropdownMenuItem(
                        value: AiProviderType.deepseek,
                        child: Text('DeepSeek (deepseek-chat / reasoner)'),
                      ),
                      DropdownMenuItem(
                        value: AiProviderType.gemini,
                        child: Text('Google Gemini (gemini-2.5-flash / pro)'),
                      ),
                      DropdownMenuItem(
                        value: AiProviderType.openrouter,
                        child: Text('OpenRouter (Multi-modelos / Gratuitos)'),
                      ),
                      DropdownMenuItem(
                        value: AiProviderType.customOpenAi,
                        child:
                            Text('Endpoint Compatível OpenAI (Local/Outro)'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setLocal(() {
                          provider = v;
                          modelCtrl.text = AiConfigModel.defaultModelFor(v);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: AxisSpace.md),
                  TextField(
                    controller: keyCtrl,
                    obscureText: true,
                    style: AxisTheme.mono(size: 13),
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      hintText: 'Cole sua chave secreta aqui',
                    ),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  TextField(
                    controller: modelCtrl,
                    style: AxisTheme.mono(size: 13),
                    decoration: const InputDecoration(
                      labelText: 'Modelo',
                    ),
                  ),
                  if (provider == AiProviderType.customOpenAi) ...[
                    const SizedBox(height: AxisSpace.md),
                    TextField(
                      controller: urlCtrl,
                      style: AxisTheme.mono(size: 13),
                      decoration: const InputDecoration(
                        labelText: 'URL da API',
                        hintText: 'https://api.openai.com/v1/chat/completions',
                      ),
                    ),
                  ],
                  const SizedBox(height: AxisSpace.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Mascarar nomes de bancos/credores no envio',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: mask,
                    onChanged: (v) => setLocal(() => mask = v),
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
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Salvar API'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await c.saveAiConfig(AiConfigModel(
        provider: provider,
        apiKey: keyCtrl.text.trim(),
        model: modelCtrl.text.trim(),
        customBaseUrl: urlCtrl.text.trim(),
        maskInstitutionNames: mask,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 820;
    final hasKey = c.aiConfig.apiKey.trim().isNotEmpty;

    final statusHeader = Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AxisColors.accentSoft,
            borderRadius: BorderRadius.circular(AxisRadius.md),
            border: Border.all(color: AxisColors.accentBorder),
          ),
          child: const Icon(
            LucideIcons.bot,
            color: AxisColors.accent,
            size: 17,
          ),
        ),
        const SizedBox(width: AxisSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Consultor Financeiro — ${AiService.providerLabel(c.aiConfig.provider)}',
                style: const TextStyle(
                  color: AxisColors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasKey
                    ? 'Modelo: ${c.aiConfig.model} • Conectado'
                    : 'Sem chave configurada — use o Diagnóstico Local ou conecte DeepSeek/Gemini/OpenRouter',
                style: TextStyle(
                  color: hasKey ? AxisColors.emerald : AxisColors.amber,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final headerActions = Wrap(
      spacing: AxisSpace.sm,
      runSpacing: AxisSpace.sm,
      children: [
        OutlinedButton.icon(
          onPressed: c.runLocalInstantDiagnosis,
          icon: const Icon(LucideIcons.zap, size: 14),
          label: const Text('Diagnóstico Local'),
        ),
        ElevatedButton.icon(
          onPressed: _openQuickApiConfig,
          icon: const Icon(LucideIcons.key, size: 14),
          label: Text(hasKey ? 'Configurar API' : 'Conectar API'),
        ),
      ],
    );

    return Padding(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      child: Column(
        children: [
          AxisCard(
            padding: const EdgeInsets.all(AxisSpace.lg),
            child: isWide
                ? Row(
                    children: [
                      Expanded(child: statusHeader),
                      const SizedBox(width: AxisSpace.lg),
                      headerActions,
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      statusHeader,
                      const SizedBox(height: AxisSpace.md),
                      headerActions,
                    ],
                  ),
          ),
          const SizedBox(height: AxisSpace.md),
          Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final p in [
                    AiProviderType.deepseek,
                    AiProviderType.gemini,
                    AiProviderType.openrouter,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: AxisSpace.sm),
                      child: ChoiceChip(
                        label: Text(AiService.providerLabel(p)),
                        selected: c.aiConfig.provider == p,
                        onSelected: (_) => c.switchAiProvider(p),
                      ),
                    ),
                  if (c.chatMessages.isNotEmpty)
                    TextButton.icon(
                      onPressed: c.clearChat,
                      icon: const Icon(LucideIcons.trash2, size: 14),
                      label: const Text('Limpar conversa'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AxisSpace.md),
          Expanded(
            child: c.chatMessages.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: AxisSpace.lg),
                      const Text(
                        'Pergunte qualquer coisa sobre suas finanças reais',
                        style: TextStyle(
                          color: AxisColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AxisSpace.xs),
                      const Text(
                        'A análise recebe um resumo estruturado do mês, orçamentos, parcelas, holerite CLT, CDI e dívidas.',
                        style: TextStyle(
                          color: AxisColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: AxisSpace.lg),
                      Wrap(
                        spacing: AxisSpace.sm,
                        runSpacing: AxisSpace.sm,
                        children: _quickPrompts
                            .map((q) => ActionChip(
                                  avatar: const Icon(
                                    LucideIcons.cornerDownRight,
                                    size: 13.5,
                                    color: AxisColors.accent,
                                  ),
                                  label: Text(q),
                                  onPressed: () {
                                    if (!hasKey) {
                                      c.runLocalInstantDiagnosis();
                                    } else {
                                      _send(q);
                                    }
                                  },
                                ))
                            .toList(),
                      ),
                    ],
                  )
                : ListView.separated(
                    controller: _scrollCtrl,
                    itemCount: c.chatMessages.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AxisSpace.md),
                    itemBuilder: (_, idx) {
                      final msg = c.chatMessages[idx];
                      return Align(
                        alignment: msg.isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isWide ? 700 : double.infinity,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(AxisSpace.lg),
                            decoration: BoxDecoration(
                              color: msg.isUser
                                  ? AxisColors.accentSoft
                                  : AxisColors.surface1,
                              borderRadius: BorderRadius.circular(AxisRadius.lg),
                              border: Border.all(
                                color: msg.isUser
                                    ? AxisColors.accentBorder
                                    : AxisColors.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!msg.isUser && msg.providerLabel != null)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AxisSpace.xs,
                                    ),
                                    child: Text(
                                      msg.providerLabel!.toUpperCase(),
                                      style: AxisTheme.capsLabel(
                                        color: AxisColors.accent,
                                        size: 10.5,
                                      ),
                                    ),
                                  ),
                                SelectableText(
                                  msg.content,
                                  style: const TextStyle(
                                    color: AxisColors.textPrimary,
                                    fontSize: 13,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (c.isAiBusy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AxisSpace.sm),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          const SizedBox(height: AxisSpace.md),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  decoration: InputDecoration(
                    hintText: hasKey
                        ? 'Consulte seus gastos, parcelas, CLT ou dívidas...'
                        : 'Conecte uma chave de API acima ou clique em Diagnóstico Local...',
                  ),
                  onSubmitted: _send,
                ),
              ),
              const SizedBox(width: AxisSpace.sm),
              ElevatedButton.icon(
                onPressed: c.isAiBusy ? null : () => _send(_promptCtrl.text),
                icon: const Icon(LucideIcons.arrowUpRight, size: 15),
                label: const Text('Enviar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
