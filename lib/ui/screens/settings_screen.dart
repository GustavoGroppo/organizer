import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../data/state/finance_controller.dart';
import '../widgets/axis_components.dart';
import '../widgets/category_manager_dialog.dart';
import '../widgets/manual_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final FinanceController controller;
  final VoidCallback? onOpenManualPage;

  const SettingsScreen({
    super.key,
    required this.controller,
    this.onOpenManualPage,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _sbUrlCtrl;
  late TextEditingController _sbKeyCtrl;
  late TextEditingController _sbEmailCtrl;
  final _sbPassCtrl = TextEditingController();
  bool _authBusy = false;

  static const String _supabaseSqlSnippet = '''
-- Execute no SQL Editor do seu projeto Supabase gratuito
-- (Consulte o arquivo docs/supabase_schema.sql no repositório para o script completo)
create extension if not exists "pgcrypto";
-- As 9 tabelas axis_* com RLS por auth.uid() garantem sincronização segura entre PC Trabalho, PC Casa e Android.
''';

  @override
  void initState() {
    super.initState();
    final sb = widget.controller.supabaseConfig;
    _sbUrlCtrl = TextEditingController(text: sb.url);
    _sbKeyCtrl = TextEditingController(text: sb.anonKey);
    _sbEmailCtrl = TextEditingController(text: sb.email);
  }

  @override
  void dispose() {
    _sbUrlCtrl.dispose();
    _sbKeyCtrl.dispose();
    _sbEmailCtrl.dispose();
    _sbPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _authAction(bool isSignUp) async {
    setState(() => _authBusy = true);
    try {
      if (isSignUp) {
        await widget.controller.signUpSupabase(
          url: _sbUrlCtrl.text,
          anonKey: _sbKeyCtrl.text,
          email: _sbEmailCtrl.text,
          password: _sbPassCtrl.text,
        );
      } else {
        await widget.controller.signInSupabase(
          url: _sbUrlCtrl.text,
          anonKey: _sbKeyCtrl.text,
          email: _sbEmailCtrl.text,
          password: _sbPassCtrl.text,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conectado e sincronizado com sucesso!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _authBusy = false);
    }
  }

  Future<void> _exportJson() async {
    final jsonStr = await widget.controller.exportBackupJson();
    final bytes = Uint8List.fromList(utf8.encode(jsonStr));
    final savedUri = await FilePicker.saveFile(
      dialogTitle: 'Salvar Backup Áxis Finance',
      fileName: 'axis_finance_backup.json',
      bytes: bytes,
      mimeType: 'application/json',
    );
    if (savedUri != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup salvo com sucesso (${savedUri.path})')),
        );
      }
    } else {
      await Clipboard.setData(ClipboardData(text: jsonStr));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Backup JSON copiado para a área de transferência!')),
        );
      }
    }
  }

  Future<void> _importJson() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final content = utf8.decode(bytes);

    await widget.controller.importBackupJson(content);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restaurado com sucesso!')),
      );
    }
  }

  Future<void> _openPinDialog() async {
    final c = widget.controller;
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(c.hasAppPin ? 'Alterar PIN de Acesso' : 'Definir PIN de Acesso'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Protege a abertura casual no navegador ou PC compartilhado. Escolha de 4 a 12 caracteres.',
                  style: TextStyle(color: AxisColors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: AxisSpace.md),
                TextField(
                  controller: pinCtrl,
                  obscureText: true,
                  style: AxisTheme.mono(size: 13),
                  keyboardType: TextInputType.visiblePassword,
                  decoration: const InputDecoration(
                    labelText: 'Novo PIN',
                    hintText: 'Ex: 4829',
                  ),
                ),
                const SizedBox(height: AxisSpace.md),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  style: AxisTheme.mono(size: 13),
                  keyboardType: TextInputType.visiblePassword,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar PIN',
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: AxisSpace.sm),
                  Text(
                    errorMsg!,
                    style: const TextStyle(color: AxisColors.rose, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                final pin = pinCtrl.text.trim();
                final confirm = confirmCtrl.text.trim();
                if (pin.length < 4) {
                  setModalState(() => errorMsg = 'Use pelo menos 4 caracteres.');
                  return;
                }
                if (pin != confirm) {
                  setModalState(() => errorMsg = 'Os PINs não conferem.');
                  return;
                }
                await c.setAppPin(pin);
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('PIN de acesso salvo neste dispositivo!')),
                  );
                }
              },
              child: const Text('Salvar PIN'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final isWide = MediaQuery.of(context).size.width >= 860;
    final sb = c.supabaseConfig;

    return ListView(
      padding: EdgeInsets.all(isWide ? AxisSpace.xl : AxisSpace.lg),
      children: [
        const AxisSectionHeader(
          title: 'Sincronização em Nuvem & Configurações',
          subtitle:
              'Mantenha PC do trabalho, PC de casa e Celular Android sincronizados em tempo real',
        ),
        const SizedBox(height: AxisSpace.lg),
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.cloud,
                    color: AxisColors.accent,
                    size: 18,
                  ),
                  const SizedBox(width: AxisSpace.sm),
                  const Expanded(
                    child: Text(
                      'Sincronização Multi-aparelho (Supabase Free)',
                      style: TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AxisStatusPill(
                    label: sb.isAuthenticated ? 'Conectado' : 'Offline (SQLite)',
                    color: sb.isAuthenticated
                        ? AxisColors.emerald
                        : AxisColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: AxisSpace.sm),
              const Text(
                '1) Crie um projeto grátis no Supabase • 2) Rode o script SQL (docs/supabase_schema.sql) • 3) Entre com seu e-mail e senha nos 3 aparelhos.',
                style: TextStyle(
                  color: AxisColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: AxisSpace.md),
              if (sb.isAuthenticated) ...[
                AxisCard(
                  backgroundColor: AxisColors.surface2,
                  padding: const EdgeInsets.all(AxisSpace.md),
                  child: Wrap(
                    spacing: AxisSpace.md,
                    runSpacing: AxisSpace.md,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Conta conectada: ${sb.email}',
                            style: const TextStyle(
                              color: AxisColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            c.lastSyncStatus ??
                                (sb.lastSyncedAt != null
                                    ? 'Última sincronização: ${sb.lastSyncedAt}'
                                    : 'Pronto para sincronizar'),
                            style: AxisTheme.mono(
                              size: 11.5,
                              color: AxisColors.textMuted,
                            ),
                          ),
                          if (c.syncError != null)
                            Padding(
                              padding: const EdgeInsets.only(top: AxisSpace.xs),
                              child: Text(
                                c.syncError!,
                                style: const TextStyle(
                                  color: AxisColors.rose,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: AxisSpace.sm,
                        runSpacing: AxisSpace.sm,
                        children: [
                          ElevatedButton.icon(
                            onPressed: c.isSyncing ? null : () => c.syncNow(),
                            icon: const Icon(LucideIcons.refreshCw, size: 15),
                            label: Text(c.isSyncing
                                ? 'Sincronizando...'
                                : 'Sincronizar Agora'),
                          ),
                          OutlinedButton(
                            onPressed: c.disconnectSupabase,
                            child: const Text('Desconectar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                LayoutBuilder(
                  builder: (context, constraints) {
                    final urlField = TextField(
                      controller: _sbUrlCtrl,
                      style: AxisTheme.mono(size: 12.5),
                      decoration: const InputDecoration(
                        labelText: 'Supabase Project URL',
                        hintText: 'https://xxxx.supabase.co',
                      ),
                    );
                    final keyField = TextField(
                      controller: _sbKeyCtrl,
                      style: AxisTheme.mono(size: 12.5),
                      decoration: const InputDecoration(
                        labelText: 'Supabase Anon Key',
                      ),
                    );
                    final emailField = TextField(
                      controller: _sbEmailCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Seu E-mail'),
                    );
                    final passField = TextField(
                      controller: _sbPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Senha'),
                    );
                    if (constraints.maxWidth >= 520) {
                      return Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: urlField),
                              const SizedBox(width: AxisSpace.md),
                              Expanded(child: keyField),
                            ],
                          ),
                          const SizedBox(height: AxisSpace.md),
                          Row(
                            children: [
                              Expanded(child: emailField),
                              const SizedBox(width: AxisSpace.md),
                              Expanded(child: passField),
                            ],
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        urlField,
                        const SizedBox(height: AxisSpace.md),
                        keyField,
                        const SizedBox(height: AxisSpace.md),
                        emailField,
                        const SizedBox(height: AxisSpace.md),
                        passField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: AxisSpace.md),
                Wrap(
                  spacing: AxisSpace.sm,
                  runSpacing: AxisSpace.sm,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _authBusy ? null : () => _authAction(false),
                      icon: const Icon(LucideIcons.cloud, size: 15),
                      label: Text(
                          _authBusy ? 'Conectando...' : 'Entrar e Sincronizar'),
                    ),
                    OutlinedButton(
                      onPressed: _authBusy ? null : () => _authAction(true),
                      child: const Text('Criar Conta'),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                            const ClipboardData(text: _supabaseSqlSnippet));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Dica copiada! Use o script completo em docs/supabase_schema.sql no SQL Editor do Supabase.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(LucideIcons.fileText, size: 14),
                      label: const Text('Instruções SQL'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.shieldCheck,
                    color: AxisColors.accent,
                    size: 18,
                  ),
                  const SizedBox(width: AxisSpace.sm),
                  const Expanded(
                    child: Text(
                      'Segurança & Acesso Privado',
                      style: TextStyle(
                        color: AxisColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  AxisStatusPill(
                    label: c.hasAppPin ? 'PIN Ativo' : 'Sem PIN',
                    color: c.hasAppPin
                        ? AxisColors.emerald
                        : AxisColors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: AxisSpace.sm),
              const Text(
                '• Seus dados reais ficam protegidos no Supabase por e-mail/senha + RLS: quem abrir a URL pública sem login só vê o ambiente vazio/local.\n'
                '• Ative um PIN local abaixo para bloquear o app rapidamente no PC do trabalho ou celular.\n'
                '• Camada extra na URL da Vercel (grátis): conecte um domínio próprio via Cloudflare Zero Trust Access.',
                style: TextStyle(
                  color: AxisColors.textSecondary,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AxisSpace.md),
              Wrap(
                spacing: AxisSpace.sm,
                runSpacing: AxisSpace.sm,
                children: [
                  ElevatedButton.icon(
                    onPressed: _openPinDialog,
                    icon: const Icon(LucideIcons.key, size: 15),
                    label: Text(
                        c.hasAppPin ? 'Alterar PIN' : 'Definir PIN de Acesso'),
                  ),
                  if (c.hasAppPin) ...[
                    OutlinedButton.icon(
                      onPressed: c.lockApp,
                      icon: const Icon(LucideIcons.lock, size: 15),
                      label: const Text('Bloquear Tela Agora'),
                    ),
                    TextButton(
                      onPressed: () async {
                        await c.setAppPin(null);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('PIN removido.')),
                          );
                        }
                      },
                      child: const Text(
                        'Remover PIN',
                        style: TextStyle(color: AxisColors.rose),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.lg),
        AxisCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Dados, Limpeza & Manual',
                style: TextStyle(
                  color: AxisColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AxisSpace.xs),
              Text(
                sb.isAuthenticated
                    ? 'A limpeza abaixo zera seus dados neste aparelho e envia a remoção para o Supabase, mantendo categorias e subcategorias.'
                    : 'Zere os dados de exemplo para começar sua base real mantendo categorias e subcategorias.',
                style: const TextStyle(
                  color: AxisColors.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: AxisSpace.md),
              Wrap(
                spacing: AxisSpace.sm,
                runSpacing: AxisSpace.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      if (widget.onOpenManualPage != null) {
                        widget.onOpenManualPage!();
                      } else {
                        showAdaptiveAxisSheet(
                          context: context,
                          maxWidth: 700,
                          child: const ManualSheet(),
                        );
                      }
                    },
                    icon: const Icon(
                      LucideIcons.bookOpen,
                      size: 15,
                      color: AxisColors.accent,
                    ),
                    label: const Text('Manual de Uso Completo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => showAdaptiveAxisSheet(
                      context: context,
                      maxWidth: 680,
                      child: CategoryManagerDialog(controller: c),
                    ),
                    icon: const Icon(LucideIcons.layers, size: 15),
                    label: const Text('Categorias & Subcategorias'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _exportJson,
                    icon: const Icon(LucideIcons.download, size: 15),
                    label: const Text('Exportar Backup (.json)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _importJson,
                    icon: const Icon(LucideIcons.upload, size: 15),
                    label: const Text('Importar Backup (.json)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Limpar todos os dados?'),
                          content: Text(
                            sb.isAuthenticated
                                ? 'Apaga lançamentos, orçamentos, investimentos, dívidas e zera a folha CLT localmente e no Supabase. Suas categorias serão mantidas.'
                                : 'Remove lançamentos, orçamentos, investimentos, dívidas e zera a folha CLT, mantendo suas categorias.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: const Text('Cancelar'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: const Text('Confirmar Limpeza'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await c.resetToBlankWithDefaults();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                sb.isAuthenticated
                                    ? 'Dados limpos localmente e no Supabase!'
                                    : 'Todos os dados foram zerados!',
                              ),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(
                      LucideIcons.trash2,
                      size: 15,
                      color: AxisColors.rose,
                    ),
                    label: Text(
                      sb.isAuthenticated
                          ? 'Limpar Todos os Dados (Local + Nuvem)'
                          : 'Limpar Todos os Dados',
                      style: const TextStyle(color: AxisColors.rose),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      await c.restoreDemoData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Dados de exemplo restaurados!')),
                        );
                      }
                    },
                    icon: const Icon(LucideIcons.refreshCw, size: 14),
                    label: const Text('Restaurar Dados de Exemplo'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AxisSpace.xxl),
      ],
    );
  }
}
