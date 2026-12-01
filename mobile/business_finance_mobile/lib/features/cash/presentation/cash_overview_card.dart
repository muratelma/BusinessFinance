import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../data/cash_register_models.dart';
import '../data/cash_repository.dart';
import 'cash_parts.dart';

/// Kasa'nın tek büyük kartı (pano 21, 27, 31 N1): kasada olması gereken ve
/// bugünün girdi/çıktısı, haftanın eğrisi ve iki katlı gün ekseni, hemen
/// altında nakit işleri; ince bir boşlukla `Bugün` ve iki adım, altında tek
/// dolu düğme. Tutarların hepsi sunucudan; istemci hesaplamaz.
class CashOverviewCard extends StatefulWidget {
  const CashOverviewCard({
    required this.overview,
    required this.onDayClose,
    required this.onCount,
    required this.onSaveDifference,
    required this.onOpenDays,
    required this.onPayFromCash,
    required this.onTransfer,
    required this.onTookForMyself,
    super.key,
    this.onOpenDay,
    this.onOpenTodayFlows,
    this.justOpened = false,
    this.busy = false,
  });

  final CashRegisterOverview overview;
  final VoidCallback onDayClose;
  final VoidCallback onCount;
  final VoidCallback onSaveDifference;
  final VoidCallback onOpenDays;
  final VoidCallback onPayFromCash;
  final VoidCallback onTransfer;
  final VoidCallback onTookForMyself;

  /// Kapalı günün ayrıntısı (gün sonu adımına dokununca).
  final ValueChanged<String>? onOpenDay;

  /// Girdi/çıktıya dokununca İşlemler `Kasa · Bugün`.
  final VoidCallback? onOpenTodayFlows;

  /// Kasa bu oturumda kuruldu: `Bugün açıldı`.
  final bool justOpened;
  final bool busy;

  @override
  State<CashOverviewCard> createState() => _CashOverviewCardState();
}

class _CashOverviewCardState extends State<CashOverviewCard> {
  /// Eğride seçili gün (o günün kapanışı yazar); bugün seçilmez.
  int? selected;

  CashRegisterOverview get overview => widget.overview;

  /// Geçmiş altı gün hiç kıpırdamamış ve işaretsiz: eğri yerine örnek çizilir
  /// (pano 41, ilk gün). Düz çizgi "veri yok"u "kasada hiç hareket yok"tan
  /// ayıramaz.
  bool get _flatWeek {
    final days = overview.recentDays;
    if (days.length < 2) return true;
    final first = days.first.closingBalance;
    for (final day in days.take(days.length - 1)) {
      if (day.closingBalance != first || day.hasDayClose || day.count != null) {
        return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final flat = _flatWeek;
    return CashCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _amountRow(context, flat),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.small,
              AppSpacing.compact,
              AppSpacing.small,
              AppSpacing.compact,
            ),
            child: Column(
              children: [
                if (flat)
                  _GhostCurve(note: 'Haftanın eğrisi günler geçtikçe oluşur')
                else
                  _WeekCurve(
                    days: overview.recentDays,
                    selected: selected,
                    currency: overview.currency,
                  ),
                const SizedBox(height: AppSpacing.small),
                _axis(context, flat),
              ],
            ),
          ),
          CashActionRow(
            actions: [
              CashAction(
                Icons.north_east,
                'Kasadan öde',
                widget.busy ? null : widget.onPayFromCash,
                key: const ValueKey('cash-pay'),
              ),
              CashAction(
                Icons.swap_horiz,
                'Aktar',
                widget.busy ? null : widget.onTransfer,
                key: const ValueKey('cash-transfer'),
              ),
              CashAction(
                Icons.person_outline,
                'Kendime aldım',
                widget.busy ? null : widget.onTookForMyself,
                key: const ValueKey('cash-took-for-myself'),
              ),
            ],
          ),
          Container(height: AppSpacing.small, color: surfaces.canvas),
          _today(context),
        ],
      ),
    );
  }

  Widget _amountRow(BuildContext context, bool flat) {
    final surfaces = AppSurfaces.of(context);
    final count = overview.count;
    final into = count?.todayInflow;
    final out = count?.todayOutflow;
    final flows = [
      if (into != null && moneySign(into) != 0)
        (Icons.south_west, cashWholeAmount(MoneyText.unsigned(into)), 'girdi'),
      if (out != null && moneySign(out) != 0)
        (Icons.north_east, cashWholeAmount(MoneyText.unsigned(out)), 'çıktı'),
    ];
    Widget flowLine((IconData, String, String) flow, {double? minHeight}) {
      final (icon, value, word) = flow;
      return Semantics(
        button: widget.onOpenTodayFlows != null,
        child: InkWell(
          key: ValueKey('cash-today-$word'),
          onTap: widget.onOpenTodayFlows,
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight ?? 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: surfaces.inkMuted),
                const SizedBox(width: AppSpacing.xSmall),
                Text(
                  value,
                  style: cashText(
                    context,
                    AppTextSizes.compact,
                    weight: FontWeight.w600,
                  ),
                ),
                Text(
                  ' $word',
                  style: cashText(
                    context,
                    AppTextSizes.caption,
                    color: surfaces.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final Widget? opened = flows.isEmpty && widget.justOpened
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.small,
              vertical: AppSpacing.xSmall,
            ),
            decoration: BoxDecoration(
              color: surfaces.cardMuted,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Text(
              'Bugün açıldı',
              style: cashText(
                context,
                AppTextSizes.caption,
                weight: FontWeight.w600,
              ),
            ),
          )
        : null;
    final amount =
        overview.count?.expectedBalance ??
        overview.register?.balance ??
        '0.0000';
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        'Kasada olması gereken',
        maxLines: 1,
        style: cashText(context, AppTextSizes.body, color: surfaces.inkMuted),
      ),
    );
    final money = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: AppMoneyText(
        key: const ValueKey('cash-expected'),
        amount: amount,
        currency: overview.currency,
        size: AppMoneySize.hero,
      ),
    );
    const padding = EdgeInsets.fromLTRB(
      AppSpacing.medium,
      AppSpacing.medium,
      AppSpacing.medium,
      0,
    );
    // Büyük yazıda yan yana sığmaz: girdi/çıktı tutarın altına iner. Bu
    // düzende satırlar kendi başına durur ve dokunma alanı 48 dp olur.
    if (context.usesLargeText) {
      return Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label,
            money,
            for (final flow in flows)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: flowLine(flow, minHeight: AppSizes.button),
              ),
            if (opened != null) ...[
              const SizedBox(height: AppSpacing.xSmall),
              opened,
            ],
          ],
        ),
      );
    }
    // Pano 31: girdi etiketin satırında, çıktı tutarın satırında; sağ
    // uçları eğrinin son noktasının sağ kenarıyla hizalı (nokta son günün
    // sütununun ortasında). Pano 41: `Bugün açıldı` tutarın satırında, aynı
    // hizada. Girdi/çıktı kendi boyu kadar yer kaplar.
    final days = overview.recentDays.isEmpty ? 7 : overview.recentDays.length;
    return Padding(
      padding: padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final curveWidth =
              constraints.maxWidth +
              2 * AppSpacing.medium -
              2 * AppSpacing.small;
          final dotRight =
              AppSpacing.small +
              curveWidth / (2 * days) -
              _CurvePainter.dotRadius;
          final inset = math.max(0.0, dotRight - AppSpacing.medium);
          Widget side(Widget child) => Padding(
            padding: EdgeInsets.only(left: AppSpacing.small, right: inset),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: child,
              ),
            ),
          );
          final top = flows.length > 1 ? flows.first : null;
          final bottom = flows.isEmpty ? null : flows.last;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: label),
                  if (top != null) side(flowLine(top)),
                ],
              ),
              Row(
                children: [
                  Expanded(child: money),
                  if (bottom != null)
                    side(flowLine(bottom))
                  else if (opened != null)
                    side(opened),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _axis(BuildContext context, bool flat) {
    final surfaces = AppSurfaces.of(context);
    final days = overview.recentDays;
    return Row(
      children: [
        for (final (index, day) in days.indexed)
          Expanded(
            child: _AxisDay(
              day: day,
              isToday: index == days.length - 1,
              isSelected: selected == index,
              faded: flat && index != days.length - 1,
              ink: surfaces.ink,
              card: surfaces.card,
              muted: surfaces.inkMuted,
              onTap: flat || index == days.length - 1
                  ? null
                  : () => setState(
                      () => selected = selected == index ? null : index,
                    ),
            ),
          ),
      ],
    );
  }

  Widget _today(BuildContext context) {
    final step = overview.dayClose;
    final today = overview.count;
    final count = today?.count;
    final head = Row(
      children: [
        Expanded(
          child: Text(
            'Bugün · ${DateText.dayMonth(overview.today)}',
            style: cashText(context, AppTextSizes.row, weight: FontWeight.w600),
          ),
        ),
        CashMoreLink(
          key: const ValueKey('cash-open-days'),
          label: 'Günler',
          onTap: widget.onOpenDays,
        ),
      ],
    );
    // Başlığın bağlantısı 48 dp dokunma alanı taşır (yazıdan 24 dp uzun);
    // panodaki 12 dp boşluk o payla tutturulur.
    final children = <Widget>[head];
    if (!step.hasAnyDayClose) {
      children.addAll(_countOnly(context, count));
    } else {
      children.addAll(_steps(context, step, today, count));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        0,
        AppSpacing.medium,
        AppSpacing.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  /// Sayımın kısa sonucu: `Sayılmadı`, `Tuttu`, `₺120 eksik`, `₺80 fazla`.
  (String, bool) _countValue(CashCountItem? count) {
    if (count == null) return ('Sayılmadı', false);
    final sign = moneySign(count.difference);
    if (sign == 0) return ('Tuttu', false);
    final amount = cashWholeAmount(MoneyText.unsigned(count.difference!));
    return sign < 0 ? ('$amount eksik', true) : ('$amount fazla', false);
  }

  List<Widget> _steps(
    BuildContext context,
    CashRegisterDayCloseStep step,
    CashCountToday? today,
    CashCountItem? count,
  ) {
    final closeDone = step.isDone;
    final closeValue = closeDone
        ? [
            cashWholeAmount(step.total),
            if (step.zNumber case final z?) 'Z $z',
          ].join(' · ')
        : 'Girilmedi';
    final (countValue, countBad) = _countValue(count);
    final countSettled =
        count != null &&
        (moneySign(count.difference) == 0 || count.isAdjusted) &&
        !_changedSinceCount(today);
    final openDifference =
        count != null &&
        !count.isAdjusted &&
        !count.adjustmentCancelled &&
        moneySign(count.difference) != 0;
    final recount = _changedSinceCount(today);
    final same = today?.differenceSameAsPrevious ?? false;

    final List<(String, VoidCallback, Key)> buttons;
    if (!closeDone) {
      buttons = [
        (
          'Gün sonunu gir',
          widget.onDayClose,
          const ValueKey('cash-primary-day-close'),
        ),
      ];
    } else if (count == null) {
      buttons = [
        ('Kasayı say', widget.onCount, const ValueKey('cash-primary-count')),
      ];
    } else if (recount || count.adjustmentCancelled) {
      buttons = [
        ('Yeniden say', widget.onCount, const ValueKey('cash-primary-count')),
      ];
    } else if (openDifference && same) {
      // Aynı fark bir kez daha sayıldı: kullanıcı onu geçen sayımda da
      // kaydetmemeyi seçmişti; kayıt öne çıkmaz.
      buttons = [
        (
          'Farkı kaydet',
          widget.onSaveDifference,
          const ValueKey('cash-primary-difference'),
        ),
        ('Yeniden say', widget.onCount, const ValueKey('cash-recount')),
      ];
    } else if (openDifference) {
      buttons = [
        ('Yeniden say', widget.onCount, const ValueKey('cash-recount')),
        (
          'Farkı kaydet',
          widget.onSaveDifference,
          const ValueKey('cash-primary-difference'),
        ),
      ];
    } else {
      buttons = const [];
    }

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _StepTile(
              key: const ValueKey('cash-step-day-close'),
              number: 1,
              icon: Icons.receipt_long_outlined,
              title: 'Gün sonu',
              value: closeValue,
              next: !closeDone,
              done: closeDone,
              onTap: closeDone
                  ? () => widget.onOpenDay?.call(overview.today)
                  : widget.onDayClose,
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: _StepTile(
              key: const ValueKey('cash-step-count'),
              number: 2,
              icon: Icons.calculate_outlined,
              title: 'Kasa sayımı',
              value: countValue,
              bad: countBad && !countSettled,
              next: closeDone && !countSettled,
              done: countSettled,
              onTap: openDifference && !recount
                  ? widget.onSaveDifference
                  : widget.onCount,
            ),
          ),
        ],
      ),
      if (_note(today, count) case final note?) _noteLine(context, note),
      if (buttons.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.medium),
        _buttons(buttons, filled: !(openDifference && same && !recount)),
      ],
    ];
  }

  /// Sayımdan sonra kasaya kayıt girdi: sunucu söyler (`requiresRecount`) ya
  /// da bakiye sayım anındakinden farklı.
  bool _changedSinceCount(CashCountToday? today) =>
      (today?.requiresRecount ?? false) ||
      moneySign(today?.changeSinceCount) != 0;

  /// Adımların altındaki tek kısa satır (ilke 3): yalnız gerektiğinde.
  /// Uygulama kaydın sayımdan sonra **girildiğini** bilir, ne zaman
  /// **olduğunu** bilmez; fark ancak yeni bir sayımla kaydedilir (8 Ekim
  /// 2026). Önceki sayımın farkı geçmiş olarak yazar (KS4).
  String? _note(CashCountToday? today, CashCountItem? count) {
    if (today == null) return null;
    if (count == null) {
      final carried = today.previousUnrecordedDifference;
      final previous = today.previousCount;
      if (carried == null || previous == null) return null;
      final amount = cashWholeAmount(MoneyText.unsigned(carried));
      final side = moneySign(carried) < 0 ? 'eksik' : 'fazla';
      return '${DateText.dayMonth(previous.countDate)} sayımında $amount '
          '$side çıkmıştı'
          '${previous.adjustmentCancelled ? '; fark kaydı iptal edildi' : ''}.';
    }
    if (count.adjustmentCancelled) {
      return 'Fark için yazılan kayıt iptal edildi. Farkı yeniden kaydetmek '
          'için kasayı yeniden sayın.';
    }
    if (_changedSinceCount(today)) {
      if (count.isAdjusted) {
        return 'Sayımdan sonra kasaya kayıt girildi. Emin olmak için '
            'yeniden sayın.';
      }
      if (moneySign(count.difference) == 0) {
        return 'Sayımdan sonra kayıt girildi; kasa yine uygulamayla aynı.';
      }
      return 'Sayımdan sonra kasaya kayıt girildi. Farkı görmek için kasayı '
          'yeniden sayın.';
    }
    if (!count.isAdjusted &&
        moneySign(count.difference) != 0 &&
        today.differenceSameAsPrevious) {
      return 'Fark son sayımdakiyle aynı.';
    }
    return null;
  }

  Widget _noteLine(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.compact),
    child: Text(
      text,
      key: const ValueKey('cash-today-note'),
      style: cashText(
        context,
        AppTextSizes.caption,
        color: AppSurfaces.of(context).inkMuted,
      ),
    ),
  );

  /// Gün sonu kullanmayan kullanıcı (KY4, pano 30): yalnız sayım; gün sonu
  /// sessiz bir bağlantı, her gün uyarı vermez.
  List<Widget> _countOnly(BuildContext context, CashCountItem? count) {
    final surfaces = AppSurfaces.of(context);
    final (value, bad) = _countValue(count);
    final today = overview.count;
    final changed = _changedSinceCount(today);
    final openDifference =
        count != null &&
        !count.isAdjusted &&
        !count.adjustmentCancelled &&
        moneySign(count.difference) != 0 &&
        !changed;
    return [
      Row(
        children: [
          const AppIconCapsule(icon: Icons.calculate_outlined),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kasa sayımı',
                  style: cashText(
                    context,
                    AppTextSizes.caption,
                    color: surfaces.inkMuted,
                  ),
                ),
                Text(
                  count == null ? 'Bugün sayılmadı' : value,
                  style: cashText(
                    context,
                    AppTextSizes.row,
                    weight: FontWeight.w600,
                    color: bad ? AppFinanceColors.of(context).expense : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      if (_note(today, count) case final note?) _noteLine(context, note),
      const SizedBox(height: AppSpacing.medium),
      if (count == null || changed || count.adjustmentCancelled)
        _buttons([
          (
            count == null ? 'Kasayı say' : 'Yeniden say',
            widget.onCount,
            const ValueKey('cash-primary-count'),
          ),
        ])
      else if (openDifference)
        _buttons([
          ('Yeniden say', widget.onCount, const ValueKey('cash-recount')),
          (
            'Farkı kaydet',
            widget.onSaveDifference,
            const ValueKey('cash-primary-difference'),
          ),
        ]),
      Center(
        child: TextButton(
          key: const ValueKey('cash-day-close-link'),
          onPressed: widget.onDayClose,
          style: TextButton.styleFrom(foregroundColor: surfaces.inkMuted),
          child: const Text('Günün satışını gir'),
        ),
      ),
    ];
  }

  /// Tek dolu düğme; iki düğmede ilki çerçeveli. [filled] `false` ise hiçbiri
  /// dolu değildir (sıradaki iş belli değil).
  Widget _buttons(
    List<(String, VoidCallback, Key)> items, {
    bool filled = true,
  }) => Row(
    children: [
      for (final (index, (label, onTap, key)) in items.indexed) ...[
        if (index > 0) const SizedBox(width: AppSpacing.small),
        Expanded(
          child: filled && index == items.length - 1
              ? FilledButton(
                  key: key,
                  onPressed: widget.busy ? null : onTap,
                  child: Text(label, maxLines: 1),
                )
              : OutlinedButton(
                  key: key,
                  onPressed: widget.busy ? null : onTap,
                  child: Text(label, maxLines: 1),
                ),
        ),
      ],
    ],
  );
}

/// Bugünün bir adımı (pano 04 A2, 31): simge, `1. adım` ya da tik, ad ve
/// tek satır değer. Sıradaki adım koyu çerçeveli.
class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.icon,
    required this.title,
    required this.value,
    required this.next,
    required this.done,
    required this.onTap,
    super.key,
    this.bad = false,
  });

  final int number;
  final IconData icon;
  final String title;
  final String value;
  final bool next;
  final bool done;
  final bool bad;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    return Material(
      color: surfaces.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        side: BorderSide(
          color: next ? surfaces.ink : surfaces.border,
          width: next ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.compact),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: next ? surfaces.ink : surfaces.inkMuted,
                  ),
                  const SizedBox(width: AppSpacing.xSmall),
                  if (done) ...[
                    const Spacer(),
                    Icon(Icons.check_circle, size: 20, color: colors.income),
                  ] else
                    Expanded(
                      child: Text(
                        '$number. adım',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: cashText(
                          context,
                          AppTextSizes.micro,
                          weight: FontWeight.w600,
                          color: next ? surfaces.ink : surfaces.inkMuted,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.compact),
              Text(
                title,
                style: cashText(
                  context,
                  AppTextSizes.caption,
                  color: surfaces.inkMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.xxSmall),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: cashText(
                  context,
                  AppTextSizes.compact,
                  weight: FontWeight.w600,
                  color: bad ? colors.expense : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gün ekseninin bir günü: gün adı ve sayısı tek blokta (bugün koyu), altında
/// sayım işareti.
class _AxisDay extends StatelessWidget {
  const _AxisDay({
    required this.day,
    required this.isToday,
    required this.isSelected,
    required this.faded,
    required this.ink,
    required this.card,
    required this.muted,
    this.onTap,
  });

  final CashRegisterRecentDay day;
  final bool isToday;
  final bool isSelected;
  final bool faded;
  final Color ink;
  final Color card;
  final Color muted;
  final VoidCallback? onTap;

  static const _weekdays = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(day.date);
    final count = day.count;
    final Widget mark;
    if (faded) {
      mark = const SizedBox.shrink();
    } else if (count != null) {
      mark = CashCountMark(sign: moneySign(count.difference));
    } else if (isToday) {
      mark = const SizedBox.shrink();
    } else {
      mark = const CashCountMark(sign: 0, counted: false);
    }
    return Semantics(
      button: onTap != null,
      label: date == null ? day.date : DateText.dayMonth(day.date),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            Opacity(
              opacity: faded ? 0.35 : 1,
              child: Container(
                width: AppSizes.cashDay,
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xSmall,
                ),
                decoration: BoxDecoration(
                  color: isToday ? ink : null,
                  borderRadius: BorderRadius.circular(AppSpacing.step10),
                  border: isSelected
                      ? Border.all(color: ink, width: 1.5)
                      : null,
                ),
                child: Column(
                  children: [
                    Text(
                      date == null ? '' : _weekdays[date.weekday - 1],
                      maxLines: 1,
                      style: cashText(
                        context,
                        AppTextSizes.micro,
                        color: isToday ? card.withValues(alpha: 0.75) : muted,
                        height: 1.1,
                      ),
                    ),
                    Text(
                      date == null ? '' : '${date.day}',
                      maxLines: 1,
                      style: cashText(
                        context,
                        AppTextSizes.compact,
                        weight: FontWeight.w700,
                        color: isToday ? card : null,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.step6),
            SizedBox(
              height: AppSizes.cashDayMark,
              child: Center(child: mark),
            ),
          ],
        ),
      ),
    );
  }
}

/// Haftanın eğrisi: balonsuz ince çizgi; seçilen günde kesik dikey çizgi ve
/// o günün kapanışı. Değerler yalnız çizim içindir (konum); tutar sunucunun.
class _WeekCurve extends StatelessWidget {
  const _WeekCurve({
    required this.days,
    required this.selected,
    required this.currency,
  });

  final List<CashRegisterRecentDay> days;
  final int? selected;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final index = selected;
    final label = index == null
        ? null
        : '${DateText.dayShortMonth(days[index].date)} · '
              '${cashWholeAmount(days[index].closingBalance)}';
    return Semantics(
      label: label ?? 'Son yedi günün kasası',
      child: CustomPaint(
        size: Size(
          double.infinity,
          index == null
              ? AppSizes.cashCurve
              : AppSizes.cashCurve + AppSpacing.step20,
        ),
        painter: _CurvePainter(
          values: [
            for (final day in days) double.tryParse(day.closingBalance) ?? 0,
          ],
          ink: surfaces.ink,
          card: surfaces.card,
          soft: surfaces.borderStrong,
          selected: index,
          label: label,
          tagStyle: cashText(
            context,
            AppTextSizes.micro,
            weight: FontWeight.w700,
            color: surfaces.card,
          ),
        ),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  /// Eğrinin noktası; girdi/çıktı sağ kenarına hizalanır.
  static const double dotRadius = 4.5;

  _CurvePainter({
    required this.values,
    required this.ink,
    required this.card,
    required this.soft,
    required this.tagStyle,
    this.selected,
    this.label,
  });

  final List<double> values;
  final Color ink;
  final Color card;
  final Color soft;
  final int? selected;
  final String? label;
  final TextStyle tagStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final top = selected == null ? 8.0 : 30.0;
    const bottom = 6.0;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    // Kıpırdamayan hafta ortada düz çizgi olur.
    final span = high - low;
    final n = values.length;
    double x(int i) => (i + 0.5) * size.width / n;
    double y(int i) => span == 0
        ? (top + size.height - bottom) / 2
        : size.height -
              bottom -
              (values[i] - low) / span * (size.height - top - bottom);
    final path = Path()..moveTo(x(0), y(0));
    for (var i = 1; i < n; i++) {
      final mid = (x(i - 1) + x(i)) / 2;
      path.cubicTo(mid, y(i - 1), mid, y(i), x(i), y(i));
    }
    final area = Path.from(path)
      ..lineTo(x(n - 1), size.height)
      ..lineTo(x(0), size.height)
      ..close();
    canvas
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ink.withValues(alpha: 0.12), ink.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = ink,
      );
    final index = selected;
    if (index != null) {
      final point = Offset(x(index), y(index));
      final dash = Paint()
        ..color = soft
        ..strokeWidth = 1.2;
      for (var dy = point.dy + 8; dy < size.height; dy += 6) {
        canvas.drawLine(Offset(point.dx, dy), Offset(point.dx, dy + 3), dash);
      }
      canvas
        ..drawCircle(point, 6, Paint()..color = card)
        ..drawCircle(point, _CurvePainter.dotRadius, Paint()..color = ink);
      if (label case final text?) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: tagStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final width = painter.width + 16;
        final height = painter.height + 8;
        final double left = (point.dx - width / 2)
            .clamp(0.0, math.max(0.0, size.width - width))
            .toDouble();
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, 0, width, height),
            const Radius.circular(AppRadius.small),
          ),
          Paint()..color = ink,
        );
        painter.paint(canvas, Offset(left + 8, 4));
      }
    }
    final end = Offset(x(n - 1), y(n - 1));
    canvas
      ..drawCircle(end, 6, Paint()..color = card)
      ..drawCircle(
        end,
        _CurvePainter.dotRadius,
        Paint()..color = index == null ? ink : soft,
      );
  }

  @override
  bool shouldRepaint(covariant _CurvePainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selected != selected ||
      oldDelegate.ink != ink;
}

/// İlk günlerde örnek eğri (kesik, soluk) ve bugünün noktası; kısa not.
class _GhostCurve extends StatelessWidget {
  const _GhostCurve({required this.note});

  final String note;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return SizedBox(
      height: AppSizes.cashCurve,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _GhostPainter(
                  ink: surfaces.ink,
                  soft: surfaces.borderStrong,
                  card: surfaces.card,
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.small,
            top: 0,
            right: AppSpacing.small,
            child: Text(
              note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

class _GhostPainter extends CustomPainter {
  _GhostPainter({required this.ink, required this.soft, required this.card});

  final Color ink;
  final Color soft;
  final Color card;

  @override
  void paint(Canvas canvas, Size size) {
    const values = [0.3, 0.45, 0.38, 0.6, 0.5, 0.56, 0.5];
    double x(int i) => (i + 0.5) * size.width / 7;
    double y(int i) => size.height * (1 - values[i]);
    final path = Path()..moveTo(x(0), y(0));
    for (var i = 1; i < 7; i++) {
      final mid = (x(i - 1) + x(i)) / 2;
      path.cubicTo(mid, y(i - 1), mid, y(i), x(i), y(i));
    }
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = soft
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 9) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 4, metric.length)),
          dash,
        );
      }
    }
    final end = Offset(x(6), y(6));
    canvas
      ..drawCircle(end, 9, Paint()..color = ink.withValues(alpha: 0.12))
      ..drawCircle(end, 6, Paint()..color = card)
      ..drawCircle(end, _CurvePainter.dotRadius, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(covariant _GhostPainter oldDelegate) =>
      oldDelegate.ink != ink;
}
