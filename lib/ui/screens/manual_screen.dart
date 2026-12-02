import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/axis_components.dart';

class ManualScreen extends StatefulWidget {
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenCsvImport;
  final void Function(int tabIndex) onNavigateTab;

  const ManualScreen({
    super.key,
    required this.onOpenSettings,
    required this.onOpenCsvImport,
    required this.onNavigateTab,
  });

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends State<ManualScreen> {
  int _filter = 0; // 0: Tudo, 1: Limpeza, 2: Banco CSV, 3: Módulos, 4: Gráficos, 5: Nuvem

  Widget _pair(bool isWide, Widget left, Widget right) {
    if (!isWide) {
      return Column(
        children: [
          left,
          const SizedBox(height: 14),
          right,
        ],
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          const SizedBox(width: 14),
          Expanded(child: right),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 920;

    final filters = [
      ('Guia Completo', LucideIcons.bookOpen),
      ('Limpar Dados', LucideIcons.trash2),
      ('Subir Banco (CSV)', LucideIcons.upload),
      ('Preencher Módulos', LucideIcons.layers),
      ('Gráficos & Análise', LucideIcons.barChart3),
      ('Nuvem & PIN', LucideIcons.shieldCheck),
    ];

    final showAll = _filter == 0;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AxisSectionHeader(
                title: 'Manual de Uso — Áxis Finance',
                subtitle:
                    'Documentação prática de operação, importação bancária (CSV), limpeza e leitura dos indicadores',
                trailing: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: widget.onOpenCsvImport,
                      icon: const Icon(LucideIcons.upload, size: 15),
                      label: const Text('Subir CSV do Banco'),
                    ),
                    ElevatedButton.icon(
                      onPressed: widget.onOpenSettings,
                      icon: const Icon(LucideIcons.settings, size: 15),
                      label: const Text('Ir para Configurações'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(filters.length, (i) {
                    final selected = _filter == i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: selected,
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              filters[i].$2,
                              size: 13.5,
                              color: selected
                                  ? AxisColors.neonBlue
                                  : AxisColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(filters[i].$1),
                          ],
                        ),
                        onSelected: (_) => setState(() => _filter = i),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 16),

              if (showAll || _filter == 1 || _filter == 5) ...[
                _pair(
                  isWide,
                  _GuideCard(
                    accent: AxisColors.rose,
                    tag: 'LIMPEZA & REINÍCIO',
                    title: 'Como limpar todos os dados (Local + Supabase)',
                    body:
                        '1. Acesse Configurações → "Dados, Limpeza & Backup".\n'
                        '2. Clique em "Limpar Todos os Dados (Local + Nuvem)" e confirme.\n'
                        '3. O app marca cada registro antigo como excluído (tombstone) e envia imediatamente ao Supabase — zerando este dispositivo, a nuvem e os próximos aparelhos ao sincronizar.\n'
                        '4. Suas categorias e subcategorias padrão permanecem intactas.',
                    actionLabel: 'Abrir Configurações / Limpar',
                    onAction: widget.onOpenSettings,
                  ),
                  _GuideCard(
                    accent: AxisColors.neonBlue,
                    tag: 'MULTI-APARELHO & ACESSO PRIVADO',
                    title: 'Sincronização Supabase, PIN Local e Vercel',
                    body:
                        '• Nos 3 aparelhos (PC Trabalho, PC Casa, Celular), entre em Configurações com a mesma Project URL, Anon Key, seu e-mail e senha.\n'
                        '• Segurança no Supabase: após criar seu login, desligue "Allow new users to sign up" em Authentication → Sign In no painel do Supabase.\n'
                        '• PIN Local: crie um código em Configurações → Segurança para travar a tela no botão de cadeado do topo sempre que sair da mesa.\n'
                        '• Privacidade: quem abre o link público da Vercel sem sua conta vê apenas o ambiente local vazio (bloqueado por RLS).',
                    actionLabel: 'Configurar Nuvem / PIN',
                    onAction: widget.onOpenSettings,
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (showAll || _filter == 2) ...[
                _GuideCard(
                  accent: AxisColors.neonBlue,
                  tag: 'IMPORTAÇÃO BANCÁRIA',
                  title: 'Como baixar do banco e subir seus lançamentos via CSV',
                  body:
                      'PASSO 1 — BAIXAR O EXTRATO OU FATURA NO BANCO:\n'
                      '• Nubank (Conta / Cartão): App ou site → Extrato / Fatura → Exportar → escolha formato CSV.\n'
                      '• Inter / C6 / Itaú / Bradesco / Santander / Mercado Pago: acesse Extrato ou Fatura → Baixar/Exportar → selecione ".csv". (Se o banco gerar .xlsx ou .ofx, abra no Excel/Google Planilhas e salve como CSV).\n\n'
                      'PASSO 2 — SUBIR NO ÁXIS FINANCE:\n'
                      '• Clique em "Subir CSV" no menu lateral (PC) ou em "Lançamentos → CSV" (Celular) e escolha o arquivo.\n'
                      '• Confirme as colunas Data, Descrição e Valor (o sistema entende dd/mm/aaaa e R\$ 1.234,56 automaticamente).\n\n'
                      'PASSO 3 — REGRA DE EXTRATO VS FATURA DO CARTÃO:\n'
                      '• Extrato da Conta Corrente: deixe marcada a opção "Valores negativos são despesas" (entradas entram como Receita e saídas com "-" entram como Despesa).\n'
                      '• Fatura de Cartão de Crédito (valores positivos): marque "Tratar tudo como despesa" e selecione Meio de Pagamento = Crédito.\n'
                      '• Proteção contra duplicidade: o app compara a assinatura de cada linha para você poder subir o arquivo do mês de novo sem duplicar lançamentos.',
                  actionLabel: 'Abrir Importador CSV Agora',
                  onAction: widget.onOpenCsvImport,
                ),
                const SizedBox(height: 14),
              ],

              if (showAll || _filter == 3) ...[
                _pair(
                  isWide,
                  _GuideCard(
                    accent: AxisColors.emerald,
                    tag: 'ROTEIRO DE PREENCHIMENTO (1/2)',
                    title: 'Lançamentos, Parcelamentos, Categorias & Orçamentos',
                    body:
                        '• Lançamentos (Ctrl+N ou +): cadastre gastos/receitas, escolha Categoria + Subcategoria e Meio (Pix, Crédito, Débito).\n'
                        '• Parcelamentos: preencha o valor de cada parcela, quantidade (ex: 12x) e data da 1ª parcela. Os meses futuros já alimentam o gráfico de Comprometimento 12M.\n'
                        '• Categorias & Subcategorias: clique em "Categorias" em Lançamentos ou Orçamentos para criar ou excluir qualquer categoria e subcategoria.\n'
                        '• Orçamentos: defina tetos por categoria ou subcategoria crítica e use "Copiar Mês Anterior" todo início de mês.',
                    actionLabel: 'Ir para Lançamentos',
                    onAction: () => widget.onNavigateTab(1),
                  ),
                  _GuideCard(
                    accent: AxisColors.emerald,
                    tag: 'ROTEIRO DE PREENCHIMENTO (2/2)',
                    title: 'Folha CLT (13º / Férias), Caixinhas CDI & Dívidas',
                    body:
                        '• Folha CLT: preencha Salário Bruto, VR + % de desconto, Convênio Médico (unitário × vidas + coparticipação) e Odonto (unitário × vidas). Clique em "Lançar Salário Líquido e VR no Mês".\n'
                        '• 13º Salário e Férias: use as abas internas da Folha CLT para simular 1ª/2ª parcelas, venda de 10 dias (abono isento) e 1/3.\n'
                        '• Investimentos: cadastre cada caixinha escolhendo "% do CDI" ou "% ao Mês" e marque "Dias Úteis (252/ano)" ou "Todos os Dias (365/ano)".\n'
                        '• Dívidas: cadastre negativadas (original vs acordo), financiamentos e consignado CLT (descontado automaticamente no holerite).',
                    actionLabel: 'Abrir Folha CLT',
                    onAction: () => widget.onNavigateTab(3),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (showAll || _filter == 4) ...[
                _pair(
                  isWide,
                  const _GuideCard(
                    accent: AxisColors.neonBlue,
                    tag: 'ANÁLISE DE RESULTADOS (1/2)',
                    title: 'Leitura dos indicadores: Saúde, Fluxo 6M e Burn Rate',
                    body:
                        '• Código de cores: Azul Neon indica estrutura técnica e metas; Verde indica bom resultado (sobra, dentro da meta, economia); Vermelho indica atenção/estouro.\n'
                        '• Índice de Saúde (0–100): combina Taxa de Poupança, Uso do Orçamento, Rigidez de Fixos e Meses de Reserva.\n'
                        '• Fluxo de Caixa (6M): acompanhe Entradas × Saídas e o resultado líquido mês a mês na barra inferior.\n'
                        '• Ritmo Diário & Projeção 30d: projeta onde você fecha o mês antes mesmo de chegar ao dia 30.',
                  ),
                  _GuideCard(
                    accent: AxisColors.emerald,
                    tag: 'ANÁLISE DE RESULTADOS (2/2)',
                    title: 'Como cortar desperdícios com Drenos, Dias & Orçamentos',
                    body:
                        '• Rigidez & Maiores Drenos: mostra quanto já nasce travado em contas fixas/parcelas (>65% acende alerta) e calcula quanto você economiza em 1 ano cortando 20% das top subcategorias.\n'
                        '• Padrão Semanal & Pagamentos: revela em quais dias da semana (Seg–Dom) o gasto dispara e o peso do Crédito vs Pix.\n'
                        '• Orçado vs Realizado (aba Orçamentos): compara teto planejado × gasto real de todas as categorias lado a lado.',
                    actionLabel: 'Ir para Visão Geral',
                    onAction: () => widget.onNavigateTab(0),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  final Color accent;
  final String tag;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _GuideCard({
    required this.accent,
    required this.tag,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return AxisCard(
      topAccentColor: accent,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tag,
            style: TextStyle(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: AxisColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: const TextStyle(
              color: AxisColors.textSecondary,
              fontSize: 12.5,
              height: 1.55,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
