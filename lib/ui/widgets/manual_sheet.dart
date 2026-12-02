import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import 'axis_components.dart';

class ManualSheet extends StatefulWidget {
  final VoidCallback? onOpenSettings;

  const ManualSheet({super.key, this.onOpenSettings});

  @override
  State<ManualSheet> createState() => _ManualSheetState();
}

class _ManualSheetState extends State<ManualSheet> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ('Início & Limpeza', LucideIcons.play),
      ('Como Preencher', LucideIcons.layers),
      ('Ler Gráficos', LucideIcons.barChart3),
      ('Nuvem & Segurança', LucideIcons.shieldCheck),
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 680),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.bookOpen,
                  size: 18, color: AxisColors.sky),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manual Rápido — Áxis Finance',
                      style: TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Guia objetivo de preenchimento, limpeza e análise de orçamento',
                      style: TextStyle(
                          color: AxisColors.textMuted, fontSize: 12),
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
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(tabs.length, (i) {
                final selected = _section == i;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: selected,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          tabs[i].$2,
                          size: 13,
                          color: selected
                              ? AxisColors.textPrimary
                              : AxisColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(tabs[i].$1),
                      ],
                    ),
                    onSelected: (_) => setState(() => _section = i),
                  ),
                );
              }),
            ),
          ),
          const Divider(height: 22),
          Flexible(
            child: SingleChildScrollView(
              child: switch (_section) {
                0 => _buildStartTab(context),
                1 => _buildFillTab(),
                2 => _buildChartsTab(),
                _ => _buildSecurityTab(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartTab(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ManualBlock(
          tag: 'PASSO 1 — LIMPAR EXEMPLO',
          title: 'Como zerar os dados (Local + Supabase)',
          body:
              '• Se você já sincronizou com o Supabase, use Configurações → "Limpar Todos os Dados (Local + Nuvem)" ou o botão "Zerar Exemplo" no Início.\n'
              '• O app marca os itens antigos como excluídos e envia a limpeza para o Supabase na hora, mantendo suas categorias e subcategorias intactas.',
          actionLabel:
              widget.onOpenSettings != null ? 'Ir para Configurações' : null,
          onAction: widget.onOpenSettings == null
              ? null
              : () {
                  Navigator.of(context).pop();
                  widget.onOpenSettings!();
                },
        ),
        const SizedBox(height: 10),
        const _ManualBlock(
          tag: 'PASSO 2 — BASE DO MÊS',
          title: 'Ordem ideal de preenchimento (5 min)',
          body:
              '1. Folha CLT: preencha salário bruto, VR (% de desconto), convênio médico (valor unitário × vidas + coparticipação) e odonto.\n'
              '2. Lançar Salário no Mês: na própria aba Folha CLT, clique em "Lançar Salário Líquido e VR no Mês".\n'
              '3. Dívidas & Investimentos: cadastre saldos em caixinhas (% CDI ou % mês) e dívidas/consignado.\n'
              '4. Orçamentos: crie metas nas suas principais categorias ou copie o mês anterior em 1 clique.',
        ),
        const SizedBox(height: 10),
        const _ManualBlock(
          tag: 'ROTINA DIÁRIA (30 SEG/DIA)',
          title: 'Como manter tudo atualizado sem esforço',
          body:
              '• Gastos do dia a dia: use "Lançar (Ctrl+N)" ou "+" no celular.\n'
              '• Fatura/Extrato do banco: baixe o CSV do banco e suba em "Subir CSV" (o app ignora duplicatas automaticamente).\n'
              '• Domingo à noite: confira os gráficos de "Projeção de Fechamento" e "Maiores Drenos" para ajustar a próxima semana.',
        ),
      ],
    );
  }

  Widget _buildFillTab() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ManualBlock(
          tag: 'LANÇAMENTOS & PARCELAS',
          title: 'Compras à vista, recorrentes e parceladas',
          body:
              '• Tipo Despesa/Receita, Categoria + Subcategoria e Meio de Pagamento (Pix, Crédito, Débito).\n'
              '• Parceladas: informe o valor da PARCELA, quantidade (ex: 12x) e data do 1º vencimento. O app cria os 12 meses futuros e alimenta o gráfico de Comprometimento 12M.\n'
              '• Fixas mensais (aluguel, internet, streaming): marque "Recorrente".',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: 'ORÇAMENTOS & CATEGORIAS',
          title: 'Tetos mensais e 50 / 30 / 20',
          body:
              '• Clique em "Categorias" (em Lançamentos, Orçamentos ou Configurações) para criar ou excluir categorias e subcategorias.\n'
              '• Defina tetos por categoria inteira ou só por uma subcategoria crítica (ex: Delivery).\n'
              '• No início de cada mês, use "Copiar Mês Anterior" para replicar suas metas.',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: 'FOLHA CLT, 13º & FÉRIAS',
          title: 'Holerite completo automático',
          body:
              '• VR / VA: informe o benefício total e o % descontado em folha.\n'
              '• Convênio Médico: informe valor unitário por vida, nº de vidas (você + dependentes) e coparticipação.\n'
              '• Consignado CLT: parcelas ativas da aba Dívidas entram automaticamente na margem de 35% e no holerite.\n'
              '• Abas "13º Salário" e "Férias CLT": simule 1ª/2ª parcelas, venda de 10 dias (abono isento) e 1/3 constitucional.',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: 'INVESTIMENTOS CDI & DÍVIDAS',
          title: 'Caixinhas, Negativadas, Financiamentos e Consignado',
          body:
              '• Investimentos: alterne entre "% do CDI" (ex: 100%, 110%) ou "% ao Mês" (ex: 1,05%) e escolha contagem por "Dias Úteis (252/ano)" ou "Todos os Dias (365/ano)".\n'
              '• Dívidas Negativadas: cadastre valor original + oferta de acordo para medir o desconto real.\n'
              '• Financiamentos/Consignado: use o simulador de amortização extra e compare Avalanche (menor juro total) vs Bola de Neve.',
        ),
      ],
    );
  }

  Widget _buildChartsTab() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ManualBlock(
          tag: '1. FLUXO DE CAIXA + SALDO (6 MESES)',
          title: 'Você está sobrando ou queimando caixa?',
          body:
              '• Barras mostram Entradas vs Saídas; a linha ciano mostra o Saldo Líquido mensal.\n'
              '• Meta saudável: manter a taxa de poupança positiva (acima de 15% a 20% da renda).',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: '2. BURN RATE + PROJEÇÃO DE FECHAMENTO',
          title: 'Descubra ANTES do dia 30 se vai estourar o mês',
          body:
              '• A linha ciano é seu gasto acumulado até hoje.\n'
              '• A linha tracejada cinza é o ritmo ideal do orçamento.\n'
              '• A linha pontilhada âmbar/rosa projeta onde o mês vai fechar mantendo o ritmo atual dos gastos variáveis + contas já agendadas.',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: '3. RIGIDEZ (FIXO VS VARIÁVEL) & TOP DRENOS',
          title: 'Onde cortar primeiro sem sofrer',
          body:
              '• Se "Fixo/Parcelado" passa de 65% da renda, evite novos parcelamentos e foque em quitar parcelas.\n'
              '• O ranking "Maiores Drenos" mostra as subcategorias que mais levam seu dinheiro e quanto um corte de 20% economizaria no ano.',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: '4. DIA DA SEMANA, MEIO DE PAGAMENTO & ORÇADO X REAL',
          title: 'Gatilhos de comportamento',
          body:
              '• Barras Seg–Dom revelam se seus gastos explodem no fim de semana.\n'
              '• Crédito vs Pix mostra dependência de cartão (jogue o próximo mês no Comprometimento 12M).\n'
              '• Em Orçamentos, o gráfico Orçado vs Realizado aponta de cara quais categorias já passaram da linha.',
        ),
      ],
    );
  }

  Widget _buildSecurityTab() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ManualBlock(
          tag: 'SUPABASE (MULTI-APARELHO)',
          title: 'Como funciona nos 3 aparelhos',
          body:
              '• Basta entrar com a mesma Project URL, Anon Key, seu e-mail e senha em Configurações no PC do trabalho, PC de casa e Celular.\n'
              '• Após criar sua conta, desligue "Allow new users to sign up" em Authentication → Sign In no painel do Supabase para impedir novos cadastros externos.',
        ),
        SizedBox(height: 10),
        _ManualBlock(
          tag: 'PRIVACIDADE NA VERCEL & PIN LOCAL',
          title: 'Camadas de proteção',
          body:
              '• Quem abre a URL da Vercel sem sua conta Supabase vê apenas o app sem seus dados reais (bloqueados por RLS).\n'
              '• Ative o "PIN de Acesso" em Configurações para bloquear o app com 1 clique no cadeado do topo ao sair da mesa.\n'
              '• Para senha antes de carregar a página (grátis): use domínio próprio via Cloudflare Zero Trust Access.',
        ),
      ],
    );
  }
}

class _ManualBlock extends StatelessWidget {
  final String tag;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _ManualBlock({
    required this.tag,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return AxisCard(
      backgroundColor: AxisColors.surface2,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tag,
            style: const TextStyle(
              color: AxisColors.sky,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: AxisColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              color: AxisColors.textSecondary,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 10),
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
