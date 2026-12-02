import 'package:uuid/uuid.dart';
import '../../core/utils/formatters.dart';
import '../models/finance_models.dart';

class DemoSeedData {
  DemoSeedData._();

  static const _uuid = Uuid();

  static List<CategoryModel> defaultCategories() {
    final now = DateTime.now().toUtc().toIso8601String();
    return [
      CategoryModel(
        id: 'cat_moradia',
        name: 'Moradia',
        type: TransactionType.expense,
        iconKey: 'home',
        colorHex: '#38BDF8',
        budgetGroup: 'needs',
        isDefault: true,
        sortOrder: 1,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_alimentacao',
        name: 'Alimentação',
        type: TransactionType.expense,
        iconKey: 'utensils',
        colorHex: '#10B981',
        budgetGroup: 'needs',
        isDefault: true,
        sortOrder: 2,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_transporte',
        name: 'Transporte',
        type: TransactionType.expense,
        iconKey: 'car',
        colorHex: '#F59E0B',
        budgetGroup: 'needs',
        isDefault: true,
        sortOrder: 3,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_saude',
        name: 'Saúde',
        type: TransactionType.expense,
        iconKey: 'heart_pulse',
        colorHex: '#14B8A6',
        budgetGroup: 'needs',
        isDefault: true,
        sortOrder: 4,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_lazer',
        name: 'Lazer & Assinaturas',
        type: TransactionType.expense,
        iconKey: 'gamepad2',
        colorHex: '#FB923C',
        budgetGroup: 'wants',
        isDefault: true,
        sortOrder: 5,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_compras',
        name: 'Compras & Casa',
        type: TransactionType.expense,
        iconKey: 'shopping_cart',
        colorHex: '#EAB308',
        budgetGroup: 'wants',
        isDefault: true,
        sortOrder: 6,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_educacao',
        name: 'Educação',
        type: TransactionType.expense,
        iconKey: 'graduation_cap',
        colorHex: '#0EA5E9',
        budgetGroup: 'wants',
        isDefault: true,
        sortOrder: 7,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_dividas',
        name: 'Dívidas & Parcelas',
        type: TransactionType.expense,
        iconKey: 'shield_alert',
        colorHex: '#F43F5E',
        budgetGroup: 'debt',
        isDefault: true,
        sortOrder: 8,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_financeiro',
        name: 'Taxas & Seguros',
        type: TransactionType.expense,
        iconKey: 'percent',
        colorHex: '#94A3B8',
        budgetGroup: 'needs',
        isDefault: true,
        sortOrder: 9,
        updatedAt: now,
      ),
      CategoryModel(
        id: 'cat_receitas',
        name: 'Receitas',
        type: TransactionType.income,
        iconKey: 'banknote',
        colorHex: '#10B981',
        budgetGroup: 'savings',
        isDefault: true,
        sortOrder: 10,
        updatedAt: now,
      ),
    ];
  }

  static List<SubcategoryModel> defaultSubcategories() {
    final now = DateTime.now().toUtc().toIso8601String();
    return [
      // Moradia
      SubcategoryModel(id: 'sub_aluguel', categoryId: 'cat_moradia', name: 'Aluguel / Condomínio', iconKey: 'home', updatedAt: now),
      SubcategoryModel(id: 'sub_energia', categoryId: 'cat_moradia', name: 'Energia Elétrica', iconKey: 'zap', updatedAt: now),
      SubcategoryModel(id: 'sub_agua', categoryId: 'cat_moradia', name: 'Água / Gás', iconKey: 'droplet', updatedAt: now),
      SubcategoryModel(id: 'sub_internet', categoryId: 'cat_moradia', name: 'Internet & Celular', iconKey: 'wifi', updatedAt: now),

      // Alimentação
      SubcategoryModel(id: 'sub_mercado', categoryId: 'cat_alimentacao', name: 'Supermercado', iconKey: 'shopping_cart', updatedAt: now),
      SubcategoryModel(id: 'sub_delivery', categoryId: 'cat_alimentacao', name: 'Delivery / iFood', iconKey: 'utensils', updatedAt: now),
      SubcategoryModel(id: 'sub_restaurante', categoryId: 'cat_alimentacao', name: 'Restaurante & Café', iconKey: 'coffee', updatedAt: now),

      // Transporte
      SubcategoryModel(id: 'sub_combustivel', categoryId: 'cat_transporte', name: 'Combustível', iconKey: 'car', updatedAt: now),
      SubcategoryModel(id: 'sub_app', categoryId: 'cat_transporte', name: 'Uber / 99', iconKey: 'truck', updatedAt: now),
      SubcategoryModel(id: 'sub_manutencao', categoryId: 'cat_transporte', name: 'Manutenção / Pedágio', iconKey: 'car', updatedAt: now),

      // Saúde
      SubcategoryModel(id: 'sub_farmacia', categoryId: 'cat_saude', name: 'Farmácia', iconKey: 'pill', updatedAt: now),
      SubcategoryModel(id: 'sub_academia', categoryId: 'cat_saude', name: 'Academia', iconKey: 'dumbbell', updatedAt: now),
      SubcategoryModel(id: 'sub_consultas', categoryId: 'cat_saude', name: 'Consultas / Exames', iconKey: 'stethoscope', updatedAt: now),

      // Lazer
      SubcategoryModel(id: 'sub_streaming', categoryId: 'cat_lazer', name: 'Streaming & Apps', iconKey: 'film', updatedAt: now),
      SubcategoryModel(id: 'sub_jogos', categoryId: 'cat_lazer', name: 'Jogos & Lazer', iconKey: 'gamepad2', updatedAt: now),
      SubcategoryModel(id: 'sub_viagem', categoryId: 'cat_lazer', name: 'Viagens & Passeios', iconKey: 'plane', updatedAt: now),

      // Compras
      SubcategoryModel(id: 'sub_eletronicos', categoryId: 'cat_compras', name: 'Eletrônicos', iconKey: 'smartphone', updatedAt: now),
      SubcategoryModel(id: 'sub_roupas', categoryId: 'cat_compras', name: 'Vestuário', iconKey: 'shirt', updatedAt: now),
      SubcategoryModel(id: 'sub_presentes', categoryId: 'cat_compras', name: 'Presentes', iconKey: 'gift', updatedAt: now),

      // Educação
      SubcategoryModel(id: 'sub_cursos', categoryId: 'cat_educacao', name: 'Cursos & Idiomas', iconKey: 'graduation_cap', updatedAt: now),
      SubcategoryModel(id: 'sub_livros', categoryId: 'cat_educacao', name: 'Livros & Materiais', iconKey: 'book_open', updatedAt: now),

      // Dívidas
      SubcategoryModel(id: 'sub_acordo', categoryId: 'cat_dividas', name: 'Acordo Negativada', iconKey: 'scale', updatedAt: now),
      SubcategoryModel(id: 'sub_financiamento', categoryId: 'cat_dividas', name: 'Parcela Financiamento', iconKey: 'landmark', updatedAt: now),
      SubcategoryModel(id: 'sub_consignado', categoryId: 'cat_dividas', name: 'Consignado CLT', iconKey: 'file_text', updatedAt: now),

      // Financeiro
      SubcategoryModel(id: 'sub_tarifas', categoryId: 'cat_financeiro', name: 'Tarifas & Juros', iconKey: 'percent', updatedAt: now),

      // Receitas
      SubcategoryModel(id: 'sub_salario', categoryId: 'cat_receitas', name: 'Salário Líquido', iconKey: 'banknote', updatedAt: now),
      SubcategoryModel(id: 'sub_vr', categoryId: 'cat_receitas', name: 'Benefício VR / VA', iconKey: 'utensils', updatedAt: now),
      SubcategoryModel(id: 'sub_extra', categoryId: 'cat_receitas', name: 'Freelance / Extra', iconKey: 'coins', updatedAt: now),
      SubcategoryModel(id: 'sub_rendimento', categoryId: 'cat_receitas', name: 'Rendimentos CDI', iconKey: 'trending_up', updatedAt: now),
    ];
  }

  static List<AccountModel> defaultAccounts() {
    final now = DateTime.now().toUtc().toIso8601String();
    return [
      AccountModel(
        id: 'acc_principal',
        name: 'Conta Corrente Principal',
        type: 'checking',
        institution: 'Nubank',
        colorHex: '#10B981',
        updatedAt: now,
      ),
      AccountModel(
        id: 'acc_cartao',
        name: 'Cartão Principal',
        type: 'credit_card',
        institution: 'Itaú',
        closingDay: 5,
        dueDay: 12,
        creditLimit: 6500,
        colorHex: '#38BDF8',
        updatedAt: now,
      ),
      AccountModel(
        id: 'acc_vr',
        name: 'Cartão VR / VA',
        type: 'benefit_vr',
        institution: 'Alelo / Flash',
        colorHex: '#14B8A6',
        updatedAt: now,
      ),
    ];
  }

  static PayrollProfileModel demoPayroll() {
    final now = DateTime.now().toUtc().toIso8601String();
    return PayrollProfileModel(
      id: 'payroll_main',
      title: 'Empresa Atual — CLT',
      grossSalary: 6800.00,
      otherTaxableIncome: 0,
      dependentsCount: 1,
      alimonyDeduction: 0,
      vrBenefit: 880.00,
      vrDeduction: 44.00,
      vrDeductionPercent: 5.0,
      vaBenefit: 320.00,
      vaDeduction: 0,
      healthPlanDeduction: 285.00,
      healthPlanUnitValue: 120.00,
      healthPlanLives: 2,
      healthPlanCopay: 45.00,
      dentalPlanDeduction: 36.00,
      dentalPlanUnitValue: 18.00,
      dentalPlanLives: 2,
      vtEnabled: false,
      vtReceived: 0,
      otherDeductions: 0,
      otherNonTaxableBenefits: 150.00,
      autoIncludeConsignado: true,
      updatedAt: now,
    );
  }

  static List<InvestmentModel> demoInvestments() {
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();
    return [
      InvestmentModel(
        id: 'inv_reserva',
        name: 'Caixinha Reserva de Emergência',
        institution: 'Nubank',
        type: 'caixinha',
        currentBalance: 14500.00,
        monthlyContribution: 600.00,
        cdiPercentage: 100.0,
        taxExempt: false,
        startDate: AxisFormat.isoDate(now.subtract(const Duration(days: 410))),
        goalAmount: 25000.00,
        liquidity: 'diaria',
        notes: 'Liquidez imediata — meta de 6 meses de custo fixo',
        updatedAt: nowIso,
      ),
      InvestmentModel(
        id: 'inv_turbo',
        name: 'Caixinha Turbo / CDB Promo',
        institution: 'Mercado Pago / Inter',
        type: 'cdb',
        currentBalance: 5200.00,
        monthlyContribution: 300.00,
        cdiPercentage: 115.0,
        taxExempt: false,
        startDate: AxisFormat.isoDate(now.subtract(const Duration(days: 140))),
        goalAmount: 10000.00,
        liquidity: 'diaria',
        notes: 'Rende 115% do CDI com aporte mensal programado',
        updatedAt: nowIso,
      ),
      InvestmentModel(
        id: 'inv_lci',
        name: 'LCI Isenta de IR',
        institution: 'Banco Inter',
        type: 'lci_lca',
        currentBalance: 8000.00,
        monthlyContribution: 0,
        cdiPercentage: 93.0,
        taxExempt: true,
        startDate: AxisFormat.isoDate(now.subtract(const Duration(days: 220))),
        goalAmount: 15000.00,
        liquidity: 'vencimento',
        notes: 'Isento de Imposto de Renda',
        updatedAt: nowIso,
      ),
    ];
  }

  static List<DebtModel> demoDebts() {
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();
    return [
      DebtModel(
        id: 'debt_neg_1',
        kind: DebtKind.negativada,
        title: 'Cartão de Crédito Antigo',
        creditor: 'Banco Pan / Serasa',
        originalAmount: 1850.00,
        currentBalance: 4290.00,
        settlementOffer: 890.00,
        interestRateMonthly: 9.5,
        amortizationSystem: 'fixed',
        totalInstallments: 1,
        paidInstallments: 0,
        installmentAmount: 890.00,
        dueDay: 15,
        startDate: '2024-03-10',
        defaultDate: '2024-05-10',
        status: 'negotiating',
        contractCode: 'SERASA-88412',
        notes: 'Proposta à vista com 79% de desconto no feirão',
        updatedAt: nowIso,
      ),
      DebtModel(
        id: 'debt_neg_2',
        kind: DebtKind.negativada,
        title: 'Acordo Operadora Móvel',
        creditor: 'Vivo / Acordo Certo',
        originalAmount: 420.00,
        currentBalance: 640.00,
        settlementOffer: 360.00,
        interestRateMonthly: 2.0,
        amortizationSystem: 'fixed',
        totalInstallments: 4,
        paidInstallments: 2,
        installmentAmount: 90.00,
        dueDay: 20,
        startDate: AxisFormat.isoDate(DateTime(now.year, now.month - 2, 20)),
        defaultDate: '2023-11-15',
        status: 'agreement',
        contractCode: 'VIVO-AC-2026',
        notes: 'Acordo parcelado em 4x de R\$ 90,00 (faltam 2)',
        updatedAt: nowIso,
      ),
      DebtModel(
        id: 'debt_fin_1',
        kind: DebtKind.financing,
        title: 'Financiamento Moto / Veículo',
        creditor: 'Santander Financiamentos',
        originalAmount: 24000.00,
        currentBalance: 14850.00,
        interestRateMonthly: 1.59,
        amortizationSystem: 'price',
        totalInstallments: 36,
        paidInstallments: 15,
        installmentAmount: 882.40,
        dueDay: 10,
        startDate: AxisFormat.isoDate(DateTime(now.year - 1, now.month - 3, 10)),
        status: 'active',
        contractCode: 'FIN-992014',
        notes: 'Simular amortização das últimas parcelas reduz juros drasticamente',
        updatedAt: nowIso,
      ),
      DebtModel(
        id: 'debt_cons_1',
        kind: DebtKind.consignado,
        title: 'Empréstimo Consignado CLT',
        creditor: 'Banco do Brasil / e-Consignado',
        originalAmount: 12000.00,
        currentBalance: 8120.00,
        interestRateMonthly: 1.75,
        amortizationSystem: 'price',
        totalInstallments: 24,
        paidInstallments: 8,
        installmentAmount: 618.50,
        dueDay: 5,
        startDate: AxisFormat.isoDate(DateTime(now.year, now.month - 8, 5)),
        status: 'active',
        contractCode: 'CLT-CONS-441',
        notes: 'Descontado automaticamente na folha salarial',
        updatedAt: nowIso,
      ),
    ];
  }

  static List<BudgetModel> demoBudgets() {
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();
    final currentMonth = AxisFormat.monthKey(now);
    return [
      BudgetModel(id: 'bud_1', monthKey: currentMonth, categoryId: 'cat_moradia', limitAmount: 2200, updatedAt: nowIso),
      BudgetModel(id: 'bud_2', monthKey: currentMonth, categoryId: 'cat_alimentacao', limitAmount: 1400, updatedAt: nowIso),
      BudgetModel(id: 'bud_3', monthKey: currentMonth, categoryId: 'cat_transporte', limitAmount: 650, updatedAt: nowIso),
      BudgetModel(id: 'bud_4', monthKey: currentMonth, categoryId: 'cat_saude', limitAmount: 400, updatedAt: nowIso),
      BudgetModel(id: 'bud_5', monthKey: currentMonth, categoryId: 'cat_lazer', limitAmount: 500, updatedAt: nowIso),
      BudgetModel(id: 'bud_6', monthKey: currentMonth, categoryId: 'cat_compras', limitAmount: 600, updatedAt: nowIso),
      BudgetModel(id: 'bud_7', monthKey: currentMonth, categoryId: 'cat_dividas', limitAmount: 1100, updatedAt: nowIso),
    ];
  }

  static List<TransactionModel> demoTransactions() {
    final now = DateTime.now();
    final nowIso = now.toUtc().toIso8601String();
    final list = <TransactionModel>[];

    String d(int monthOffset, int day) {
      final target = DateTime(now.year, now.month + monthOffset, day.clamp(1, 28));
      return AxisFormat.isoDate(target);
    }

    // Meses anteriores (-2 e -1) + mês atual (0) para gráficos de tendência
    for (int m = -2; m <= 0; m++) {
      final isCurrent = m == 0;
      list.addAll([
        TransactionModel(
          id: _uuid.v4(),
          description: 'Salário Líquido CLT',
          amount: 4541.50,
          type: TransactionType.income,
          date: d(m, 5),
          dueDate: d(m, 5),
          paidDate: d(m, 5),
          isPaid: true,
          categoryId: 'cat_receitas',
          subcategoryId: 'sub_salario',
          accountId: 'acc_principal',
          paymentMethod: 'payroll',
          isRecurring: true,
          source: 'payroll',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Crédito VR / VA Mensal',
          amount: 1200.00,
          type: TransactionType.income,
          date: d(m, 1),
          dueDate: d(m, 1),
          paidDate: d(m, 1),
          isPaid: true,
          categoryId: 'cat_receitas',
          subcategoryId: 'sub_vr',
          accountId: 'acc_vr',
          paymentMethod: 'benefit',
          isRecurring: true,
          source: 'payroll',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Aluguel + Condomínio',
          amount: 1750.00,
          type: TransactionType.expense,
          date: d(m, 8),
          dueDate: d(m, 10),
          paidDate: (!isCurrent || now.day >= 10) ? d(m, 10) : null,
          isPaid: !isCurrent || now.day >= 10,
          categoryId: 'cat_moradia',
          subcategoryId: 'sub_aluguel',
          accountId: 'acc_principal',
          paymentMethod: 'pix',
          isRecurring: true,
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Energia + Internet Fibra',
          amount: 295.00 + (m * 12),
          type: TransactionType.expense,
          date: d(m, 12),
          dueDate: d(m, 15),
          paidDate: (!isCurrent || now.day >= 15) ? d(m, 15) : null,
          isPaid: !isCurrent || now.day >= 15,
          categoryId: 'cat_moradia',
          subcategoryId: 'sub_internet',
          accountId: 'acc_principal',
          paymentMethod: 'boleto',
          isRecurring: true,
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Supermercado do Mês',
          amount: 780.00 + (m.abs() * 45),
          type: TransactionType.expense,
          date: d(m, 6),
          dueDate: d(m, 6),
          paidDate: d(m, 6),
          isPaid: true,
          categoryId: 'cat_alimentacao',
          subcategoryId: 'sub_mercado',
          accountId: 'acc_vr',
          paymentMethod: 'benefit',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'iFood & Restaurantes',
          amount: 340.00 + (m == -1 ? 90 : 0),
          type: TransactionType.expense,
          date: d(m, 14),
          dueDate: d(m, 14),
          paidDate: d(m, 14),
          isPaid: true,
          categoryId: 'cat_alimentacao',
          subcategoryId: 'sub_delivery',
          accountId: 'acc_cartao',
          paymentMethod: 'credit',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Combustível + Uber',
          amount: 420.00,
          type: TransactionType.expense,
          date: d(m, 9),
          dueDate: d(m, 9),
          paidDate: d(m, 9),
          isPaid: true,
          categoryId: 'cat_transporte',
          subcategoryId: 'sub_combustivel',
          accountId: 'acc_cartao',
          paymentMethod: 'credit',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Parcela Financiamento Santander',
          amount: 882.40,
          type: TransactionType.expense,
          date: d(m, 10),
          dueDate: d(m, 10),
          paidDate: !isCurrent ? d(m, 10) : null,
          isPaid: !isCurrent,
          categoryId: 'cat_dividas',
          subcategoryId: 'sub_financiamento',
          accountId: 'acc_principal',
          paymentMethod: 'boleto',
          source: 'debt',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Academia + Farmácia',
          amount: 215.00,
          type: TransactionType.expense,
          date: d(m, 4),
          dueDate: d(m, 4),
          paidDate: d(m, 4),
          isPaid: true,
          categoryId: 'cat_saude',
          subcategoryId: 'sub_academia',
          accountId: 'acc_cartao',
          paymentMethod: 'credit',
          updatedAt: nowIso,
        ),
        TransactionModel(
          id: _uuid.v4(),
          description: 'Streaming + Apps',
          amount: 118.90,
          type: TransactionType.expense,
          date: d(m, 11),
          dueDate: d(m, 11),
          paidDate: d(m, 11),
          isPaid: true,
          categoryId: 'cat_lazer',
          subcategoryId: 'sub_streaming',
          accountId: 'acc_cartao',
          paymentMethod: 'credit',
          isRecurring: true,
          updatedAt: nowIso,
        ),
      ]);
    }

    // Parcelamento realista em 10x (com 2 pagas e 8 futuras com data para pagar!)
    const parcelGroup1 = 'grp_notebook_work';
    for (int i = 1; i <= 10; i++) {
      final offset = i - 3; // parcela 3 cai no mês atual!
      final isPaid = i < 3;
      final due = d(offset, 12);
      list.add(
        TransactionModel(
          id: _uuid.v4(),
          description: 'Notebook Trabalho',
          amount: 349.90,
          type: TransactionType.expense,
          date: d(-2, 5),
          dueDate: due,
          paidDate: isPaid ? due : null,
          isPaid: isPaid,
          categoryId: 'cat_compras',
          subcategoryId: 'sub_eletronicos',
          accountId: 'acc_cartao',
          paymentMethod: 'credit',
          installmentGroupId: parcelGroup1,
          installmentNumber: i,
          installmentTotal: 10,
          notes: 'Compra parcelada sem juros',
          updatedAt: nowIso,
        ),
      );
    }

    // Segundo parcelamento em 6x (2/6 no mês atual)
    const parcelGroup2 = 'grp_pneus_carro';
    for (int i = 1; i <= 6; i++) {
      final offset = i - 2;
      final isPaid = i < 2;
      final due = d(offset, 18);
      list.add(
        TransactionModel(
          id: _uuid.v4(),
          description: 'Revisão & Pneus',
          amount: 210.00,
          type: TransactionType.expense,
          date: d(-1, 12),
          dueDate: due,
          paidDate: isPaid ? due : null,
          isPaid: isPaid,
          categoryId: 'cat_transporte',
          subcategoryId: 'sub_manutencao',
          accountId: 'acc_cartao',
          paymentMethod: 'credit',
          installmentGroupId: parcelGroup2,
          installmentNumber: i,
          installmentTotal: 6,
          updatedAt: nowIso,
        ),
      );
    }

    // Extra Freelance neste mês
    list.add(
      TransactionModel(
        id: _uuid.v4(),
        description: 'Projeto Extra / Freelance',
        amount: 950.00,
        type: TransactionType.income,
        date: d(0, 3),
        dueDate: d(0, 3),
        paidDate: d(0, 3),
        isPaid: true,
        categoryId: 'cat_receitas',
        subcategoryId: 'sub_extra',
        accountId: 'acc_principal',
        paymentMethod: 'pix',
        updatedAt: nowIso,
      ),
    );

    return list;
  }
}
