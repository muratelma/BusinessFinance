import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_date_leaf.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';

/// Kaydın bütün taksitleri (pano 39 B, 27 Kasım 2026): üstte ilerleme
/// (alınan / ödenen sayısı, kalan ve parçalı çubuk), yıllara bölünmüş tarih
/// yapraklı satırlar ve geçmişle gelecek arasında `Bugün` çizgisi. Kapanan
/// taksit soluktur; durumu yeşil tik, kapandığı gün ve hesaptır. Tutar
/// satırın üst satırında durur (kullanıcı kararı).
class DebtSchedulePage extends StatelessWidget {
  const DebtSchedulePage({
    required this.record,
    required this.today,
    super.key,
  });

  final DebtRecordData record;
  final DateTime today;

  bool get _receivable => record.side == DebtSide.receivable;

  DateTime get _day => DateTime(today.year, today.month, today.day);

  /// Taksidi kapatan ödemenin hesabının adı (kaydın ödemelerinden).
  String? _accountName(String? accountId) {
    if (accountId == null) return null;
    for (final closing in record.closings) {
      if (closing.accountId == accountId && closing.sourceName != null) {
        return closing.sourceName;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final items = record.installments;
    final dated = [
      for (final item in items)
        if (item.dueDate != null) item,
    ];
    final undated = [
      for (final item in items)
        if (item.dueDate == null) item,
    ];
    final years = <int, List<DebtRecordInstallment>>{};
    for (final item in dated) {
      years.putIfAbsent(DateTime.parse(item.dueDate!).year, () => []).add(item);
    }
    // `Bugün` çizgisi bugünden sonraki ilk açık taksidin önüne girer.
    final firstFuture = dated
        .where(
          (item) =>
              !item.isPaid && !DateTime.parse(item.dueDate!).isBefore(_day),
        )
        .firstOrNull;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Taksitler',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: ListView(
                padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
                children: [
                  _Progress(record: record, receivable: _receivable),
                  for (final entry in years.entries) ...[
                    const SizedBox(height: AppGaps.section),
                    AppSectionHeader(title: '${entry.key}'),
                    DebtSectionCard(
                      children: [
                        for (final item in entry.value) ...[
                          if (identical(item, firstFuture) &&
                              item != dated.first)
                            _TodayLine(today: _day),
                          _row(context, item),
                        ],
                      ],
                    ),
                  ],
                  if (undated.isNotEmpty) ...[
                    const SizedBox(height: AppGaps.section),
                    const AppSectionHeader(title: 'Vadesiz'),
                    DebtSectionCard(
                      children: [
                        for (final item in undated) _row(context, item),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, DebtRecordInstallment item) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final due = item.dueDate == null ? null : DateTime.parse(item.dueDate!);
    final paid = item.isPaid;
    final late = !paid && due != null && due.isBefore(_day);
    final Widget subtitle;
    final String state;
    if (paid) {
      final parts = [
        if (item.paymentDate != null) DateText.dayMonth(item.paymentDate!),
        ?_accountName(item.paymentAccountId),
      ];
      state = parts.isEmpty
          ? (_receivable ? 'Alındı' : 'Ödendi')
          : parts.join(' · ');
      subtitle = Row(
        children: [
          Icon(Icons.check_circle, size: 14, color: colors.income),
          const SizedBox(width: AppSpacing.xSmall),
          Flexible(
            child: Text(
              state,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          ),
        ],
      );
    } else {
      final timing = due == null
          ? null
          : late
          ? '${_day.difference(due).inDays} gün gecikti'
          : due == _day
          ? 'Bugün'
          : '${due.difference(_day).inDays} gün sonra';
      final partly = item.isPartlyPaid
          ? '${debtWholeAmount(item.paidAmount)} '
                '${_receivable ? 'alındı' : 'ödendi'}'
          : null;
      state = [?timing, ?partly].join(' · ');
      subtitle = Text(
        state,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: late
            ? small?.copyWith(
                color: colors.expense,
                fontWeight: FontWeight.w600,
              )
            : small,
      );
    }
    final amount = paid ? item.amount : item.openAmount;
    return DebtRowFrame(
      leading: due == null
          ? const SizedBox(width: AppSizes.menuButton)
          : Opacity(
              opacity: paid ? 0.55 : 1,
              child: AppDateLeaf.fromDate(due, urgent: late),
            ),
      title: '${item.sequence}. taksit',
      titleMuted: paid,
      trailing: paid
          ? Text(
              MoneyText.format(amount, 'TRY'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: surfaces.inkMuted,
                fontWeight: FontWeight.w600,
                fontFeatures: AppTypography.tabularFigures,
              ),
            )
          : DebtRowAmount(amount),
      subtitle: subtitle,
      semanticLabel: [
        '${item.sequence}. taksit',
        if (item.dueDate != null) DateText.dayMonth(item.dueDate!),
        MoneyText.format(amount, 'TRY'),
        if (paid) (_receivable ? 'alındı' : 'ödendi'),
        if (state.isNotEmpty) state,
      ].join('. '),
    );
  }
}

/// İlerleme kartı: `1 / 6 taksit alındı`, kalan (sunucudan) ve taksit
/// başına bir parça (kapanan yeşil, geciken kırmızı, kalan gri). Altında
/// geciken taksit sayısı; tutar toplamı istemcide hesaplanmaz.
class _Progress extends StatelessWidget {
  const _Progress({required this.record, required this.receivable});

  final DebtRecordData record;
  final bool receivable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final strong = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
      fontFeatures: AppTypography.tabularFigures,
    );
    final items = record.installments;
    final paid = items.where((item) => item.isPaid).length;
    final late = items.where((item) => item.isOverdue).length;
    final done = receivable ? 'alındı' : 'ödendi';
    Widget dot(Color color) => Container(
      width: AppSpacing.small,
      height: AppSpacing.small,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.compact,
        AppSpacing.medium,
        AppSpacing.medium,
      ),
      decoration: BoxDecoration(
        color: surfaces.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: surfaces.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$paid / ${items.length}', style: strong),
                      TextSpan(text: '  taksit $done', style: small),
                    ],
                  ),
                ),
              ),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: 'Kalan  ', style: small),
                    TextSpan(
                      text: debtWholeAmount(record.remaining),
                      style: strong,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.small),
          Row(
            children: [
              for (final (index, item) in items.indexed) ...[
                if (index > 0)
                  SizedBox(width: items.length > 12 ? 2 : AppSpacing.xSmall),
                Expanded(
                  child: Container(
                    height: AppSpacing.step6,
                    decoration: BoxDecoration(
                      color: item.isPaid
                          ? colors.income
                          : item.isOverdue
                          ? colors.expense
                          : surfaces.borderStrong,
                      borderRadius: BorderRadius.circular(AppSpacing.xSmall),
                    ),
                  ),
                ),
              ],
            ],
          ),
          // Kapanan sayısı başlıkta yazar; altta yalnız gecikmenin anlamı.
          if (late > 0) ...[
            const SizedBox(height: AppSpacing.small),
            Row(
              children: [
                dot(colors.expense),
                const SizedBox(width: AppSpacing.xSmall),
                Text('$late taksit gecikti', style: small),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Geçmişle gelecek arasındaki çizgi: nokta, `Bugün · 27 Kasım`, çizgi.
class _TodayLine extends StatelessWidget {
  const _TodayLine({required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final iso =
        '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    return Semantics(
      label: 'Bugün, ${DateText.dayMonth(iso)}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.step6,
        ),
        child: Row(
          children: [
            Container(
              width: AppSpacing.small,
              height: AppSpacing.small,
              decoration: BoxDecoration(
                color: surfaces.ink,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.small),
            Text(
              'Bugün · ${DateText.dayMonth(iso)}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: surfaces.ink,
              ),
            ),
            const SizedBox(width: AppSpacing.small),
            Expanded(child: Divider(height: 1, color: surfaces.ink)),
          ],
        ),
      ),
    );
  }
}
