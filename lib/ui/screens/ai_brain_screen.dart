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
                    value: provider,
                    decoration: const InputDecoration(labelText: 'Provedor de IA'),
                    items: const [
                      DropdownMenuItem(
                          value: AiProviderType.deepseek,
                          child: Text('DeepSeek (deepseek-chat / reasoner)')),
                      DropdownMenuItem(
                          value: AiProviderType.gemini,
                          child: Text('Google Gemini (gemini-2.5-flash / pro)')),
                      DropdownMenuItem(
                          value: AiProviderType.openrouter,
                          child: Text('OpenRouter (Multi-modelos / Gratuitos)')),
                      DropdownMenuItem(
                          value: AiProviderType.customOpenAi,
                          child: Text('Endpoint Compatível OpenAI (Local/Outro)')),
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
                  const SizedBox(height: 12),
                  TextField(
                    controller: keyCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'API Key',
                      hintText: 'Cole sua chave secreta aqui',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: modelCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Modelo',
                    ),
                  ),
                  if (provider == AiProviderType.customOpenAi) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlCtrl,
                      decoration: const InputDecoration(
                        labelText: 'URL da API',
                        hintText: 'https://api.openai.com/v1/chat/completions',
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mascarar nomes de bancos/credores no envio',
                        style: TextStyle(fontSize: 13)),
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

    return Padding(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      child: Column(
        children: [
          AxisCard(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AxisColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(LucideIcons.bot,
                          color: AxisColors.emerald, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Consultor IA — ${AiService.providerLabel(c.aiConfig.provider)}',
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            hasKey
                                ? 'Modelo: ${c.aiConfig.model} • Conectado'
                                : 'Sem chave configurada — use o Diagnóstico Local ou conecte DeepSeek/Gemini/OpenRouter',
                            style: TextStyle(
                              color: hasKey
                                  ? AxisColors.emerald
                                  : AxisColors.amber,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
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
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Provedores rápidos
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
                      padding: const EdgeInsets.only(right: 8),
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
          const SizedBox(height: 10),

          Expanded(
            child: c.chatMessages.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 20),
                      const Center(
                        child: Text(
                          'Pergunte qualquer coisa sobre suas finanças reais',
                          style: TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Center(
                        child: Text(
                          'A IA recebe um resumo estruturado do mês, orçamentos, parcelas, holerite CLT, CDI e dívidas.',
                          style: TextStyle(
                              color: AxisColors.textMuted, fontSize: 12.5),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: _quickPrompts
                            .map((q) => ActionChip(
                                  avatar: const Icon(LucideIcons.sparkles,
                                      size: 14, color: AxisColors.emerald),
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
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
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
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: msg.isUser
                                  ? AxisColors.emeraldSoft
                                  : AxisColors.surface1,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: msg.isUser
                                    ? AxisColors.emerald.withValues(alpha: 0.4)
                                    : AxisColors.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!msg.isUser && msg.providerLabel != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Text(
                                      msg.providerLabel!,
                                      style: const TextStyle(
                                        color: AxisColors.emerald,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                SelectableText(
                                  msg.content,
                                  style: const TextStyle(
                                    color: AxisColors.textPrimary,
                                    fontSize: 13.5,
                                    height: 1.45,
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
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),

          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _promptCtrl,
                  decoration: InputDecoration(
                    hintText: hasKey
                        ? 'Pergunte à IA sobre seus gastos, parcelas, CLT ou dívidas...'
                        : 'Conecte uma chave de API acima ou clique em Diagnóstico Local...',
                  ),
                  onSubmitted: _send,
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: c.isAiBusy ? null : () => _send(_promptCtrl.text),
                icon: const Icon(LucideIcons.arrowUpRight, size: 16),
                label: const Text('Enviar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
