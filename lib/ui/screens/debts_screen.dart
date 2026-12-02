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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: creditorCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Banco / Credor'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: status,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(value: 'active', child: Text('Ativa')),
                            DropdownMenuItem(
                                value: 'negotiating', child: Text('Negativada / Em negociação')),
                            DropdownMenuItem(
                                value: 'agreement', child: Text('Acordo Parcelado')),
                            DropdownMenuItem(
                                value: 'paid_off', child: Text('Quitada')),
                          ],
                          onChanged: (v) => setLocal(() => status = v ?? 'active'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: origCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Valor Original (R\$)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: balCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Saldo Devedor Atual (R\$)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (kind == DebtKind.negativada) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: offerCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Valor Proposta Acordo (R\$)'),
                          ),
                        ),
                        const SizedBox(width: 10),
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
                            label: Text(defaultDate == null
                                ? 'Data negativação'
                                : 'Negat.: ${AxisFormat.dateShort(defaultDate!)}'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (kind == DebtKind.financing) ...[
                    DropdownButtonFormField<String>(
                      value: system,
                      decoration: const InputDecoration(
                          labelText: 'Sistema de Amortização'),
                      items: const [
                        DropdownMenuItem(
                            value: 'price', child: Text('Tabela PRICE (Parcela Fixa)')),
                        DropdownMenuItem(
                            value: 'sac', child: Text('Tabela SAC (Parcela Decrescente)')),
                      ],
                      onChanged: (v) => setLocal(() => system = v ?? 'price'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: rateCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration:
                              const InputDecoration(labelText: 'Juros (% a.m.)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: instAmtCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Valor Parcela (R\$)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: totalInstCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Total Parcelas'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: paidInstCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Parcelas Pagas'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: dueDayCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Dia Venc.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: contractCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Nº Contrato (opcional)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: notesCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Observações'),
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
        startDate:
            existing?.startDate ?? AxisFormat.isoDate(DateTime.now()),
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
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Quanto deseja amortizar hoje? (R\$)'),
                    onChanged: (_) => setLocal(() {}),
                  ),
                  const SizedBox(height: 14),
                  AxisCard(
                    backgroundColor: AxisColors.surface2,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Novo saldo devedor: ${AxisFormat.brl(sim.newBalance)}',
                          style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Prazo reduz de ${sim.remainingMonthsOriginal} para ${sim.remainingMonthsAfterExtra} meses '
                          '(${sim.monthsSaved} meses eliminados!)',
                          style: const TextStyle(
                              color: AxisColors.sky, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Economia estimada em juros: ${AxisFormat.brl(sim.interestSaved)}',
                          style: const TextStyle(
                              color: AxisColors.emerald,
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5),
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
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Nova taxa proposta (% a.m.)',
                    ),
                    onChanged: (_) => setLocal(() {}),
                  ),
                  const SizedBox(height: 14),
                  AxisCard(
                    backgroundColor: AxisColors.surface2,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Parcela atual: ${AxisFormat.brl(cons.installmentAmount)} (${cons.interestRateMonthly.toStringAsFixed(2)}% a.m.)',
                          style: const TextStyle(
                              color: AxisColors.textSecondary, fontSize: 12.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Nova parcela estimada: ${AxisFormat.brl(sim.newInstallment)}',
                          style: const TextStyle(
                              color: AxisColors.sky,
                              fontWeight: FontWeight.w700,
                              fontSize: 14),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          sim.monthlySavings > 0
                              ? 'Economia de ${AxisFormat.brl(sim.monthlySavings)}/mês (${AxisFormat.brl(sim.totalSavings)} no total!)'
                              : 'A taxa informada não gera economia sobre o contrato atual.',
                          style: TextStyle(
                            color: sim.monthlySavings > 0
                                ? AxisColors.emerald
                                : AxisColors.amber,
                            fontWeight: FontWeight.w600,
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
          padding: EdgeInsets.fromLTRB(isWide ? 24 : 16, 16, isWide ? 24 : 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ResponsiveKpiGrid(
                desktopColumns: 4,
                tabletColumns: 2,
                mobileColumns: 2,
                spacing: 10,
                children: [
                  AxisKpiTile(
                    label: 'Total Dívidas Ativas',
                    value: AxisFormat.brl(c.totalAllActiveDebts),
                    icon: LucideIcons.shieldAlert,
                    accentColor: AxisColors.rose,
                  ),
                  AxisKpiTile(
                    label: 'Negativadas (Acordo)',
                    value: AxisFormat.brl(c.totalDebtNegativadaOffer),
                    subtitle:
                        'Face: ${AxisFormat.brl(c.totalDebtNegativadaFace)}',
                    icon: LucideIcons.scale,
                    accentColor: AxisColors.amber,
                  ),
                  AxisKpiTile(
                    label: 'Financiamentos',
                    value: AxisFormat.brl(c.totalDebtFinancing),
                    icon: LucideIcons.landmark,
                    accentColor: AxisColors.sky,
                  ),
                  AxisKpiTile(
                    label: 'Consignado CLT',
                    value: AxisFormat.brl(c.totalDebtConsignado),
                    subtitle:
                        'Folha: ${AxisFormat.brl(c.activeConsignadoMonthlyTotal)}/mês',
                    icon: LucideIcons.fileText,
                    accentColor: AxisColors.teal,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                dividerColor: Colors.transparent,
                indicatorColor: AxisColors.emerald,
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
      padding: EdgeInsets.all(isWide ? 24 : 16),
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
        const SizedBox(height: 14),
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
          ...list.map((d) {
            final presc = d.prescriptionDate;
            final statusColor = switch (d.status) {
              'paid_off' => AxisColors.emerald,
              'agreement' => AxisColors.sky,
              _ => AxisColors.rose,
            };
            final statusLabel = switch (d.status) {
              'paid_off' => 'Quitada',
              'agreement' => 'Acordo Parcelado',
              'negotiating' => 'Em Negociação',
              _ => 'Negativada',
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AxisCard(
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
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${d.creditor}${presc != null ? " • Prescreve em ${AxisFormat.dateShort(presc)}" : ""}',
                                style: const TextStyle(
                                    color: AxisColors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              AxisFormat.brl(d.currentBalance),
                              style: const TextStyle(
                                color: AxisColors.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (d.settlementOffer != null)
                              Text(
                                'Acordo: ${AxisFormat.brl(d.settlementOffer!)}',
                                style: const TextStyle(
                                  color: AxisColors.emerald,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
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
                      const SizedBox(height: 10),
                      Text(
                        'Acordo: ${d.paidInstallments}/${d.totalInstallments} parcelas de ${AxisFormat.brl(d.installmentAmount)} (dia ${d.dueDay})',
                        style: const TextStyle(
                            color: AxisColors.textSecondary, fontSize: 12.5),
                      ),
                    ],
                    if (d.notes.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(d.notes,
                          style: const TextStyle(
                              color: AxisColors.textMuted, fontSize: 12)),
                    ],
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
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
                            icon: const Icon(LucideIcons.pencil, size: 15),
                          ),
                          IconButton(
                            onPressed: () => c.deleteDebt(d.id),
                            icon: const Icon(LucideIcons.trash2,
                                size: 15, color: AxisColors.rose),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildFinancingTab(FinanceController c, bool isWide) {
    final list = c.debtsByKind(DebtKind.financing);
    return ListView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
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
        const SizedBox(height: 14),
        if (list.isEmpty)
          AxisEmptyState(
            icon: LucideIcons.landmark,
            title: 'Nenhum financiamento cadastrado',
            message: 'Adicione financiamentos de veículo, imóvel ou bens.',
            actionLabel: 'Adicionar Financiamento',
            onAction: () => _openDebtForm(DebtKind.financing),
          )
        else
          ...list.map((d) {
            final pct = d.totalInstallments > 0
                ? (d.paidInstallments / d.totalInstallments).clamp(0.0, 1.0)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AxisCard(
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
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    d.title,
                                    style: const TextStyle(
                                      color: AxisColors.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  AxisStatusPill(
                                    label: d.amortizationSystem.toUpperCase(),
                                    color: AxisColors.sky,
                                  ),
                                  AxisStatusPill(
                                    label:
                                        '${d.interestRateMonthly.toStringAsFixed(2)}% a.m.',
                                    color: AxisColors.amber,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${d.creditor} • Vence dia ${d.dueDay} • Parcela ${AxisFormat.brl(d.installmentAmount)}',
                                style: const TextStyle(
                                    color: AxisColors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AxisFormat.brl(d.currentBalance),
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${d.paidInstallments}/${d.totalInstallments} parcelas pagas (${d.remainingInstallments} restantes)',
                          style: const TextStyle(
                              color: AxisColors.textSecondary, fontSize: 12),
                        ),
                        Text(
                          '${(pct * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              color: AxisColors.sky,
                              fontWeight: FontWeight.w600,
                              fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: AxisColors.surface2,
                        valueColor: const AlwaysStoppedAnimation(AxisColors.sky),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
                          icon: const Icon(LucideIcons.pencil, size: 15),
                        ),
                        IconButton(
                          onPressed: () => c.deleteDebt(d.id),
                          icon: const Icon(LucideIcons.trash2,
                              size: 15, color: AxisColors.rose),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildConsignadoTab(FinanceController c, bool isWide) {
    final list = c.debtsByKind(DebtKind.consignado);
    final clt = c.cltResult;
    final maxMargin = clt?.consignadoMaxMargin ?? 0;
    final usedMargin = c.activeConsignadoMonthlyTotal;
    final availMargin = math.max(0.0, maxMargin - usedMargin);

    return ListView(
      padding: EdgeInsets.all(isWide ? 24 : 16),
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
        const SizedBox(height: 14),
        AxisCard(
          backgroundColor: AxisColors.surface2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Margem Consignável CLT (35% do líquido base)',
                    style: TextStyle(
                        color: AxisColors.textPrimary,
                        fontWeight: FontWeight.w600),
                  ),
                  Text(
                    maxMargin > 0
                        ? 'Livre: ${AxisFormat.brl(availMargin)}'
                        : 'Configure seu salário na aba CLT',
                    style: const TextStyle(
                        color: AxisColors.emerald,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: maxMargin > 0
                      ? (usedMargin / maxMargin).clamp(0.0, 1.0)
                      : 0.0,
                  minHeight: 7,
                  backgroundColor: AxisColors.bgCanvas,
                  valueColor: AlwaysStoppedAnimation(
                    (maxMargin > 0 && usedMargin / maxMargin > 0.85)
                        ? AxisColors.rose
                        : AxisColors.teal,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Comprometido em folha: ${AxisFormat.brl(usedMargin)}/mês de um teto de ${AxisFormat.brl(maxMargin)}',
                style:
                    const TextStyle(color: AxisColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
          ...list.map((d) {
            final pct = d.totalInstallments > 0
                ? (d.paidInstallments / d.totalInstallments).clamp(0.0, 1.0)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AxisCard(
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
                                spacing: 8,
                                children: [
                                  Text(
                                    d.title,
                                    style: const TextStyle(
                                      color: AxisColors.textPrimary,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  AxisStatusPill(
                                    label:
                                        '${d.interestRateMonthly.toStringAsFixed(2)}% a.m.',
                                    color: AxisColors.teal,
                                  ),
                                ],
                              ),
                              Text(
                                '${d.creditor} • Desconto em folha: ${AxisFormat.brl(d.installmentAmount)}/mês',
                                style: const TextStyle(
                                    color: AxisColors.textMuted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AxisFormat.brl(d.currentBalance),
                          style: const TextStyle(
                            color: AxisColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${d.paidInstallments}/${d.totalInstallments} parcelas descontadas (${d.remainingInstallments} restantes)',
                      style: const TextStyle(
                          color: AxisColors.textSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: pct,
                        minHeight: 6,
                        backgroundColor: AxisColors.surface2,
                        valueColor: const AlwaysStoppedAnimation(AxisColors.teal),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openPortabilitySimulator(d),
                          icon: const Icon(LucideIcons.percent, size: 14),
                          label: const Text('Simular Portabilidade'),
                        ),
                        if (d.isActive)
                          ElevatedButton.icon(
                            onPressed: () => c.registerDebtInstallmentPaid(d,
                                alsoLogExpense: false),
                            icon: const Icon(LucideIcons.checkCircle2, size: 14),
                            label: const Text('Baixar Parcela do Mês'),
                          ),
                        IconButton(
                          onPressed: () =>
                              _openDebtForm(DebtKind.consignado, existing: d),
                          icon: const Icon(LucideIcons.pencil, size: 15),
                        ),
                        IconButton(
                          onPressed: () => c.deleteDebt(d.id),
                          icon: const Icon(LucideIcons.trash2,
                              size: 15, color: AxisColors.rose),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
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
      padding: EdgeInsets.all(isWide ? 24 : 16),
      children: [
        const AxisSectionHeader(
          title: 'Estrategista de Quitação (Avalanche vs Bola de Neve)',
          subtitle:
              'Descubra a ordem ideal para eliminar todas as suas dívidas pagando menos juros',
        ),
        const SizedBox(height: 14),
        AxisCard(
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _extraPayoffCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Valor extra mensal que você consegue direcionar (R\$)',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (active.isEmpty)
          const AxisCard(
            child: Text(
              'Você não possui dívidas ativas cadastradas no momento!',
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
                        AxisColors.emerald)),
                const SizedBox(width: 14),
                Expanded(
                    child: _strategyCard(
                        'Método Bola de Neve (Vitória Rápida)',
                        'Prioriza a dívida de menor saldo para ganhar fôlego rápido.',
                        snowball,
                        AxisColors.sky)),
              ],
            )
          else ...[
            _strategyCard(
                'Método Avalanche (Menor Custo)',
                'Prioriza a dívida com maior taxa de juros mensal.',
                avalanche,
                AxisColors.emerald),
            const SizedBox(height: 12),
            _strategyCard(
                'Método Bola de Neve (Vitória Rápida)',
                'Prioriza a dívida de menor saldo para ganhar fôlego rápido.',
                snowball,
                AxisColors.sky),
          ],
        ],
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
          Text(title,
              style: TextStyle(
                  color: accent, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(subtitle,
              style:
                  const TextStyle(color: AxisColors.textMuted, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            children: [
              AxisStatusPill(
                label: 'Prazo: ${result.totalMonths} meses',
                color: accent,
              ),
              const SizedBox(width: 8),
              AxisStatusPill(
                label: 'Juros totais: ${AxisFormat.brl(result.totalInterestPaid)}',
                color: AxisColors.amber,
              ),
            ],
          ),
          const Divider(height: 20),
          const Text('Ordem sugerida de ataque:',
              style: TextStyle(
                  color: AxisColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...List.generate(result.order.length, (i) {
            final step = result.order[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: accent.withValues(alpha: 0.18),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                          color: accent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      step.title,
                      style: const TextStyle(
                          color: AxisColors.textPrimary, fontSize: 13),
                    ),
                  ),
                  Text(
                    '~${step.estimatedMonthsToClear}m',
                    style: const TextStyle(
                        color: AxisColors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
