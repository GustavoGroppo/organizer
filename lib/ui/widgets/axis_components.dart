import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/icon_registry.dart';
import '../../data/state/finance_controller.dart';

class AxisCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final String? title;
  final Widget? titleTrailing;
  final VoidCallback? onTap;

  const AxisCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.borderColor,
    this.title,
    this.titleTrailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AxisRadius.lg);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  title!.toUpperCase(),
                  style: AxisTheme.capsLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (titleTrailing != null) ...[
                const SizedBox(width: AxisSpace.sm),
                titleTrailing!,
              ],
            ],
          ),
          const SizedBox(height: AxisSpace.md),
        ],
        child,
      ],
    );

    final padded = Padding(
      padding: padding ?? const EdgeInsets.all(AxisSpace.lg),
      child: body,
    );

    return Material(
      color: backgroundColor ?? AxisColors.surface1,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: borderColor ?? AxisColors.border,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? padded
          : InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: padded,
            ),
    );
  }
}

class ResponsiveKpiGrid extends StatelessWidget {
  final List<Widget> children;
  final int desktopColumns;
  final int tabletColumns;
  final int mobileColumns;
  final double spacing;

  const ResponsiveKpiGrid({
    super.key,
    required this.children,
    this.desktopColumns = 4,
    this.tabletColumns = 2,
    this.mobileColumns = 1,
    this.spacing = AxisSpace.md,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cols = w >= 980
            ? desktopColumns
            : (w >= 540 ? tabletColumns : mobileColumns);

        final rows = <Widget>[];
        for (int i = 0; i < children.length; i += cols) {
          final slice = children.sublist(
            i,
            (i + cols) > children.length ? children.length : (i + cols),
          );
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int j = 0; j < cols; j++) ...[
                    if (j > 0) SizedBox(width: spacing),
                    Expanded(
                      child: j < slice.length
                          ? slice[j]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          );
          if (i + cols < children.length) {
            rows.add(SizedBox(height: spacing));
          }
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: rows,
        );
      },
    );
  }
}

class AxisKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color accentColor;
  final String? deltaText;
  final bool? deltaPositive;
  final bool emphasizeValue;
  final VoidCallback? onTap;

  const AxisKpiTile({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.accentColor = AxisColors.textPrimary,
    this.deltaText,
    this.deltaPositive,
    this.emphasizeValue = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final valueColor = emphasizeValue
        ? AxisColors.accent
        : (accentColor == AxisColors.emerald || accentColor == AxisColors.rose)
            ? accentColor
            : AxisColors.textPrimary;

    return AxisCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AxisSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: AxisTheme.capsLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: AxisSpace.xs),
                Icon(icon, size: 14, color: AxisColors.textMuted),
              ],
            ],
          ),
          const SizedBox(height: AxisSpace.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AxisTheme.mono(
                size: 21,
                weight: FontWeight.w600,
                color: valueColor,
                letterSpacing: -0.4,
              ),
            ),
          ),
          if (deltaText != null || subtitle != null) ...[
            const SizedBox(height: AxisSpace.sm),
            Row(
              children: [
                if (deltaText != null && deltaPositive != null) ...[
                  Icon(
                    deltaPositive!
                        ? LucideIcons.arrowUpRight
                        : LucideIcons.arrowDownRight,
                    size: 13,
                    color: deltaPositive! ? AxisColors.emerald : AxisColors.rose,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    deltaText!,
                    style: AxisTheme.mono(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color:
                          deltaPositive! ? AxisColors.emerald : AxisColors.rose,
                    ),
                  ),
                  if (subtitle != null) const SizedBox(width: AxisSpace.sm),
                ],
                if (subtitle != null)
                  Expanded(
                    child: Text(
                      subtitle!,
                      style: AxisTheme.mono(
                        size: 11,
                        weight: FontWeight.w400,
                        color: AxisColors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class AxisStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const AxisStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AxisSpace.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AxisRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.28), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: AxisSpace.xs),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AxisTheme.mono(
                size: 11,
                weight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AxisSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const AxisSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final headerText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AxisColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: const TextStyle(
              color: AxisColors.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );

    if (trailing == null) return headerText;

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AxisSpace.md,
        runSpacing: AxisSpace.sm,
        children: [
          headerText,
          trailing!,
        ],
      ),
    );
  }
}

class MonthSelectorBar extends StatelessWidget {
  final FinanceController controller;

  const MonthSelectorBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AxisColors.surface2,
        borderRadius: BorderRadius.circular(AxisRadius.md),
        border: Border.all(color: AxisColors.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: controller.previousMonth,
            icon: const Icon(LucideIcons.chevronLeft, size: 15),
            padding: const EdgeInsets.symmetric(horizontal: AxisSpace.sm),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Mês anterior',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AxisSpace.sm),
            child: Text(
              AxisFormat.monthYearLabel(controller.selectedMonth),
              style: AxisTheme.mono(
                size: 12.5,
                weight: FontWeight.w600,
                color: AxisColors.textPrimary,
              ),
            ),
          ),
          IconButton(
            onPressed: controller.nextMonth,
            icon: const Icon(LucideIcons.chevronRight, size: 15),
            padding: const EdgeInsets.symmetric(horizontal: AxisSpace.sm),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            tooltip: 'Próximo mês',
          ),
        ],
      ),
    );
  }
}

class SyncStatusBadge extends StatelessWidget {
  final FinanceController controller;
  final VoidCallback onTap;

  const SyncStatusBadge({
    super.key,
    required this.controller,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAuth = controller.supabaseConfig.isAuthenticated;
    final hasErr = controller.syncError != null;
    final color = controller.isSyncing
        ? AxisColors.accent
        : hasErr
            ? AxisColors.rose
            : isAuth
                ? AxisColors.emerald
                : AxisColors.textMuted;

    final label = controller.isSyncing
        ? 'Sincronizando...'
        : hasErr
            ? 'Erro Sync'
            : isAuth
                ? 'Nuvem Ativa'
                : 'Local';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AxisRadius.sm),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AxisSpace.md),
        decoration: BoxDecoration(
          color: AxisColors.surface2,
          borderRadius: BorderRadius.circular(AxisRadius.md),
          border: Border.all(color: AxisColors.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AxisRadius.sm),
              ),
            ),
            const SizedBox(width: AxisSpace.sm),
            Text(
              label,
              style: TextStyle(
                color: color == AxisColors.textMuted
                    ? AxisColors.textSecondary
                    : color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AxisEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AxisEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return AxisCard(
      padding: const EdgeInsets.symmetric(
        vertical: AxisSpace.xxl,
        horizontal: AxisSpace.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AxisColors.surface2,
              borderRadius: BorderRadius.circular(AxisRadius.md),
              border: Border.all(color: AxisColors.border, width: 1),
            ),
            child: Icon(icon, color: AxisColors.textSecondary, size: 18),
          ),
          const SizedBox(height: AxisSpace.md),
          Text(
            title,
            style: const TextStyle(
              color: AxisColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AxisSpace.xs),
          Text(
            message,
            style: const TextStyle(
              color: AxisColors.textMuted,
              fontSize: 12.5,
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AxisSpace.lg),
            ElevatedButton.icon(
              onPressed: onAction,
              icon: const Icon(LucideIcons.plus, size: 15),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class CategoryIconBadge extends StatelessWidget {
  final String iconKey;
  final String colorHex;
  final double size;

  const CategoryIconBadge({
    super.key,
    required this.iconKey,
    required this.colorHex,
    this.size = 32,
  });

  @override
  Widget build(BuildContext context) {
    final color = AxisColors.fromHex(colorHex);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AxisColors.surface2,
        borderRadius: BorderRadius.circular(AxisRadius.md),
        border: Border.all(color: AxisColors.border, width: 1),
      ),
      child: Icon(
        AxisIcons.resolve(iconKey),
        size: size * 0.48,
        color: color,
      ),
    );
  }
}

Future<T?> showAdaptiveAxisSheet<T>({
  required BuildContext context,
  required Widget child,
  double maxWidth = 580,
}) {
  final isWide = MediaQuery.of(context).size.width >= 760;
  if (isWide) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AxisSpace.xl,
          vertical: AxisSpace.xl,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: MediaQuery.of(ctx).size.height * 0.9,
          ),
          child: child,
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (_, scrollController) => PrimaryScrollController(
          controller: scrollController,
          child: child,
        ),
      ),
    ),
  );
}
