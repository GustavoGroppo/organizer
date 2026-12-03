import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:uuid/uuid.dart';
import '../../core/finance/debt_calculator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/finance_models.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';

class DebtsScreen extends StatefulWidget {
  final FinanceController controller;

  const DebtsScreen({super.key, required this.controller});

  @override
  State<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends State<DebtsScreen>
    with SingleTickerProviderStateMixin {
  static const _uuid = Uuid();
  late TabController _tabController;
  final _extraPayoffCtrl = TextEditingController(text: '300,00');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _extraPayoffCtrl.dispose();
    super.dispose();
  }

  Future<void> _openDebtForm(DebtKind kind, {DebtModel? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final creditorCtrl = TextEditingController(text: existing?.creditor ?? '');
    final origCtrl = TextEditingController(
        text: existing != null
            ? existing.originalAmount.toStringAsFixed(2).replaceAll('.', ',')
            : '');
    final balCtrl = TextEditingController(
        text: existing != null
            ? existing.currentBalance.toStringAsFixed(2).replaceAll('.', ',')
            : '');
    final offerCtrl = TextEditingController(
        text: existing?.settlementOffer != null
            ? existing!.settlementOffer!.toStringAsFixed(2).replaceAll('.', ',')
            : '');
    final rateCtrl = TextEditingController(
        text: existing != null
            ? existing.interestRateMonthly
                .toStringAsFixed(2)
                .replaceAll('.', ',')
            : (kind == DebtKind.consignado
                ? '1,80'
                : kind == DebtKind.financing
                    ? '1,55'
                    : '0,00'));
    final totalInstCtrl =
        TextEditingController(text: '${existing?.totalInstallments ?? (kind == DebtKind.negativada ? 1 : 24)}');
    final paidInstCtrl =
        TextEditingController(text: '${existing?.paidInstallments ?? 0}');
    final instAmtCtrl = TextEditingController(
        text: existing != null
            ? existing.installmentAmount
                .toStringAsFixed(2)
                .replaceAll('.', ',')
            : '');
    final dueDayCtrl =
        TextEditingController(text: '${existing?.dueDay ?? 10}');
    final contractCtrl =
        TextEditingController(text: existing?.contractCode ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    var status = existing?.status ??
        (kind == DebtKind.negativada ? 'negotiating' : 'active');
    var system = existing?.amortizationSystem ??
        (kind == DebtKind.negativada ? 'fixed' : 'price');
    DateTime? defaultDate = existing?.defaultDate != null
        ? DateTime.tryParse(existing!.defaultDate!)
        : (kind == DebtKind.negativada
            ? DateTime.now().subtract(const Duration(days: 365))
            : null);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null
              ? switch (kind) {
                  DebtKind.negativada => 'Nova Dívida Negativada',
                  DebtKind.financing => 'Novo Financiamento',
                  DebtKind.consignado => 'Novo Consignado CLT',
                }
              : 'Editar ${existing.title}'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: switch (kind) {
                        DebtKind.negativada => 'Descrição (ex: Cartão Banco X)',
                        DebtKind.financing => 'Bem Financiado (ex: Carro / Imóvel)',
                        DebtKind.consignado => 'Empréstimo Consignado CLT',
                      },
                    ),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: creditorCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Banco / Credor'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          isExpanded: true,
                          decoration:
                              const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(
                                value: 'active', child: Text('Ativa')),
                            DropdownMenuItem(
                              value: 'negotiating',
                              child: Text('Negativada / Em negociação'),
                            ),
                            DropdownMenuItem(
                              value: 'agreement',
                              child: Text('Acordo Parcelado'),
                            ),
                            DropdownMenuItem(
                                value: 'paid_off', child: Text('Quitada')),
                          ],
                          onChanged: (v) =>
                              setLocal(() => status = v ?? 'active'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: origCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Valor Original (R\$)'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: TextField(
                          controller: balCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Saldo Devedor Atual (R\$)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  if (kind == DebtKind.negativada) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: offerCtrl,
                            style: AxisTheme.mono(size: 13),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Valor Proposta Acordo (R\$)'),
                          ),
                        ),
                        const SizedBox(width: AxisSpace.md),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: defaultDate ?? DateTime.now(),
                                firstDate: DateTime(2015),
                                lastDate: DateTime.now(),
                                locale: const Locale('pt', 'BR'),
                              );
                              if (picked != null) {
                                setLocal(() => defaultDate = picked);
                              }
                            },
                            icon: const Icon(LucideIcons.calendar, size: 15),
                            label: Text(
                              defaultDate == null
                                  ? 'Data negativação'
                                  : 'Negat.: ${AxisFormat.dateShort(defaultDate!)}',
                              style: AxisTheme.mono(
                                size: 12,
                                color: AxisColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AxisSpace.md),
                  ],
                  if (kind == DebtKind.financing) ...[
                    DropdownButtonFormField<String>(
                      initialValue: system,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Sistema de Amortização'),
                      items: const [
                        DropdownMenuItem(
                          value: 'price',
                          child: Text('Tabela PRICE (Parcela Fixa)'),
                        ),
                        DropdownMenuItem(
                          value: 'sac',
                          child: Text('Tabela SAC (Parcela Decrescente)'),
                        ),
                      ],
                      onChanged: (v) => setLocal(() => system = v ?? 'price'),
                    ),
                    const SizedBox(height: AxisSpace.md),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: rateCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'Juros (% a.m.)'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: TextField(
                          controller: instAmtCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Valor Parcela (R\$)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: totalInstCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Total Parcelas'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: TextField(
                          controller: paidInstCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Parcelas Pagas'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: TextField(
                          controller: dueDayCtrl,
                          style: AxisTheme.mono(size: 13),
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Dia Venc.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.md),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: contractCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Nº Contrato (opcional)'),
                        ),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      Expanded(
                        child: TextField(
                          controller: notesCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Observações'),
                        ),
                      ),
                    ],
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
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final model = DebtModel(
        id: existing?.id ?? _uuid.v4(),
        kind: kind,
        title: titleCtrl.text.trim(),
        creditor: creditorCtrl.text.trim(),
        originalAmount: AxisFormat.parseMoney(origCtrl.text) ?? 0,
        currentBalance: AxisFormat.parseMoney(balCtrl.text) ?? 0,
        settlementOffer: offerCtrl.text.trim().isEmpty
            ? null
            : AxisFormat.parseMoney(offerCtrl.text),
        interestRateMonthly: AxisFormat.parseMoney(rateCtrl.text) ?? 0,
        amortizationSystem: system,
        totalInstallments:
            (int.tryParse(totalInstCtrl.text.trim()) ?? 1).clamp(1, 420),
        paidInstallments:
            (int.tryParse(paidInstCtrl.text.trim()) ?? 0).clamp(0, 420),
        installmentAmount: AxisFormat.parseMoney(instAmtCtrl.text) ?? 0,
        dueDay: (int.tryParse(dueDayCtrl.text.trim()) ?? 10).clamp(1, 31),
        startDate: existing?.startDate ?? AxisFormat.isoDate(DateTime.now()),
        defaultDate:
            defaultDate != null ? AxisFormat.isoDate(defaultDate!) : null,
        status: status,
        contractCode: contractCtrl.text.trim(),
        notes: notesCtrl.text.trim(),
        updatedAt: nowIso,
      );
      await widget.controller.saveDebt(model);
    }
  }

  Future<void> _openAmortizationSimulator(DebtModel fin) async {
    final extraCtrl = TextEditingController(text: '2000,00');
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final extra = AxisFormat.parseMoney(extraCtrl.text) ?? 0;
          final sim = DebtCalculator.simulateExtraAmortization(
            currentBalance: fin.currentBalance,
            monthlyInterestPercent: fin.interestRateMonthly,
            remainingInstallments: fin.remainingInstallments,
            currentInstallment: fin.installmentAmount,
            extraPayment: extra,
            system: fin.amortizationSystem,
          );
          return AlertDialog(
            title: Text('Simular Amortização — ${fin.title}'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: extraCtrl,
                    style: AxisTheme.mono(size: 13),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Quanto deseja amortizar hoje? (R\$)'),
                    onChanged: (_) => setLocal(() {}),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  AxisCard(
                    backgroundColor: AxisColors.surface2,
                    padding: const EdgeInsets.all(AxisSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Novo saldo devedor: ${AxisFormat.brl(sim.newBalance)}',
                          style: AxisTheme.mono(
                            size: 13.5,
                            weight: FontWeight.w600,
                            color: AxisColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AxisSpace.xs),
                        Text(
                          'Prazo reduz de ${sim.remainingMonthsOriginal} para ${sim.remainingMonthsAfterExtra} meses '
                          '(${sim.monthsSaved} meses eliminados!)',
                          style: AxisTheme.mono(
                            size: 12.5,
                            color: AxisColors.accent,
                          ),
                        ),
                        const SizedBox(height: AxisSpace.xs),
                        Text(
                          'Economia estimada em juros: ${AxisFormat.brl(sim.interestSaved)}',
                          style: AxisTheme.mono(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: AxisColors.emerald,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Fechar'),
              ),
              ElevatedButton(
                onPressed: extra <= 0
                    ? null
                    : () async {
                        final newBal =
                            math.max(0.0, fin.currentBalance - extra);
                        await widget.controller.saveDebt(fin.copyWith(
                          currentBalance: newBal,
                          status: newBal <= 0 ? 'paid_off' : fin.status,
                        ));
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                child: const Text('Aplicar Amortização'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openPortabilitySimulator(DebtModel cons) async {
    final newRateCtrl = TextEditingController(text: '1,35');
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final newRate = AxisFormat.parseMoney(newRateCtrl.text) ?? 1.35;
          final sim = DebtCalculator.simulatePortability(
            currentBalance: cons.currentBalance,
            currentInstallment: cons.installmentAmount,
            remainingInstallments: cons.remainingInstallments,
            newMonthlyRatePercent: newRate,
          );
          return AlertDialog(
            title: Text('Simular Portabilidade — ${cons.title}'),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: newRateCtrl,
                    style: AxisTheme.mono(size: 13),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Nova taxa proposta (% a.m.)',
                    ),
                    onChanged: (_) => setLocal(() {}),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  AxisCard(
                    backgroundColor: AxisColors.surface2,
                    padding: const EdgeInsets.all(AxisSpace.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Parcela atual: ${AxisFormat.brl(cons.installmentAmount)} (${cons.interestRateMonthly.toStringAsFixed(2)}% a.m.)',
                          style: AxisTheme.mono(
                            size: 12,
                            color: AxisColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AxisSpace.xs),
                        Text(
                          'Nova parcela estimada: ${AxisFormat.brl(sim.newInstallment)}',
                          style: AxisTheme.mono(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: AxisColors.accent,
                          ),
                        ),
                        const SizedBox(height: AxisSpace.sm),
                        Text(
                          sim.monthlySavings > 0
                              ? 'Economia de ${AxisFormat.brl(sim.monthlySavings)}/mês (${AxisFormat.brl(sim.totalSavings)} no total!)'
                              : 'A taxa informada não gera economia sobre o contrato atual.',
                          style: AxisTheme.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: sim.monthlySavings > 0
                                ? AxisColors.emerald
                                : AxisColors.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Fechar'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 880;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            isWide ? AxisSpace.xl : AxisSpace.lg,
            AxisSpace.lg,
            isWide ? AxisSpace.xl : AxisSpace.lg,
            AxisSpace.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ResponsiveKpiGrid(
                desktopColumns: 4,
                tabletColumns: 2,
                mobileColumns: 1,
                spacing: AxisSpace.md,
                children: [
                  AxisKpiTile(
                    label: 'Total Dívidas Ativas',
                    value: AxisFormat.brl(c.totalAllActiveDebts),
                    emphasizeValue: true,
                  ),
                  AxisKpiTile(
                    label: 'Negativadas (Acordo)',
                    value: AxisFormat.brl(c.totalDebtNegativadaOffer),
                    subtitle: 'Face: ${AxisFormat.brl(c.totalDebtNegativadaFace)}',
                  ),
                  AxisKpiTile(
                    label: 'Financiamentos',
                    value: AxisFormat.brl(c.totalDebtFinancing),
                    subtitle:
                        '${c.debtsByKind(DebtKind.financing).length} contratos',
                  ),
                  AxisKpiTile(
                    label: 'Consignado CLT',
                    value: AxisFormat.brl(c.totalDebtConsignado),
                    subtitle:
                        'Folha: ${AxisFormat.brl(c.activeConsignadoMonthlyTotal)}/mês',
                  ),
                ],
              ),
              const SizedBox(height: AxisSpace.md),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: AxisColors.border,
                indicatorColor: AxisColors.accent,
                labelColor: AxisColors.textPrimary,
                unselectedLabelColor: AxisColors.textMuted,
                tabs: [
                  Tab(
                      text:
                          'Negativadas (${c.debtsByKind(DebtKind.negativada).length})'),
                  Tab(
                      text:
                          'Financiamentos (${c.debtsByKind(DebtKind.financing).length})'),
                  Tab(
                      text:
                          'Consignado CLT (${c.debtsByKind(DebtKind.consignado).length})'),
                  const Tab(text: 'Estratégia Quitação'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildNegativadasTab(c, isWide),
              _buildFinancingTab(c, isWide),
              _buildConsignadoTab(c, isWide),
              _buildStrategyTab(c, isWide),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNegativadasTab(FinanceController c, bool isWide) {
    final list = c.debtsByKind(DebtKind.negativada);
    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisSectionHeader(
          title: 'Dívidas Negativadas (Serasa / SPC / Protesto)',
          subtitle:
              'Acompanhe o valor real vs oferta de acordo, prescrição de 5 anos e acordos parcelados',
          trailing: ElevatedButton.icon(
            onPressed: () => _openDebtForm(DebtKind.negativada),
            icon: const Icon(LucideIcons.plus, size: 15),
            label: const Text('Adicionar Negativada'),
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        if (list.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.checkCircle2,
            title: 'Nenhuma dívida negativada registrada',
            message:
                'Cadastre pendências em órgãos de proteção ao crédito para monitorar descontos de feirão e acordos.',
            actionLabel: 'Cadastrar Negativada',
            onAction: () => _openDebtForm(DebtKind.negativada),
          )
        else
          AxisCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.lg,
                    vertical: AxisSpace.md,
                  ),
                  child: Row(
                    children: [
                      Text('PENDÊNCIAS & ACORDOS',
                          style: AxisTheme.capsLabel()),
                      const Spacer(),
                      Text(
                        '${list.length} registros',
                        style: AxisTheme.mono(
                          size: 11.5,
                          color: AxisColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AxisColors.border),
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _buildNegativadaRow(c, list[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildNegativadaRow(FinanceController c, DebtModel d) {
    final presc = d.prescriptionDate;
    final statusColor = switch (d.status) {
      'paid_off' => AxisColors.emerald,
      'agreement' => AxisColors.accent,
      _ => AxisColors.rose,
    };
    final statusLabel = switch (d.status) {
      'paid_off' => 'Quitada',
      'agreement' => 'Acordo Parcelado',
      'negotiating' => 'Em Negociação',
      _ => 'Negativada',
    };

    return Padding(
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.title,
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: AxisSpace.xs),
                    Text(
                      '${d.creditor}${presc != null ? " • Prescreve em ${AxisFormat.dateShort(presc)}" : ""}',
                      style: AxisTheme.mono(
                        size: 11.5,
                        color: AxisColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AxisSpace.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AxisFormat.brl(d.currentBalance),
                    style: AxisTheme.mono(
                      size: 14.5,
                      weight: FontWeight.w600,
                      color: AxisColors.textPrimary,
                    ),
                  ),
                  if (d.settlementOffer != null)
                    Text(
                      'Acordo: ${AxisFormat.brl(d.settlementOffer!)}',
                      style: AxisTheme.mono(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AxisColors.emerald,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.sm),
          Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.xs,
            children: [
              AxisStatusPill(label: statusLabel, color: statusColor),
              if (d.discountPercent > 0)
                AxisStatusPill(
                  label:
                      '${d.discountPercent.toStringAsFixed(0)}% desconto no acordo',
                  color: AxisColors.emerald,
                ),
            ],
          ),
          if (d.status == 'agreement' && d.totalInstallments > 1) ...[
            const SizedBox(height: AxisSpace.sm),
            Text(
              'Acordo: ${d.paidInstallments}/${d.totalInstallments} parcelas de ${AxisFormat.brl(d.installmentAmount)} (dia ${d.dueDay})',
              style: AxisTheme.mono(
                size: 12,
                color: AxisColors.textSecondary,
              ),
            ),
          ],
          if (d.notes.isNotEmpty) ...[
            const SizedBox(height: AxisSpace.xs),
            Text(
              d.notes,
              style: const TextStyle(
                color: AxisColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: AxisSpace.md),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AxisSpace.sm,
              runSpacing: AxisSpace.xs,
              children: [
                if (d.isActive && d.status == 'agreement')
                  OutlinedButton.icon(
                    onPressed: () => c.registerDebtInstallmentPaid(d),
                    icon: const Icon(LucideIcons.checkCircle2, size: 14),
                    label: const Text('Pagar Parcela Acordo'),
                  ),
                if (d.isActive && d.status != 'agreement')
                  OutlinedButton.icon(
                    onPressed: () => c.saveDebt(
                      d.copyWith(currentBalance: 0, status: 'paid_off'),
                    ),
                    icon: const Icon(LucideIcons.check, size: 14),
                    label: const Text('Marcar Quitada'),
                  ),
                IconButton(
                  onPressed: () =>
                      _openDebtForm(DebtKind.negativada, existing: d),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  icon: const Icon(LucideIcons.pencil, size: 15),
                ),
                IconButton(
                  onPressed: () => c.deleteDebt(d.id),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    LucideIcons.trash2,
                    size: 15,
                    color: AxisColors.rose,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancingTab(FinanceController c, bool isWide) {
    final list = c.debtsByKind(DebtKind.financing);
    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisSectionHeader(
          title: 'Financiamentos (SAC & PRICE)',
          subtitle:
              'Controle parcelas pagas, saldo devedor e simule amortizações antecipadas',
          trailing: ElevatedButton.icon(
            onPressed: () => _openDebtForm(DebtKind.financing),
            icon: const Icon(LucideIcons.plus, size: 15),
            label: const Text('Novo Financiamento'),
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        if (list.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.landmark,
            title: 'Nenhum financiamento cadastrado',
            message: 'Adicione financiamentos de veículo, imóvel ou bens.',
            actionLabel: 'Adicionar Financiamento',
            onAction: () => _openDebtForm(DebtKind.financing),
          )
        else
          AxisCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.lg,
                    vertical: AxisSpace.md,
                  ),
                  child: Row(
                    children: [
                      Text('CONTRATOS ATIVOS', style: AxisTheme.capsLabel()),
                      const Spacer(),
                      Text(
                        '${list.length} contratos',
                        style: AxisTheme.mono(
                          size: 11.5,
                          color: AxisColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AxisColors.border),
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _buildFinancingRow(c, list[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildFinancingRow(FinanceController c, DebtModel d) {
    final pct = d.totalInstallments > 0
        ? (d.paidInstallments / d.totalInstallments).clamp(0.0, 1.0)
        : 0.0;
    return Padding(
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AxisSpace.sm,
                      runSpacing: AxisSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          d.title,
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        AxisStatusPill(
                          label: d.amortizationSystem.toUpperCase(),
                          color: AxisColors.slate,
                        ),
                        AxisStatusPill(
                          label:
                              '${d.interestRateMonthly.toStringAsFixed(2)}% a.m.',
                          color: AxisColors.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: AxisSpace.xs),
                    Text(
                      '${d.creditor} • Vence dia ${d.dueDay} • Parcela ${AxisFormat.brl(d.installmentAmount)}',
                      style: AxisTheme.mono(
                        size: 11.5,
                        color: AxisColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AxisSpace.md),
              Text(
                AxisFormat.brl(d.currentBalance),
                style: AxisTheme.mono(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: AxisColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${d.paidInstallments}/${d.totalInstallments} parcelas pagas (${d.remainingInstallments} restantes)',
                style: AxisTheme.mono(
                  size: 11.5,
                  color: AxisColors.textSecondary,
                ),
              ),
              Text(
                '${(pct * 100).toStringAsFixed(0)}%',
                style: AxisTheme.mono(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: AxisColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AxisRadius.sm),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 4,
              backgroundColor: AxisColors.surface2,
              valueColor: const AlwaysStoppedAnimation(AxisColors.accent),
            ),
          ),
          const SizedBox(height: AxisSpace.md),
          Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.sm,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openAmortizationSimulator(d),
                icon: const Icon(LucideIcons.calculator, size: 14),
                label: const Text('Simular Amortização'),
              ),
              if (d.isActive)
                ElevatedButton.icon(
                  onPressed: () => c.registerDebtInstallmentPaid(d),
                  icon: const Icon(LucideIcons.checkCircle2, size: 14),
                  label: const Text('Pagar Parcela'),
                ),
              IconButton(
                onPressed: () =>
                    _openDebtForm(DebtKind.financing, existing: d),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(LucideIcons.pencil, size: 15),
              ),
              IconButton(
                onPressed: () => c.deleteDebt(d.id),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 15,
                  color: AxisColors.rose,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConsignadoTab(FinanceController c, bool isWide) {
    final list = c.debtsByKind(DebtKind.consignado);
    final clt = c.cltResult;
    final maxMargin = clt?.consignadoMaxMargin ?? 0;
    final usedMargin = c.activeConsignadoMonthlyTotal;
    final availMargin = math.max(0.0, maxMargin - usedMargin);

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        AxisSectionHeader(
          title: 'Empréstimos Consignados CLT (e-Consignado)',
          subtitle:
              'Integrado automaticamente ao seu holerite CLT e margem consignável de 35%',
          trailing: ElevatedButton.icon(
            onPressed: () => _openDebtForm(DebtKind.consignado),
            icon: const Icon(LucideIcons.plus, size: 15),
            label: const Text('Novo Consignado CLT'),
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        AxisCard(
          backgroundColor: AxisColors.surface2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AxisSpace.sm,
                runSpacing: AxisSpace.xs,
                children: [
                  Text(
                    'MARGEM CONSIGNÁVEL CLT (35%)',
                    style: AxisTheme.capsLabel(),
                  ),
                  Text(
                    maxMargin > 0
                        ? 'Livre: ${AxisFormat.brl(availMargin)}'
                        : 'Configure seu salário na aba CLT',
                    style: AxisTheme.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: maxMargin > 0
                          ? AxisColors.emerald
                          : AxisColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AxisSpace.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AxisRadius.sm),
                child: LinearProgressIndicator(
                  value: maxMargin > 0
                      ? (usedMargin / maxMargin).clamp(0.0, 1.0)
                      : 0.0,
                  minHeight: 4,
                  backgroundColor: AxisColors.bgCanvas,
                  valueColor: AlwaysStoppedAnimation(
                    (maxMargin > 0 && usedMargin / maxMargin > 0.85)
                        ? AxisColors.rose
                        : AxisColors.accent,
                  ),
                ),
              ),
              const SizedBox(height: AxisSpace.sm),
              Text(
                'Comprometido em folha: ${AxisFormat.brl(usedMargin)}/mês de ${AxisFormat.brl(maxMargin)}',
                style: AxisTheme.mono(
                  size: 11.5,
                  color: AxisColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        if (list.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.fileText,
            title: 'Nenhum empréstimo consignado CLT',
            message:
                'Cadastre seus contratos de consignado CLT para descontar automaticamente do salário líquido.',
            actionLabel: 'Adicionar Consignado',
            onAction: () => _openDebtForm(DebtKind.consignado),
          )
        else
          AxisCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AxisSpace.lg,
                    vertical: AxisSpace.md,
                  ),
                  child: Row(
                    children: [
                      Text('CONTRATOS CONSIGNADOS',
                          style: AxisTheme.capsLabel()),
                      const Spacer(),
                      Text(
                        '${list.length} contratos',
                        style: AxisTheme.mono(
                          size: 11.5,
                          color: AxisColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AxisColors.border),
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AxisColors.border),
                  _buildConsignadoRow(c, list[i]),
                ],
              ],
            ),
          ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _buildConsignadoRow(FinanceController c, DebtModel d) {
    final pct = d.totalInstallments > 0
        ? (d.paidInstallments / d.totalInstallments).clamp(0.0, 1.0)
        : 0.0;
    return Padding(
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AxisSpace.sm,
                      runSpacing: AxisSpace.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          d.title,
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        AxisStatusPill(
                          label:
                              '${d.interestRateMonthly.toStringAsFixed(2)}% a.m.',
                          color: AxisColors.slate,
                        ),
                      ],
                    ),
                    const SizedBox(height: AxisSpace.xs),
                    Text(
                      '${d.creditor} • Desconto em folha: ${AxisFormat.brl(d.installmentAmount)}/mês',
                      style: AxisTheme.mono(
                        size: 11.5,
                        color: AxisColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AxisSpace.md),
              Text(
                AxisFormat.brl(d.currentBalance),
                style: AxisTheme.mono(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: AxisColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AxisSpace.md),
          Text(
            '${d.paidInstallments}/${d.totalInstallments} parcelas descontadas (${d.remainingInstallments} restantes)',
            style: AxisTheme.mono(
              size: 11.5,
              color: AxisColors.textSecondary,
            ),
          ),
          const SizedBox(height: AxisSpace.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AxisRadius.sm),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 4,
              backgroundColor: AxisColors.surface2,
              valueColor: const AlwaysStoppedAnimation(AxisColors.accent),
            ),
          ),
          const SizedBox(height: AxisSpace.md),
          Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.sm,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openPortabilitySimulator(d),
                icon: const Icon(LucideIcons.percent, size: 14),
                label: const Text('Simular Portabilidade'),
              ),
              if (d.isActive)
                ElevatedButton.icon(
                  onPressed: () => c.registerDebtInstallmentPaid(
                    d,
                    alsoLogExpense: false,
                  ),
                  icon: const Icon(LucideIcons.checkCircle2, size: 14),
                  label: const Text('Baixar Parcela do Mês'),
                ),
              IconButton(
                onPressed: () =>
                    _openDebtForm(DebtKind.consignado, existing: d),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(LucideIcons.pencil, size: 15),
              ),
              IconButton(
                onPressed: () => c.deleteDebt(d.id),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: const Icon(
                  LucideIcons.trash2,
                  size: 15,
                  color: AxisColors.rose,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStrategyTab(FinanceController c, bool isWide) {
    final active = c.debts
        .where((d) => d.isActive)
        .map((d) => (
              id: d.id,
              title: d.title,
              balance: d.settlementOffer ?? d.currentBalance,
              rateMonthly: d.interestRateMonthly,
              minPayment: d.installmentAmount > 0 ? d.installmentAmount : 100.0,
            ))
        .toList();

    final extra = AxisFormat.parseMoney(_extraPayoffCtrl.text) ?? 300.0;
    final avalanche = DebtCalculator.simulatePayoffStrategy(
      debts: active,
      extraMonthlyBudget: extra,
      avalanche: true,
    );
    final snowball = DebtCalculator.simulatePayoffStrategy(
      debts: active,
      extraMonthlyBudget: extra,
      avalanche: false,
    );

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        const AxisSectionHeader(
          title: 'Estrategista de Quitação (Avalanche vs Bola de Neve)',
          subtitle:
              'Descubra a ordem ideal para eliminar todas as suas dívidas pagando menos juros',
        ),
        const SizedBox(height: AxisSpace.md),
        AxisCard(
          child: TextField(
            controller: _extraPayoffCtrl,
            style: AxisTheme.mono(size: 13),
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Valor extra mensal direcionado (R\$)',
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        if (active.isEmpty)
          const AxisCard(
            child: Text(
              'Você não possui dívidas ativas cadastradas no momento.',
              style: TextStyle(color: AxisColors.emerald),
            ),
          )
        else ...[
          if (isWide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _strategyCard(
                    'Método Avalanche (Menor Custo)',
                    'Prioriza a dívida com maior taxa de juros mensal.',
                    avalanche,
                    AxisColors.emerald,
                  ),
                ),
                const SizedBox(width: AxisSpace.lg),
                Expanded(
                  child: _strategyCard(
                    'Método Bola de Neve (Vitória Rápida)',
                    'Prioriza a dívida de menor saldo para ganhar fôlego rápido.',
                    snowball,
                    AxisColors.accent,
                  ),
                ),
              ],
            )
          else ...[
            _strategyCard(
              'Método Avalanche (Menor Custo)',
              'Prioriza a dívida com maior taxa de juros mensal.',
              avalanche,
              AxisColors.emerald,
            ),
            const SizedBox(height: AxisSpace.md),
            _strategyCard(
              'Método Bola de Neve (Vitória Rápida)',
              'Prioriza a dívida de menor saldo para ganhar fôlego rápido.',
              snowball,
              AxisColors.accent,
            ),
          ],
        ],
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }

  Widget _strategyCard(
    String title,
    String subtitle,
    DebtStrategyResult result,
    Color accent,
  ) {
    return AxisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accent,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AxisSpace.xs),
          Text(
            subtitle,
            style: const TextStyle(color: AxisColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: AxisSpace.md),
          Wrap(
            spacing: AxisSpace.sm,
            runSpacing: AxisSpace.xs,
            children: [
              AxisStatusPill(
                label: 'Prazo: ${result.totalMonths} meses',
                color: accent,
              ),
              AxisStatusPill(
                label:
                    'Juros totais: ${AxisFormat.brl(result.totalInterestPaid)}',
                color: AxisColors.amber,
              ),
            ],
          ),
          const Divider(height: AxisSpace.xl, color: AxisColors.border),
          Text('ORDEM DE ATAQUE', style: AxisTheme.capsLabel()),
          const SizedBox(height: AxisSpace.sm),
          for (var i = 0; i < result.order.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AxisColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AxisSpace.sm),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AxisRadius.sm),
                      border: Border.all(color: accent.withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AxisTheme.mono(
                        size: 11,
                        weight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: AxisSpace.sm),
                  Expanded(
                    child: Text(
                      result.order[i].title,
                      style: const TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '~${result.order[i].estimatedMonthsToClear}m',
                    style: AxisTheme.mono(
                      size: 12,
                      color: AxisColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
