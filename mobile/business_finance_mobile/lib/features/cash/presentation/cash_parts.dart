import 'package:flutter/material.dart';

import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../debt_book/data/bank_catalog.dart';
import '../../debt_book/presentation/debt_book_parts.dart';

/// Kasa'nın Apple paleti: altındaki her şey zemin `#F2F2F7`, kenarsız beyaz
/// kart (koyu temada siyah zemin, `#1C1C1E` kart) okur. Yalnız Kasa'da
/// (`05-PLAN.md` §1; uygulama geneli K4).
class CashPalette extends StatelessWidget {
  const CashPalette({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.apple(
      AppSurfaces.of(context),
      theme.brightness,
    );
    return Theme(
      data: theme.copyWith(
        scaffoldBackgroundColor: surfaces.canvas,
        dividerColor: surfaces.border,
        dividerTheme: theme.dividerTheme.copyWith(color: surfaces.border),
        extensions: [
          for (final extension in theme.extensions.values)
            extension is AppSurfaces ? surfaces : extension,
        ],
      ),
      child: child,
    );
  }
}

/// Kasa'nın kartı: kenarsız, beyaz, büyük köşe. Bir grup, bir kap.
class CashCard extends StatelessWidget {
  const CashCard({
    required this.child,
    super.key,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    padding: padding,
    decoration: BoxDecoration(
      color: AppSurfaces.of(context).card,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: child,
  );
}

/// Kasa'nın yazı biçimi: boy ortak ölçüden, rakamlar sabit genişlikte.
TextStyle cashText(
  BuildContext context,
  double size, {
  FontWeight weight = FontWeight.w400,
  Color? color,
  double height = 1.3,
}) => TextStyle(
  fontSize: size,
  fontWeight: weight,
  height: height,
  letterSpacing: 0,
  color: color ?? AppSurfaces.of(context).ink,
  fontFeatures: AppTypography.tabularFigures,
);

/// Kuruşu sıfırsa yazılmayan tutar (`₺10.620`, `₺350,50`; pano 27).
String cashWholeAmount(String amount) => debtWholeAmount(amount);

/// Kartın dibindeki eylem satırı: simge ve ad, aralarında ince çizgi
/// (pano 30; nakit işleri ve bankadan gelecek aynı satırı kullanır).
class CashActionRow extends StatelessWidget {
  const CashActionRow({
    required this.actions,
    super.key,
    this.topBorder = true,
  });

  final List<CashAction> actions;
  final bool topBorder;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Container(
      decoration: topBorder
          ? BoxDecoration(
              border: Border(top: BorderSide(color: surfaces.border)),
            )
          : null,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, action) in actions.indexed) ...[
              if (index > 0)
                VerticalDivider(
                  width: 1,
                  indent: AppSpacing.step14,
                  endIndent: AppSpacing.step14,
                  color: surfaces.border,
                ),
              Expanded(
                child: InkWell(
                  key: action.key,
                  onTap: action.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.compact,
                      horizontal: AppSpacing.xSmall,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(action.icon, size: 22, color: surfaces.ink),
                        const SizedBox(height: AppSpacing.step6),
                        Text(
                          action.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: cashText(
                            context,
                            AppTextSizes.body,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class CashAction {
  const CashAction(this.icon, this.label, this.onTap, {this.key});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Key? key;
}

/// Paranın geleceği bankanın logosu (pano 29, L2); bankası bilinmeyen POS
/// ya da kişi baş harfiyle.
class CashBankMark extends StatelessWidget {
  const CashBankMark({
    required this.name,
    super.key,
    this.bankKey,
    this.size = AppSizes.menuButton,
  });

  final String name;
  final String? bankKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final key = bankKey;
    BankEntry? bank;
    if (key != null) {
      for (final entry in bankEntries) {
        if (entry.key == key) bank = entry;
      }
    }
    if (bank == null) {
      if (size == AppSizes.menuButton) return PersonInitials(name: name);
      return SizedBox.square(
        dimension: size,
        child: FittedBox(child: PersonInitials(name: name)),
      );
    }
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * AppRadius.logoRatio),
        child: Image.asset(
          bank.asset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

/// Günün sayım işareti: tik tuttu, kırmızı aşağı ok eksik, yeşil yukarı ok
/// fazla, boş halka sayılmadı (pano 33). Bilgi yalnız renkle taşınmaz.
class CashCountMark extends StatelessWidget {
  const CashCountMark({
    required this.sign,
    super.key,
    this.counted = true,
    this.size = AppSizes.cashDayMark,
  });

  /// −1 eksik, 0 tuttu, 1 fazla.
  final int sign;
  final bool counted;
  final double size;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    if (!counted) {
      return Container(
        width: size * 0.72,
        height: size * 0.72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: surfaces.borderStrong, width: 1.5),
        ),
      );
    }
    final (color, icon, label) = switch (sign) {
      < 0 => (colors.expense, Icons.arrow_downward, 'Eksik'),
      > 0 => (colors.income, Icons.arrow_upward, 'Fazla'),
      _ => (colors.income, Icons.check, 'Tuttu'),
    };
    return Semantics(
      label: label,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, size: size * 0.66, color: surfaces.card),
      ),
    );
  }
}

/// Bölüm başlığının sağındaki sessiz bağlantı (`Günler ›`, `Tümü ›`).
class CashMoreLink extends StatelessWidget {
  const CashMoreLink({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppSurfaces.of(context).inkMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.button),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: cashText(
                context,
                AppTextSizes.compact,
                weight: FontWeight.w600,
                color: muted,
              ),
            ),
            Icon(Icons.chevron_right, size: 20, color: muted),
          ],
        ),
      ),
    );
  }
}
