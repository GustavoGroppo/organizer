import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/finance_models.dart';
import '../seed/demo_seed.dart';

class AppDatabase {
  final String? customPath;

  AppDatabase({this.customPath});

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

  static const _initKey = 'axis_web_initialized_v1';
  static const _demoKey = 'axis_web_is_demo_mode';

  SharedPreferences? _prefs;
  final Map<String, Map<String, Map<String, dynamic>>> _cache = {};

  Future<SharedPreferences> _ensureReady() async {
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    final initialized = _prefs!.getBool(_initKey) ?? false;
    if (!initialized) {
      await _seedInitialDemo();
    } else {
      for (final table in syncTables) {
        _loadTableFromPrefs(table);
      }
    }
    return _prefs!;
  }

  void _loadTableFromPrefs(String table) {
    final raw = _prefs!.getString('axis_tbl_$table');
    final map = <String, Map<String, dynamic>>{};
    if (raw != null && raw.isNotEmpty) {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        final row = Map<String, dynamic>.from(item as Map);
        final id = row['id'] as String;
        map[id] = row;
      }
    }
    _cache[table] = map;
  }

  Future<void> _persistTable(String table) async {
    final prefs = await _ensureReady();
    final list = (_cache[table] ?? {}).values.toList();
    await prefs.setString('axis_tbl_$table', jsonEncode(list));
  }

  Future<void> _seedInitialDemo() async {
    _cache.clear();
    _cache['axis_categories'] = {
      for (final c in DemoSeedData.defaultCategories())
        c.id: c.toMap(forSqlite: false),
    };
    _cache['axis_subcategories'] = {
      for (final s in DemoSeedData.defaultSubcategories()) s.id: s.toMap(),
    };
    _cache['axis_accounts'] = {
      for (final a in DemoSeedData.defaultAccounts()) a.id: a.toMap(),
    };
    _cache['axis_transactions'] = {
      for (final t in DemoSeedData.demoTransactions())
        t.id: t.toMap(forSqlite: false),
    };
    _cache['axis_budgets'] = {
      for (final b in DemoSeedData.demoBudgets())
        b.id: b.toMap(forSqlite: false),
    };
    final pay = DemoSeedData.demoPayroll();
    _cache['axis_payroll_profiles'] = {pay.id: pay.toMap(forSqlite: false)};
    _cache['axis_investments'] = {
      for (final i in DemoSeedData.demoInvestments())
        i.id: i.toMap(forSqlite: false),
    };
    _cache['axis_debts'] = {
      for (final d in DemoSeedData.demoDebts()) d.id: d.toMap(),
    };
    final prefsModel =
        AppPreferencesModel(updatedAt: DateTime.now().toUtc().toIso8601String());
    _cache['axis_preferences'] = {prefsModel.id: prefsModel.toMap()};

    for (final t in syncTables) {
      final list = (_cache[t] ?? {}).values.toList();
      await _prefs!.setString('axis_tbl_$t', jsonEncode(list));
    }
    await _prefs!.setBool(_demoKey, true);
    await _prefs!.setBool(_initKey, true);
  }

  Future<bool> isDemoMode() async {
    final prefs = await _ensureReady();
    return prefs.getBool(_demoKey) ?? false;
  }

  Future<void> setDemoMode(bool active) async {
    final prefs = await _ensureReady();
    await prefs.setBool(_demoKey, active);
  }

  Future<void> resetToBlankWithDefaults() async {
    final prefs = await _ensureReady();
    final now = DateTime.now().toUtc().toIso8601String();
    for (final t in [
      'axis_transactions',
      'axis_budgets',
      'axis_investments',
      'axis_debts',
    ]) {
      final map = _cache[t] ?? {};
      for (final row in map.values) {
        if (row['deleted_at'] == null) {
          row['deleted_at'] = now;
          row['updated_at'] = now;
        }
      }
      await _persistTable(t);
    }

    final payMap = _cache['axis_payroll_profiles'] ?? {};
    for (final entry in payMap.entries) {
      if (entry.key != 'payroll_main' && entry.value['deleted_at'] == null) {
        entry.value['deleted_at'] = now;
        entry.value['updated_at'] = now;
      }
    }
    final blankPay = PayrollProfileModel(
      id: 'payroll_main',
      title: 'Salário CLT Principal',
      grossSalary: 0,
      updatedAt: now,
    );
    payMap[blankPay.id] = blankPay.toMap(forSqlite: false);
    _cache['axis_payroll_profiles'] = payMap;
    await _persistTable('axis_payroll_profiles');

    await prefs.setBool(_demoKey, false);
  }

  Future<void> restoreDemoData() async {
    await _ensureReady();
    await _seedInitialDemo();
  }

  List<Map<String, dynamic>> _activeRows(String table) {
    final map = _cache[table] ?? {};
    return map.values.where((r) => r['deleted_at'] == null).toList();
  }

  Future<List<CategoryModel>> getCategories() async {
    await _ensureReady();
    final list = _activeRows('axis_categories').map(CategoryModel.fromMap).toList();
    list.sort((a, b) {
      final cmp = a.sortOrder.compareTo(b.sortOrder);
      return cmp != 0 ? cmp : a.name.compareTo(b.name);
    });
    return list;
  }

  Future<List<SubcategoryModel>> getSubcategories() async {
    await _ensureReady();
    final list =
        _activeRows('axis_subcategories').map(SubcategoryModel.fromMap).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<List<AccountModel>> getAccounts() async {
    await _ensureReady();
    final list = _activeRows('axis_accounts').map(AccountModel.fromMap).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<List<TransactionModel>> getTransactions() async {
    await _ensureReady();
    final list =
        _activeRows('axis_transactions').map(TransactionModel.fromMap).toList();
    list.sort((a, b) {
      final cmp = b.dueDate.compareTo(a.dueDate);
      return cmp != 0 ? cmp : b.date.compareTo(a.date);
    });
    return list;
  }

  Future<List<BudgetModel>> getBudgets() async {
    await _ensureReady();
    return _activeRows('axis_budgets').map(BudgetModel.fromMap).toList();
  }

  Future<PayrollProfileModel?> getPayrollProfile() async {
    await _ensureReady();
    final rows = _activeRows('axis_payroll_profiles');
    if (rows.isEmpty) return null;
    return PayrollProfileModel.fromMap(rows.first);
  }

  Future<List<InvestmentModel>> getInvestments() async {
    await _ensureReady();
    final list =
        _activeRows('axis_investments').map(InvestmentModel.fromMap).toList();
    list.sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
    return list;
  }

  Future<List<DebtModel>> getDebts() async {
    await _ensureReady();
    final list = _activeRows('axis_debts').map(DebtModel.fromMap).toList();
    list.sort((a, b) => b.currentBalance.compareTo(a.currentBalance));
    return list;
  }

  Future<AppPreferencesModel> getPreferences() async {
    await _ensureReady();
    final rows = _activeRows('axis_preferences');
    if (rows.isEmpty) {
      return AppPreferencesModel(
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );
    }
    return AppPreferencesModel.fromMap(rows.first);
  }

  Future<void> upsert(String table, Map<String, dynamic> map) async {
    await _ensureReady();
    final tableMap = _cache.putIfAbsent(table, () => {});
    final id = map['id'] as String;
    tableMap[id] = Map<String, dynamic>.from(map);
    await _persistTable(table);
  }

  Future<void> upsertBatch(String table, List<Map<String, dynamic>> maps) async {
    if (maps.isEmpty) return;
    await _ensureReady();
    final tableMap = _cache.putIfAbsent(table, () => {});
    for (final m in maps) {
      final id = m['id'] as String;
      tableMap[id] = Map<String, dynamic>.from(m);
    }
    await _persistTable(table);
  }

  Future<void> softDelete(String table, String id) async {
    await _ensureReady();
    final tableMap = _cache[table];
    if (tableMap == null || !tableMap.containsKey(id)) return;
    final now = DateTime.now().toUtc().toIso8601String();
    tableMap[id]!['deleted_at'] = now;
    tableMap[id]!['updated_at'] = now;
    await _persistTable(table);
  }

  Future<void> softDeleteInstallmentGroup(String groupId) async {
    await _ensureReady();
    final tableMap = _cache['axis_transactions'];
    if (tableMap == null) return;
    final now = DateTime.now().toUtc().toIso8601String();
    for (final row in tableMap.values) {
      if (row['installment_group_id'] == groupId) {
        row['deleted_at'] = now;
        row['updated_at'] = now;
      }
    }
    await _persistTable('axis_transactions');
  }

  Future<List<Map<String, dynamic>>> readAllRaw(String table) async {
    await _ensureReady();
    return (_cache[table] ?? {}).values
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<String> exportSnapshotJson() async {
    await _ensureReady();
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
    final prefs = await _ensureReady();
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    for (final t in syncTables) {
      final list = decoded[t] as List<dynamic>?;
      if (list == null) continue;
      final map = <String, Map<String, dynamic>>{};
      for (final item in list) {
        final row = Map<String, dynamic>.from(item as Map);
        map[row['id'] as String] = row;
      }
      _cache[t] = map;
      await _persistTable(t);
    }
    await prefs.setBool(_demoKey, false);
  }

  Future<void> close() async {}
}
