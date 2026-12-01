import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_date_leaf.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../day_close/presentation/day_close_controller.dart';
import '../../day_close/presentation/day_close_detail.dart';
import '../data/cash_register_models.dart';
import '../data/cash_repository.dart';
import 'cash_controller.dart';
import 'cash_count_view.dart';
import 'cash_parts.dart';

/// `Günler` (pano 33, 37; G1–G5): ayın takvimi (pazar dahil; hücrede gün
/// sonu tutarı ve sayım işareti), iki kutu (gün sonu, sayım farkı), farkı
/// olan günler; güne dokununca gün ayrıntısı. Ay okla gezilir. Tutarların
/// hepsi sunucudan; istemci yalnız gün sayar.
class CashDaysPage extends StatefulWidget {
  const CashDaysPage({
    required this.cashController,
    super.key,
    this.dayCloseController,
    this.onDayClose,
    this.daysController,
  });

  final CashCountController cashController;
  final DayCloseController? dayCloseController;

  /// Bugünün gün sonu (boş hâlin düğmesi).
  final VoidCallback? onDayClose;

  /// Testlerde saati sabitlemek için.
  final CashDaysController? daysController;

  @override
  State<CashDaysPage> createState() => _CashDaysPageState();
}

class _CashDaysPageState extends State<CashDaysPage> {
  late final CashDaysController days =
      widget.daysController ??
      CashDaysController(widget.cashController.repository);

  @override
  void initState() {
    super.initState();
    days.addListener(_changed);
    widget.cashController.addListener(_reload);
    days.load();
  }

  @override
  void dispose() {
    days.removeListener(_changed);
    widget.cashController.removeListener(_reload);
    if (widget.daysController == null) days.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Kasa yeniden okunduysa (fark kaydı, gün sonu) ay da yeniden okunur.
  bool _wasLoading = false;
  void _reload() {
    final loading = widget.cashController.isLoading;
    if (_wasLoading && !loading) days.load();
    _wasLoading = loading;
  }

  @override
  Widget build(BuildContext context) => CashPalette(
    child: Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Günler',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(child: _body(context)),
          ],
        ),
      ),
    ),
  );

  Widget _body(BuildContext context) {
    final data = days.data;
    if (data == null) {
      if (days.unauthorized) return const AppUnauthorizedView();
      if (days.errorMessage case final message? when !days.isLoading) {
        return AppErrorView(message: message, onRetry: days.load);
      }
      return const AppLoadingView(message: 'Günler yükleniyor');
    }
    final empty = data.days.isEmpty;
    return RefreshIndicator(
      onRefresh: days.load,
      child: ListView(
        padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
        children: [
          CashCard(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MonthBar(controller: days),
                const SizedBox(height: AppSpacing.medium),
                _Calendar(
                  controller: days,
                  onOpen: (day) => _openDay(context, day),
                  showKey: !empty,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          if (empty)
            _EmptyMonth(onDayClose: widget.onDayClose)
          else ...[
            _Summary(month: data),
            ..._differences(context, data),
          ],
        ],
      ),
    );
  }

  List<Widget> _differences(BuildContext context, CashRegisterMonth data) {
    final rows = [
      for (final day in data.days.reversed)
        if (day.count case final count? when count.differenceSign != 0)
          (day, count),
    ];
    final header = Padding(
      padding: const EdgeInsets.only(
        top: AppGaps.section,
        bottom: AppGaps.sectionTitle,
      ),
      child: AppSectionHeader(
        title: 'Farkı olan günler',
        padding: EdgeInsets.zero,
      ),
    );
    if (rows.isEmpty) {
      if (data.totals.countedDays == 0) return const [];
      final green = AppFinanceColors.of(context).income;
      return [
        header,
        CashCard(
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
                child: Icon(Icons.check, color: green),
              ),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bu ay her sayım tuttu',
                      style: cashText(
                        context,
                        AppTextSizes.row,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppGaps.rowText),
                    Text(
                      '${data.totals.countedDays} sayımın hepsinde kasa '
                      'tuttu.',
                      style: cashText(
                        context,
                        AppTextSizes.body,
                        color: AppSurfaces.of(context).inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      header,
      CashCard(
        child: Column(
          children: [
            for (final (index, (day, count)) in rows.indexed) ...[
              if (index > 0)
                const Divider(height: 1, indent: AppIconCapsule.rowInset),
              _DifferenceRow(
                date: day.date,
                count: count,
                canSave: _canSave(count),
                onTap: () => _openDay(context, day),
                onSave: () => _saveDifference(context),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  /// Fark yalnız güncel sayıma yazılır (`CashCount.RequiresRecount`): bugünün
  /// sayımı ve sonrasında kasaya kayıt girmemişse.
  bool _canSave(CashRegisterCountSummary count) {
    final today = widget.cashController.today;
    final current = today?.count;
    return current != null &&
        current.id == count.id &&
        !today!.requiresRecount &&
        count.adjustmentStatus == CashAdjustmentStatus.none;
  }

  Future<void> _saveDifference(BuildContext context) async {
    await showCashDifferenceForm(context, widget.cashController);
  }

  Future<void> _openDay(BuildContext context, CashRegisterMonthDay day) =>
      AppAdaptiveSheet.show<void>(
        context: context,
        builder: (_) => CashPalette(
          child: _DayDetail(
            day: day,
            canSave: day.count != null && _canSave(day.count!),
            onOpenDayClose:
                widget.dayCloseController == null || !day.hasDayClose
                ? null
                : () {
                    Navigator.of(context).pop();
                    showDayCloseDay(
                      context,
                      controller: widget.dayCloseController!,
                      date: day.date,
                    );
                  },
            onSave: () {
              Navigator.of(context).pop();
              _saveDifference(context);
            },
          ),
        ),
      );
}

/// Ayın adı ve iki ok; gelecek aya gidilmez.
class _MonthBar extends StatelessWidget {
  const _MonthBar({required this.controller});

  final CashDaysController controller;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    Widget button(IconData icon, String tooltip, VoidCallback? onTap) =>
        IconButton(
          tooltip: tooltip,
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: surfaces.cardMuted,
            foregroundColor: surfaces.ink,
            fixedSize: const Size.square(AppSizes.rowButton),
            minimumSize: const Size.square(AppSizes.rowButton),
          ),
          icon: Icon(icon, size: 20),
        );
    final month = controller.month;
    return Row(
      children: [
        Expanded(
          child: Text(
            DateText.monthYear(month.year, month.month),
            style: cashText(
              context,
              AppTextSizes.section,
              weight: FontWeight.w700,
            ),
          ),
        ),
        button(Icons.chevron_left, 'Önceki ay', controller.previousMonth),
        const SizedBox(width: AppSpacing.small),
        button(
          Icons.chevron_right,
          'Sonraki ay',
          controller.canGoNext ? controller.nextMonth : null,
        ),
      ],
    );
  }
}

/// Ay takvimi: pazartesiden başlar, pazar dahil. Hücrede gün, gün sonu
/// tutarı (kısaltılmış) ve sayım işareti; bugün koyu.
class _Calendar extends StatelessWidget {
  const _Calendar({
    required this.controller,
    required this.onOpen,
    required this.showKey,
  });

  final CashDaysController controller;
  final ValueChanged<CashRegisterMonthDay> onOpen;
  final bool showKey;

  static const _weekdays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final month = controller.month;
    final lead = DateTime(month.year, month.month).weekday - 1;
    final length = DateTime(month.year, month.month + 1, 0).day;
    final today = controller.today;
    final cells = <int?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= length; d++) d,
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    Widget key(int sign, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CashCountMark(sign: sign),
        const SizedBox(width: AppSpacing.xSmall),
        Text(
          label,
          style: cashText(
            context,
            AppTextSizes.micro,
            color: surfaces.inkMuted,
          ),
        ),
      ],
    );
    return Column(
      children: [
        Row(
          children: [
            for (final name in _weekdays)
              Expanded(
                child: Center(
                  child: Text(
                    name,
                    style: cashText(
                      context,
                      AppTextSizes.micro,
                      color: surfaces.inkMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xSmall),
        for (var row = 0; row < cells.length ~/ 7; row++)
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _cell(context, cells[row * 7 + i], today: today),
                ),
            ],
          ),
        if (showKey) ...[
          const SizedBox(height: AppSpacing.small),
          Wrap(
            spacing: AppSpacing.medium,
            children: [key(0, 'Tuttu'), key(-1, 'Eksik'), key(1, 'Fazla')],
          ),
        ],
      ],
    );
  }

  Widget _cell(BuildContext context, int? day, {required DateTime today}) {
    final surfaces = AppSurfaces.of(context);
    const height = AppSizes.button + AppSpacing.compact + AppSpacing.xSmall;
    if (day == null) return const SizedBox(height: height);
    final month = controller.month;
    final isToday =
        month.year == today.year &&
        month.month == today.month &&
        day == today.day;
    final record = controller.dayOf(day);
    final amount = record != null && record.hasDayClose
        ? cashCellAmount(record.dayCloseTotal)
        : '';
    final count = record?.count;
    final ink = isToday ? surfaces.card : null;
    return Semantics(
      button: record != null,
      label: [
        '$day ${DateText.months[month.month - 1]}',
        if (record != null && record.hasDayClose)
          'gün sonu ${MoneyText.format(record.dayCloseTotal, 'TRY')}',
        if (count != null)
          switch (count.differenceSign) {
            < 0 => 'sayım eksik',
            > 0 => 'sayım fazla',
            _ => 'sayım tuttu',
          },
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: record == null ? null : () => onOpen(record),
        child: Container(
          height: height,
          margin: const EdgeInsets.all(AppSpacing.xxSmall),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxSmall),
          decoration: BoxDecoration(
            color: isToday
                ? surfaces.ink
                : record == null
                ? null
                : surfaces.cardMuted,
            borderRadius: BorderRadius.circular(AppSpacing.step10),
          ),
          // Büyük yazıda hücre büyümez; içerik küçülür (takvim hizası).
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$day',
                  style: cashText(
                    context,
                    AppTextSizes.compact,
                    weight: record == null && !isToday
                        ? FontWeight.w400
                        : FontWeight.w700,
                    color: ink ?? (record == null ? surfaces.inkMuted : null),
                    height: 1.1,
                  ),
                ),
                if (amount.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xxSmall),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      amount,
                      maxLines: 1,
                      style: cashText(
                        context,
                        AppTextSizes.leafMonth,
                        color: ink ?? surfaces.inkMuted,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
                if (count != null) ...[
                  const SizedBox(height: AppSpacing.xxSmall),
                  CashCountMark(sign: count.differenceSign),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hücredeki tutar: 99.999'a kadar tam (`9.870`), 100 binden itibaren
/// `112 bin`, milyondan itibaren `1,25 mn` (pano 34). Tam tutar günün
/// ayrıntısındadır. Yalnız gösterimdir; sunucunun tutarını kısaltır.
String cashCellAmount(String amount) {
  final whole = MoneyText.unsigned(amount).split('.').first;
  final digits = whole.replaceFirst(RegExp('^0+(?=.)'), '');
  if (digits.length >= 7) {
    final millions = digits.substring(0, digits.length - 6);
    final fraction = digits.substring(digits.length - 6, digits.length - 4);
    final shown = millions.length >= 2
        ? millions
        : fraction == '00'
        ? millions
        : '$millions,${fraction.endsWith('0') ? fraction[0] : fraction}';
    return '$shown mn';
  }
  if (digits.length >= 6) {
    return '${digits.substring(0, digits.length - 3)} bin';
  }
  final text = MoneyText.format('$digits.0000', 'TRY');
  return text.substring(1, text.length - 3);
}

/// İki kutu aynı yapıda: simge ve ad, büyük sayı, çubuk, tek satır açıklama.
class _Summary extends StatelessWidget {
  const _Summary({required this.month});

  final CashRegisterMonth month;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final totals = month.totals;
    var ok = 0;
    var short = 0;
    var over = 0;
    for (final day in month.days) {
      switch (day.count?.differenceSign) {
        case null:
          break;
        case < 0:
          short++;
        case > 0:
          over++;
        default:
          ok++;
      }
    }
    final noDifference = moneySign(totals.differenceTotal) == 0;
    final differenceColor = noDifference ? colors.income : colors.expense;
    final differenceText = noDifference
        ? 'Fark yok'
        : (moneySign(totals.differenceTotal) > 0 ? '+' : '−') +
              cashWholeAmount(MoneyText.unsigned(totals.differenceTotal));
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SummaryTile(
              icon: Icons.receipt_long_outlined,
              tint: surfaces.ink,
              title: 'Gün sonu',
              value: cashWholeAmount(totals.dayCloseTotal),
              bar: [(totals.dayCloseDays, surfaces.ink)],
              of: totals.elapsedDays,
              foot:
                  'Girilen: ${totals.dayCloseDays} / ${totals.elapsedDays} gün',
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: _SummaryTile(
              icon: Icons.calculate_outlined,
              tint: differenceColor,
              title: 'Sayım farkı',
              value: totals.countedDays == 0 ? 'Sayım yok' : differenceText,
              valueColor: totals.countedDays == 0 ? null : differenceColor,
              bar: [
                (ok, colors.income),
                (short, colors.expense),
                (over, colors.income.withValues(alpha: 0.45)),
              ],
              of: totals.elapsedDays,
              foot:
                  'Sayılan: ${totals.countedDays} / ${totals.elapsedDays} gün',
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.value,
    required this.bar,
    required this.of,
    required this.foot,
    this.valueColor,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String value;
  final Color? valueColor;
  final List<(int, Color)> bar;
  final int of;
  final String foot;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final filled = bar.fold(0, (sum, part) => sum + part.$1);
    final rest = of - filled;
    final parts = [
      for (final part in bar)
        if (part.$1 > 0) part,
      if (rest > 0) (rest, surfaces.border),
    ];
    return CashCard(
      padding: const EdgeInsets.all(AppSpacing.compact),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: AppSizes.fieldMark,
                height: AppSizes.fieldMark,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Icon(icon, size: 18, color: tint),
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: cashText(
                    context,
                    AppTextSizes.caption,
                    weight: FontWeight.w600,
                    color: surfaces.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.small),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: cashText(
                context,
                AppTextSizes.metric,
                weight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(height: AppSpacing.small),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.xSmall),
            child: SizedBox(
              height: AppSpacing.step6,
              child: Row(
                children: [
                  if (parts.isEmpty)
                    Expanded(
                      child: ColoredBox(
                        color: surfaces.border,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  for (final (index, (count, color)) in parts.indexed) ...[
                    if (index > 0) const SizedBox(width: AppSpacing.xxSmall),
                    Expanded(
                      flex: count,
                      child: ColoredBox(
                        color: color,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.step6),
          Text(
            foot,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: cashText(
              context,
              AppTextSizes.micro,
              color: surfaces.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Farkı olan bir gün: yaprak, `Kasa eksik çıktı`, kaydın durumu; sağda
/// işaretli tutar ve (açıksa) `Kaydet ›`.
class _DifferenceRow extends StatelessWidget {
  const _DifferenceRow({
    required this.date,
    required this.count,
    required this.canSave,
    required this.onTap,
    required this.onSave,
  });

  final String date;
  final CashRegisterCountSummary count;
  final bool canSave;
  final VoidCallback onTap;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final over = count.differenceSign > 0;
    final open = count.adjustmentStatus != CashAdjustmentStatus.recorded;
    final parsed = DateTime.tryParse(date);
    final (IconData icon, String how) = switch (count.adjustmentStatus) {
      CashAdjustmentStatus.none => (Icons.notes, 'Henüz kaydedilmedi'),
      CashAdjustmentStatus.cancelled => (Icons.notes, 'Kaydı iptal edildi'),
      CashAdjustmentStatus.recorded => switch (count.adjustmentKind) {
        CashAdjustmentKind.income => (Icons.south_west, 'Gelir olarak yazıldı'),
        CashAdjustmentKind.tookForMyself => (
          Icons.person_outline,
          'Kendime aldım',
        ),
        _ => (Icons.north_east, 'Gider olarak yazıldı'),
      },
    };
    final amount =
        (over ? '+' : '−') +
        cashWholeAmount(MoneyText.unsigned(count.difference ?? '0.0000'));
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.step10,
        ),
        child: Row(
          children: [
            AppDateLeaf(
              day: parsed?.day ?? 0,
              month: parsed == null
                  ? ''
                  : DateText.shortMonths[parsed.month - 1],
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    over ? 'Kasa fazla çıktı' : 'Kasa eksik çıktı',
                    style: cashText(
                      context,
                      AppTextSizes.row,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppGaps.rowText),
                  Row(
                    children: [
                      Icon(
                        icon,
                        size: 15,
                        color: open ? colors.expense : surfaces.inkMuted,
                      ),
                      const SizedBox(width: AppSpacing.xSmall),
                      Flexible(
                        child: Text(
                          how,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: cashText(
                            context,
                            AppTextSizes.body,
                            weight: open ? FontWeight.w600 : FontWeight.w400,
                            color: open ? colors.expense : surfaces.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.small),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: cashText(
                    context,
                    AppTextSizes.row,
                    weight: FontWeight.w700,
                    color: over ? colors.income : colors.expense,
                  ),
                ),
                if (canSave) ...[
                  const SizedBox(height: AppGaps.rowText),
                  InkWell(
                    key: ValueKey('cash-days-save-${count.id}'),
                    onTap: onSave,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Kaydet',
                          style: cashText(
                            context,
                            AppTextSizes.caption,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          size: 16,
                          color: surfaces.ink,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Hiç kaydı olmayan ay: takvimin nasıl dolacağını gösteren örnek gün kutusu
/// ve bugünün işi (pano 41).
class _EmptyMonth extends StatelessWidget {
  const _EmptyMonth({this.onDayClose});

  final VoidCallback? onDayClose;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    Widget explain(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxSmall),
      child: Row(
        children: [
          Container(
            width: AppSpacing.step14,
            height: 1,
            color: surfaces.borderStrong,
          ),
          const SizedBox(width: AppSpacing.step6),
          Expanded(
            child: Text(
              text,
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
    return CashCard(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Her gün takvimde bir kutu olur',
            style: cashText(context, AppTextSizes.row, weight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.compact),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: AppSizes.quickTile + AppSpacing.compact,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.compact,
                  ),
                  decoration: BoxDecoration(
                    color: surfaces.cardMuted,
                    borderRadius: BorderRadius.circular(AppRadius.inner),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '1',
                        style: cashText(
                          context,
                          AppTextSizes.row,
                          weight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxSmall),
                      Text(
                        '9.870',
                        style: cashText(
                          context,
                          AppTextSizes.leafMonth,
                          color: surfaces.inkMuted,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xSmall),
                      const CashCountMark(sign: 0),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    explain('Gün'),
                    explain('Gün sonu tutarı'),
                    explain('Kasa sayımı: tuttu, eksik ya da fazla'),
                  ],
                ),
              ),
            ],
          ),
          if (onDayClose != null) ...[
            const SizedBox(height: AppSpacing.medium),
            FilledButton(
              key: const ValueKey('cash-days-day-close'),
              onPressed: onDayClose,
              child: const Text('Bugünün gün sonunu gir'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Gün ayrıntısı (pano 37): gün sonu POS'lara bölünmüş (banka logolu),
/// `Σ Toplam`; sayım `Olmalı / Sayılan` ve eksik ya da fazla.
class _DayDetail extends StatelessWidget {
  const _DayDetail({
    required this.day,
    required this.canSave,
    required this.onSave,
    this.onOpenDayClose,
  });

  final CashRegisterMonthDay day;
  final bool canSave;
  final VoidCallback onSave;
  final VoidCallback? onOpenDayClose;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final count = day.count;
    Widget item(
      Widget lead,
      String label,
      String value, {
      bool bold = false,
      Color? color,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xSmall),
      child: Row(
        children: [
          SizedBox.square(
            dimension: AppSpacing.step20 + AppSpacing.xxSmall,
            child: Center(child: lead),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Text(
              label,
              style: cashText(
                context,
                AppTextSizes.body,
                weight: bold && color != null
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: bold && color != null ? color : surfaces.inkMuted,
              ),
            ),
          ),
          Text(
            value,
            style: cashText(
              context,
              AppTextSizes.body,
              weight: bold ? FontWeight.w700 : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
    Widget block({
      required IconData icon,
      required String title,
      required List<Widget> lines,
      String? action,
      VoidCallback? onAction,
      Key? actionKey,
    }) => Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: surfaces.cardMuted,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: surfaces.ink),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Text(
                  title,
                  style: cashText(
                    context,
                    AppTextSizes.row,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.small),
          ...lines,
          if (action != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.small),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InkWell(
                key: actionKey,
                onTap: onAction,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action,
                      style: cashText(
                        context,
                        AppTextSizes.compact,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 20, color: surfaces.ink),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
    final divider = Divider(
      height: AppSpacing.compact,
      color: surfaces.borderStrong.withValues(alpha: 0.5),
    );
    final sign = count?.differenceSign ?? 0;
    return Material(
      color: surfaces.card,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: AppSheetInsets.detail(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  DateText.dayMonthWeekday(day.date),
                  style: cashText(
                    context,
                    AppTextSizes.screenTitle,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              if (day.hasDayClose)
                block(
                  icon: Icons.receipt_long_outlined,
                  title: 'Gün sonu',
                  lines: [
                    if (moneySign(day.cashTotal) != 0)
                      item(
                        Icon(
                          Icons.payments_outlined,
                          size: 20,
                          color: surfaces.inkMuted,
                        ),
                        'Nakit',
                        MoneyText.format(day.cashTotal, 'TRY'),
                      ),
                    for (final pos in day.pos)
                      item(
                        CashBankMark(
                          name: pos.name ?? 'POS',
                          bankKey: pos.bankKey,
                          size: AppSpacing.step20 + AppSpacing.xxSmall,
                        ),
                        pos.name ?? 'POS',
                        MoneyText.format(pos.amount, 'TRY'),
                      ),
                    divider,
                    item(
                      Icon(Icons.functions, size: 20, color: surfaces.ink),
                      'Toplam',
                      MoneyText.format(day.dayCloseTotal, 'TRY'),
                      bold: true,
                    ),
                  ],
                  action: 'Gün sonunu aç',
                  onAction: onOpenDayClose,
                  actionKey: const ValueKey('cash-day-open-close'),
                ),
              if (count != null) ...[
                if (day.hasDayClose) const SizedBox(height: AppSpacing.small),
                block(
                  icon: Icons.calculate_outlined,
                  title: 'Kasa sayımı',
                  lines: [
                    if (count.expected case final expected?)
                      item(
                        const SizedBox.shrink(),
                        'Olmalı',
                        MoneyText.format(expected, 'TRY'),
                      ),
                    item(
                      const SizedBox.shrink(),
                      'Sayılan',
                      MoneyText.format(count.counted, 'TRY'),
                    ),
                    divider,
                    item(
                      CashCountMark(
                        sign: sign,
                        size: AppSpacing.medium + AppSpacing.xxSmall,
                      ),
                      switch (sign) {
                        < 0 => 'Eksik',
                        > 0 => 'Fazla',
                        _ => 'Tuttu',
                      },
                      sign == 0
                          ? ''
                          : MoneyText.format(
                              count.difference!,
                              'TRY',
                            ).replaceFirst('-', '−'),
                      bold: true,
                      color: sign < 0
                          ? colors.expense
                          : sign > 0
                          ? colors.income
                          : colors.income,
                    ),
                  ],
                  action: canSave ? 'Farkı kaydet' : null,
                  onAction: canSave ? onSave : null,
                  actionKey: const ValueKey('cash-day-save'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
