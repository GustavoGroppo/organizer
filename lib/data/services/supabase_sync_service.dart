import 'dart:convert';
import 'package:http/http.dart' as http;
import '../local/app_database.dart';
import '../models/finance_models.dart';

class SyncResult {
  final int pushedCount;
  final int pulledCount;
  final String syncedAt;

  const SyncResult({
    required this.pushedCount,
    required this.pulledCount,
    required this.syncedAt,
  });
}

class SupabaseSyncService {
  static String _cleanUrl(String url) {
    var u = url.trim();
    if (u.endsWith('/')) u = u.substring(0, u.length - 1);
    return u;
  }

  static Map<String, String> _headers(String anonKey, {String? accessToken}) {
    return {
      'apikey': anonKey.trim(),
      'Authorization': 'Bearer ${(accessToken ?? anonKey).trim()}',
      'Content-Type': 'application/json',
      'Prefer': 'resolution=merge-duplicates,return=minimal',
    };
  }

  static Future<SupabaseConfigModel> signIn({
    required String url,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final base = _cleanUrl(url);
    final res = await http
        .post(
          Uri.parse('$base/auth/v1/token?grant_type=password'),
          headers: _headers(anonKey),
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Falha no login Supabase (${res.statusCode}): ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final user = data['user'] as Map<String, dynamic>?;
    return SupabaseConfigModel(
      url: base,
      anonKey: anonKey.trim(),
      email: email.trim(),
      userId: user?['id']?.toString() ?? '',
      accessToken: data['access_token']?.toString() ?? '',
      refreshToken: data['refresh_token']?.toString() ?? '',
    );
  }

  static Future<SupabaseConfigModel> signUp({
    required String url,
    required String anonKey,
    required String email,
    required String password,
  }) async {
    final base = _cleanUrl(url);
    final res = await http
        .post(
          Uri.parse('$base/auth/v1/signup'),
          headers: _headers(anonKey),
          body: jsonEncode({
            'email': email.trim(),
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Falha ao criar conta Supabase (${res.statusCode}): ${res.body}');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final session = data['session'] as Map<String, dynamic>?;
    final user = data['user'] as Map<String, dynamic>?;
    if (session == null) {
      throw Exception(
        'Conta criada! Verifique seu e-mail para confirmar o cadastro no Supabase e depois clique em Entrar.',
      );
    }
    return SupabaseConfigModel(
      url: base,
      anonKey: anonKey.trim(),
      email: email.trim(),
      userId: user?['id']?.toString() ?? '',
      accessToken: session['access_token']?.toString() ?? '',
      refreshToken: session['refresh_token']?.toString() ?? '',
    );
  }

  static Future<SupabaseConfigModel> refreshSession(
    SupabaseConfigModel config,
  ) async {
    final base = _cleanUrl(config.url);
    final res = await http
        .post(
          Uri.parse('$base/auth/v1/token?grant_type=refresh_token'),
          headers: _headers(config.anonKey),
          body: jsonEncode({'refresh_token': config.refreshToken}),
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Sessão Supabase expirada. Faça login novamente.');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final user = data['user'] as Map<String, dynamic>?;
    return config.copyWith(
      userId: user?['id']?.toString() ?? config.userId,
      accessToken: data['access_token']?.toString() ?? config.accessToken,
      refreshToken: data['refresh_token']?.toString() ?? config.refreshToken,
    );
  }

  /// Sincronização bidirecional LWW (Last-Write-Wins por updated_at) com suporte a exclusões (tombstones)
  static Future<({SyncResult result, SupabaseConfigModel updatedConfig})>
      syncAll({
    required AppDatabase db,
    required SupabaseConfigModel config,
  }) async {
    if (!config.isAuthenticated) {
      throw Exception('Conecte e entre na sua conta Supabase primeiro.');
    }

    var activeConfig = config;
    final base = _cleanUrl(activeConfig.url);
    int pushed = 0;
    int pulled = 0;

    Future<http.Response> withAuthRetry(
      Future<http.Response> Function(String token) call,
    ) async {
      var res = await call(activeConfig.accessToken);
      if (res.statusCode == 401 && activeConfig.refreshToken.isNotEmpty) {
        activeConfig = await refreshSession(activeConfig);
        res = await call(activeConfig.accessToken);
      }
      return res;
    }

    for (final table in AppDatabase.syncTables) {
      // 1. Puxar todos os registros remotos do usuário
      final pullRes = await withAuthRetry(
        (token) => http
            .get(
              Uri.parse('$base/rest/v1/$table?select=*'),
              headers: {
                'apikey': activeConfig.anonKey,
                'Authorization': 'Bearer $token',
              },
            )
            .timeout(const Duration(seconds: 20)),
      );

      if (pullRes.statusCode < 200 || pullRes.statusCode >= 300) {
        throw Exception(
          'Erro ao sincronizar tabela $table (${pullRes.statusCode}): ${pullRes.body}',
        );
      }

      final remoteList = (jsonDecode(pullRes.body) as List<dynamic>)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final remoteById = {
        for (final r in remoteList) r['id'] as String: r,
      };

      final localList = await db.readAllRaw(table);
      final localById = {
        for (final l in localList) l['id'] as String: l,
      };

      // 2. Mesclar remoto -> local onde remoto é mais recente
      final toSaveLocal = <Map<String, dynamic>>[];
      for (final remote in remoteList) {
        final id = remote['id'] as String;
        final local = localById[id];
        final remoteTime = DateTime.tryParse(remote['updated_at']?.toString() ?? '');
        final localTime = local != null
            ? DateTime.tryParse(local['updated_at']?.toString() ?? '')
            : null;

        if (local == null ||
            (remoteTime != null &&
                (localTime == null || remoteTime.isAfter(localTime)))) {
          toSaveLocal.add(_toSqliteRow(table, remote));
        }
      }
      if (toSaveLocal.isNotEmpty) {
        await db.upsertBatch(table, toSaveLocal);
        pulled += toSaveLocal.length;
      }

      // 3. Enviar local -> remoto onde local não existe no remoto ou é mais recente
      final toPushRemote = <Map<String, dynamic>>[];
      for (final local in localList) {
        final id = local['id'] as String;
        final remote = remoteById[id];
        final localTime = DateTime.tryParse(local['updated_at']?.toString() ?? '');
        final remoteTime = remote != null
            ? DateTime.tryParse(remote['updated_at']?.toString() ?? '')
            : null;

        if (remote == null ||
            (localTime != null &&
                (remoteTime == null || localTime.isAfter(remoteTime)))) {
          toPushRemote.add(
            _toSupabaseRow(table, local, activeConfig.userId),
          );
        }
      }

      if (toPushRemote.isNotEmpty) {
        final pushRes = await withAuthRetry(
          (token) => http
              .post(
                Uri.parse('$base/rest/v1/$table?on_conflict=user_id,id'),
                headers: _headers(activeConfig.anonKey, accessToken: token),
                body: jsonEncode(toPushRemote),
              )
              .timeout(const Duration(seconds: 25)),
        );
        if (pushRes.statusCode < 200 || pushRes.statusCode >= 300) {
          throw Exception(
            'Erro ao enviar alterações em $table (${pushRes.statusCode}): ${pushRes.body}',
          );
        }
        pushed += toPushRemote.length;
      }
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    activeConfig = activeConfig.copyWith(lastSyncedAt: nowIso);
    return (
      result: SyncResult(
        pushedCount: pushed,
        pulledCount: pulled,
        syncedAt: nowIso,
      ),
      updatedConfig: activeConfig,
    );
  }

  static const _boolColumns = {
    'is_default',
    'is_paid',
    'is_recurring',
    'rollover',
    'vt_enabled',
    'auto_include_consignado',
    'tax_exempt',
    'count_business_days_only',
  };

  static Map<String, dynamic> _toSqliteRow(
    String table,
    Map<String, dynamic> remote,
  ) {
    final copy = Map<String, dynamic>.from(remote)..remove('user_id');
    for (final col in _boolColumns) {
      if (copy.containsKey(col) && copy[col] is bool) {
        copy[col] = (copy[col] as bool) ? 1 : 0;
      }
    }
    return copy;
  }

  static Map<String, dynamic> _toSupabaseRow(
    String table,
    Map<String, dynamic> local,
    String userId,
  ) {
    final copy = Map<String, dynamic>.from(local);
    copy['user_id'] = userId;
    for (final col in _boolColumns) {
      if (copy.containsKey(col)) {
        copy[col] = copy[col] == 1 || copy[col] == true;
      }
    }
    return copy;
  }
}
