enum TransactionType { expense, income }

enum DebtKind { negativada, financing, consignado }

enum AiProviderType { deepseek, gemini, openrouter, customOpenAi }

class CategoryModel {
  final String id;
  final String name;
  final TransactionType type;
  final String iconKey;
  final String colorHex;
  final String budgetGroup; // 'needs', 'wants', 'savings', 'debt'
  final bool isDefault;
  final int sortOrder;
  final String updatedAt;
  final String? deletedAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
    required this.colorHex,
    this.budgetGroup = 'wants',
    this.isDefault = false,
    this.sortOrder = 0,
    required this.updatedAt,
    this.deletedAt,
  });

  CategoryModel copyWith({
    String? name,
    TransactionType? type,
    String? iconKey,
    String? colorHex,
    String? budgetGroup,
    bool? isDefault,
    int? sortOrder,
    String? updatedAt,
    String? deletedAt,
  }) {
    return CategoryModel(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      budgetGroup: budgetGroup ?? this.budgetGroup,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap({bool forSqlite = true}) => {
        'id': id,
        'name': name,
        'type': type.name,
        'icon_key': iconKey,
        'color_hex': colorHex,
        'budget_group': budgetGroup,
        'is_default': forSqlite ? (isDefault ? 1 : 0) : isDefault,
        'sort_order': sortOrder,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    final isDef = map['is_default'];
    return CategoryModel(
      id: map['id'] as String,
      name: map['name'] as String,
      type: (map['type'] == 'income')
          ? TransactionType.income
          : TransactionType.expense,
      iconKey: (map['icon_key'] as String?) ?? 'receipt',
      colorHex: (map['color_hex'] as String?) ?? '#10B981',
      budgetGroup: (map['budget_group'] as String?) ?? 'wants',
      isDefault: isDef == true || isDef == 1,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      updatedAt: (map['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      deletedAt: map['deleted_at'] as String?,
    );
  }
}

class SubcategoryModel {
  final String id;
  final String categoryId;
  final String name;
  final String iconKey;
  final String updatedAt;
  final String? deletedAt;

  const SubcategoryModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.iconKey,
    required this.updatedAt,
    this.deletedAt,
  });

  SubcategoryModel copyWith({
    String? categoryId,
    String? name,
    String? iconKey,
    String? updatedAt,
    String? deletedAt,
  }) {
    return SubcategoryModel(
      id: id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category_id': categoryId,
        'name': name,
        'icon_key': iconKey,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory SubcategoryModel.fromMap(Map<String, dynamic> map) => SubcategoryModel(
        id: map['id'] as String,
        categoryId: map['category_id'] as String,
        name: map['name'] as String,
        iconKey: (map['icon_key'] as String?) ?? 'receipt',
        updatedAt: (map['updated_at'] as String?) ??
            DateTime.now().toUtc().toIso8601String(),
        deletedAt: map['deleted_at'] as String?,
      );
}

class AccountModel {
  final String id;
  final String name;
  final String type; // 'checking', 'credit_card', 'cash', 'benefit_vr'
  final String institution;
  final int? closingDay;
  final int? dueDay;
  final double creditLimit;
  final double initialBalance;
  final String colorHex;
  final String updatedAt;
  final String? deletedAt;

  const AccountModel({
    required this.id,
    required this.name,
    required this.type,
    this.institution = '',
    this.closingDay,
    this.dueDay,
    this.creditLimit = 0,
    this.initialBalance = 0,
    this.colorHex = '#10B981',
    required this.updatedAt,
    this.deletedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'institution': institution,
        'closing_day': closingDay,
        'due_day': dueDay,
        'credit_limit': creditLimit,
        'initial_balance': initialBalance,
        'color_hex': colorHex,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory AccountModel.fromMap(Map<String, dynamic> map) => AccountModel(
        id: map['id'] as String,
        name: map['name'] as String,
        type: (map['type'] as String?) ?? 'checking',
        institution: (map['institution'] as String?) ?? '',
        closingDay: (map['closing_day'] as num?)?.toInt(),
        dueDay: (map['due_day'] as num?)?.toInt(),
        creditLimit: (map['credit_limit'] as num?)?.toDouble() ?? 0,
        initialBalance: (map['initial_balance'] as num?)?.toDouble() ?? 0,
        colorHex: (map['color_hex'] as String?) ?? '#10B981',
        updatedAt: (map['updated_at'] as String?) ??
            DateTime.now().toUtc().toIso8601String(),
        deletedAt: map['deleted_at'] as String?,
      );
}

class TransactionModel {
  final String id;
  final String description;
  final double amount;
  final TransactionType type;
  final String date; // ISO YYYY-MM-DD (competência / compra)
  final String dueDate; // ISO YYYY-MM-DD (vencimento para pagar)
  final String? paidDate;
  final bool isPaid;
  final String categoryId;
  final String? subcategoryId;
  final String? accountId;
  final String paymentMethod; // 'pix', 'credit', 'debit', 'cash', 'boleto', 'payroll', 'benefit'
  final String? installmentGroupId;
  final int? installmentNumber;
  final int? installmentTotal;
  final bool isRecurring;
  final String source; // 'manual', 'csv', 'payroll', 'debt', 'investment'
  final String notes;
  final String? externalHash;
  final String updatedAt;
  final String? deletedAt;

  const TransactionModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.date,
    required this.dueDate,
    this.paidDate,
    required this.isPaid,
    required this.categoryId,
    this.subcategoryId,
    this.accountId,
    this.paymentMethod = 'pix',
    this.installmentGroupId,
    this.installmentNumber,
    this.installmentTotal,
    this.isRecurring = false,
    this.source = 'manual',
    this.notes = '',
    this.externalHash,
    required this.updatedAt,
    this.deletedAt,
  });

  bool get isInstallment =>
      installmentGroupId != null &&
      installmentNumber != null &&
      installmentTotal != null &&
      installmentTotal! > 1;

  String get monthKey => dueDate.length >= 7 ? dueDate.substring(0, 7) : date.substring(0, 7);

  bool get isOverdue {
    if (isPaid || type == TransactionType.income) return false;
    final due = DateTime.tryParse(dueDate);
    if (due == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.isBefore(today);
  }

  TransactionModel copyWith({
    String? description,
    double? amount,
    TransactionType? type,
    String? date,
    String? dueDate,
    String? paidDate,
    bool? isPaid,
    String? categoryId,
    String? subcategoryId,
    String? accountId,
    String? paymentMethod,
    String? installmentGroupId,
    int? installmentNumber,
    int? installmentTotal,
    bool? isRecurring,
    String? source,
    String? notes,
    String? externalHash,
    String? updatedAt,
    String? deletedAt,
  }) {
    return TransactionModel(
      id: id,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      dueDate: dueDate ?? this.dueDate,
      paidDate: paidDate ?? this.paidDate,
      isPaid: isPaid ?? this.isPaid,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      accountId: accountId ?? this.accountId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      installmentGroupId: installmentGroupId ?? this.installmentGroupId,
      installmentNumber: installmentNumber ?? this.installmentNumber,
      installmentTotal: installmentTotal ?? this.installmentTotal,
      isRecurring: isRecurring ?? this.isRecurring,
      source: source ?? this.source,
      notes: notes ?? this.notes,
      externalHash: externalHash ?? this.externalHash,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap({bool forSqlite = true}) => {
        'id': id,
        'description': description,
        'amount': amount,
        'type': type.name,
        'date': date,
        'due_date': dueDate,
        'paid_date': paidDate,
        'is_paid': forSqlite ? (isPaid ? 1 : 0) : isPaid,
        'category_id': categoryId,
        'subcategory_id': subcategoryId,
        'account_id': accountId,
        'payment_method': paymentMethod,
        'installment_group_id': installmentGroupId,
        'installment_number': installmentNumber,
        'installment_total': installmentTotal,
        'is_recurring': forSqlite ? (isRecurring ? 1 : 0) : isRecurring,
        'source': source,
        'notes': notes,
        'external_hash': externalHash,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    final paidRaw = map['is_paid'];
    final recRaw = map['is_recurring'];
    return TransactionModel(
      id: map['id'] as String,
      description: map['description'] as String,
      amount: (map['amount'] as num).toDouble(),
      type: (map['type'] == 'income')
          ? TransactionType.income
          : TransactionType.expense,
      date: map['date'] as String,
      dueDate: (map['due_date'] as String?) ?? (map['date'] as String),
      paidDate: map['paid_date'] as String?,
      isPaid: paidRaw == true || paidRaw == 1,
      categoryId: map['category_id'] as String,
      subcategoryId: map['subcategory_id'] as String?,
      accountId: map['account_id'] as String?,
      paymentMethod: (map['payment_method'] as String?) ?? 'pix',
      installmentGroupId: map['installment_group_id'] as String?,
      installmentNumber: (map['installment_number'] as num?)?.toInt(),
      installmentTotal: (map['installment_total'] as num?)?.toInt(),
      isRecurring: recRaw == true || recRaw == 1,
      source: (map['source'] as String?) ?? 'manual',
      notes: (map['notes'] as String?) ?? '',
      externalHash: map['external_hash'] as String?,
      updatedAt: (map['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      deletedAt: map['deleted_at'] as String?,
    );
  }
}

class BudgetModel {
  final String id;
  final String monthKey; // YYYY-MM
  final String categoryId;
  final String? subcategoryId;
  final double limitAmount;
  final bool rollover;
  final String updatedAt;
  final String? deletedAt;

  const BudgetModel({
    required this.id,
    required this.monthKey,
    required this.categoryId,
    this.subcategoryId,
    required this.limitAmount,
    this.rollover = false,
    required this.updatedAt,
    this.deletedAt,
  });

  BudgetModel copyWith({
    String? monthKey,
    String? categoryId,
    String? subcategoryId,
    double? limitAmount,
    bool? rollover,
    String? updatedAt,
    String? deletedAt,
  }) {
    return BudgetModel(
      id: id,
      monthKey: monthKey ?? this.monthKey,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      limitAmount: limitAmount ?? this.limitAmount,
      rollover: rollover ?? this.rollover,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap({bool forSqlite = true}) => {
        'id': id,
        'month_key': monthKey,
        'category_id': categoryId,
        'subcategory_id': subcategoryId,
        'limit_amount': limitAmount,
        'rollover': forSqlite ? (rollover ? 1 : 0) : rollover,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    final rollRaw = map['rollover'];
    return BudgetModel(
      id: map['id'] as String,
      monthKey: map['month_key'] as String,
      categoryId: map['category_id'] as String,
      subcategoryId: map['subcategory_id'] as String?,
      limitAmount: (map['limit_amount'] as num).toDouble(),
      rollover: rollRaw == true || rollRaw == 1,
      updatedAt: (map['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      deletedAt: map['deleted_at'] as String?,
    );
  }
}

class PayrollProfileModel {
  final String id;
  final String title;
  final double grossSalary;
  final double otherTaxableIncome;
  final int dependentsCount;
  final double alimonyDeduction;
  final double vrBenefit;
  final double vrDeduction;
  final double vrDeductionPercent;
  final double vaBenefit;
  final double vaDeduction;
  final double healthPlanDeduction;
  final double healthPlanUnitValue;
  final int healthPlanLives;
  final double healthPlanCopay;
  final double dentalPlanDeduction;
  final double dentalPlanUnitValue;
  final int dentalPlanLives;
  final bool vtEnabled;
  final double vtReceived;
  final double otherDeductions;
  final double otherNonTaxableBenefits;
  final bool autoIncludeConsignado;
  final String updatedAt;
  final String? deletedAt;

  const PayrollProfileModel({
    required this.id,
    required this.title,
    required this.grossSalary,
    this.otherTaxableIncome = 0,
    this.dependentsCount = 0,
    this.alimonyDeduction = 0,
    this.vrBenefit = 0,
    this.vrDeduction = 0,
    this.vrDeductionPercent = 0,
    this.vaBenefit = 0,
    this.vaDeduction = 0,
    this.healthPlanDeduction = 0,
    this.healthPlanUnitValue = 0,
    this.healthPlanLives = 1,
    this.healthPlanCopay = 0,
    this.dentalPlanDeduction = 0,
    this.dentalPlanUnitValue = 0,
    this.dentalPlanLives = 1,
    this.vtEnabled = false,
    this.vtReceived = 0,
    this.otherDeductions = 0,
    this.otherNonTaxableBenefits = 0,
    this.autoIncludeConsignado = true,
    required this.updatedAt,
    this.deletedAt,
  });

  double get effectiveVrDeduction => vrDeductionPercent > 0
      ? (vrBenefit * (vrDeductionPercent / 100.0))
      : vrDeduction;

  double get effectiveHealthPlanDeduction =>
      (healthPlanUnitValue > 0 || healthPlanCopay > 0)
          ? ((healthPlanUnitValue * healthPlanLives) + healthPlanCopay)
          : healthPlanDeduction;

  double get effectiveDentalPlanDeduction => dentalPlanUnitValue > 0
      ? (dentalPlanUnitValue * dentalPlanLives)
      : dentalPlanDeduction;

  PayrollProfileModel copyWith({
    String? title,
    double? grossSalary,
    double? otherTaxableIncome,
    int? dependentsCount,
    double? alimonyDeduction,
    double? vrBenefit,
    double? vrDeduction,
    double? vrDeductionPercent,
    double? vaBenefit,
    double? vaDeduction,
    double? healthPlanDeduction,
    double? healthPlanUnitValue,
    int? healthPlanLives,
    double? healthPlanCopay,
    double? dentalPlanDeduction,
    double? dentalPlanUnitValue,
    int? dentalPlanLives,
    bool? vtEnabled,
    double? vtReceived,
    double? otherDeductions,
    double? otherNonTaxableBenefits,
    bool? autoIncludeConsignado,
    String? updatedAt,
    String? deletedAt,
  }) {
    return PayrollProfileModel(
      id: id,
      title: title ?? this.title,
      grossSalary: grossSalary ?? this.grossSalary,
      otherTaxableIncome: otherTaxableIncome ?? this.otherTaxableIncome,
      dependentsCount: dependentsCount ?? this.dependentsCount,
      alimonyDeduction: alimonyDeduction ?? this.alimonyDeduction,
      vrBenefit: vrBenefit ?? this.vrBenefit,
      vrDeduction: vrDeduction ?? this.vrDeduction,
      vrDeductionPercent: vrDeductionPercent ?? this.vrDeductionPercent,
      vaBenefit: vaBenefit ?? this.vaBenefit,
      vaDeduction: vaDeduction ?? this.vaDeduction,
      healthPlanDeduction: healthPlanDeduction ?? this.healthPlanDeduction,
      healthPlanUnitValue: healthPlanUnitValue ?? this.healthPlanUnitValue,
      healthPlanLives: healthPlanLives ?? this.healthPlanLives,
      healthPlanCopay: healthPlanCopay ?? this.healthPlanCopay,
      dentalPlanDeduction: dentalPlanDeduction ?? this.dentalPlanDeduction,
      dentalPlanUnitValue: dentalPlanUnitValue ?? this.dentalPlanUnitValue,
      dentalPlanLives: dentalPlanLives ?? this.dentalPlanLives,
      vtEnabled: vtEnabled ?? this.vtEnabled,
      vtReceived: vtReceived ?? this.vtReceived,
      otherDeductions: otherDeductions ?? this.otherDeductions,
      otherNonTaxableBenefits:
          otherNonTaxableBenefits ?? this.otherNonTaxableBenefits,
      autoIncludeConsignado:
          autoIncludeConsignado ?? this.autoIncludeConsignado,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap({bool forSqlite = true}) => {
        'id': id,
        'title': title,
        'gross_salary': grossSalary,
        'other_taxable_income': otherTaxableIncome,
        'dependents_count': dependentsCount,
        'alimony_deduction': alimonyDeduction,
        'vr_benefit': vrBenefit,
        'vr_deduction': effectiveVrDeduction,
        'vr_deduction_percent': vrDeductionPercent,
        'va_benefit': vaBenefit,
        'va_deduction': vaDeduction,
        'health_plan_deduction': effectiveHealthPlanDeduction,
        'health_plan_unit_value': healthPlanUnitValue,
        'health_plan_lives': healthPlanLives,
        'health_plan_copay': healthPlanCopay,
        'dental_plan_deduction': effectiveDentalPlanDeduction,
        'dental_plan_unit_value': dentalPlanUnitValue,
        'dental_plan_lives': dentalPlanLives,
        'vt_enabled': forSqlite ? (vtEnabled ? 1 : 0) : vtEnabled,
        'vt_received': vtReceived,
        'other_deductions': otherDeductions,
        'other_non_taxable_benefits': otherNonTaxableBenefits,
        'auto_include_consignado':
            forSqlite ? (autoIncludeConsignado ? 1 : 0) : autoIncludeConsignado,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory PayrollProfileModel.fromMap(Map<String, dynamic> map) {
    final vtRaw = map['vt_enabled'];
    final consRaw = map['auto_include_consignado'];
    final vrBen = (map['vr_benefit'] as num?)?.toDouble() ?? 0;
    final vrDed = (map['vr_deduction'] as num?)?.toDouble() ?? 0;
    final vrPctRaw = (map['vr_deduction_percent'] as num?)?.toDouble();
    final vrPct = vrPctRaw ?? (vrBen > 0 && vrDed > 0 ? (vrDed / vrBen) * 100 : 0.0);

    final healthDed = (map['health_plan_deduction'] as num?)?.toDouble() ?? 0;
    final healthUnit =
        (map['health_plan_unit_value'] as num?)?.toDouble() ?? healthDed;
    final healthLives = (map['health_plan_lives'] as num?)?.toInt() ?? 1;
    final healthCopay = (map['health_plan_copay'] as num?)?.toDouble() ?? 0;

    final dentalDed = (map['dental_plan_deduction'] as num?)?.toDouble() ?? 0;
    final dentalUnit =
        (map['dental_plan_unit_value'] as num?)?.toDouble() ?? dentalDed;
    final dentalLives = (map['dental_plan_lives'] as num?)?.toInt() ?? 1;

    return PayrollProfileModel(
      id: map['id'] as String,
      title: (map['title'] as String?) ?? 'Salário CLT Principal',
      grossSalary: (map['gross_salary'] as num?)?.toDouble() ?? 0,
      otherTaxableIncome:
          (map['other_taxable_income'] as num?)?.toDouble() ?? 0,
      dependentsCount: (map['dependents_count'] as num?)?.toInt() ?? 0,
      alimonyDeduction: (map['alimony_deduction'] as num?)?.toDouble() ?? 0,
      vrBenefit: vrBen,
      vrDeduction: vrDed,
      vrDeductionPercent: vrPct,
      vaBenefit: (map['va_benefit'] as num?)?.toDouble() ?? 0,
      vaDeduction: (map['va_deduction'] as num?)?.toDouble() ?? 0,
      healthPlanDeduction: healthDed,
      healthPlanUnitValue: healthUnit,
      healthPlanLives: healthLives,
      healthPlanCopay: healthCopay,
      dentalPlanDeduction: dentalDed,
      dentalPlanUnitValue: dentalUnit,
      dentalPlanLives: dentalLives,
      vtEnabled: vtRaw == true || vtRaw == 1,
      vtReceived: (map['vt_received'] as num?)?.toDouble() ?? 0,
      otherDeductions: (map['other_deductions'] as num?)?.toDouble() ?? 0,
      otherNonTaxableBenefits:
          (map['other_non_taxable_benefits'] as num?)?.toDouble() ?? 0,
      autoIncludeConsignado: consRaw == null ? true : (consRaw == true || consRaw == 1),
      updatedAt: (map['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      deletedAt: map['deleted_at'] as String?,
    );
  }
}

class InvestmentModel {
  final String id;
  final String name;
  final String institution;
  final String type; // 'caixinha', 'cdb', 'lci_lca', 'tesouro', 'poupanca'
  final double currentBalance;
  final double monthlyContribution;
  final double cdiPercentage;
  final String rateMode; // 'cdi' | 'monthly'
  final double monthlyRatePercent;
  final bool countBusinessDaysOnly;
  final bool taxExempt;
  final String startDate; // YYYY-MM-DD
  final double goalAmount;
  final String liquidity; // 'diaria', 'vencimento'
  final String notes;
  final String updatedAt;
  final String? deletedAt;

  const InvestmentModel({
    required this.id,
    required this.name,
    required this.institution,
    required this.type,
    required this.currentBalance,
    this.monthlyContribution = 0,
    required this.cdiPercentage,
    this.rateMode = 'cdi',
    this.monthlyRatePercent = 0,
    this.countBusinessDaysOnly = true,
    this.taxExempt = false,
    required this.startDate,
    this.goalAmount = 0,
    this.liquidity = 'diaria',
    this.notes = '',
    required this.updatedAt,
    this.deletedAt,
  });

  InvestmentModel copyWith({
    String? name,
    String? institution,
    String? type,
    double? currentBalance,
    double? monthlyContribution,
    double? cdiPercentage,
    String? rateMode,
    double? monthlyRatePercent,
    bool? countBusinessDaysOnly,
    bool? taxExempt,
    String? startDate,
    double? goalAmount,
    String? liquidity,
    String? notes,
    String? updatedAt,
    String? deletedAt,
  }) {
    return InvestmentModel(
      id: id,
      name: name ?? this.name,
      institution: institution ?? this.institution,
      type: type ?? this.type,
      currentBalance: currentBalance ?? this.currentBalance,
      monthlyContribution: monthlyContribution ?? this.monthlyContribution,
      cdiPercentage: cdiPercentage ?? this.cdiPercentage,
      rateMode: rateMode ?? this.rateMode,
      monthlyRatePercent: monthlyRatePercent ?? this.monthlyRatePercent,
      countBusinessDaysOnly:
          countBusinessDaysOnly ?? this.countBusinessDaysOnly,
      taxExempt: taxExempt ?? this.taxExempt,
      startDate: startDate ?? this.startDate,
      goalAmount: goalAmount ?? this.goalAmount,
      liquidity: liquidity ?? this.liquidity,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap({bool forSqlite = true}) => {
        'id': id,
        'name': name,
        'institution': institution,
        'type': type,
        'current_balance': currentBalance,
        'monthly_contribution': monthlyContribution,
        'cdi_percentage': cdiPercentage,
        'rate_mode': rateMode,
        'monthly_rate_percent': monthlyRatePercent,
        'count_business_days_only':
            forSqlite ? (countBusinessDaysOnly ? 1 : 0) : countBusinessDaysOnly,
        'tax_exempt': forSqlite ? (taxExempt ? 1 : 0) : taxExempt,
        'start_date': startDate,
        'goal_amount': goalAmount,
        'liquidity': liquidity,
        'notes': notes,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory InvestmentModel.fromMap(Map<String, dynamic> map) {
    final exemptRaw = map['tax_exempt'];
    final bizRaw = map['count_business_days_only'];
    return InvestmentModel(
      id: map['id'] as String,
      name: map['name'] as String,
      institution: (map['institution'] as String?) ?? '',
      type: (map['type'] as String?) ?? 'caixinha',
      currentBalance: (map['current_balance'] as num?)?.toDouble() ?? 0,
      monthlyContribution:
          (map['monthly_contribution'] as num?)?.toDouble() ?? 0,
      cdiPercentage: (map['cdi_percentage'] as num?)?.toDouble() ?? 100,
      rateMode: (map['rate_mode'] as String?) ?? 'cdi',
      monthlyRatePercent:
          (map['monthly_rate_percent'] as num?)?.toDouble() ?? 0,
      countBusinessDaysOnly: bizRaw == null ? true : (bizRaw == true || bizRaw == 1),
      taxExempt: exemptRaw == true || exemptRaw == 1,
      startDate: (map['start_date'] as String?) ?? '2025-01-01',
      goalAmount: (map['goal_amount'] as num?)?.toDouble() ?? 0,
      liquidity: (map['liquidity'] as String?) ?? 'diaria',
      notes: (map['notes'] as String?) ?? '',
      updatedAt: (map['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      deletedAt: map['deleted_at'] as String?,
    );
  }
}

class DebtModel {
  final String id;
  final DebtKind kind;
  final String title;
  final String creditor;
  final double originalAmount;
  final double currentBalance;
  final double? settlementOffer; // Para negativadas (proposta de acordo)
  final double interestRateMonthly; // % a.m.
  final String amortizationSystem; // 'price', 'sac', 'fixed'
  final int totalInstallments;
  final int paidInstallments;
  final double installmentAmount;
  final int dueDay;
  final String startDate;
  final String? defaultDate; // Data da negativação para cálculo de 5 anos
  final String status; // 'active', 'negotiating', 'agreement', 'paid_off'
  final String contractCode;
  final String notes;
  final String updatedAt;
  final String? deletedAt;

  const DebtModel({
    required this.id,
    required this.kind,
    required this.title,
    required this.creditor,
    required this.originalAmount,
    required this.currentBalance,
    this.settlementOffer,
    this.interestRateMonthly = 0,
    this.amortizationSystem = 'price',
    this.totalInstallments = 1,
    this.paidInstallments = 0,
    this.installmentAmount = 0,
    this.dueDay = 10,
    required this.startDate,
    this.defaultDate,
    this.status = 'active',
    this.contractCode = '',
    this.notes = '',
    required this.updatedAt,
    this.deletedAt,
  });

  int get remainingInstallments =>
      (totalInstallments - paidInstallments).clamp(0, totalInstallments);

  bool get isActive => status != 'paid_off' && currentBalance > 0;

  double get discountPercent {
    if (settlementOffer == null || currentBalance <= 0) return 0;
    return ((currentBalance - settlementOffer!) / currentBalance) * 100.0;
  }

  DateTime? get prescriptionDate {
    if (defaultDate == null || defaultDate!.isEmpty) return null;
    final parsed = DateTime.tryParse(defaultDate!);
    if (parsed == null) return null;
    return DateTime(parsed.year + 5, parsed.month, parsed.day);
  }

  DebtModel copyWith({
    DebtKind? kind,
    String? title,
    String? creditor,
    double? originalAmount,
    double? currentBalance,
    double? settlementOffer,
    double? interestRateMonthly,
    String? amortizationSystem,
    int? totalInstallments,
    int? paidInstallments,
    double? installmentAmount,
    int? dueDay,
    String? startDate,
    String? defaultDate,
    String? status,
    String? contractCode,
    String? notes,
    String? updatedAt,
    String? deletedAt,
  }) {
    return DebtModel(
      id: id,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      creditor: creditor ?? this.creditor,
      originalAmount: originalAmount ?? this.originalAmount,
      currentBalance: currentBalance ?? this.currentBalance,
      settlementOffer: settlementOffer ?? this.settlementOffer,
      interestRateMonthly: interestRateMonthly ?? this.interestRateMonthly,
      amortizationSystem: amortizationSystem ?? this.amortizationSystem,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      paidInstallments: paidInstallments ?? this.paidInstallments,
      installmentAmount: installmentAmount ?? this.installmentAmount,
      dueDay: dueDay ?? this.dueDay,
      startDate: startDate ?? this.startDate,
      defaultDate: defaultDate ?? this.defaultDate,
      status: status ?? this.status,
      contractCode: contractCode ?? this.contractCode,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'debt_kind': kind.name,
        'title': title,
        'creditor': creditor,
        'original_amount': originalAmount,
        'current_balance': currentBalance,
        'settlement_offer': settlementOffer,
        'interest_rate_monthly': interestRateMonthly,
        'amortization_system': amortizationSystem,
        'total_installments': totalInstallments,
        'paid_installments': paidInstallments,
        'installment_amount': installmentAmount,
        'due_day': dueDay,
        'start_date': startDate,
        'default_date': defaultDate,
        'status': status,
        'contract_code': contractCode,
        'notes': notes,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory DebtModel.fromMap(Map<String, dynamic> map) {
    final kindRaw = (map['debt_kind'] as String?) ?? 'negativada';
    final kind = DebtKind.values.firstWhere(
      (k) => k.name == kindRaw,
      orElse: () => DebtKind.negativada,
    );
    return DebtModel(
      id: map['id'] as String,
      kind: kind,
      title: map['title'] as String,
      creditor: (map['creditor'] as String?) ?? '',
      originalAmount: (map['original_amount'] as num?)?.toDouble() ?? 0,
      currentBalance: (map['current_balance'] as num?)?.toDouble() ?? 0,
      settlementOffer: (map['settlement_offer'] as num?)?.toDouble(),
      interestRateMonthly:
          (map['interest_rate_monthly'] as num?)?.toDouble() ?? 0,
      amortizationSystem: (map['amortization_system'] as String?) ?? 'price',
      totalInstallments: (map['total_installments'] as num?)?.toInt() ?? 1,
      paidInstallments: (map['paid_installments'] as num?)?.toInt() ?? 0,
      installmentAmount: (map['installment_amount'] as num?)?.toDouble() ?? 0,
      dueDay: (map['due_day'] as num?)?.toInt() ?? 10,
      startDate: (map['start_date'] as String?) ?? '2025-01-01',
      defaultDate: map['default_date'] as String?,
      status: (map['status'] as String?) ?? 'active',
      contractCode: (map['contract_code'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      updatedAt: (map['updated_at'] as String?) ??
          DateTime.now().toUtc().toIso8601String(),
      deletedAt: map['deleted_at'] as String?,
    );
  }
}

class AppPreferencesModel {
  final String id;
  final double cdiAnnualRate;
  final double selicAnnualRate;
  final double budgetRuleNeeds;
  final double budgetRuleWants;
  final double budgetRuleSavings;
  final String updatedAt;
  final String? deletedAt;

  const AppPreferencesModel({
    this.id = 'global_prefs',
    this.cdiAnnualRate = 14.15,
    this.selicAnnualRate = 14.25,
    this.budgetRuleNeeds = 50,
    this.budgetRuleWants = 30,
    this.budgetRuleSavings = 20,
    required this.updatedAt,
    this.deletedAt,
  });

  AppPreferencesModel copyWith({
    double? cdiAnnualRate,
    double? selicAnnualRate,
    double? budgetRuleNeeds,
    double? budgetRuleWants,
    double? budgetRuleSavings,
    String? updatedAt,
  }) {
    return AppPreferencesModel(
      id: id,
      cdiAnnualRate: cdiAnnualRate ?? this.cdiAnnualRate,
      selicAnnualRate: selicAnnualRate ?? this.selicAnnualRate,
      budgetRuleNeeds: budgetRuleNeeds ?? this.budgetRuleNeeds,
      budgetRuleWants: budgetRuleWants ?? this.budgetRuleWants,
      budgetRuleSavings: budgetRuleSavings ?? this.budgetRuleSavings,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'cdi_annual_rate': cdiAnnualRate,
        'selic_annual_rate': selicAnnualRate,
        'budget_rule_needs': budgetRuleNeeds,
        'budget_rule_wants': budgetRuleWants,
        'budget_rule_savings': budgetRuleSavings,
        'updated_at': updatedAt,
        'deleted_at': deletedAt,
      };

  factory AppPreferencesModel.fromMap(Map<String, dynamic> map) =>
      AppPreferencesModel(
        id: (map['id'] as String?) ?? 'global_prefs',
        cdiAnnualRate: (map['cdi_annual_rate'] as num?)?.toDouble() ?? 14.15,
        selicAnnualRate:
            (map['selic_annual_rate'] as num?)?.toDouble() ?? 14.25,
        budgetRuleNeeds:
            (map['budget_rule_needs'] as num?)?.toDouble() ?? 50,
        budgetRuleWants:
            (map['budget_rule_wants'] as num?)?.toDouble() ?? 30,
        budgetRuleSavings:
            (map['budget_rule_savings'] as num?)?.toDouble() ?? 20,
        updatedAt: (map['updated_at'] as String?) ??
            DateTime.now().toUtc().toIso8601String(),
        deletedAt: map['deleted_at'] as String?,
      );
}

class AiConfigModel {
  final AiProviderType provider;
  final String apiKey;
  final String model;
  final String customBaseUrl;
  final bool maskInstitutionNames;

  const AiConfigModel({
    this.provider = AiProviderType.deepseek,
    this.apiKey = '',
    this.model = 'deepseek-chat',
    this.customBaseUrl = '',
    this.maskInstitutionNames = false,
  });

  static String defaultModelFor(AiProviderType p) {
    switch (p) {
      case AiProviderType.deepseek:
        return 'deepseek-chat';
      case AiProviderType.gemini:
        return 'gemini-2.5-flash';
      case AiProviderType.openrouter:
        return 'deepseek/deepseek-chat';
      case AiProviderType.customOpenAi:
        return 'gpt-4o-mini';
    }
  }

  AiConfigModel copyWith({
    AiProviderType? provider,
    String? apiKey,
    String? model,
    String? customBaseUrl,
    bool? maskInstitutionNames,
  }) {
    return AiConfigModel(
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      customBaseUrl: customBaseUrl ?? this.customBaseUrl,
      maskInstitutionNames: maskInstitutionNames ?? this.maskInstitutionNames,
    );
  }
}

class SupabaseConfigModel {
  final String url;
  final String anonKey;
  final String email;
  final String userId;
  final String accessToken;
  final String refreshToken;
  final String? lastSyncedAt;

  const SupabaseConfigModel({
    this.url = '',
    this.anonKey = '',
    this.email = '',
    this.userId = '',
    this.accessToken = '',
    this.refreshToken = '',
    this.lastSyncedAt,
  });

  bool get isConfigured => url.trim().isNotEmpty && anonKey.trim().isNotEmpty;
  bool get isAuthenticated =>
      isConfigured && accessToken.trim().isNotEmpty && userId.trim().isNotEmpty;

  SupabaseConfigModel copyWith({
    String? url,
    String? anonKey,
    String? email,
    String? userId,
    String? accessToken,
    String? refreshToken,
    String? lastSyncedAt,
  }) {
    return SupabaseConfigModel(
      url: url ?? this.url,
      anonKey: anonKey ?? this.anonKey,
      email: email ?? this.email,
      userId: userId ?? this.userId,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

class ChatMessageModel {
  final String id;
  final bool isUser;
  final String content;
  final DateTime timestamp;
  final String? providerLabel;

  const ChatMessageModel({
    required this.id,
    required this.isUser,
    required this.content,
    required this.timestamp,
    this.providerLabel,
  });
}
