import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_empty.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_text_action.dart';
import '../../activities/data/activity_models.dart';
import '../../activities/presentation/activity_tile.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';
import 'debt_person_parts.dart';

/// Kişi sayfası (`05-EKRAN-TASARIMI.md` §6.25–§6.31; panolar 19–26):
/// özet kartı, dört işlem kutusu ve `Diğer`, açık kalemler (satış satış ve
/// taksitli kayıtlar), son hareketler (veresiye defteri) ve `Tümü ›`.
/// Düzenle sağ üstte. Veriyi okumaz.
class CounterpartyPageView extends StatelessWidget {
  const CounterpartyPageView({
    required this.page,
    required this.movements,
    super.key,
    this.today,
    this.runningBalances = const {},
    this.scopeVisible = false,
    this.onBack,
    this.onEdit,
    this.onCollect,
    this.onPay,
    this.onSale,
    this.onPurchase,
    this.onMore,
    this.onOpenLine,
    this.onOpenRecord,
    this.onOpenMovement,
    this.onOpenAll,
    this.notice,
    this.onRefresh,
  });

  /// Kişi sayfasında gösterilen son hareket sayısı; fazlası `Tümü`de.
  static const int movementLimit = 5;

  final CounterpartyPageData page;
  final List<FinancialActivity> movements;
  final DateTime? today;
  final Map<String, String> runningBalances;
  final bool scopeVisible;
  final VoidCallback? onBack;
  final VoidCallback? onEdit;
  final VoidCallback? onCollect;
  final VoidCallback? onPay;
  final VoidCallback? onSale;
  final VoidCallback? onPurchase;
  final VoidCallback? onMore;
  final ValueChanged<CounterpartyOpenLine>? onOpenLine;
  final ValueChanged<DebtBookItem>? onOpenRecord;
  final ValueChanged<FinancialActivity>? onOpenMovement;
  final VoidCallback? onOpenAll;

  /// Özetin üstündeki not (`Sayfa güncellenemedi.`).
  final Widget? notice;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final day = today ?? DateTime.now();
    final active = page.isActive;
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
      children: [
        if (notice != null) ...[
          notice!,
          const SizedBox(height: AppGaps.notice),
        ],
        _summary(context),
        if (!active) ...[
          const SizedBox(height: AppGaps.notice),
          const AppInlineNotice(
            margin: EdgeInsets.zero,
            message:
                'Pasif kişi. Yeni satış ve alım yazılmaz; tahsilat ve ödeme '
                'yazılır.',
          ),
        ],
        const SizedBox(height: AppSpacing.compact),
        DebtPersonActions(
          onCollect: onCollect,
          onPay: onPay,
          onSale: active ? onSale : null,
          onPurchase: active ? onPurchase : null,
          onMore: onMore,
        ),
        ..._openSection(context, day),
        ..._movementSection(context),
      ],
    );
    final refresh = onRefresh;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: page.name,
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

  /// Kart: tek yönlü kişide gri bölüm `Gecikmiş` / `Sıradaki vade`; iki
  /// yönlü kişide `Alacağınız` / `Borcunuz` (altlarında durum yok).
  Widget _summary(BuildContext context) {
    final twoWay = page.owesYou && page.youOwe;
    final scope = scopeVisible ? page.scope?.label : null;
    final DebtSide side = page.youOwe && !page.owesYou
        ? DebtSide.payable
        : DebtSide.receivable;
    final String kind;
    final String amount;
    final List<DebtInfoCell> cells;
    if (twoWay) {
      // Net ve tarafı sunucudan (istemci çıkarma yapmaz).
      kind = page.netSide == DebtSide.payable
          ? 'Net borcunuz'
          : 'Net alacağınız';
      amount = page.netAmount;
      cells = [
        DebtInfoCell(
          icon: Icons.south_west,
          iconColor: debtSideColor(context, DebtSide.receivable),
          label: 'Alacağınız',
          value: _money(page.owedToYou),
        ),
        DebtInfoCell(
          icon: Icons.north_east,
          iconColor: debtSideColor(context, DebtSide.payable),
          label: 'Borcunuz',
          value: _money(page.owedByYou),
        ),
      ];
    } else {
      final receivable = side == DebtSide.receivable;
      kind = !page.owesYou && !page.youOwe
          ? 'Hesap kapalı'
          : receivable
          ? 'Alacağınız'
          : 'Borcunuz';
      amount = receivable ? page.owedToYou : page.owedByYou;
      final overdue = receivable ? page.overdueReceivable : page.overduePayable;
      final nextDate = receivable
          ? page.nextReceivableDueDate
          : page.nextPayableDueDate;
      final nextAmount = receivable
          ? page.nextReceivableDueAmount
          : page.nextPayableDueAmount;
      cells = [
        if (isPositiveAmount(overdue))
          DebtInfoCell(
            icon: Icons.schedule,
            label: 'Gecikmiş',
            value: debtWholeAmount(overdue),
            alert: true,
          ),
        if (nextDate != null)
          DebtInfoCell(
            icon: Icons.event_outlined,
            label: 'Sıradaki vade',
            value:
                '${DateText.dayMonth(nextDate)} · ${debtWholeAmount(nextAmount)}',
          ),
      ];
    }
    return DebtSummaryCard(
      leading: PersonInitials(name: page.name),
      kind: [kind, ?scope].join(' · '),
      amount: amount,
      cells: cells,
    );
  }

  static String _money(String amount) => debtMoney(amount);

  List<Widget> _openSection(BuildContext context, DateTime day) {
    final lines = page.openLines;
    final records = page.records;
    if (lines.isEmpty && records.isEmpty) return const [];
    bool overdueLine(CounterpartyOpenLine line) {
      final due = line.dueDate == null
          ? null
          : DateTime.tryParse(line.dueDate!);
      return due != null &&
          due.isBefore(DateTime(day.year, day.month, day.day));
    }

    // Sıra: gecikenler, vadeliler, vadesizler; taksitli kayıt kendi
    // bölümünün içinde (sunucunun sırası korunur).
    final rows = <Widget>[
      for (final line in lines.where(overdueLine)) _line(line, day),
      for (final record in records)
        if (record.section == DebtBookSection.overdue) _record(record),
      for (final line in lines)
        if (!overdueLine(line) && line.dueDate != null) _line(line, day),
      for (final record in records)
        if (record.section == DebtBookSection.dated) _record(record),
      for (final line in lines)
        if (line.dueDate == null) _line(line, day),
      for (final record in records)
        if (record.section == DebtBookSection.undated) _record(record),
    ];
    return [
      const SizedBox(height: AppGaps.section),
      AppSectionHeader(title: 'Açık kalemler', trailing: DebtTodayLabel(day)),
      DebtSectionCard(children: rows),
    ];
  }

  Widget _line(CounterpartyOpenLine line, DateTime day) => DebtOpenLineRow(
    line: line,
    today: day,
    onTap: onOpenLine == null ? null : () => onOpenLine!(line),
  );

  Widget _record(DebtBookItem record) => DebtBookItemRow(
    item: record,
    sideMark: true,
    onTap: onOpenRecord == null ? null : () => onOpenRecord!(record),
  );

  List<Widget> _movementSection(BuildContext context) {
    final shown = movements.take(movementLimit).toList();
    return [
      const SizedBox(height: AppGaps.section),
      AppSectionHeader(
        title: 'Hareketler',
        padding: EdgeInsets.zero,
        trailing: shown.isEmpty
            ? null
            : Transform.translate(
                offset: const Offset(AppSpacing.small, 0),
                child: AppTextAction(
                  label: 'Tümü',
                  trailingIcon: Icons.chevron_right,
                  onPressed: onOpenAll,
                ),
              ),
      ),
      if (shown.isEmpty)
        const AppSectionEmpty('Henüz hareket yok.')
      else
        DebtRowsCard(
          children: [
            for (final activity in shown)
              debtLedgerRow(
                activity,
                personName: page.name,
                balanceAfter: runningBalances[activity.activityId],
                onTap: onOpenMovement == null
                    ? null
                    : () => onOpenMovement!(activity),
              ),
          ],
        ),
    ];
  }
}

/// Kişinin hareketi defter satırı olarak (H2). Taraf hareketin yönüdür;
/// işaret kişinin size borcuna etkisidir (satış ve verilen borç artırır,
/// tahsilat ve silme azaltır; borç tarafında tersi).
Widget debtLedgerRow(
  FinancialActivity activity, {
  required String personName,
  String? balanceAfter,
  VoidCallback? onTap,
}) {
  final payable = activity.direction == ActivityDirection.payable;
  final side = payable ? DebtSide.payable : DebtSide.receivable;
  final grows = switch (activity.kind) {
    ActivityKind.counterpartyCharge ||
    ActivityKind.counterpartyLoan ||
    ActivityKind.debtOpening => true,
    _ => false,
  };
  // Satır kuralı (§6.45): başlık kaydın adı, yoksa tür; ödeme, tahsilat ve
  // silmenin açıklaması not olarak ayrıntıda kalır. Alt satır tür (başlıkta
  // değilse), para geçtiyse hesap ve gün; kişi zaten sayfanın başlığı.
  final kind = personMovementTitle(activity);
  final noted =
      activity.kind == ActivityKind.counterpartySettlement ||
      activity.kind == ActivityKind.counterpartyWriteOff;
  final title = noted || activity.title.isEmpty || activity.title == personName
      ? kind
      : activity.title;
  final account = switch (activity.kind) {
    ActivityKind.counterpartySettlement when activity.isCardCollection =>
      activity.channelName ?? activity.sourceName,
    ActivityKind.counterpartySettlement ||
    ActivityKind.counterpartyLoan ||
    ActivityKind.debtOpening ||
    ActivityKind.debtPayment ||
    ActivityKind.debtCollection => activity.sourceName,
    _ => null,
  };
  final day = DateText.dayMonth(activity.activityDate);
  final subtitle = [
    if (kind != title) kind,
    if (account != null && account != personName) account,
    day,
  ].join(' · ');
  return DebtLedgerRow(
    icon: activityIcon(activity),
    // Kişi sayfasında kapsül gri, tarafı rozet söyler (§6.29).
    mark: activityMark(activity),
    side: side,
    title: title,
    subtitle: subtitle,
    amount: activity.amount,
    increases: grows != payable,
    balanceAfter: balanceAfter,
    cancelled: activity.isCancelled,
    onTap: onTap,
  );
}

/// Kişi sayfasındaki hareketin kısa adı: kişi zaten başlıkta olduğu için
/// `Cari tahsilat` değil `Tahsilat`.
/// `Ne oldu?` panelinin adları (28 Kasım 2026): İşlemler ve kişi sayfası
/// aynı adı yazar.
String personMovementTitle(FinancialActivity activity) => activity.kindLabel;

/// Kuruşlu tutar (gri bölümdeki iki yönlü kişinin tutarları).
String debtMoney(String amount) => MoneyText.format(amount, 'TRY');
