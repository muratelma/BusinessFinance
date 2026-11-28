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
import '../../../core/widgets/app_section_empty.dart';
import '../../../core/widgets/app_section_header.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';
import 'debt_person_parts.dart';

/// Taksitli ya da kişisiz kaydın sayfası (`05-EKRAN-TASARIMI.md`
/// §6.32–§6.35, panolar 28–30): kart (işaret, tür ve kişi bağlantısı, kalan;
/// gri bölüm), kutular (tarafın renginde tahsilat/ödeme ve indirim; kredide
/// yalnız `Taksit öde`), taksitler (bugün başlıkta, gizli kalanlar kartın
/// son satırında) ve tahsilatlar/ödemeler. Düzenle sağ üstte. Veriyi okumaz.
class DebtRecordView extends StatelessWidget {
  const DebtRecordView({
    required this.record,
    super.key,
    this.today,
    this.scopeVisible = false,
    this.onBack,
    this.onEdit,
    this.onPay,
    this.onDiscount,
    this.onOpenPerson,
    this.onShowSchedule,
    this.onOpenClosing,
    this.notice,
    this.onRefresh,
  });

  /// Kayıt sayfasında görünen açık taksit sayısı; fazlası takvim sayfasında.
  static const int scheduleLimit = 3;

  final DebtRecordData record;
  final DateTime? today;
  final bool scopeVisible;
  final VoidCallback? onBack;
  final VoidCallback? onEdit;
  final VoidCallback? onPay;
  final VoidCallback? onDiscount;
  final VoidCallback? onOpenPerson;
  final VoidCallback? onShowSchedule;
  final ValueChanged<DebtRecordClosing>? onOpenClosing;

  /// Özetin üstündeki not (`Sayfa güncellenemedi.`).
  final Widget? notice;
  final Future<void> Function()? onRefresh;

  bool get _receivable => record.side == DebtSide.receivable;

  @override
  Widget build(BuildContext context) {
    final day = today ?? DateTime.now();
    final open = record.openInstallments;
    final closings = [
      for (final closing in record.closings)
        if (!closing.isCancelled) closing,
    ];
    final closed = record.isClosed;
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
      children: [
        if (notice != null) ...[
          notice!,
          const SizedBox(height: AppGaps.notice),
        ],
        _summary(context, day),
        if (!closed) ...[
          const SizedBox(height: AppSpacing.compact),
          _actions(context),
        ],
        if (record.isInstallment && open.isNotEmpty) ...[
          const SizedBox(height: AppGaps.section),
          AppSectionHeader(title: 'Taksitler', trailing: DebtTodayLabel(day)),
          DebtSectionCard(
            footer: open.length > scheduleLimit
                ? DebtMoreRow(
                    label: '${open.length - scheduleLimit} taksit daha',
                    detail: open.last.dueDate == null
                        ? null
                        : 'son taksit ${DateText.dayMonthYear(open.last.dueDate!)}',
                    onTap: onShowSchedule,
                  )
                : null,
            children: [
              for (final item in open.take(scheduleLimit))
                _InstallmentRow(
                  item: item,
                  today: day,
                  showInterest: record.isInterestBearing,
                ),
            ],
          ),
        ],
        const SizedBox(height: AppGaps.section),
        AppSectionHeader(title: _receivable ? 'Tahsilatlar' : 'Ödemeler'),
        if (closings.isEmpty)
          AppSectionEmpty(
            _receivable ? 'Henüz tahsilat yok.' : 'Henüz ödeme yok.',
          )
        else
          DebtRowsCard(
            children: [
              for (final closing in closings.reversed)
                DebtLedgerRow(
                  icon: closing.isDiscount
                      ? Icons.percent
                      : (_receivable ? Icons.south_west : Icons.north_east),
                  side: record.side,
                  title: closing.isDiscount
                      ? 'İndirim'
                      : (_receivable ? 'Tahsilat' : 'Ödeme'),
                  subtitle: [
                    if (!closing.isDiscount && closing.sourceName != null)
                      closing.sourceName!,
                    DateText.dayMonth(closing.date),
                  ].join(' · '),
                  amount: closing.amount,
                  increases: !_receivable,
                  onTap: onOpenClosing == null
                      ? null
                      : () => onOpenClosing!(closing),
                ),
            ],
          ),
      ],
    );
    final refresh = onRefresh;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: record.title,
          onBack: onBack,
          actions: [
            IconButton(
              tooltip: 'Düzenle',
              icon: const Icon(Icons.edit_outlined),
              onPressed: onEdit,
            ),
          ],
        ),
        Expanded(
          child: refresh == null
              ? list
              : RefreshIndicator(onRefresh: refresh, child: list),
        ),
      ],
    );
  }

  /// `2 taksit daha · son taksit 15 Mart 2027` (Y1).

  IconData get _icon => record.isInstallment
      ? (record.isInterestBearing
            ? Icons.account_balance_outlined
            : Icons.event_repeat)
      : Icons.receipt_long_outlined;

  String get _kind {
    if (record.isInstallment) {
      return _receivable ? 'Taksitli satış' : 'Taksitli borç';
    }
    final kind = _receivable ? 'Veresiye satış' : 'Vadeli alım';
    return record.counterpartyName == null ? '$kind · kişisiz' : kind;
  }

  /// Kart; gri bölüm kaydın türüne göre (§6.32): taksitli alacakta Ödenen /
  /// Sıradaki taksit, kredide Kalan anapara / Sıradaki taksit, tek ödemelide
  /// Vade / Gecikmiş (ya da kalan gün).
  Widget _summary(BuildContext context, DateTime day) {
    final open = record.openInstallments;
    final next = open.firstOrNull;
    final date = DateTime(day.year, day.month, day.day);
    final cells = <DebtInfoCell>[];
    if (record.isClosed) {
      cells.add(
        DebtInfoCell(icon: Icons.task_alt, label: 'Durum', value: 'Kapandı'),
      );
    } else if (record.isInstallment) {
      if (record.isInterestBearing && record.remainingPrincipal != null) {
        cells.add(
          DebtInfoCell(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Kalan anapara',
            value: debtWholeAmount(record.remainingPrincipal!),
          ),
        );
      } else {
        cells.add(
          DebtInfoCell(
            icon: Icons.task_alt,
            label: 'Ödenen',
            value: '${record.paidCount}/${record.installments.length} taksit',
          ),
        );
      }
      if (next?.dueDate != null) {
        cells.add(
          DebtInfoCell(
            icon: next!.isOverdue ? Icons.schedule : Icons.event_outlined,
            label: next.isOverdue ? 'Gecikmiş taksit' : 'Sıradaki taksit',
            value:
                '${DateText.dayMonth(next.dueDate!)} · '
                '${debtWholeAmount(next.openAmount)}',
            alert: next.isOverdue,
          ),
        );
      }
    } else {
      final due = next?.dueDate;
      final dueDay = due == null ? null : DateTime.tryParse(due);
      cells.add(
        DebtInfoCell(
          icon: Icons.event_outlined,
          label: 'Vade',
          value: due == null ? 'Vadesiz' : DateText.dayMonth(due),
        ),
      );
      if (dueDay != null) {
        final late = dueDay.isBefore(date);
        cells.add(
          DebtInfoCell(
            icon: Icons.schedule,
            label: late ? 'Gecikmiş' : 'Kalan gün',
            value: late
                ? '${date.difference(dueDay).inDays} gün'
                : '${dueDay.difference(date).inDays} gün',
            alert: late,
          ),
        );
      }
    }
    final scope = scopeVisible ? record.scope?.label : null;
    final person = record.counterpartyName;
    return DebtSummaryCard(
      leading: DebtSideMark(
        icon: _icon,
        side: record.side,
        paid: record.isInstallment ? record.paidCount : 0,
        count: record.isInstallment ? record.installments.length : 0,
      ),
      kind: [_kind, ?scope].join(' · '),
      link: person,
      onLink: person == null ? null : onOpenPerson,
      amount: record.remaining,
      cells: cells,
    );
  }

  /// Kutular: tarafın renginde tahsilat/ödeme ve indirim; kredide (faizli)
  /// yalnız `Taksit öde`, ortalı tam satır.
  Widget _actions(BuildContext context) {
    final color = debtSideColor(context, record.side);
    final arrow = _receivable ? Icons.south_west : Icons.north_east;
    if (record.isInterestBearing) {
      return DebtQuickTile(
        icon: arrow,
        iconColor: color,
        label: 'Taksit öde',
        hint: '',
        centered: true,
        onTap: onPay,
      );
    }
    final pay = DebtQuickTile(
      icon: arrow,
      iconColor: color,
      label: _receivable ? 'Tahsilat' : 'Ödeme',
      hint: record.isInstallment
          ? (_receivable ? 'Taksit aldım' : 'Taksit ödedim')
          : (_receivable ? 'Para aldım' : 'Para verdim'),
      onTap: onPay,
    );
    if (!record.canDiscount) return pay;
    return Row(
      children: [
        Expanded(child: pay),
        const SizedBox(width: AppSpacing.small),
        Expanded(
          child: DebtQuickTile(
            icon: Icons.percent,
            label: 'İndirim',
            hint: 'Tutarı düşür',
            onTap: onDiscount,
          ),
        ),
      ],
    );
  }
}

/// Açık taksit: gün yaprağı, `2. taksit` ve durum (gecikme ya da kalan gün);
/// sağda kalan, faizlide altında faiz payı.
class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.item,
    required this.today,
    required this.showInterest,
  });

  final DebtRecordInstallment item;
  final DateTime today;
  final bool showInterest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final due = item.dueDate == null ? null : DateTime.tryParse(item.dueDate!);
    final day = DateTime(today.year, today.month, today.day);
    final String? state;
    if (due == null) {
      state = null;
    } else if (due.isBefore(day)) {
      state = '${day.difference(due).inDays} gün gecikti';
    } else if (due == day) {
      state = 'Bugün';
    } else {
      state = '${due.difference(day).inDays} gün sonra';
    }
    final late = due != null && due.isBefore(day);
    final paidPart = item.isPartlyPaid
        ? '${debtWholeAmount(item.paidAmount)} ödendi'
        : null;
    final interest = item.interest;
    final showFee =
        showInterest && interest != null && isPositiveAmount(interest);
    return DebtRowFrame(
      leading: due == null
          ? const SizedBox(width: AppSizes.menuButton)
          : AppDateLeaf.fromDate(due, urgent: late),
      title: '${item.sequence}. taksit',
      trailing: DebtRowAmount(item.openAmount),
      subtitle: Text(
        [?state, ?paidPart].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: late
            ? small?.copyWith(
                color: colors.expense,
                fontWeight: FontWeight.w600,
              )
            : small,
      ),
      subtitleTrailing: showFee
          ? Text(
              'faiz ${MoneyText.format(interest, 'TRY')}',
              style: small?.copyWith(
                fontFeatures: AppTypography.tabularFigures,
              ),
            )
          : null,
      semanticLabel: [
        if (item.dueDate != null) DateText.dayMonth(item.dueDate!),
        '${item.sequence}. taksit',
        MoneyText.format(item.openAmount, 'TRY'),
        ?state,
        ?paidPart,
        if (showFee) 'faiz ${MoneyText.format(interest, 'TRY')}',
      ].join('. '),
    );
  }
}
