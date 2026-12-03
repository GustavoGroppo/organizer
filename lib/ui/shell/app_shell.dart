import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../data/state/finance_controller.dart';
import '../screens/ai_brain_screen.dart';
import '../screens/budgets_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/debts_screen.dart';
import '../screens/investments_screen.dart';
import '../screens/manual_screen.dart';
import '../screens/payroll_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/transactions_screen.dart';
import '../widgets/axis_components.dart';
import '../widgets/csv_import_sheet.dart';
import '../widgets/quick_transaction_sheet.dart';

class _NavItem {
  final int index;
  final String label;
  final String shortLabel;
  final IconData icon;

  const _NavItem(this.index, this.label, this.shortLabel, this.icon);
}

class AppShell extends StatefulWidget {
  final FinanceController controller;

  const AppShell({super.key, required this.controller});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _items = <_NavItem>[
    _NavItem(0, 'Visão Geral', 'Início', LucideIcons.layoutDashboard),
    _NavItem(1, 'Lançamentos', 'Lançamentos', LucideIcons.receipt),
    _NavItem(2, 'Orçamentos', 'Orçamentos', LucideIcons.target),
    _NavItem(3, 'Folha CLT', 'CLT', LucideIcons.briefcase),
    _NavItem(4, 'Investimentos', 'Caixinhas', LucideIcons.piggyBank),
    _NavItem(5, 'Dívidas', 'Dívidas', LucideIcons.shieldAlert),
    _NavItem(6, 'Consultor IA', 'IA', LucideIcons.bot),
    _NavItem(7, 'Configurações', 'Config', LucideIcons.settings),
    _NavItem(8, 'Manual de Uso', 'Manual', LucideIcons.bookOpen),
  ];

  void _navigateTo(int idx) {
    setState(() => _selectedIndex = idx);
  }

  Future<void> _openQuickAdd() async {
    await showAdaptiveAxisSheet(
      context: context,
      child: QuickTransactionSheet(controller: widget.controller),
    );
  }

  Future<void> _openCsvImport() async {
    final count = await showAdaptiveAxisSheet<int>(
      context: context,
      maxWidth: 780,
      child: CsvImportSheet(controller: widget.controller),
    );
    if (count != null && count > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count lançamentos importados via CSV.')),
      );
    }
  }

  void _openManual() {
    _navigateTo(8);
  }

  void _showMobileMoreSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AxisSpace.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AxisSpace.sm,
                  vertical: AxisSpace.xs,
                ),
                child: Text(
                  'MÓDULOS',
                  style: AxisTheme.capsLabel(),
                ),
              ),
              const SizedBox(height: AxisSpace.xs),
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.briefcase,
                    size: 18, color: AxisColors.textSecondary),
                title: const Text('Folha CLT, 13º & Férias'),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateTo(3);
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.piggyBank,
                    size: 18, color: AxisColors.textSecondary),
                title: const Text('Investimentos & Caixinhas'),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateTo(4);
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.bot,
                    size: 18, color: AxisColors.textSecondary),
                title: const Text('Consultor IA Financeiro'),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateTo(6);
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.upload,
                    size: 18, color: AxisColors.textSecondary),
                title: const Text('Importar Extrato / Fatura CSV'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openCsvImport();
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.bookOpen,
                    size: 18, color: AxisColors.textSecondary),
                title: const Text('Manual de Uso Completo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateTo(8);
                },
              ),
              ListTile(
                dense: true,
                leading: const Icon(LucideIcons.settings,
                    size: 18, color: AxisColors.textSecondary),
                title: const Text('Configurações, Limpeza & Nuvem'),
                onTap: () {
                  Navigator.pop(ctx);
                  _navigateTo(7);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveScreen() {
    final c = widget.controller;
    switch (_selectedIndex) {
      case 0:
        return DashboardScreen(
          controller: c,
          onNavigateTab: _navigateTo,
          onOpenQuickAdd: _openQuickAdd,
        );
      case 1:
        return TransactionsScreen(controller: c);
      case 2:
        return BudgetsScreen(controller: c);
      case 3:
        return PayrollScreen(controller: c);
      case 4:
        return InvestmentsScreen(controller: c);
      case 5:
        return DebtsScreen(controller: c);
      case 6:
        return AiBrainScreen(
          controller: c,
          onOpenSettings: () => _navigateTo(7),
        );
      case 7:
        return SettingsScreen(
          controller: c,
          onOpenManualPage: () => _navigateTo(8),
        );
      case 8:
      default:
        return ManualScreen(
          onOpenSettings: () => _navigateTo(7),
          onOpenCsvImport: _openCsvImport,
          onNavigateTab: _navigateTo,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        if (c.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (c.isLocked) {
          return _PinLockScreen(controller: c);
        }

        final isDesktop = MediaQuery.of(context).size.width >= 900;
        final currentItem = _items[_selectedIndex];

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyN, control: true):
                _openQuickAdd,
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              body: Row(
                children: [
                  if (isDesktop) _buildDesktopSidebar(c),
                  Expanded(
                    child: Column(
                      children: [
                        _buildTopHeader(c, currentItem, isDesktop),
                        Expanded(child: _buildActiveScreen()),
                      ],
                    ),
                  ),
                ],
              ),
              floatingActionButton: isDesktop
                  ? null
                  : FloatingActionButton(
                      onPressed: _openQuickAdd,
                      backgroundColor: AxisColors.accent,
                      foregroundColor: const Color(0xFF0A1014),
                      elevation: 0,
                      highlightElevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AxisRadius.lg),
                      ),
                      tooltip: 'Novo lançamento',
                      child: const Icon(LucideIcons.plus, size: 20),
                    ),
              bottomNavigationBar: isDesktop ? null : _buildMobileBottomBar(),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDesktopSidebar(FinanceController c) {
    return Container(
      width: 232,
      decoration: const BoxDecoration(
        color: AxisColors.bgRail,
        border: Border(right: BorderSide(color: AxisColors.border, width: 1)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AxisSpace.lg,
                AxisSpace.lg,
                AxisSpace.lg,
                AxisSpace.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AxisColors.surface2,
                      borderRadius: BorderRadius.circular(AxisRadius.md),
                      border: Border.all(color: AxisColors.borderStrong, width: 1),
                    ),
                    child: const Icon(
                      LucideIcons.trendingUp,
                      size: 15,
                      color: AxisColors.accent,
                    ),
                  ),
                  const SizedBox(width: AxisSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Áxis Finance',
                          style: TextStyle(
                            color: AxisColors.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.2,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'FINANÇAS PESSOAIS',
                          style: AxisTheme.capsLabel(size: 9.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AxisSpace.md,
                vertical: AxisSpace.xs,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _openQuickAdd,
                  icon: const Icon(LucideIcons.plus, size: 15),
                  label: const Text('Lançar (Ctrl+N)'),
                ),
              ),
            ),
            const SizedBox(height: AxisSpace.sm),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AxisSpace.sm,
                  vertical: AxisSpace.xs,
                ),
                children: _items.map((item) {
                  final selected = item.index == _selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: InkWell(
                      onTap: () => _navigateTo(item.index),
                      borderRadius: BorderRadius.circular(AxisRadius.md),
                      child: Container(
                        height: 38,
                        decoration: BoxDecoration(
                          color: selected
                              ? AxisColors.accentSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AxisRadius.md),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 2.5,
                              height: 18,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AxisColors.accent
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(AxisRadius.sm),
                              ),
                            ),
                            const SizedBox(width: AxisSpace.md),
                            Icon(
                              item.icon,
                              size: 18,
                              color: selected
                                  ? AxisColors.accent
                                  : AxisColors.textMuted,
                            ),
                            const SizedBox(width: AxisSpace.md),
                            Expanded(
                              child: Text(
                                item.label,
                                style: TextStyle(
                                  color: selected
                                      ? AxisColors.textPrimary
                                      : AxisColors.textSecondary,
                                  fontSize: 13,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AxisColors.border, width: 1)),
              ),
              padding: const EdgeInsets.all(AxisSpace.md),
              child: OutlinedButton.icon(
                onPressed: _openCsvImport,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(38),
                ),
                icon: const Icon(LucideIcons.upload, size: 15),
                label: const Text('Subir CSV'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    FinanceController c,
    _NavItem currentItem,
    bool isDesktop,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? AxisSpace.xl : AxisSpace.md,
        vertical: AxisSpace.sm,
      ),
      decoration: const BoxDecoration(
        color: AxisColors.bgCanvas,
        border: Border(bottom: BorderSide(color: AxisColors.border, width: 1)),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Text(
                currentItem.label,
                style: const TextStyle(
                  color: AxisColors.textPrimary,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            MonthSelectorBar(controller: c),
            const SizedBox(width: AxisSpace.sm),
            IconButton(
              onPressed: _openManual,
              tooltip: 'Manual de Uso',
              icon: const Icon(LucideIcons.bookOpen, size: 17),
              style: IconButton.styleFrom(
                foregroundColor: _selectedIndex == 8
                    ? AxisColors.accent
                    : AxisColors.textSecondary,
                backgroundColor: AxisColors.surface2,
                minimumSize: const Size(36, 36),
                side: const BorderSide(color: AxisColors.border, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AxisRadius.md),
                ),
              ),
            ),
            if (c.hasAppPin) ...[
              const SizedBox(width: AxisSpace.xs),
              IconButton(
                onPressed: c.lockApp,
                tooltip: 'Bloquear tela (PIN)',
                icon: const Icon(LucideIcons.lock, size: 16),
                style: IconButton.styleFrom(
                  foregroundColor: AxisColors.textSecondary,
                  backgroundColor: AxisColors.surface2,
                  minimumSize: const Size(36, 36),
                  side: const BorderSide(color: AxisColors.border, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AxisRadius.md),
                  ),
                ),
              ),
            ],
            if (isDesktop) ...[
              const SizedBox(width: AxisSpace.sm),
              SyncStatusBadge(
                controller: c,
                onTap: () {
                  if (c.supabaseConfig.isAuthenticated) {
                    c.syncNow();
                  } else {
                    _navigateTo(7);
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBottomBar() {
    final barIdx = switch (_selectedIndex) {
      0 => 0,
      1 => 1,
      2 => 2,
      5 => 3,
      _ => 4,
    };

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AxisColors.border, width: 1)),
      ),
      child: NavigationBar(
        selectedIndex: barIdx,
        height: 60,
        onDestinationSelected: (dest) {
          switch (dest) {
            case 0:
              _navigateTo(0);
              break;
            case 1:
              _navigateTo(1);
              break;
            case 2:
              _navigateTo(2);
              break;
            case 3:
              _navigateTo(5);
              break;
            case 4:
              _showMobileMoreSheet();
              break;
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(LucideIcons.layoutDashboard, size: 19),
            label: 'Início',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.receipt, size: 19),
            label: 'Gastos',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.target, size: 19),
            label: 'Orçamento',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.shieldAlert, size: 19),
            label: 'Dívidas',
          ),
          NavigationDestination(
            icon: Icon(LucideIcons.menu, size: 19),
            label: 'Mais',
          ),
        ],
      ),
    );
  }
}

class _PinLockScreen extends StatefulWidget {
  final FinanceController controller;

  const _PinLockScreen({required this.controller});

  @override
  State<_PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<_PinLockScreen> {
  final _pinCtrl = TextEditingController();
  bool _obscure = true;
  bool _wrongPin = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  void _tryUnlock() {
    final ok = widget.controller.unlockWithPin(_pinCtrl.text.trim());
    if (!ok) {
      setState(() => _wrongPin = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AxisColors.bgCanvas,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AxisSpace.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: AxisCard(
              padding: const EdgeInsets.all(AxisSpace.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AxisColors.surface2,
                          borderRadius: BorderRadius.circular(AxisRadius.md),
                          border:
                              Border.all(color: AxisColors.borderStrong, width: 1),
                        ),
                        child: const Icon(LucideIcons.lock,
                            color: AxisColors.accent, size: 18),
                      ),
                      const SizedBox(width: AxisSpace.md),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Áxis Finance',
                            style: TextStyle(
                              color: AxisColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Sessão bloqueada por PIN',
                            style: TextStyle(
                              color: AxisColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AxisSpace.lg),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: _obscure,
                    autofocus: true,
                    keyboardType: TextInputType.visiblePassword,
                    onSubmitted: (_) => _tryUnlock(),
                    onChanged: (_) {
                      if (_wrongPin) setState(() => _wrongPin = false);
                    },
                    decoration: InputDecoration(
                      labelText: 'PIN de Acesso',
                      errorText: _wrongPin ? 'PIN incorreto' : null,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? LucideIcons.eye : LucideIcons.eyeOff,
                          size: 16,
                        ),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: AxisSpace.md),
                  ElevatedButton.icon(
                    onPressed: _tryUnlock,
                    icon: const Icon(LucideIcons.key, size: 15),
                    label: const Text('Desbloquear'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
