import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_finance_icons.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../core/widgets/app_summary_card.dart';
import '../data/planning_models.dart';
import '../subscriptions/service_catalog.dart';

/// Tekrarlayan plan ve aboneliğin ortak parçaları (24 Kasım 2026 panoları,
/// `tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/tur-3/`).

/// Ayın günü ve Türkçe eki: `5'i`, `6'sı`, `10'u`, `27'si`.
String dayWithSuffix(int day) {
  const byLast = {
    0: "'u",
    1: "'i",
    2: "'si",
    3: "'ü",
    4: "'ü",
    5: "'i",
    6: "'sı",
    7: "'si",
    8: "'i",
    9: "'u",
  };
  if (day == 10 || day == 30) return "$day'u";
  if (day == 20) return "$day'si";
  return '$day${byLast[day % 10]!}';
}

/// Ritim cümlesi, küçük harfle (kartın üst satırında kategoriden sonra
/// gelir): `her ayın 5'i`, `her hafta Pazartesi`, `her yıl 5 Mart`.
String recurringRhythm(RecurringTransactionItem plan) {
  final start = DateTime.tryParse(plan.startDate);
  if (start == null) return plan.frequency;
  final day = plan.dayOfMonth ?? start.day;
  return switch (plan.frequency) {
    'daily' => 'her gün',
    'weekly' => 'her hafta ${DateText.weekdays[start.weekday - 1]}',
    'monthly' => 'her ayın ${dayWithSuffix(day)}',
    'quarterly' => 'üç ayda bir, ayın ${dayWithSuffix(day)}',
    'yearly' => 'her yıl ${DateText.dayMonth(plan.startDate)}',
    'selected-months' => 'seçilen aylarda, ayın ${dayWithSuffix(day)}',
    _ => plan.frequency,
  };
}

/// Sıklığın kısa adı: `Aylık`, `Yıllık`, `Üç ayda bir`.
String frequencyLabel(String frequency) => switch (frequency) {
  'daily' => 'Günlük',
  'weekly' => 'Haftalık',
  'monthly' => 'Aylık',
  'quarterly' => 'Üç ayda bir',
  'yearly' => 'Yıllık',
  'selected-months' => 'Seçilen aylarda',
  _ => frequency,
};

/// Tutarın yanındaki dönem: `/ ay`, `/ yıl`; aboneliğin kartında yazılır.
String? perPeriodLabel(String frequency) => switch (frequency) {
  'monthly' => '/ ay',
  'yearly' => '/ yıl',
  'weekly' => '/ hafta',
  'quarterly' => '/ 3 ay',
  _ => null,
};

/// Planın işareti: abonelikte hizmetin logosu, planda kategori simgesi
/// (gelirde yeşil ok). Duran plan soluk çizilir.
class RecurringMark extends StatelessWidget {
  const RecurringMark({
    required this.plan,
    required this.categoryName,
    super.key,
    this.size = AppSizes.menuButton,
    this.dimmed = false,
  });

  final RecurringTransactionItem plan;
  final String? categoryName;
  final double size;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    if (plan.serviceKey case final key?) {
      return ServiceMark(
        serviceKey: key,
        name: plan.description,
        size: size,
        dimmed: dimmed,
      );
    }
    final income = plan.kind == 'income';
    return AppIconCapsule(
      icon: income
          ? Icons.south_west
          : AppFinanceIcons.forCategory(categoryName ?? ''),
      size: size,
      tone: dimmed
          ? AppStatusTone.cancelled
          : income
          ? AppStatusTone.income
          : null,
    );
  }
}

enum RecurringStripKind { trial, paused, ending }

/// Kimlik kartının içindeki durum şeridi: deneme (sıcak ton), duraklatıldı
/// ve bitiş (gri). Tek satırdır; uzun metin yazılmaz.
class RecurringStrip extends StatelessWidget {
  const RecurringStrip({required this.kind, required this.text, super.key});

  final RecurringStripKind kind;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final (fg, bg, icon) = switch (kind) {
      RecurringStripKind.trial => (
        colors.onTrialContainer,
        colors.trialContainer,
        Icons.hourglass_bottom,
      ),
      RecurringStripKind.paused => (
        surfaces.inkMuted,
        surfaces.cardMuted,
        Icons.pause,
      ),
      RecurringStripKind.ending => (
        surfaces.ink,
        surfaces.cardMuted,
        Icons.flag_outlined,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.compact,
        vertical: AppSpacing.small,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: kind == RecurringStripKind.ending ? surfaces.inkMuted : fg,
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: kind == RecurringStripKind.ending
                    ? FontWeight.w500
                    : FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Planın ya da aboneliğin kimlik kartı: işaret; ritim, büyük tutar ve
/// kaynak; varsa durum şeridi. Kart tek katlıdır (ayraç ve hücre yoktur).
class RecurringIdentityCard extends StatelessWidget {
  const RecurringIdentityCard({
    required this.mark,
    required this.kind,
    required this.amount,
    required this.dayLabel,
    required this.dayValue,
    required this.sourceLabel,
    required this.sourceValue,
    required this.sourceIcon,
    super.key,
    this.currency = 'TRY',
    this.effect,
    this.perPeriod,
    this.strip,
    this.dimmed = false,
  });

  final Widget mark;

  /// Tutarın üstündeki küçük etiket: `Abonelik`, kategori ya da `Gelir`.
  final String kind;

  /// Boşsa (iptal edilecek deneme) tutar yerine `Ücret girilmedi` yazar.
  final String? amount;
  final String currency;
  final AppMoneyEffect? effect;
  final String? perPeriod;

  /// Gri bölümün iki hücresi: ödeme günü ve kaynak.
  final String dayLabel;
  final String dayValue;
  final String sourceLabel;
  final String sourceValue;
  final IconData sourceIcon;
  final Widget? strip;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final helper = AppSummaryCard.helperStyle(context);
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
          // Üst kat: kimlik ve tutar.
          Padding(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: MergeSemantics(
              child: Row(
                children: [
                  mark,
                  const SizedBox(width: AppSpacing.compact),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kind, style: helper),
                        if (amount == null)
                          Text(
                            'Ücret girilmedi',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: surfaces.inkMuted,
                            ),
                          )
                        else
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.end,
                            spacing: AppSpacing.step6,
                            children: [
                              AppMoneyText(
                                amount: amount!,
                                currency: currency,
                                effect: dimmed ? null : effect,
                                size: AppMoneySize.hero,
                                style: dimmed
                                    ? TextStyle(color: surfaces.inkMuted)
                                    : null,
                              ),
                              if (perPeriod != null)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.xSmall,
                                  ),
                                  child: Text(perPeriod!, style: helper),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Alt kat: kartın devamı olan gri bölüm (25 Kasım 2026, D1).
          Container(
            color: surfaces.cardMuted,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.medium,
              vertical: AppSpacing.compact,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // İki hücre eşit genişlikte; uzun değer iki satıra iner
                // (kullanıcı, 25 Kasım 2026).
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _InfoCell(
                        icon: Icons.event_repeat,
                        label: dayLabel,
                        value: dayValue,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.compact),
                    Expanded(
                      child: _InfoCell(
                        icon: sourceIcon,
                        label: sourceLabel,
                        value: sourceValue,
                      ),
                    ),
                  ],
                ),
                if (strip != null) ...[
                  const SizedBox(height: AppSpacing.compact),
                  strip!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gri bölümün hücresi: iki satırı kapsayan simge kapsülü, küçük etiket ve
/// kalın değer.
class _InfoCell extends StatelessWidget {
  const _InfoCell({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  static double get _lead => AppSizes.rowButton - AppSpacing.xSmall;

  static TextStyle? _labelStyle(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall?.copyWith(
        fontSize: AppTextSizes.micro,
        color: AppSurfaces.of(context).inkMuted,
      );

  static TextStyle? _valueStyle(BuildContext context) => Theme.of(
    context,
  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.3);

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return MergeSemantics(
      child: Row(
        children: [
          Container(
            width: _lead,
            height: _lead,
            decoration: BoxDecoration(
              color: surfaces.card,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: surfaces.inkMuted),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _labelStyle(context)),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _valueStyle(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Zaman çizelgesindeki bir vade.
class RecurringDueRowData {
  const RecurringDueRowData({
    required this.date,
    required this.title,
    required this.status,
    required this.late,
    this.amount,
    this.action,
    this.onTap,
  });

  final String date;
  final String title;
  final String status;
  final bool late;
  final String? amount;
  final String? action;
  final VoidCallback? onTap;
}

/// Açık vadeler: Planlananlar'ın zaman çizelgesi (gün yaprağı, çizgi, nokta;
/// ad ve durum; tutar ve kısa eylem). Tek vadede nokta çizilmez: tek başına
/// boş daire bir seçim düğmesi gibi okunuyordu.
class RecurringDueTimeline extends StatelessWidget {
  const RecurringDueTimeline({
    required this.rows,
    super.key,
    this.currency = 'TRY',
  });

  final List<RecurringDueRowData> rows;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.compact,
        AppSpacing.xSmall,
        AppSpacing.medium,
        AppSpacing.xSmall,
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: _textStart),
                child: Divider(height: 1, thickness: 1, color: surfaces.border),
              ),
            _DueRow(
              row: rows[i],
              currency: currency,
              first: i == 0,
              last: i == rows.length - 1,
              dot: rows.length > 1,
            ),
          ],
        ],
      ),
    );
  }

  /// Yazının başladığı yer: yaprak (28) + ara + çizgi sütunu (14) + ara.
  static const double _textStart =
      28 + AppSpacing.xxSmall + 14 + AppSpacing.small;
}

class _DueRow extends StatelessWidget {
  const _DueRow({
    required this.row,
    required this.currency,
    required this.first,
    required this.last,
    required this.dot,
  });

  final RecurringDueRowData row;
  final String currency;
  final bool first;
  final bool last;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final due = DateTime.tryParse(row.date);
    final dayColor = row.late ? colors.expense : surfaces.ink;
    return Semantics(
      button: row.onTap != null,
      label: [
        DateText.dayMonthYear(row.date),
        row.title,
        row.status,
        if (row.amount != null) MoneyText.format(row.amount!, currency),
        ?row.action,
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: row.onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 28,
                // Tek satırda yaprak satırın dikey ortasında; çok satırda
                // başlıkla aynı hizadan başlar (kullanıcı, 25 Kasım 2026).
                child: Padding(
                  padding: dot
                      ? const EdgeInsets.only(top: AppSpacing.step10)
                      : EdgeInsets.zero,
                  child: Column(
                    mainAxisAlignment: dot
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.center,
                    children: [
                      Text(
                        '${due?.day ?? ''}',
                        style: TextStyle(
                          fontSize: AppTextSizes.section,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                          fontFeatures: AppTypography.tabularFigures,
                          color: dayColor,
                        ),
                      ),
                      if (due != null)
                        Text(
                          DateText.shortMonths[due.month - 1],
                          style: TextStyle(
                            fontSize: AppTextSizes.micro,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            color: surfaces.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (dot) ...[
                const SizedBox(width: AppSpacing.xxSmall),
                SizedBox(
                  width: 14,
                  child: CustomPaint(
                    painter: _LinePainter(
                      first: first,
                      last: last,
                      ink: dayColor,
                      line: surfaces.border,
                      fill: surfaces.card,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
              ] else
                const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.step10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxSmall),
                      Text(
                        row.status,
                        style: theme.textTheme.bodySmall?.copyWith(
                          height: 1.35,
                          color: row.late ? colors.expense : null,
                          fontWeight: row.late ? FontWeight.w600 : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (row.amount != null)
                    AppMoneyText(
                      amount: row.amount!,
                      currency: currency,
                      size: AppMoneySize.row,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  if (row.action != null) ...[
                    const SizedBox(height: AppSpacing.xxSmall),
                    Text(
                      '${row.action} ›',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: AppTextSizes.caption,
                        fontWeight: FontWeight.w600,
                        color: colors.neutral,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.first,
    required this.last,
    required this.ink,
    required this.line,
    required this.fill,
  });

  final bool first;
  final bool last;
  final Color ink;
  final Color line;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    const y = 21.0;
    canvas.drawLine(
      Offset(x, first ? y : 0),
      Offset(x, last ? y : size.height),
      Paint()
        ..color = line
        ..strokeWidth = 2,
    );
    canvas.drawCircle(Offset(x, y), 5, Paint()..color = fill);
    canvas.drawCircle(
      Offset(x, y),
      5,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.first != first ||
      old.last != last ||
      old.ink != ink ||
      old.line != line ||
      old.fill != fill;
}

/// Yönetim ve geçmiş satırlarının ortak kartı: satırlar arası ince çizgi.
class RecurringRowsCard extends StatelessWidget {
  const RecurringRowsCard({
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

/// Yönetim listesinin satırı (`Planı duraklat`, kırmızı `Planı sil`).
class RecurringManageRow extends StatelessWidget {
  const RecurringManageRow({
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

/// Kartın içindeki tek satırlık boş durum (`Henüz ödeme yok.`).
class RecurringEmptyRow extends StatelessWidget {
  const RecurringEmptyRow({required this.icon, required this.text, super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        children: [
          Icon(icon, size: 20, color: surfaces.inkMuted),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: surfaces.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Vadenin durumu: `19 gün gecikti`, `Bugün`, `Yarın`, `11 gün sonra`.
String dueStatus(String iso, DateTime today) {
  final due = DateTime.tryParse(iso);
  if (due == null) return '';
  final days = DateUtils.dateOnly(
    due,
  ).difference(DateUtils.dateOnly(today)).inDays;
  if (days < 0) return '${-days} gün gecikti';
  if (days == 0) return 'Bugün';
  if (days == 1) return 'Yarın';
  return '$days gün sonra';
}

/// Denemedeki aboneliğin `Deneme` etiketi: liste satırı ve Planlananlar'ın
/// deneme bitişi satırı.
class RecurringTrialTag extends StatelessWidget {
  const RecurringTrialTag({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppFinanceColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: AppSpacing.xxSmall,
      ),
      decoration: BoxDecoration(
        color: colors.trialContainer,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'Deneme',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.onTrialContainer,
        ),
      ),
    );
  }
}
