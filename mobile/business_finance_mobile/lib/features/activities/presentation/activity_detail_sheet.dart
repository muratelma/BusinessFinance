import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_detail_block.dart';
import '../../../core/widgets/app_form_error.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../data/activity_models.dart';
import '../../finance_pages/data/finance_page_models.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/app_radius.dart';
import '../../debt_book/data/debt_book_models.dart'
    show CounterpartyChargeStatus, isPositiveAmount;
import 'activity_tile.dart' show activityLeadingMark, moneyEffectOf;

/// The detail behind a feed row: a shared header plus the fields that only make
/// sense for this kind. Actions are offered only where they can actually work,
/// so the sheet never shows a button that the server would refuse.
class ActivityDetailSheet extends StatelessWidget {
  const ActivityDetailSheet({
    required this.activity,
    super.key,
    this.onCancel,
    this.isCancelling = false,
    this.balances,
    this.parts,
    this.errorMessage,
    this.onShowDayClose,
    this.onDiscount,
    this.chargeStatus,
  });

  /// Satış ya da alımın ödeme durumu (vade, alınan, kalan; §6.28). Verilirse
  /// satırlar üç kümede: `Kayıt` · `Ödeme durumu` · `Bu kayıttan sonra`.
  final Future<CounterpartyChargeStatus>? chargeStatus;

  /// Alım ya da satışa indirim (kişinin hesabı); verilirse iptalin üstünde
  /// çerçeveli düğme.
  final VoidCallback? onDiscount;

  /// Gün sonundan gelen kayıtta gün sonunun ayrıntısını açar; geri alma
  /// oradadır. Verilmezse eylem çizilmez.
  final VoidCallback? onShowDayClose;

  final FinancialActivity activity;
  final Future<List<ActivityPartData>>? parts;
  final String? errorMessage;

  /// İşlem sonrası bakiye; panel açılırken **bir kez** istenmiş okuma.
  /// Verilmezse satır hiç çizilmez. Sonuç gelene kadar satır yerinde durur
  /// (`…`), panel sonradan büyümez.
  final Future<List<ActivityBalance>>? balances;

  /// Null when this kind cannot be cancelled, which hides the action entirely.
  final Future<void> Function({bool withPaidNow})? onCancel;
  final bool isCancelling;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final cancelled = activity.isCancelled;
    final effectLabel = switch (activity.effect) {
      ActivityEffect.income => 'Gelir',
      ActivityEffect.expense => 'Gider',
      // Nötr hareketin adı türüdür: transfer, kart ödemesi, borç ödemesi.
      ActivityEffect.neutral => activity.kindLabel,
    };
    // Kişinin satış ve alımında kategori başlığın altında yazar (`Kayıt`
    // bölümü kısaldı; kullanıcı, 27 Kasım 2026).
    final category = chargeStatus != null ? activity.categoryName : null;
    final subtitle = [
      category ?? effectLabel,
      if (activity.scope != null) activity.scope!.label,
    ].join(' · ');

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: AppSheetInsets.detail(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                activityLeadingMark(activity, tone: _tone),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          activity.title.isEmpty
                              ? activity.kindLabel
                              : activity.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            height: 1.3,
                          ),
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                          color: surfaces.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.medium),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                AppMoneyText(
                  amount: activity.amount,
                  currency: activity.currency,
                  effect: moneyEffectOf(activity.effect),
                  isCancelled: cancelled,
                  signed: true,
                  size: AppMoneySize.metric,
                  style: const TextStyle(
                    fontSize: AppTextSizes.amount,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // Sayfadaki tek önemli durum: dolgulu kapsül.
                cancelled
                    ? const AppStatusChip(
                        label: 'İptal edildi',
                        icon: Icons.block,
                        tone: AppStatusTone.cancelled,
                      )
                    : const AppStatusChip(
                        label: 'Gerçekleşti',
                        icon: Icons.check_circle_outline,
                        tone: AppStatusTone.planned,
                      ),
              ],
            ),
            const SizedBox(height: AppSpacing.compact),
            FutureBuilder<List<ActivityBalance>>(
              future: balances,
              builder: (context, snapshot) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (chargeStatus != null)
                    ..._chargeGroups(
                      context,
                      balances == null ? const [] : snapshot.data,
                      failed: snapshot.hasError,
                    )
                  else
                    FutureBuilder<List<ActivityPartData>>(
                      future: parts,
                      builder: (context, partSnapshot) => AppDetailBlock(
                        rows: [
                          ..._rows(context),
                          ..._partRows(
                            partSnapshot.data,
                            failed: partSnapshot.hasError,
                          ),
                          ..._balanceRows(
                            context,
                            balances == null ? const [] : snapshot.data,
                            failed: snapshot.hasError,
                          ),
                        ],
                      ),
                    ),
                  ?_flipNote(context, snapshot.data),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.compact),
            if (errorMessage != null) AppFormError(message: errorMessage!),
            if (onDiscount != null &&
                !activity.isCancelled &&
                onCancel == null) ...[
              OutlinedButton(
                onPressed: onDiscount,
                child: const Text('İndirim yap'),
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            _Actions(
              activity: activity,
              onDiscount: onDiscount,
              effectLabel: effectLabel,
              onCancel: onCancel,
              isCancelling: isCancelling,
              onShowDayClose: onShowDayClose,
            ),
          ],
        ),
      ),
    );
  }

  List<AppDetailRow> _partRows(
    List<ActivityPartData>? loaded, {
    required bool failed,
  }) {
    if (parts == null) return const [];
    String label(String kind) => switch (kind) {
      'fee' || 'transfer-fee' => 'Masrafın kategorisi',
      'interest' => 'Faizin kategorisi',
      'deduction' => 'Kesintinin kategorisi',
      _ => 'Komisyonun kategorisi',
    };
    if (failed) {
      return const [
        AppDetailRow(
          icon: Icons.info_outline,
          label: 'Parça ayrıntısı',
          value: 'Alınamadı',
        ),
      ];
    }
    if (loaded != null) {
      return [
        for (final p in loaded)
          AppDetailRow(
            icon: Icons.local_offer_outlined,
            label: label(p.kind),
            value: p.categoryName ?? 'Kategorisi yok',
          ),
      ];
    }
    if (!activity.hasFee &&
        (activity.interestPortion == null ||
            activity.interestPortion == '0.0000')) {
      return const [];
    }
    return [
      AppDetailRow(
        icon: Icons.local_offer_outlined,
        label: label(
          activity.kind == ActivityKind.transfer
              ? 'transfer-fee'
              : activity.interestPortion != null
              ? 'interest'
              : 'commission',
        ),
        value: '…',
      ),
    ];
  }

  AppStatusTone get _tone => activity.isCancelled
      ? AppStatusTone.cancelled
      : switch (activity.effect) {
          ActivityEffect.income => AppStatusTone.income,
          ActivityEffect.expense => AppStatusTone.expense,
          ActivityEffect.neutral => AppStatusTone.neutral,
        };

  /// Hareketten hemen sonraki sayılar: hesabın bakiyesi, kartın borcu ve
  /// kalan limiti, karşı tarafın açık carisi, borcun kalanı.
  ///
  /// Hepsi sunucudan gelir. Cevap beklenirken satırlar, türün dokunduğu
  /// yerler kadar (`…`) çizilir; iptal edilmiş hareketin satırı yoktur.
  ///
  /// Hesap bakiyesinin ve kart borcunun rengi hareketin ona ne yaptığını
  /// söyler: para girdiyse yeşil, çıktıysa kırmızı, dokunmadıysa mavi (POS
  /// satışı — para yolda). Kart borcunda yön terstir: borcun artması
  /// kırmızıdır. Limit, cari ve kalan borç düz yazılır: "alacağım arttı"nın
  /// iyi mi kötü mü olduğu belli değildir.
  List<AppDetailRow> _balanceRows(
    BuildContext context,
    List<ActivityBalance>? loaded, {
    required bool failed,
  }) {
    if (failed || activity.isCancelled) return const [];
    if (loaded == null) {
      return [
        for (final slot in _expectedBalances)
          AppDetailRow(icon: slot.icon, label: slot.label, value: '…'),
      ];
    }
    // İki hesap (transfer) aynı etiketi taşır; hangisinin hangisi olduğunu
    // hesabın adı söyler.
    final accounts = loaded
        .where((item) => item.holder == ActivityBalanceHolder.account)
        .length;
    return [
      for (final item in loaded)
        ...switch (item.holder) {
          ActivityBalanceHolder.account => [
            AppDetailRow(
              icon: _BalanceSlot.account.icon,
              label: _BalanceSlot.account.label,
              trailing: accounts > 1
                  ? Text.rich(
                      TextSpan(
                        text: '${item.name} · ',
                        children: [
                          TextSpan(
                            text: MoneyText.format(item.balance, item.currency),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _balanceColor(context, item),
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppSurfaces.of(context).ink,
                      ),
                    )
                  : _coloredMoney(item),
            ),
          ],
          ActivityBalanceHolder.card => [
            AppDetailRow(
              icon: _BalanceSlot.cardDebt.icon,
              label: _BalanceSlot.cardDebt.label,
              trailing: _coloredMoney(item),
            ),
            if (item.availableLimit != null)
              AppDetailRow(
                icon: _BalanceSlot.cardLimit.icon,
                label: _BalanceSlot.cardLimit.label,
                trailing: _plainMoney(item.availableLimit!, item.currency),
              ),
          ],
          // Tutar hep artıdır; kimin kime borçlu olduğunu sunucunun
          // gönderdiği taraf söyler. Etiket ve ikon tarafı taşır: "cari"
          // kelimesini bilmeyen de `Alacağın` ile `Borcun`u ayırır.
          ActivityBalanceHolder.counterparty => [
            switch (item.side) {
              ActivityBalanceSide.receivable => AppDetailRow(
                icon: Icons.call_received,
                label: 'Alacağın',
                trailing: _plainMoney(item.balance, item.currency),
              ),
              ActivityBalanceSide.payable => AppDetailRow(
                icon: Icons.call_made,
                label: 'Borcun',
                trailing: _plainMoney(item.balance, item.currency),
              ),
              ActivityBalanceSide.settled || null => AppDetailRow(
                icon: _BalanceSlot.counterparty.icon,
                label: _BalanceSlot.counterparty.label,
                value: 'Kapandı',
              ),
            },
          ],
          ActivityBalanceHolder.debt => [
            AppDetailRow(
              icon: _BalanceSlot.debt.icon,
              label: _BalanceSlot.debt.label,
              value: item.side == ActivityBalanceSide.settled
                  ? 'Kapandı'
                  : null,
              trailing: item.side == ActivityBalanceSide.settled
                  ? null
                  : _plainMoney(item.balance, item.currency),
            ),
          ],
        },
    ];
  }

  /// Hareket carinin tarafını çevirdiyse tek satır açıklama: alacak tahsil
  /// edilirken geriye borç kalması (fazla tahsilat, eski bir borç) satırdaki
  /// `Borcun` etiketiyle tek başına anlaşılmıyordu.
  Widget? _flipNote(BuildContext context, List<ActivityBalance>? loaded) {
    if (loaded == null || activity.isCancelled) return null;
    final flipped = loaded.where((item) => item.flippedSide).firstOrNull;
    if (flipped == null) return null;
    final surfaces = AppSurfaces.of(context);
    final amount = MoneyText.format(flipped.balance, flipped.currency);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.compact),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.swap_vert, size: 16, color: surfaces.inkMuted),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Text(
              flipped.side == ActivityBalanceSide.payable
                  ? 'Alacağın kapandı; $amount borcun var.'
                  : 'Borcun kapandı; $amount alacağın var.',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w400,
                letterSpacing: 0,
                height: 1.4,
                color: surfaces.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _coloredMoney(ActivityBalance item) => AppMoneyText(
    amount: item.balance,
    currency: item.currency,
    effect: _balanceEffect(item),
    size: AppMoneySize.body,
    style: const TextStyle(fontWeight: FontWeight.w600),
  );

  static Widget _plainMoney(String amount, String currency) => AppMoneyText(
    amount: amount,
    currency: currency,
    size: AppMoneySize.body,
    style: const TextStyle(fontWeight: FontWeight.w600),
  );

  static AppMoneyEffect _balanceEffect(ActivityBalance item) =>
      switch (item.change) {
        ActivityBalanceChange.unchanged => AppMoneyEffect.neutral,
        ActivityBalanceChange.increased =>
          item.isCard ? AppMoneyEffect.expense : AppMoneyEffect.income,
        ActivityBalanceChange.decreased =>
          item.isCard ? AppMoneyEffect.income : AppMoneyEffect.expense,
      };

  static Color _balanceColor(BuildContext context, ActivityBalance item) {
    final colors = AppFinanceColors.of(context);
    return switch (_balanceEffect(item)) {
      AppMoneyEffect.income => colors.income,
      AppMoneyEffect.expense => colors.expense,
      AppMoneyEffect.neutral => colors.neutral,
    };
  }

  /// Türün dokunduğu yerler. Yalnız cevap beklenirken satırların yerini
  /// tutmak içindir: panel, sayılar gelince boyut değiştirmesin.
  List<_BalanceSlot> get _expectedBalances => switch (activity.kind) {
    ActivityKind.transfer => const [_BalanceSlot.account, _BalanceSlot.account],
    ActivityKind.cardPayment => const [
      _BalanceSlot.account,
      _BalanceSlot.cardDebt,
      _BalanceSlot.cardLimit,
    ],
    ActivityKind.cardCharge => const [
      _BalanceSlot.cardDebt,
      _BalanceSlot.cardLimit,
    ],
    ActivityKind.accountTransaction ||
    ActivityKind.posDeposit ||
    // Satış hesaba dokunmaz ama hesabı vardır: bakiyenin değişmediği
    // (paranın yolda olduğu) burada görünür.
    ActivityKind.posSale => const [_BalanceSlot.account],
    ActivityKind.debtPayment || ActivityKind.debtCollection => const [
      _BalanceSlot.account,
      _BalanceSlot.debt,
    ],
    // Nakit kaynaklı açılış bir hesaba dokunur; gider kaynaklıda hesap yok.
    ActivityKind.debtOpening => [
      if (activity.sourceName != null) _BalanceSlot.account,
      _BalanceSlot.debt,
    ],
    // Borç para tahsilat gibi para taşır: hesap ve kişinin bakiyesi.
    ActivityKind.counterpartySettlement || ActivityKind.counterpartyLoan =>
      const [_BalanceSlot.account, _BalanceSlot.counterparty],
    // Borçlandırma ve vazgeçme hesaba dokunmaz; yalnız kişinin bakiyesi
    // değişir.
    ActivityKind.counterpartyCharge ||
    ActivityKind.counterpartyWriteOff => const [_BalanceSlot.counterparty],
    // Tek seferlik yükümlülüğün karşı tarafı olmayabilir.
    ActivityKind.obligation => [
      if (activity.sourceName != null) _BalanceSlot.counterparty,
    ],
    ActivityKind.obligationSettlement => [
      _BalanceSlot.account,
      if (activity.destinationName != null) _BalanceSlot.counterparty,
    ],
  };

  /// Satış ya da alımın üç kümesi (§6.28): kaydın kimliği, ödeme durumu
  /// (sunucudan), kişinin bu kayıttan sonraki bakiyesi.
  List<Widget> _chargeGroups(
    BuildContext context,
    List<ActivityBalance>? balanceData, {
    required bool failed,
  }) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    Widget caption(String text) => Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.small,
        bottom: AppSpacing.xSmall,
        left: AppSpacing.xxSmall,
      ),
      child: Text(
        text,
        style: theme.textTheme.labelMedium?.copyWith(
          color: surfaces.inkMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final receivable = activity.direction != ActivityDirection.payable;
    final source = activity.sourceName;
    final balanceRows = _balanceRows(context, balanceData, failed: failed);
    return [
      caption('Kayıt'),
      AppDetailBlock(
        rows: [
          AppDetailRow(
            icon: Icons.event_outlined,
            label: 'Tarih',
            value: DateText.dayMonthYear(activity.activityDate),
          ),
          if (source != null)
            AppDetailRow(
              icon: Icons.group_outlined,
              label: 'Karşı taraf',
              value: source,
            ),
        ],
      ),
      caption('Ödeme durumu'),
      FutureBuilder<CounterpartyChargeStatus>(
        future: chargeStatus,
        builder: (context, statusSnapshot) {
          final status = statusSnapshot.data;
          if (status == null) {
            return AppDetailBlock(
              rows: [
                AppDetailRow(
                  icon: Icons.hourglass_bottom,
                  label: 'Kalan',
                  value: statusSnapshot.hasError ? 'Okunamadı' : '…',
                ),
              ],
            );
          }
          final due = status.dueDate == null
              ? null
              : DateTime.tryParse(status.dueDate!);
          final today = DateTime.now();
          final day = DateTime(today.year, today.month, today.day);
          final late =
              due != null && due.isBefore(day) && isPositiveAmount(status.open);
          return AppDetailBlock(
            rows: [
              if (status.dueDate != null)
                AppDetailRow(
                  icon: Icons.event_available_outlined,
                  label: 'Vade',
                  trailing: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: DateText.dayMonthYear(status.dueDate!)),
                        if (late)
                          TextSpan(
                            text:
                                ' · ${day.difference(due).inDays} gün gecikti',
                            style: TextStyle(
                              color: colors.expense,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              AppDetailRow(
                icon: receivable ? Icons.south_west : Icons.north_east,
                label: receivable ? 'Alınan' : 'Ödenen',
                value: MoneyText.format(status.settled, activity.currency),
              ),
              AppDetailRow(
                icon: Icons.hourglass_bottom,
                label: 'Kalan',
                trailing: Text(
                  MoneyText.format(status.open, activity.currency),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      if (balanceRows.isNotEmpty) ...[
        caption('Bu kayıttan sonra'),
        AppDetailBlock(rows: balanceRows),
      ],
    ];
  }

  List<AppDetailRow> _rows(BuildContext context) {
    AppDetailRow row(IconData icon, String label, String value) =>
        AppDetailRow(icon: icon, label: label, value: value);
    final source = activity.sourceName;
    final destination = activity.destinationName;
    final route = (source != null && destination != null)
        ? '$source → $destination'
        : null;
    return [
      row(
        Icons.event_outlined,
        'Tarih',
        DateText.dayMonthYear(activity.activityDate),
      ),
      if (activity.categoryName != null)
        row(Icons.local_offer_outlined, 'Kategori', activity.categoryName!),
      // Kaynak ve hedef türe göre adlandırılır: "kaynak → hedef" transferde
      // ve kart ödemesinde farklı bir şey söyler.
      ...switch (activity.kind) {
        ActivityKind.transfer => [
          if (source != null) row(Icons.north_east, 'Çıkan hesap', source),
          if (destination != null)
            row(Icons.south_west, 'Giren hesap', destination),
          if (activity.hasFee)
            AppDetailRow(
              icon: Icons.payments_outlined,
              label: 'Masraf',
              trailing: AppMoneyText(
                amount: activity.feeAmount!,
                currency: activity.currency,
                size: AppMoneySize.body,
                effect: AppMoneyEffect.expense,
                // Komisyon ve kesinti gibi işaretli: renk tek başına yetmez.
                signed: true,
              ),
            ),
        ],
        ActivityKind.cardPayment => [
          if (route != null)
            row(Icons.swap_horiz, 'Hesaplar', route)
          else if (source != null)
            row(Icons.account_balance_outlined, 'Hesap', source),
        ],
        ActivityKind.cardCharge => [
          if (source != null) row(Icons.credit_card, 'Kredi kartı', source),
        ],
        // Taksit tek para hareketidir; anapara/faiz onun bölünmesidir. Kırılım
        // burada çünkü "2.600'ün nesi gider" sorusunun cevabı bu.
        ActivityKind.debtPayment || ActivityKind.debtCollection => [
          if (source != null)
            row(Icons.account_balance_outlined, 'Hesap', source),
          ...?_splitRows(),
        ],
        ActivityKind.debtOpening || ActivityKind.accountTransaction => [
          if (source != null) row(_accountIcon(source), 'Hesap', source),
        ],
        // Borçlandırmanın hesabı yoktur: para el değiştirmedi.
        ActivityKind.counterpartyCharge ||
        ActivityKind.counterpartyWriteOff ||
        ActivityKind.obligation => [
          if (source != null) row(Icons.group_outlined, 'Karşı taraf', source),
        ],
        // Kartla tahsil (ADR 0019 T5) POS satışının parçalarını taşır:
        // komisyon ve hesaba geçecek net bu kaydın bölünmesidir.
        ActivityKind.counterpartySettlement ||
        ActivityKind.obligationSettlement when activity.isCardCollection => [
          if (destination != null)
            row(Icons.group_outlined, 'Karşı taraf', destination),
          row(
            Icons.point_of_sale_outlined,
            'POS',
            activity.channelName ?? 'Elle girildi',
          ),
          if (activity.hasFee)
            AppDetailRow(
              icon: Icons.percent,
              label: 'Komisyon',
              trailing: AppMoneyText(
                amount: activity.feeAmount!,
                currency: activity.currency,
                effect: AppMoneyEffect.expense,
                signed: true,
                size: AppMoneySize.body,
              ),
            ),
          AppDetailRow(
            icon: Icons.move_to_inbox_outlined,
            label: 'Net tutar',
            trailing: AppMoneyText(
              amount: activity.netAmount!,
              currency: activity.currency,
              size: AppMoneySize.body,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (source != null)
            row(Icons.account_balance_outlined, 'Hesap', source),
          if (activity.transferredOn != null)
            row(
              Icons.check_circle_outline,
              'Geçiş günü',
              DateText.dayMonthYear(activity.transferredOn!),
            )
          else if (activity.expectedTransferDate != null)
            row(
              Icons.schedule,
              'Beklenen gün',
              DateText.dayMonthYear(activity.expectedTransferDate!),
            ),
        ],
        ActivityKind.counterpartySettlement ||
        ActivityKind.counterpartyLoan ||
        ActivityKind.obligationSettlement => [
          if (source != null)
            row(Icons.account_balance_outlined, 'Hesap', source),
          if (destination != null)
            row(Icons.group_outlined, 'Karşı taraf', destination),
          // Satışla birlikte alınan peşin tahsilat (ya da alımla ödenen
          // peşin): tür aynı kalır, bağlı olduğu kayıt burada yazar.
          if (activity.paidWithTitle != null)
            row(
              activity.direction == ActivityDirection.payable
                  ? Icons.shopping_bag_outlined
                  : Icons.sell_outlined,
              activity.direction == ActivityDirection.payable
                  ? 'Alım'
                  : 'Satış',
              [
                activity.paidWithTitle!,
                if (activity.paidWithDate != null)
                  DateText.dayMonth(activity.paidWithDate!),
              ].join(' · '),
            ),
        ],
        // POS satışı tek kayıttır: brüt gelir başlıktaki tutardır, komisyon
        // ve hesaba geçecek net onun parçalarıdır ve burada okunur.
        ActivityKind.posSale => [
          if (activity.channelName != null)
            row(Icons.point_of_sale_outlined, 'POS', activity.channelName!),
          if (activity.hasFee)
            AppDetailRow(
              icon: Icons.percent,
              label: 'Komisyon',
              trailing: AppMoneyText(
                amount: activity.feeAmount!,
                currency: activity.currency,
                effect: AppMoneyEffect.expense,
                signed: true,
                size: AppMoneySize.body,
              ),
            ),
          if (activity.netAmount != null)
            AppDetailRow(
              icon: Icons.move_to_inbox_outlined,
              // Etiket kısa: `AppDetailRow` etiketi esnemez ve büyük yazıda
              // tutarı sıkıştırır. Geçip geçmediğini alttaki gün satırı söyler.
              label: 'Net tutar',
              trailing: AppMoneyText(
                amount: activity.netAmount!,
                currency: activity.currency,
                size: AppMoneySize.body,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          if (destination != null)
            row(Icons.account_balance_outlined, 'Hesap', destination),
          if (activity.transferredOn != null)
            row(
              Icons.check_circle_outline,
              'Geçiş günü',
              DateText.dayMonthYear(activity.transferredOn!),
            )
          else if (activity.expectedTransferDate != null)
            row(
              Icons.schedule,
              'Beklenen gün',
              DateText.dayMonthYear(activity.expectedTransferDate!),
            ),
        ],
        ActivityKind.posDeposit => [
          if (destination != null)
            row(
              Icons.account_balance_outlined,
              'Paranın geçtiği hesap',
              destination,
            ),
        ],
      },
      // Başlık zaten açıklamayı taşıyorsa aynı cümle iki kez yazılmaz.
      if (activity.description != null &&
          activity.description!.isNotEmpty &&
          activity.description != activity.title)
        row(Icons.notes, 'Açıklama', activity.description!),
      // Köken satırı yok (kullanıcı kararı, 2 Ekim 2026): ayrıntı kalabalıktı
      // ve köken bugün yalnız "neden iptal edilemiyor"u açıklıyor — onu da
      // alttaki kilit notu söylüyor. Banka bağlantısı gelirse geri eklenir.
      // Belgeler yalnız işlem kaydında olur ve yönetimi Veri araçlarındadır.
      if (activity.supportsAttachments)
        row(Icons.attach_file, 'Belge', 'Veri araçlarında'),
    ];
  }

  static IconData _accountIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('kart')) return Icons.credit_card;
    if (lower.contains('kasa') || lower.contains('cüzdan')) {
      return Icons.payments_outlined;
    }
    return Icons.account_balance_outlined;
  }

  /// Borç taksidinin anapara/faiz kırılımı.
  ///
  /// Faizi olmayan taksitte hiç çizilmez: `anapara 2.600 · faiz 0` satırı
  /// bilgi taşımaz, yalnız paneli uzatır.
  List<AppDetailRow>? _splitRows() {
    final interest = activity.interestPortion;
    final principal = activity.principalPortion;
    if (interest == null || principal == null || interest == '0.0000') {
      return null;
    }
    final isPayable = activity.kind == ActivityKind.debtPayment;
    return [
      AppDetailRow(
        icon: Icons.account_balance_wallet_outlined,
        label: 'Anapara',
        value: MoneyText.format(principal, activity.currency),
      ),
      AppDetailRow(
        icon: Icons.percent,
        label: isPayable ? 'Faiz (gider)' : 'Faiz (gelir)',
        value: MoneyText.format(interest, activity.currency),
      ),
    ];
  }
}

/// İşlem sonrası satırların ikonu ve etiketi. Etiketler kısadır:
/// `AppDetailRow` etiketi esnemez ve en büyük yazıda uzun etiket taşar.
enum _BalanceSlot {
  account(Icons.account_balance_wallet_outlined, 'Bakiye'),
  cardDebt(Icons.credit_card, 'Kart borcu'),
  cardLimit(Icons.speed, 'Limit'),
  counterparty(Icons.handshake_outlined, 'Cari'),
  debt(Icons.hourglass_bottom, 'Kalan');

  const _BalanceSlot(this.icon, this.label);

  final IconData icon;
  final String label;
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.activity,
    required this.effectLabel,
    required this.onCancel,
    required this.isCancelling,
    this.onShowDayClose,
    this.onDiscount,
  });

  final VoidCallback? onShowDayClose;

  /// Verilirse iptalin yanında `İndirim yap` (iki düğme yan yana; 27 Kasım
  /// 2026, panel kısaldı).
  final VoidCallback? onDiscount;
  final FinancialActivity activity;
  final String effectLabel;
  final Future<void> Function({bool withPaidNow})? onCancel;
  final bool isCancelling;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final note = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.4,
      color: surfaces.inkMuted,
    );

    if (activity.isCancelled) {
      return Text('Kayıt duruyor; toplamları artık etkilemez.', style: note);
    }
    // Ana tutar nötr olsa da masraf/komisyon/faiz gelir veya giderdir.
    final neutralNote = activity.effect == ActivityEffect.neutral
        ? Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.small),
            child: Text(
              activity.kind == ActivityKind.transfer && activity.hasFee
                  ? 'Masraf gider olarak yazılır; transfer iptal edilirse o da iptal olur. Aktarılan tutar gelir ya da gider sayılmaz.'
                  : activity.interestPortion != null &&
                        activity.interestPortion != '0.0000'
                  ? activity.kind == ActivityKind.debtCollection
                        ? 'Faiz gelir olarak yazılır. Tahsilatın geri kalanı alacağı kapatır, gelir sayılmaz.'
                        : 'Faiz gider olarak yazılır. Ödemenin geri kalanı borcu kapatır, gider sayılmaz.'
                  : activity.isCardCollection && activity.hasFee
                  ? 'Komisyon gider olarak yazılır. Bu alacak, yazıldığı gün gelir sayılır; tahsilatta yeniden gelir yazılmaz.'
                  : 'Gelir ya da gider sayılmaz.',
              style: note,
            ),
          )
        : null;
    if (onCancel == null) {
      // Neden iptal edilemediğini söylemek görünmez ya da ölü bir düğmeden
      // iyidir.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?neutralNote,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline, size: 16, color: surfaces.inkMuted),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Text(switch ((activity.origin, activity.kind)) {
                  (ActivityOrigin.dayClose, _) =>
                    'Gün sonundan gelen kayıt tek başına iptal edilemez; '
                        'gün sonu geri alınır.',
                  _ when activity.isCountedInDayClose =>
                    'Gün sonunda sayıldı; tek başına iptal edilemez. Önce '
                        'gün sonu geri alınır.',
                  // Kartla tahsilin parası yatışla hesaba geçti (ADR 0019
                  // T5): yatış geri alınınca tahsilat yeniden iptal edilir.
                  _
                      when activity.isCardCollection &&
                          activity.transferredOn != null =>
                    'Para yatışla hesaba geçti; iptal için önce Kasa\'daki '
                        'yatış geri alınır.',
                  (ActivityOrigin.recurring, _) =>
                    'Tekrarlayan plandan üretilen hareket iptal edilemez.',
                  (ActivityOrigin.installment, _) =>
                    'Taksit planından üretilen hareket iptal edilemez.',
                  (_, ActivityKind.posDeposit) =>
                    'Yatış, Kasa\'daki POS tahsilatlarından geri alınır.',
                  (_, ActivityKind.posSale) =>
                    'POS tahsilatı Kasa\'daki POS tahsilatlarından iptal '
                        'edilir.',
                  _ => 'Bu hareket türü iptal edilemez.',
                }, style: note),
              ),
            ],
          ),
          if (activity.belongsToDayClose && onShowDayClose != null) ...[
            const SizedBox(height: AppSpacing.small),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(AppSizes.button),
              ),
              onPressed: onShowDayClose,
              icon: const Icon(Icons.fact_check_outlined),
              label: const Text('Gün sonunu gör'),
            ),
          ],
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xSmall),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?neutralNote,
          if (onDiscount != null)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDiscount,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppSizes.button),
                    ),
                    child: const Text('İndirim yap'),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(child: _cancelButton(context, 'İptal et')),
              ],
            )
          else
            _cancelButton(context, 'Hareketi iptal et'),
        ],
      ),
    );
  }

  Widget _cancelButton(BuildContext context, String label) =>
      OutlinedButton.icon(
        onPressed: isCancelling ? null : () => _confirm(context),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppSizes.button),
        ),
        icon: isCancelling
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.block),
        label: Text(label),
      );

  Future<void> _confirm(BuildContext context) async {
    final subject = AppConfirmSubject(
      title: activity.title.isEmpty ? activity.kindLabel : activity.title,
      detail: [
        effectLabel,
        MoneyText.format(activity.amount, activity.currency),
        DateText.dayMonth(activity.activityDate),
        ?activity.sourceName,
      ].join(' · '),
      mark: activityLeadingMark(
        activity,
        tone: switch (activity.effect) {
          ActivityEffect.income => AppStatusTone.income,
          ActivityEffect.expense => AppStatusTone.expense,
          ActivityEffect.neutral => AppStatusTone.neutral,
        },
      ),
    );
    // Satışla alınan peşin tutar (`paidNow`) ayrı bir tahsilattır: iş
    // olmadıysa para kişinin hesabında kalır; kayıt yanlış girildiyse ikisi
    // birlikte iptal edilir (17 Kasım kararı). Soru tek panelde iki seçenek
    // olarak sorulur; vazgeçmek hiçbir şeyi iptal etmez.
    final paidNow = activity.paidNowAmount;
    if (paidNow != null && activity.kind == ActivityKind.counterpartyCharge) {
      final sale = activity.direction != ActivityDirection.payable;
      final paid = MoneyText.format(paidNow, activity.currency);
      final withPaidNow = await AppConfirmDialog.choose<bool>(
        context: context,
        subject: subject,
        title: sale
            ? 'Peşin alınan $paid da iptal edilsin mi?'
            : 'Peşin ödenen $paid da iptal edilsin mi?',
        choices: [
          const AppConfirmChoice(
            value: true,
            label: 'İkisini de iptal et',
            detail: 'Kayıt yanlış girildiyse.',
            icon: Icons.layers_clear_outlined,
          ),
          AppConfirmChoice(
            value: false,
            label: sale ? 'Yalnız satışı iptal et' : 'Yalnız alımı iptal et',
            detail: sale
                ? 'İş olmadıysa. Peşin alınan kişinin hesabında kalır; ona '
                      'borçlu görünürsünüz.'
                : 'İş olmadıysa. Peşin ödenen kişinin hesabında kalır; size '
                      'borçlu görünür.',
            icon: Icons.remove_circle_outline,
          ),
        ],
      );
      if (withPaidNow == null || !context.mounted) return;
      await onCancel!(withPaidNow: withPaidNow);
      return;
    }
    final confirmed = await AppConfirmDialog.show(
      context: context,
      destructive: true,
      subject: subject,
      title: 'Hareket iptal edilsin mi?',
      // Yükümlülük bir bütün olarak iptal edilir: ödendiyse ödemesi de
      // birlikte iptal olur. Satır ödenip ödenmediğini bilmez; cümle iki
      // hâli de söyler.
      lines: switch (activity.kind) {
        ActivityKind.obligation when activity.effect == ActivityEffect.income =>
          const [
            AppConfirmLine.removed('Alacak kaydı iptal edilir'),
            AppConfirmLine.removed(
              'Tahsil edildiyse tahsilatı da iptal edilir',
            ),
          ],
        ActivityKind.obligation => const [
          AppConfirmLine.removed('Borç kaydı iptal edilir'),
          AppConfirmLine.removed('Ödendiyse ödemesi de iptal edilir'),
        ],
        _ => const [
          AppConfirmLine.removed('Toplamları ve bakiyeleri artık etkilemez'),
          AppConfirmLine.kept(
            "Kayıt silinmez; İşlemler'de iptal edildi olarak görünür",
          ),
        ],
      },
      confirmLabel: 'Hareketi iptal et',
    );
    if (!confirmed || !context.mounted) return;
    await onCancel!(withPaidNow: false);
  }
}
