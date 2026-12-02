import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/finance_models.dart';
import '../seed/demo_seed.dart';

class AppDatabase {
  Database? _db;
  final String? customPath;

  AppDatabase({this.customPath});

  static bool _ffiInitialized = false;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      if (!_ffiInitialized) {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfi;
        _ffiInitialized = true;
      }
    }

    String dbPath;
    if (customPath != null) {
      dbPath = customPath!;
    } else {
      final dir = await getApplicationSupportDirectory();
      await dir.create(recursive: true);
      dbPath = p.join(dir.path, 'axis_finance.db');
    }

    return openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, version) async {
        await _createTables(db);
        await _seedInitialDemo(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          for (final stmt in const [
            'ALTER TABLE axis_payroll_profiles ADD COLUMN vr_deduction_percent REAL NOT NULL DEFAULT 0',
            'ALTER TABLE axis_payroll_profiles ADD COLUMN health_plan_unit_value REAL NOT NULL DEFAULT 0',
            'ALTER TABLE axis_payroll_profiles ADD COLUMN health_plan_lives INTEGER NOT NULL DEFAULT 1',
            'ALTER TABLE axis_payroll_profiles ADD COLUMN health_plan_copay REAL NOT NULL DEFAULT 0',
            'ALTER TABLE axis_payroll_profiles ADD COLUMN dental_plan_unit_value REAL NOT NULL DEFAULT 0',
            'ALTER TABLE axis_payroll_profiles ADD COLUMN dental_plan_lives INTEGER NOT NULL DEFAULT 1',
            "ALTER TABLE axis_investments ADD COLUMN rate_mode TEXT NOT NULL DEFAULT 'cdi'",
            'ALTER TABLE axis_investments ADD COLUMN monthly_rate_percent REAL NOT NULL DEFAULT 0',
            'ALTER TABLE axis_investments ADD COLUMN count_business_days_only INTEGER NOT NULL DEFAULT 1',
          ]) {
            try {
              await db.execute(stmt);
            } catch (_) {}
          }
        }
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        budget_group TEXT NOT NULL DEFAULT 'wants',
        is_default INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_subcategories (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        institution TEXT NOT NULL DEFAULT '',
        closing_day INTEGER,
        due_day INTEGER,
        credit_limit REAL NOT NULL DEFAULT 0,
        initial_balance REAL NOT NULL DEFAULT 0,
        color_hex TEXT NOT NULL DEFAULT '#10B981',
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_transactions (
        id TEXT PRIMARY KEY,
        description TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        paid_date TEXT,
        is_paid INTEGER NOT NULL DEFAULT 1,
        category_id TEXT NOT NULL,
        subcategory_id TEXT,
        account_id TEXT,
        payment_method TEXT NOT NULL DEFAULT 'pix',
        installment_group_id TEXT,
        installment_number INTEGER,
        installment_total INTEGER,
        is_recurring INTEGER NOT NULL DEFAULT 0,
        source TEXT NOT NULL DEFAULT 'manual',
        notes TEXT NOT NULL DEFAULT '',
        external_hash TEXT,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_budgets (
        id TEXT PRIMARY KEY,
        month_key TEXT NOT NULL,
        category_id TEXT NOT NULL,
        subcategory_id TEXT,
        limit_amount REAL NOT NULL,
        rollover INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_payroll_profiles (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        gross_salary REAL NOT NULL DEFAULT 0,
        other_taxable_income REAL NOT NULL DEFAULT 0,
        dependents_count INTEGER NOT NULL DEFAULT 0,
        alimony_deduction REAL NOT NULL DEFAULT 0,
        vr_benefit REAL NOT NULL DEFAULT 0,
        vr_deduction REAL NOT NULL DEFAULT 0,
        vr_deduction_percent REAL NOT NULL DEFAULT 0,
        va_benefit REAL NOT NULL DEFAULT 0,
        va_deduction REAL NOT NULL DEFAULT 0,
        health_plan_deduction REAL NOT NULL DEFAULT 0,
        health_plan_unit_value REAL NOT NULL DEFAULT 0,
        health_plan_lives INTEGER NOT NULL DEFAULT 1,
        health_plan_copay REAL NOT NULL DEFAULT 0,
        dental_plan_deduction REAL NOT NULL DEFAULT 0,
        dental_plan_unit_value REAL NOT NULL DEFAULT 0,
        dental_plan_lives INTEGER NOT NULL DEFAULT 1,
        vt_enabled INTEGER NOT NULL DEFAULT 0,
        vt_received REAL NOT NULL DEFAULT 0,
        other_deductions REAL NOT NULL DEFAULT 0,
        other_non_taxable_benefits REAL NOT NULL DEFAULT 0,
        auto_include_consignado INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_investments (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        institution TEXT NOT NULL,
        type TEXT NOT NULL,
        current_balance REAL NOT NULL DEFAULT 0,
        monthly_contribution REAL NOT NULL DEFAULT 0,
        cdi_percentage REAL NOT NULL DEFAULT 100,
        rate_mode TEXT NOT NULL DEFAULT 'cdi',
        monthly_rate_percent REAL NOT NULL DEFAULT 0,
        count_business_days_only INTEGER NOT NULL DEFAULT 1,
        tax_exempt INTEGER NOT NULL DEFAULT 0,
        start_date TEXT NOT NULL,
        goal_amount REAL NOT NULL DEFAULT 0,
        liquidity TEXT NOT NULL DEFAULT 'diaria',
        notes TEXT NOT NULL DEFAULT '',
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_debts (
        id TEXT PRIMARY KEY,
        debt_kind TEXT NOT NULL,
        title TEXT NOT NULL,
        creditor TEXT NOT NULL,
        original_amount REAL NOT NULL DEFAULT 0,
        current_balance REAL NOT NULL DEFAULT 0,
        settlement_offer REAL,
        interest_rate_monthly REAL NOT NULL DEFAULT 0,
        amortization_system TEXT NOT NULL DEFAULT 'price',
        total_installments INTEGER NOT NULL DEFAULT 1,
        paid_installments INTEGER NOT NULL DEFAULT 0,
        installment_amount REAL NOT NULL DEFAULT 0,
        due_day INTEGER NOT NULL DEFAULT 10,
        start_date TEXT NOT NULL,
        default_date TEXT,
        status TEXT NOT NULL DEFAULT 'active',
        contract_code TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS axis_preferences (
        id TEXT PRIMARY KEY,
        cdi_annual_rate REAL NOT NULL DEFAULT 14.15,
        selic_annual_rate REAL NOT NULL DEFAULT 14.25,
        budget_rule_needs REAL NOT NULL DEFAULT 50,
        budget_rule_wants REAL NOT NULL DEFAULT 30,
        budget_rule_savings REAL NOT NULL DEFAULT 20,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_due_date ON axis_transactions (due_date)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_group ON axis_transactions (installment_group_id)',
    );
  }

  Future<void> _seedInitialDemo(Database db) async {
    final batch = db.batch();
    for (final c in DemoSeedData.defaultCategories()) {
      batch.insert('axis_categories', c.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final s in DemoSeedData.defaultSubcategories()) {
      batch.insert('axis_subcategories', s.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final a in DemoSeedData.defaultAccounts()) {
      batch.insert('axis_accounts', a.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final t in DemoSeedData.demoTransactions()) {
      batch.insert('axis_transactions', t.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final b in DemoSeedData.demoBudgets()) {
      batch.insert('axis_budgets', b.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    batch.insert('axis_payroll_profiles', DemoSeedData.demoPayroll().toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    for (final i in DemoSeedData.demoInvestments()) {
      batch.insert('axis_investments', i.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final d in DemoSeedData.demoDebts()) {
      batch.insert('axis_debts', d.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    batch.insert(
      'axis_preferences',
      AppPreferencesModel(
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    batch.insert('app_meta', {'key': 'is_demo_mode', 'value': '1'},
        conflictAlgorithm: ConflictAlgorithm.replace);
    await batch.commit(noResult: true);
  }

  Future<bool> isDemoMode() async {
    final db = await database;
    final rows = await db.query('app_meta', where: "key = 'is_demo_mode'");
    if (rows.isEmpty) return false;
    return rows.first['value'] == '1';
  }

  Future<void> setDemoMode(bool active) async {
    final db = await database;
    await db.insert(
      'app_meta',
      {'key': 'is_demo_mode', 'value': active ? '1' : '0'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Zera todos os lançamentos, orçamentos, investimentos, dívidas e folha
  /// usando tombstone (deleted_at + updated_at) para propagar limpeza ao Supabase,
  /// mantendo categorias, subcategorias e contas prontas para uso imediato.
  Future<void> resetToBlankWithDefaults() async {
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      for (final table in [
        'axis_transactions',
        'axis_budgets',
        'axis_investments',
        'axis_debts',
      ]) {
        await txn.update(
          table,
          {'deleted_at': now, 'updated_at': now},
          where: 'deleted_at IS NULL',
        );
      }
      await txn.update(
        'axis_payroll_profiles',
        {'deleted_at': now, 'updated_at': now},
        where: "id != 'payroll_main' AND deleted_at IS NULL",
      );

      await txn.insert(
        'axis_payroll_profiles',
        PayrollProfileModel(
          id: 'payroll_main',
          title: 'Salário CLT Principal',
          grossSalary: 0,
          updatedAt: now,
        ).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_meta',
        {'key': 'is_demo_mode', 'value': '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> restoreDemoData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('axis_categories');
      await txn.delete('axis_subcategories');
      await txn.delete('axis_accounts');
      await txn.delete('axis_transactions');
      await txn.delete('axis_budgets');
      await txn.delete('axis_payroll_profiles');
      await txn.delete('axis_investments');
      await txn.delete('axis_debts');
      await txn.delete('axis_preferences');
    });
    await _seedInitialDemo(db);
  }

  // ==================== READ QUERIES (Active = deleted_at IS NULL) ====================

  Future<List<CategoryModel>> getCategories() async {
    final db = await database;
    final rows = await db.query(
      'axis_categories',
      where: 'deleted_at IS NULL',
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<List<SubcategoryModel>> getSubcategories() async {
    final db = await database;
    final rows = await db.query(
      'axis_subcategories',
      where: 'deleted_at IS NULL',
      orderBy: 'name ASC',
    );
    return rows.map(SubcategoryModel.fromMap).toList();
  }

  Future<List<AccountModel>> getAccounts() async {
    final db = await database;
    final rows = await db.query(
      'axis_accounts',
      where: 'deleted_at IS NULL',
      orderBy: 'name ASC',
    );
    return rows.map(AccountModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactions() async {
    final db = await database;
    final rows = await db.query(
      'axis_transactions',
      where: 'deleted_at IS NULL',
      orderBy: 'due_date DESC, date DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<BudgetModel>> getBudgets() async {
    final db = await database;
    final rows = await db.query(
      'axis_budgets',
      where: 'deleted_at IS NULL',
    );
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<PayrollProfileModel?> getPayrollProfile() async {
    final db = await database;
    final rows = await db.query(
      'axis_payroll_profiles',
      where: 'deleted_at IS NULL',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PayrollProfileModel.fromMap(rows.first);
  }

  Future<List<InvestmentModel>> getInvestments() async {
    final db = await database;
    final rows = await db.query(
      'axis_investments',
      where: 'deleted_at IS NULL',
      orderBy: 'current_balance DESC',
    );
    return rows.map(InvestmentModel.fromMap).toList();
  }

  Future<List<DebtModel>> getDebts() async {
    final db = await database;
    final rows = await db.query(
      'axis_debts',
      where: 'deleted_at IS NULL',
      orderBy: 'current_balance DESC',
    );
    return rows.map(DebtModel.fromMap).toList();
  }

  Future<AppPreferencesModel> getPreferences() async {
    final db = await database;
    final rows = await db.query(
      'axis_preferences',
      where: 'deleted_at IS NULL',
      limit: 1,
    );
    if (rows.isEmpty) {
      return AppPreferencesModel(
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );
    }
    return AppPreferencesModel.fromMap(rows.first);
  }

  // ==================== UPSERT & SOFT DELETE ====================

  Future<void> upsert(String table, Map<String, dynamic> map) async {
    final db = await database;
    await db.insert(table, map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> upsertBatch(String table, List<Map<String, dynamic>> maps) async {
    if (maps.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final m in maps) {
      batch.insert(table, m, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> softDelete(String table, String id) async {
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      table,
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> softDeleteInstallmentGroup(String groupId) async {
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'axis_transactions',
      {'deleted_at': now, 'updated_at': now},
      where: 'installment_group_id = ?',
      whereArgs: [groupId],
    );
  }

  // ==================== SYNC HELPERS ====================

  static const syncTables = [
    'axis_categories',
    'axis_subcategories',
    'axis_accounts',
    'axis_transactions',
    'axis_budgets',
    'axis_payroll_profiles',
    'axis_investments',
    'axis_debts',
    'axis_preferences',
  ];

  Future<List<Map<String, dynamic>>> readAllRaw(String table) async {
    final db = await database;
    return db.query(table);
  }

  Future<String> exportSnapshotJson() async {
    final payload = <String, dynamic>{
      'app': 'axis_finance',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
    };
    for (final t in syncTables) {
      payload[t] = await readAllRaw(t);
    }
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> importSnapshotJson(String rawJson) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final db = await database;
    await db.transaction((txn) async {
      for (final t in syncTables) {
        final list = decoded[t] as List<dynamic>?;
        if (list == null) continue;
        await txn.delete(t);
        for (final item in list) {
          final map = Map<String, dynamic>.from(item as Map);
          // Normaliza booleans que possam vir de JSON Supabase/Snapshot
          for (final boolCol in const [
            'is_default',
            'is_paid',
            'is_recurring',
            'rollover',
            'vt_enabled',
            'auto_include_consignado',
            'tax_exempt',
          ]) {
            if (map.containsKey(boolCol) && map[boolCol] is bool) {
              map[boolCol] = (map[boolCol] as bool) ? 1 : 0;
            }
          }
          await txn.insert(t, map, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      await txn.insert(
        'app_meta',
        {'key': 'is_demo_mode', 'value': '0'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
