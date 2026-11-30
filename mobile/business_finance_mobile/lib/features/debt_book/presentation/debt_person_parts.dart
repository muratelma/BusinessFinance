import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_summary_card.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';

/// Kişi ve kayıt sayfasının ortak parçaları (`05-EKRAN-TASARIMI.md`
/// §6.25–§6.38): taraf rozeti, özet kartı, kısa işlem kutuları, açık kalem
/// satırı, defter satırı. Renk kuralı tektir: yeşil ↙ kişinin size borcu
/// tarafı (satış, verilen borç, tahsilat), kırmızı ↗ sizin borcunuz tarafı
/// (alım, alınan borç, ödeme). Tutarlar renksizdir; kırmızı yazı gecikmedir.

/// Tarafın rengi.
Color debtSideColor(BuildContext context, DebtSide side) {
  final colors = AppFinanceColors.of(context);
  return side == DebtSide.receivable ? colors.income : colors.expense;
}

/// Satırın simgesi ve köşesinde taraf rozeti; taksitli kayıtta halka.
class DebtSideMark extends StatelessWidget {
  const DebtSideMark({
    required this.icon,
    required this.side,
    super.key,
    this.paid = 0,
    this.count = 0,
    this.person,
    this.mark,
  });

  final IconData icon;
  final DebtSide side;

  /// Simge yerine çizilen işaret (₺'li para, halka); taraf rozeti üstünde.
  final Widget? mark;

  /// Taksitli kayıtta ödenen ve toplam taksit (halka); yoksa düz kapsül.
  final int paid;
  final int count;

  /// Verilirse simge yerine kişinin baş harf dairesi (panel başlığı).
  final String? person;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final receivable = side == DebtSide.receivable;
    final Widget base = mark != null
        ? mark!
        : person != null
        ? PersonInitials(name: person!)
        : count > 0
        ? DebtInstallmentMark(icon: icon, paid: paid, count: count)
        : AppIconCapsule(icon: icon);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: AppSizes.menuButton,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            base,
            Positioned(
              right: -AppSpacing.xxSmall,
              bottom: -AppSpacing.xxSmall,
              child: Container(
                width: AppSizes.sideBadge,
                height: AppSizes.sideBadge,
                decoration: BoxDecoration(
                  color: debtSideColor(context, side),
                  shape: BoxShape.circle,
                  border: Border.all(color: surfaces.card, width: 2),
                ),
                child: Icon(
                  receivable ? Icons.south_west : Icons.north_east,
                  size: AppSizes.sideBadgeIcon,
                  color: surfaces.card,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Özet kartının gri bölümündeki hücre.
class DebtInfoCell {
  const DebtInfoCell({
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.alert = false,
  });

  final IconData icon;
  final Color? iconColor;
  final String label;
  final String value;

  /// Değer gecikmenin rengiyle.
  final bool alert;
}

/// Kişinin ya da kaydın özet kartı: üst katta işaret, küçük etiket (ve
/// isteğe bağlı kişi bağlantısı), büyük tutar; gri alt katta iki hücre.
/// [rows] verilirse kart gri katın altında satırlarla sürer (yeni kaydın
/// özeti: taksitler aynı kartta, 30 Kasım 2026); [footer] en alttaki satır.
class DebtSummaryCard extends StatelessWidget {
  const DebtSummaryCard({
    required this.leading,
    required this.kind,
    required this.amount,
    required this.cells,
    super.key,
    this.link,
    this.onLink,
    this.rows = const [],
    this.footer,
  });

  final List<Widget> rows;
  final Widget? footer;

  final Widget leading;
  final String kind;
  final String amount;
  final List<DebtInfoCell> cells;

  /// Etiketin yanında dokunulan ad (`Okan Kaya ›`).
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final helper = AppSummaryCard.helperStyle(context);
    Widget cell(DebtInfoCell value) => Row(
      children: [
        AppIconCapsule(
          icon: value.icon,
          size: AppSizes.infoCapsule,
          iconColor: value.iconColor,
        ),
        const SizedBox(width: AppSpacing.xSmall),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: helper?.copyWith(fontSize: AppTextSizes.micro),
              ),
              Text(
                value.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: AppTextSizes.caption,
                  fontWeight: FontWeight.w700,
                  fontFeatures: AppTypography.tabularFigures,
                  color: value.alert ? colors.expense : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    Widget single(DebtInfoCell value) => Row(
      children: [
        AppIconCapsule(
          icon: value.icon,
          size: AppSizes.infoCapsule,
          iconColor: value.iconColor,
        ),
        const SizedBox(width: AppSpacing.small),
        Expanded(
          child: Text(
            value.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: helper?.copyWith(fontSize: AppTextSizes.caption),
          ),
        ),
        const SizedBox(width: AppSpacing.small),
        Text(
          value.value,
          maxLines: 1,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: AppTextSizes.caption,
            fontWeight: FontWeight.w700,
            fontFeatures: AppTypography.tabularFigures,
            color: value.alert ? colors.expense : null,
          ),
        ),
      ],
    );
    final linkLabel = link;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surfaces.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: surfaces.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Row(
              children: [
                leading,
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              kind,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: helper,
                            ),
                          ),
                          if (linkLabel != null) ...[
                            Text(' · ', style: helper),
                            Flexible(
                              child: InkWell(
                                onTap: onLink,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        linkLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: helper?.copyWith(
                                          color: colors.neutral,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      size: AppTextSizes.row,
                                      color: colors.neutral,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      AppMoneyText(
                        amount: amount,
                        currency: 'TRY',
                        size: AppMoneySize.hero,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (cells.isNotEmpty)
            Container(
              color: surfaces.cardMuted,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.step10,
              ),
              // Tek bilgide tek satır: solda simge ve ad, sağda değer
              // (pano 41 G2, 27 Kasım 2026); yarım dolu iki hücre gibi
              // durmaz.
              child: cells.length == 1
                  ? single(cells.single)
                  : Row(
                      children: [
                        for (final (index, value) in cells.indexed) ...[
                          if (index > 0)
                            const SizedBox(width: AppSpacing.compact),
                          Expanded(child: cell(value)),
                        ],
                      ],
                    ),
            ),
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              const Divider(
                height: 1,
                indent: debtRowTextInset,
                endIndent: AppSpacing.medium,
              ),
            row,
          ],
          if (footer != null) ...[const Divider(height: 1), footer!],
        ],
      ),
    );
  }
}

/// Kısa işlem kutusu: renkli simge, ad ve tek satır alt yazı.
class DebtQuickTile extends StatelessWidget {
  const DebtQuickTile({
    required this.icon,
    required this.label,
    required this.hint,
    required this.onTap,
    super.key,
    this.iconColor,
    this.glyph,
    this.centered = false,
  });

  final IconData icon;
  final String label;
  final String hint;
  final Color? iconColor;

  /// Simgenin yerine çizilen işaret (halka, ₺'li para); `Ne oldu?`
  /// seçenekleri kaydın her yerdeki işaretini gösterir.
  final Widget? glyph;
  final VoidCallback? onTap;

  /// Tam satırda içerik ortada (`Kredi çektim`).
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final texts = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall,
        ),
        if (hint.isNotEmpty)
          Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: surfaces.inkMuted,
              fontSize: AppTextSizes.micro,
            ),
          ),
      ],
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: '$label. $hint',
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: Material(
          color: surfaces.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.field),
            side: BorderSide(color: surfaces.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            // En az kutunun boyu; büyük yazıda iki satır sığsın diye büyür.
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.quickTile),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.step10,
                  vertical: AppSpacing.step6,
                ),
                child: Row(
                  mainAxisAlignment: centered
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    glyph ??
                        Icon(icon, size: AppSpacing.step20, color: iconColor),
                    const SizedBox(width: AppSpacing.step6),
                    if (centered)
                      Flexible(child: texts)
                    else
                      Expanded(child: texts),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kişi sayfasının dört kutusu ve sağda iki satır boyu `Diğer` (Ü3): sol
/// sütun yeşil (Tahsilat, Satış), sağ sütun kırmızı (Ödeme, Alım).
class DebtPersonActions extends StatelessWidget {
  const DebtPersonActions({
    required this.onCollect,
    required this.onPay,
    required this.onSale,
    required this.onPurchase,
    required this.onMore,
    super.key,
  });

  final VoidCallback? onCollect;
  final VoidCallback? onPay;
  final VoidCallback? onSale;
  final VoidCallback? onPurchase;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final green = debtSideColor(context, DebtSide.receivable);
    final red = debtSideColor(context, DebtSide.payable);
    Widget pair(Widget a, Widget b) => Row(
      children: [
        Expanded(child: a),
        const SizedBox(width: AppSpacing.small),
        Expanded(child: b),
      ],
    );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                pair(
                  DebtQuickTile(
                    icon: Icons.south_west,
                    iconColor: green,
                    label: 'Tahsilat',
                    hint: 'Para aldım',
                    onTap: onCollect,
                  ),
                  DebtQuickTile(
                    icon: Icons.north_east,
                    iconColor: red,
                    label: 'Ödeme',
                    hint: 'Para verdim',
                    onTap: onPay,
                  ),
                ),
                const SizedBox(height: AppSpacing.small),
                pair(
                  DebtQuickTile(
                    icon: Icons.sell_outlined,
                    iconColor: green,
                    label: 'Satış',
                    hint: 'Veresiye',
                    onTap: onSale,
                  ),
                  DebtQuickTile(
                    icon: Icons.shopping_bag_outlined,
                    iconColor: red,
                    label: 'Alım',
                    hint: 'Vadeli',
                    onTap: onPurchase,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Semantics(
            button: true,
            label: 'Diğer işlemler',
            excludeSemantics: true,
            child: Material(
              color: surfaces.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.field),
                side: BorderSide(color: surfaces.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onMore,
                child: SizedBox(
                  width: AppSizes.catalogTile,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.more_horiz, color: surfaces.ink),
                      const SizedBox(height: AppSpacing.xxSmall),
                      Text(
                        'Diğer',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bölüm başlığının sağındaki soluk `Bugün 27 Kasım`.
class DebtTodayLabel extends StatelessWidget {
  const DebtTodayLabel(this.today, {super.key});

  final DateTime today;

  @override
  Widget build(BuildContext context) => Text(
    'Bugün ${DateText.dayMonth(_iso(today))}',
    style: Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: AppSurfaces.of(context).inkMuted),
  );

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}

/// Kişinin açık kalemi (satış/alım ya da borç para): ana listenin satırı,
/// simgede taraf rozeti; sağ altta gecikme (gün), vade ya da `Vadesiz`.
class DebtOpenLineRow extends StatelessWidget {
  const DebtOpenLineRow({
    required this.line,
    required this.today,
    super.key,
    this.onTap,
  });

  final CounterpartyOpenLine line;
  final DateTime today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final due = line.dueDate == null ? null : DateTime.tryParse(line.dueDate!);
    final day = DateTime(today.year, today.month, today.day);
    final late = due != null && due.isBefore(day);
    final state = due == null
        ? 'Vadesiz'
        : late
        ? '${day.difference(due).inDays} gün gecikti'
        : DateText.dayMonth(line.dueDate!);
    final icon = line.isLoan
        ? (line.side == DebtSide.receivable
              ? Icons.volunteer_activism_outlined
              : Icons.payments_outlined)
        : (line.side == DebtSide.receivable
              ? Icons.sell_outlined
              : Icons.shopping_bag_outlined);
    return DebtRowFrame(
      leading: DebtSideMark(icon: icon, side: line.side),
      title: line.title,
      trailing: DebtRowAmount(line.open),
      subtitle: Text(
        line.kindLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: small,
      ),
      subtitleTrailing: Text(
        state,
        style: late
            ? small?.copyWith(
                color: colors.expense,
                fontWeight: FontWeight.w600,
              )
            : small,
      ),
      onTap: onTap,
      semanticLabel: [
        line.title,
        MoneyText.format(line.open, 'TRY'),
        line.kindLabel,
        state,
      ].join('. '),
    );
  }
}

/// Kartın son satırı: gizli kalanları söyler (`2 taksit daha · son taksit
/// 15 Mart 2027 ›`; Y1, §6.34).
class DebtMoreRow extends StatelessWidget {
  const DebtMoreRow({
    required this.label,
    required this.onTap,
    super.key,
    this.detail,
  });

  /// Gizli kalanların sayısı (`2 taksit daha`); koyu.
  final String label;

  /// Yanındaki soluk bilgi (`son taksit 15 Mart 2027`).
  final String? detail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final style = theme.textTheme.bodyMedium;
    return Semantics(
      button: onTap != null,
      label: [label, ?detail].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.button),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: AppSpacing.compact,
            ),
            // Ortalı yazı ve hemen yanında ok (kullanıcı, 27 Kasım 2026):
            // ok kartın kenarında kalınca yazıdan kopuk görünüyordu.
            child: Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: label,
                      style: style?.copyWith(
                        color: surfaces.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (detail != null)
                      TextSpan(
                        text: ' · $detail',
                        style: style?.copyWith(color: surfaces.inkMuted),
                      ),
                    // Dokunulmayan satırda ok yok (yeni kredinin önizlemesi).
                    if (onTap != null)
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.xSmall,
                          ),
                          child: Icon(
                            Icons.chevron_right,
                            size: AppSpacing.step20,
                            color: surfaces.ink,
                          ),
                        ),
                      ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Defter satırı (veresiye defteri, H2): taraf rozetli simge, ad, tür ve
/// gün; sağda kişinin hesabına etkisi (`+₺1.200,00`) ve altında o
/// hareketten sonra kalan.
class DebtLedgerRow extends StatelessWidget {
  const DebtLedgerRow({
    required this.icon,
    required this.side,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.increases,
    super.key,
    this.balanceAfter,
    this.cancelled = false,
    this.onTap,
    this.mark,
  });

  final IconData icon;
  final DebtSide side;

  /// Simge yerine çizilen işaret (₺'li para, halka).
  final Widget? mark;
  final String title;
  final String subtitle;
  final String amount;

  /// Kişinin size borcunu artırıyor mu (artı işaret); `false` azaltıyor.
  final bool increases;

  /// Hareketten sonra kalan (artı kişinin size borcu, eksi sizin borcunuz);
  /// bilinmiyorsa yazılmaz.
  final String? balanceAfter;
  final bool cancelled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final sign = increases ? '+' : '−';
    final value = '$sign${MoneyText.format(amount, 'TRY')}';
    final after = balanceAfter;
    final rest = after == null
        ? null
        : (double.tryParse(after) ?? 0) < 0
        ? 'Borcunuz ${debtWholeAmount(after.replaceFirst('-', ''))}'
        : 'Kalan ${debtWholeAmount(after)}';
    return Semantics(
      button: onTap != null,
      label: [title, subtitle, value, ?rest].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.compact,
          ),
          child: Opacity(
            opacity: cancelled ? 0.5 : 1,
            child: Row(
              children: [
                DebtSideMark(icon: icon, side: side, mark: mark),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: surfaces.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTypography.tabularFigures,
                        decoration: cancelled
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (rest != null)
                      Text(
                        rest,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: surfaces.inkMuted,
                          fontFeatures: AppTypography.tabularFigures,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Satırları ayraçla dizen kart (hareketler).
class DebtRowsCard extends StatelessWidget {
  const DebtRowsCard({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0)
              Divider(
                height: 1,
                indent: AppIconCapsule.rowInset,
                color: surfaces.border,
              ),
            child,
          ],
        ],
      ),
    );
  }
}
