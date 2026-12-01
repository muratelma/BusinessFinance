import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_section_header.dart';
import '../data/cash_register_models.dart';
import 'cash_parts.dart';

/// `Bankadan gelecek` (pano 28 D2, 29 L2, 40–42): yoldaki toplam sakin,
/// satırın solunda paranın geleceği bankanın logosu, satırın adı POS
/// (kartla tahsilde kişi), dipte eylem satırı. POS yokken bir davet; yolda
/// para yokken son yatış.
class CashBankSection extends StatelessWidget {
  const CashBankSection({
    required this.inTransit,
    required this.hasActivePos,
    required this.today,
    required this.onAddCollection,
    required this.onDeposit,
    required this.onPosList,
    required this.onAddPos,
    required this.onShowAll,
    required this.onOpenItem,
    super.key,
  });

  final CashInTransit inTransit;
  final bool hasActivePos;

  /// Sunucunun günü; satırın beklenen günü ona göre yazılır.
  final String today;
  final VoidCallback onAddCollection;
  final VoidCallback onDeposit;
  final VoidCallback onPosList;
  final VoidCallback onAddPos;
  final VoidCallback onShowAll;
  final ValueChanged<CashInTransitItem> onOpenItem;

  /// Liste en çok beş satır; tümü ayrı sayfada (ilke 6).
  static const visibleRows = 5;

  @override
  Widget build(BuildContext context) {
    // POS yoksa ve yolda para da yoksa bölüm bir davettir.
    final invite = !hasActivePos && inTransit.count == 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: AppGaps.section,
            bottom: AppGaps.sectionTitle,
          ),
          child: AppSectionHeader(
            title: 'Bankadan gelecek',
            padding: EdgeInsets.zero,
            trailing: invite
                ? null
                : CashMoreLink(
                    key: const ValueKey('cash-bank-all'),
                    label: 'Tümü',
                    onTap: onShowAll,
                  ),
          ),
        ),
        if (invite)
          _Invite(onAddPos: onAddPos)
        else
          CashCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (inTransit.count == 0)
                  _NothingInTransit(lastDeposit: inTransit.lastDeposit)
                else ...[
                  _Total(inTransit: inTransit),
                  const Divider(height: 1),
                  for (final (index, item)
                      in inTransit.items.take(visibleRows).indexed) ...[
                    if (index > 0)
                      const Divider(height: 1, indent: AppIconCapsule.rowInset),
                    _TransitRow(
                      item: item,
                      today: today,
                      onTap: () => onOpenItem(item),
                    ),
                  ],
                ],
                CashActionRow(
                  actions: [
                    CashAction(
                      Icons.add,
                      'Tahsilat',
                      onAddCollection,
                      key: const ValueKey('cash-bank-collection'),
                    ),
                    CashAction(
                      Icons.done_all,
                      'Hesaba geçti',
                      inTransit.count == 0 ? null : onDeposit,
                      key: const ValueKey('cash-bank-deposit'),
                    ),
                    CashAction(
                      Icons.point_of_sale_outlined,
                      "POS'larım",
                      onPosList,
                      key: const ValueKey('cash-bank-pos'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.inTransit});

  final CashInTransit inTransit;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.medium,
        AppSpacing.compact,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yolda',
                  style: cashText(
                    context,
                    AppTextSizes.body,
                    color: surfaces.inkMuted,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AppMoneyText(
                    key: const ValueKey('cash-in-transit-total'),
                    amount: inTransit.total,
                    currency: 'TRY',
                    size: AppMoneySize.metric,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xSmall),
            child: Text(
              '${inTransit.count} tahsilat',
              style: cashText(
                context,
                AppTextSizes.caption,
                color: surfaces.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransitRow extends StatelessWidget {
  const _TransitRow({
    required this.item,
    required this.today,
    required this.onTap,
  });

  final CashInTransitItem item;
  final String today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final posName = item.posName;
    final person = item.kind == CashInTransitKind.collection
        ? item.counterpartyName
        : null;
    final title = person ?? posName ?? 'POS tahsilatı';
    final subtitle = person != null
        ? ['Kartla tahsilat', ?posName].join(' · ')
        : item.dayCloseId != null
        ? '${DateText.dayShortMonth(item.settlementDate)} gün sonu'
        : DateText.dayShortMonth(item.settlementDate);
    final when = item.isLate
        ? _lateText(item.expectedTransferDate, today)
        : DateText.dayShortMonth(item.expectedTransferDate);
    final late = AppFinanceColors.of(context).expense;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.step10,
        ),
        child: Row(
          children: [
            CashBankMark(name: posName ?? title, bankKey: item.bankKey),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: cashText(
                      context,
                      AppTextSizes.row,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppGaps.rowText),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: cashText(
                      context,
                      AppTextSizes.body,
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
                  MoneyText.format(item.netAmount, 'TRY'),
                  style: cashText(
                    context,
                    AppTextSizes.row,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppGaps.rowText),
                Text(
                  when,
                  style: cashText(
                    context,
                    AppTextSizes.caption,
                    weight: item.isLate ? FontWeight.w600 : FontWeight.w400,
                    color: item.isLate ? late : surfaces.inkMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// `8 gün gecikti`; gün okunamazsa `Gecikti`.
  static String _lateText(String expected, String today) {
    final from = DateTime.tryParse(expected);
    final to = DateTime.tryParse(today);
    if (from == null || to == null) return 'Gecikti';
    final days = to.difference(from).inDays;
    return days <= 0 ? 'Gecikti' : '$days gün gecikti';
  }
}

/// POS var, yolda para yok: `0` yazılmaz; yeşil tik ve son yatış.
class _NothingInTransit extends StatelessWidget {
  const _NothingInTransit({this.lastDeposit});

  final CashDeposit? lastDeposit;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final green = AppFinanceColors.of(context).income;
    final deposit = lastDeposit;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Row(
        children: [
          Container(
            width: AppSizes.menuButton,
            height: AppSizes.menuButton,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.done_all, color: green, size: 20),
          ),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bütün POS paraları hesaba geçti',
                  style: cashText(
                    context,
                    AppTextSizes.row,
                    weight: FontWeight.w600,
                  ),
                ),
                if (deposit != null) ...[
                  const SizedBox(height: AppGaps.rowText),
                  Text(
                    'Son yatış ${DateText.dayShortMonth(deposit.date)} · '
                    '${MoneyText.format(deposit.amount, 'TRY')}',
                    style: cashText(
                      context,
                      AppTextSizes.body,
                      color: surfaces.inkMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// POS yokken: ne işe yaradığı, bankaların logoları ve `POS ekle`
/// (pano 42).
class _Invite extends StatelessWidget {
  const _Invite({required this.onAddPos});

  final VoidCallback onAddPos;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    const mark = AppSizes.fieldMark - AppSpacing.xxSmall;
    return CashCard(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CashBankMark(name: 'Ziraat', bankKey: 'ziraat', size: mark),
              const SizedBox(width: AppSpacing.step6),
              const CashBankMark(
                name: 'Garanti',
                bankKey: 'garanti',
                size: mark,
              ),
              const SizedBox(width: AppSpacing.step6),
              Container(
                width: mark,
                height: mark,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: surfaces.cardMuted,
                  borderRadius: BorderRadius.circular(
                    mark * AppRadius.logoRatio,
                  ),
                ),
                child: Text(
                  '+15',
                  style: cashText(
                    context,
                    AppTextSizes.micro,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.compact),
          Text(
            'Kartla satış yapıyor musunuz?',
            style: cashText(context, AppTextSizes.row, weight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            "POS'unuzu ekleyin; kartlı satışın bankaya ne zaman geçeceğini "
            'burada izleyin.',
            style: cashText(
              context,
              AppTextSizes.body,
              color: surfaces.inkMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          OutlinedButton.icon(
            key: const ValueKey('cash-bank-add-pos'),
            onPressed: onAddPos,
            icon: const Icon(Icons.add, size: 20),
            label: const Text('POS ekle'),
          ),
        ],
      ),
    );
  }
}
