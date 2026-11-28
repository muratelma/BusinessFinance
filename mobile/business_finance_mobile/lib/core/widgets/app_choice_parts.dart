import 'package:flutter/material.dart';

import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_typography.dart';

/// Seçim panellerinin ortak parçaları (Tekrarlayanlar'ın Vade / Bitiş /
/// Tekrar panelleri ve borç-alacağın `Kaydı düzenle` panelleri; 27 Kasım
/// 2026'da tek yere alındı: borç-alacak kendi büyük ve kalın kopyalarını
/// kurmuştu). Başlık 22/700 + soru 14 soluk, gri özet 14/600, bölüm adı
/// 14/600, seçenek kartı 16 köşe ve 15/600, ayın günü ızgarası.

class AppSheetTitle extends StatelessWidget {
  const AppSheetTitle({required this.title, required this.subtitle, super.key});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xxSmall),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppSurfaces.of(context).inkMuted,
          ),
        ),
      ],
    );
  }
}

/// Seçimin sonucu: gri zeminde simgeli tek cümle.
class AppChoiceSummary extends StatelessWidget {
  const AppChoiceSummary({
    required this.text,
    super.key,
    this.icon = Icons.event_repeat,
  });

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.compact,
          vertical: AppSpacing.step10,
        ),
        decoration: BoxDecoration(
          color: surfaces.cardMuted,
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: surfaces.ink),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppChoiceLabel extends StatelessWidget {
  const AppChoiceLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AppSpacing.medium,
      bottom: AppSpacing.small,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppSurfaces.of(context).ink,
      ),
    ),
  );
}

class AppChoiceNote extends StatelessWidget {
  const AppChoiceNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.compact),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppSurfaces.of(context).inkMuted),
    ),
  );
}

/// İki seçenek kartı: radyo, ad ve alt yazı; seçili kartta koyu çerçeve ve
/// kartın içinde ek içerik.
class AppRadioCard extends StatelessWidget {
  const AppRadioCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    super.key,
    this.children = const [],
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius = BorderRadius.circular(AppRadius.field);
    return Material(
      color: surfaces.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? surfaces.ink : surfaces.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.compact),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                selected: selected,
                button: true,
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selected ? surfaces.ink : surfaces.inkFaint,
                    ),
                    const SizedBox(width: AppSpacing.compact),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: AppTextSizes.compact,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: surfaces.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Ayın günleri: gri takvim kutusunda yedi sütun; seçili gün koyu daire.
class AppMonthDayGrid extends StatelessWidget {
  const AppMonthDayGrid({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.small),
      decoration: BoxDecoration(
        color: surfaces.cardMuted,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / 7;
          return Wrap(
            children: [
              for (var day = 1; day <= 31; day++)
                SizedBox(
                  width: width,
                  height: AppSizes.button - AppSpacing.small,
                  child: Center(
                    child: Semantics(
                      button: true,
                      selected: day == selected,
                      label: 'Ayın $day. günü',
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => onSelected(day),
                        radius: AppSizes.rowButton / 2,
                        child: Container(
                          width: AppSizes.rowButton,
                          height: AppSizes.rowButton,
                          alignment: Alignment.center,
                          decoration: day == selected
                              ? BoxDecoration(
                                  color: surfaces.ink,
                                  shape: BoxShape.circle,
                                )
                              : null,
                          child: Text(
                            '$day',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: day == selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: day == selected
                                  ? surfaces.card
                                  : surfaces.ink,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
