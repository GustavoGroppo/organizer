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
      ('Subir Banco (CSV)', LucideIcons.upload),
      ('Como Preencher', LucideIcons.layers),
      ('Ler Gráficos', LucideIcons.barChart3),
      ('Nuvem & Segurança', LucideIcons.shieldCheck),
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 690),
      child: Padding(
        padding: const EdgeInsets.all(AxisSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                    LucideIcons.bookOpen,
                    size: 17,
                    color: AxisColors.accent,
                  ),
                ),
                const SizedBox(width: AxisSpace.md),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manual Rápido — Áxis Finance',
                        style: TextStyle(
                          color: AxisColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Guia objetivo para limpar base, importar banco (CSV), preencher e analisar indicadores',
                        style: TextStyle(
                          color: AxisColors.textMuted,
                          fontSize: 11.5,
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
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(tabs.length, (i) {
                  final selected = _section == i;
                  return Padding(
                    padding: const EdgeInsets.only(right: AxisSpace.sm),
                    child: ChoiceChip(
                      selected: selected,
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tabs[i].$2,
                            size: 13,
                            color: selected
                                ? AxisColors.accent
                                : AxisColors.textSecondary,
                          ),
                          const SizedBox(width: AxisSpace.xs),
                          Text(tabs[i].$1),
                        ],
                      ),
                      onSelected: (_) => setState(() => _section = i),
                    ),
                  );
                }),
              ),
            ),
            const Divider(height: AxisSpace.xl, color: AxisColors.border),
            Flexible(
              child: SingleChildScrollView(
                child: switch (_section) {
                  0 => _buildStartTab(context),
                  1 => _buildBankCsvTab(),
                  2 => _buildFillTab(),
                  3 => _buildChartsTab(),
                  _ => _buildSecurityTab(),
                },
              ),
            ),
          ],
        ),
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
              '• Se você já sincronizou com o Supabase, use Configurações → "Limpar Todos os Dados (Local + Nuvem)" ou o botão "Limpar Exemplo" no topo do Início.\n'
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
        const SizedBox(height: AxisSpace.md),
        const _ManualBlock(
          tag: 'PASSO 2 — BASE DO MÊS (5 MIN)',
          title: 'Ordem ideal de preenchimento',
          body:
              '1. Folha CLT: preencha salário bruto, VR (% de desconto), convênio médico (unitário × vidas + coparticipação) e odonto.\n'
              '2. Clique em "Lançar Salário Líquido e VR no Mês".\n'
              '3. Dívidas & Investimentos: cadastre saldos em caixinhas (% CDI ou % mês) e dívidas/consignado.\n'
              '4. Extrato do Banco (CSV) + Orçamentos: importe seu extrato/fatura e defina tetos por categoria.',
        ),
      ],
    );
  }

  Widget _buildBankCsvTab() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ManualBlock(
          tag: '1. EXPORTAR DO BANCO',
          title: 'Como baixar o arquivo CSV do seu banco ou cartão',
          body:
              '• Nubank (Conta ou Fatura): acesse o app ou site → Extrato/Fatura → ícone de exportar → escolha formato CSV.\n'
              '• Banco Inter / C6 / Itaú / Bradesco / Santander / Mercado Pago: entre na área de Extrato ou Fatura do Cartão → Exportar/Baixar → selecione CSV (.csv).\n'
              '• Se o banco só gerar .xlsx ou .ofx: abra no Excel / Google Planilhas e use "Salvar Como → CSV".',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: '2. IMPORTAR NO ÁXIS FINANCE',
          title: 'Subindo e conferindo as colunas em 3 cliques',
          body:
              '1. Clique em "Subir CSV" no menu esquerdo (PC) ou em "Lançamentos → CSV" (Celular).\n'
              '2. Selecione o arquivo .csv baixado.\n'
              '3. Confira se Data, Descrição e Valor foram identificados corretamente (o app detecta formatos brasileiros como 02/12/2026 e R\$ 1.234,56 automaticamente).',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: '3. REGRA DE EXTRATO VS FATURA DE CARTÃO',
          title: 'Atenção a estas duas caixinhas na importação',
          body:
              '• Extrato de Conta Corrente: deixe marcada "Valores negativos são despesas".\n'
              '• Fatura de Cartão de Crédito (onde todas as compras vêm positivas): marque "Tratar tudo como despesa" e selecione Meio de Pagamento = Crédito.\n'
              '• Duplicatas bloqueadas: você pode subir o arquivo do mês de novo sem duplicar o que já foi lançado.',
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
              '• Escolha Despesa/Receita, Categoria + Subcategoria e Meio de Pagamento.\n'
              '• Parceladas: informe o valor da PARCELA, quantidade (ex: 12x) e 1º vencimento para alimentar o Comprometimento 12M.\n'
              '• Fixas mensais (aluguel, internet, streaming): marque "Recorrente".',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: 'ORÇAMENTOS & CATEGORIAS',
          title: 'Tetos mensais e 50 / 30 / 20',
          body:
              '• Botão "Categorias": crie ou apague categorias e subcategorias livremente.\n'
              '• Defina tetos por categoria ou subcategoria crítica e use "Copiar Mês Anterior" todo mês.',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: 'FOLHA CLT, 13º & FÉRIAS',
          title: 'Holerite completo automático',
          body:
              '• VR em %, Convênio Médico (unitário × vidas + coparticipação) e Odonto (unitário × vidas).\n'
              '• Consignado CLT ativo entra direto na margem e no holerite.\n'
              '• Abas "13º Salário" e "Férias CLT": simulação completa com 1ª/2ª parcelas, abono de 10 dias isento e 1/3.',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: 'INVESTIMENTOS CDI & DÍVIDAS',
          title: 'Caixinhas, Negativadas, Financiamentos e Consignado',
          body:
              '• Caixinhas: escolha "% do CDI" ou "% ao Mês" e contagem em "Dias Úteis (252/ano)" ou "Todos os Dias (365/ano)".\n'
              '• Dívidas: compare quitação Avalanche vs Bola de Neve e simule amortização extra.',
        ),
      ],
    );
  }

  Widget _buildChartsTab() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ManualBlock(
          tag: 'CORES DO PAINEL',
          title: 'Leitura visual direta',
          body:
              '• Azul (destaque): seleção ativa, foco de entrada e principal referência da tela.\n'
              '• Verde: resultado positivo (sobra, poupança, meta dentro do teto, economia potencial).\n'
              '• Vermelho: alerta ou resultado ruim (prejuízo no mês, estouro de orçamento, dívida).',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: 'INDICADORES PRINCIPAIS',
          title: 'Como usar os gráficos para cortar gastos',
          body:
              '• Índice de Saúde (0–100): combina Poupança, Uso do Orçamento, Rigidez Fixa e Meses de Reserva.\n'
              '• Termômetro Diário: se a tendência virar vermelha, você estourará o teto antes do dia 30.\n'
              '• Rigidez & Maiores Drenos: aponta onde cortar 20% com maior economia anual.',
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
          title: 'Como sincronizar PC do trabalho, casa e celular',
          body:
              '• Entre com a mesma Project URL, Anon Key, seu e-mail e senha em Configurações nos 3 aparelhos.\n'
              '• Depois de criar sua conta, desative "Allow new users to sign up" em Authentication → Sign In no painel do Supabase.',
        ),
        SizedBox(height: AxisSpace.md),
        _ManualBlock(
          tag: 'PIN LOCAL & VERCEL',
          title: 'Privacidade no navegador e PC compartilhado',
          body:
              '• Ative o "PIN de Acesso" em Configurações e use o cadeado no topo para travar a tela ao sair.\n'
              '• Seus dados ficam protegidos por login + RLS no Supabase (quem abre a URL sem senha não vê suas finanças).',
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
      borderColor: AxisColors.borderStrong,
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tag,
            style: AxisTheme.capsLabel(color: AxisColors.accent, size: 10.5),
          ),
          const SizedBox(height: AxisSpace.xs),
          Text(
            title,
            style: const TextStyle(
              color: AxisColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AxisSpace.sm),
          Text(
            body,
            style: const TextStyle(
              color: AxisColors.textSecondary,
              fontSize: 12.5,
              height: 1.5,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AxisSpace.md),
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
