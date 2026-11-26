import 'package:flutter/material.dart';

import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import 'app_card.dart';

/// Yönetim ve geçmiş satırlarının ortak kartı: satırlar arası ince çizgi.
class AppRowsCard extends StatelessWidget {
  const AppRowsCard({
    required this.children,
    super.key,
    this.indent = AppSpacing.medium,
  });

  final List<Widget> children;
  final double indent;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            Divider(height: 1, indent: indent, endIndent: AppSpacing.medium),
          children[i],
        ],
      ],
    ),
  );
}

/// Yönetim listesinin satırı (`Planı duraklat`, `Hesabı pasife al`, kırmızı
/// `Planı sil`).
class AppManageRow extends StatelessWidget {
  const AppManageRow({
    required this.icon,
    required this.label,
    required this.onTap,
    super.key,
    this.destructive = false,
    this.value,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool destructive;
  final String? value;

  /// Satırın simgesi 16 dp'de başlar; ayraç yazının hizasından (52).
  static const double dividerIndent =
      AppSpacing.medium + 20 + AppSpacing.medium;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final color = destructive ? theme.colorScheme.error : surfaces.ink;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.button + 4),
          child: Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.medium,
              right: AppSpacing.compact,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: destructive ? color : surfaces.inkMuted,
                ),
                const SizedBox(width: AppSpacing.medium),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(color: color),
                  ),
                ),
                if (value != null)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.small),
                    child: Text(
                      value!,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Icon(Icons.chevron_right, color: surfaces.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
