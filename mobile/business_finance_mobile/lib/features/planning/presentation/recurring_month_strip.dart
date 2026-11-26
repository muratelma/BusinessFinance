import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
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
import '../data/planning_models.dart';
import '../subscriptions/service_catalog.dart';

/// Tekrarlayanlar ve Abonelikler'in özet kartı: ay şeridi (kullanıcı kararı,
/// 26 Kasım 2026; panolar `48` E, `49`, `50`). Tek satırda başlık ve toplam;
/// altında ayın çizgisi. Ayın bütün vadeleri günlerinde nokta (kırmızı
/// geciken, yeşil gelir, koyu sıradaki), yıldızlı planlar logosu ya da
/// simgesiyle. Hiç yıldız yoksa ücreti en yüksek planlar gösterilir.
///
/// Toplam sunucudan gelir; noktaların günleri planlanan görünümün
/// satırlarıdır. İstemci toplama yapmaz.
class RecurringStripCard extends StatelessWidget {
  const RecurringStripCard({
    required this.title,
    required this.lead,
    required this.amount,
    required this.strip,
    super.key,
  });

  /// `Kasım` ya da `Abonelikler`.
  final String title;

  /// Tutarın önündeki soluk söz: `ödenecek`, `ayda`.
  final String lead;
  final String amount;
  final RecurringMonthStrip strip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.compact,
        AppSpacing.medium,
        AppSpacing.small,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                // Başlık kalan alanı alır, tutar sağa yaslanır. `Flexible` +
                // `Spacer` boşluğu yarı yarıya bölüp tutarı ortada bırakıyordu.
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: AppTextSizes.section,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  lead,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: surfaces.inkMuted,
                  ),
                ),
                const SizedBox(width: AppSpacing.step6),
                AppMoneyText(
                  amount: amount,
                  currency: 'TRY',
                  size: AppMoneySize.row,
                  style: const TextStyle(
                    fontSize: AppTextSizes.section,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          strip,
        ],
      ),
    );
  }
}

/// Şeridin bir vadesi; [plan] yıldızlıysa (ya da seçildiyse) işaret taşır.
class RecurringStripEntry {
  const RecurringStripEntry({
    required this.day,
    required this.overdue,
    required this.income,
    this.mark,
  });

  final int day;
  final bool overdue;
  final bool income;

  /// Logo ya da simge; boşsa yalnız nokta.
  final Widget? mark;
}

/// Ayın şeridi. İşaretler gününün üstünde durur; çakışan işaretler küme olup
/// günlerinin ortasına oturur ve eğik sapla günlerine bağlanır
/// ([layoutMarks]). Kartın boyu her ay aynıdır.
class RecurringMonthStrip extends StatelessWidget {
  const RecurringMonthStrip({
    required this.year,
    required this.month,
    required this.today,
    required this.entries,
    super.key,
  });

  /// Şeridin modeli: ayın vadeleri ve işaretleri. [subscriptionsOnly]
  /// Abonelikler sayfası içindir. Günlük planlar şeride girmez (her güne
  /// nokta koyardı).
  factory RecurringMonthStrip.of({
    required RecurringSummary summary,
    required PlanningSnapshot snapshot,
    required DateTime today,
    bool subscriptionsOnly = false,
  }) {
    final plans = {
      for (final plan in snapshot.recurringTransactions) plan.id: plan,
    };
    final dues = <RecurringStripDue>[];
    for (final due in summary.dues) {
      final plan = plans[due.planId];
      final date = DateTime.tryParse(due.date);
      if (plan == null || date == null) continue;
      if (date.year != today.year || date.month != today.month) continue;
      if (plan.frequency == 'daily') continue;
      if (subscriptionsOnly && !plan.isSubscription) continue;
      dues.add(due);
    }
    dues.sort((a, b) => a.date.compareTo(b.date));

    // İşaretli planlar: yıldızlılar; hiç yıldız yoksa ücreti en yüksekler.
    final inStrip = {for (final due in dues) due.planId};
    final kind = subscriptionsOnly
        ? SummaryStrip.subscriptions
        : SummaryStrip.recurring;
    final starred = [
      for (final id in inStrip)
        if (plans[id]!.isStarredIn(kind)) id,
    ];
    final marked = starred.isNotEmpty
        ? starred.toSet()
        : (inStrip.toList()..sort(
                (a, b) => _amountOf(plans[b]!).compareTo(_amountOf(plans[a]!)),
              ))
              .take(RecurringTransactionItem.maximumStarred)
              .toSet();

    final categories = {
      for (final category in snapshot.categories) category.id: category.name,
    };
    final markedOnce = <String>{};
    return RecurringMonthStrip(
      year: today.year,
      month: today.month,
      today: today,
      entries: [
        for (final due in dues)
          RecurringStripEntry(
            day: DateTime.parse(due.date).day,
            overdue: due.overdue,
            income: due.income,
            // Planın ayda birden çok vadesi varsa işaret ilkinde durur.
            mark: marked.contains(due.planId) && markedOnce.add(due.planId)
                ? _StripMark(
                    plan: plans[due.planId]!,
                    categoryName: categories[plans[due.planId]!.categoryId],
                    income: due.income,
                  )
                : null,
          ),
      ],
    );
  }

  static BigInt _amountOf(RecurringTransactionItem plan) {
    final amount = plan.amount;
    return amount == null
        ? BigInt.zero
        : MoneyMath.parse(amount) ?? BigInt.zero;
  }

  final int year;
  final int month;
  final DateTime today;
  final List<RecurringStripEntry> entries;

  /// İşaretin boyu (halkasıyla) ve iki işaret arasındaki en az boşluk.
  static const double markSize = _StripMark.size + _StripMark.ring * 2;
  static const double _gap = 3;
  static const double _dot = 10;
  static const double _line = 3;
  static const double _todayTick = 16;
  static const double _labelWidth = 44;
  static const double _labelGap = 8;
  static const double _labelHeight = 14;

  /// Şeridin ölçüsü: işaret satırı, sap boşluğu, çizgi ve gün yazıları.
  static const double _lineY = markSize + 14;
  static const double height = _lineY + _labelGap + _labelHeight;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontSize: AppTextSizes.micro,
      color: surfaces.inkMuted,
    );
    final days = DateUtils.getDaysInMonth(year, month);
    final thisMonth = today.year == year && today.month == month;
    return Semantics(
      label: _semantics(),
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          double x(int day) => (day - 1) / (days - 1) * width;

          final marked = [
            for (final entry in entries)
              if (entry.mark != null) entry,
          ];
          final lefts = layoutMarks([
            for (final entry in marked) x(entry.day) - markSize / 2,
          ], width);
          final placed = <(RecurringStripEntry, double)>[
            for (final (i, entry) in marked.indexed)
              if (lefts[i] != null) (entry, lefts[i]!),
          ];

          Color dot(RecurringStripEntry entry) => entry.overdue
              ? colors.expense
              : entry.income
              ? colors.income
              : surfaces.ink;
          final todayX = thisMonth ? x(today.day) : null;
          return SizedBox(
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: _lineY - _line / 2,
                  child: _bar(surfaces.border),
                ),
                if (todayX != null)
                  Positioned(
                    left: 0,
                    width: todayX,
                    top: _lineY - _line / 2,
                    child: _bar(surfaces.inkMuted.withValues(alpha: 0.45)),
                  ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _Stems([
                      for (final (entry, left) in placed)
                        (
                          Offset(left + markSize / 2, markSize),
                          Offset(x(entry.day), _lineY - _dot / 2),
                        ),
                    ], surfaces.borderStrong),
                  ),
                ),
                for (final entry in entries)
                  Positioned(
                    left: x(entry.day) - _dot / 2,
                    top: _lineY - _dot / 2,
                    child: Container(
                      width: _dot,
                      height: _dot,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dot(entry),
                        border: Border.all(color: surfaces.card, width: 2),
                      ),
                    ),
                  ),
                if (todayX != null) ...[
                  Positioned(
                    left: todayX - 1,
                    top: _lineY - _todayTick / 2,
                    child: Container(
                      width: 2,
                      height: _todayTick,
                      color: colors.neutral,
                    ),
                  ),
                  Positioned(
                    left: todayX - _labelWidth / 2,
                    top: _lineY + _labelGap,
                    width: _labelWidth,
                    child: Text(
                      'Bugün',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: small?.copyWith(
                        color: colors.neutral,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                for (final day in [1, 15, days])
                  if (!thisMonth || (day - today.day).abs() > 3)
                    Positioned(
                      left: x(day) - _labelWidth / 2,
                      top: _lineY + _labelGap,
                      width: _labelWidth,
                      child: Text(
                        '$day',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: small,
                      ),
                    ),
                for (final (entry, left) in placed)
                  Positioned(left: left, top: 0, child: entry.mark!),
              ],
            ),
          );
        },
      ),
    );
  }

  /// İşaretlerin sol kenarları. Çakışan işaretler bir küme olur ve küme
  /// günlerinin ortasına oturur; kenara dayanan küme içeri kayar (27 Kasım
  /// 2026: 27'deki işaret sağdaki son yeri tutuyor, 29 ve 30 sessizce nokta
  /// kalıyordu). Her işaret sapıyla gününe bağlı kalır. Yalnız şeride hiç
  /// sığmayan işaretler (sondan) düşer; şerit başına en çok altı işaret
  /// olduğundan telefonda bu olmaz.
  @visibleForTesting
  static List<double?> layoutMarks(List<double> wants, double width) {
    const step = markSize + _gap;
    final fit = ((width + _gap) / step).floor();
    final count = wants.length < fit ? wants.length : fit;
    // Küme: (ilk işaret, işaret sayısı, sol kenar).
    final clusters = <(int, int, double)>[];
    double clamp(double left, int size) {
      final max = width - size * step + _gap;
      return left < 0 ? 0 : (left > max ? max : left);
    }

    for (var i = 0; i < count; i++) {
      var first = i;
      var size = 1;
      var left = clamp(wants[i], 1);
      while (clusters.isNotEmpty) {
        final (pFirst, pSize, pLeft) = clusters.last;
        if (pLeft + pSize * step <= left) break;
        clusters.removeLast();
        first = pFirst;
        size = pSize + size;
        var sum = 0.0;
        for (var k = 0; k < size; k++) {
          sum += wants[first + k] - k * step;
        }
        left = clamp(sum / size, size);
      }
      clusters.add((first, size, left));
    }
    final lefts = List<double?>.filled(wants.length, null);
    for (final (first, size, left) in clusters) {
      for (var k = 0; k < size; k++) {
        lefts[first + k] = left + k * step;
      }
    }
    return lefts;
  }

  Widget _bar(Color color) => Container(
    height: _line,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    ),
  );

  /// Ekran okuyucu için: `Kasım vadeleri: 15, 19 gecikmiş; 27, 30 bekliyor`.
  String _semantics() {
    final late = [
      for (final e in entries)
        if (e.overdue) e.day,
    ];
    final waiting = [
      for (final e in entries)
        if (!e.overdue) e.day,
    ];
    final parts = [
      if (late.isNotEmpty) '${late.join(', ')} gecikmiş',
      if (waiting.isNotEmpty) '${waiting.join(', ')} bekliyor',
    ];
    final name = DateText.months[month - 1];
    return parts.isEmpty
        ? '$name içinde vade yok'
        : '$name vadeleri: ${parts.join('; ')}';
  }
}

/// Şeritteki işaret: abonelikte hizmet logosu (ya da baş harf), planda
/// kategori simgesi, gelirde yeşil ok; ince çerçeveli.
class _StripMark extends StatelessWidget {
  const _StripMark({
    required this.plan,
    required this.categoryName,
    required this.income,
  });

  final RecurringTransactionItem plan;
  final String? categoryName;
  final bool income;

  static const double size = 24;
  static const double ring = 1.5;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final key = plan.serviceKey;
    final Widget inner = key != null
        ? ServiceMark(serviceKey: key, name: plan.description, size: size)
        : AppIconCapsule(
            icon: income
                ? Icons.south_west
                : AppFinanceIcons.forCategory(categoryName ?? ''),
            size: size,
            tone: income ? AppStatusTone.income : null,
          );
    return Container(
      padding: const EdgeInsets.all(ring),
      decoration: BoxDecoration(
        color: surfaces.card,
        borderRadius: BorderRadius.circular(
          size * AppRadius.logoRatio + ring * 2,
        ),
        border: Border.all(color: surfaces.border),
      ),
      child: inner,
    );
  }
}

class _Stems extends CustomPainter {
  _Stems(this.lines, this.color);

  final List<(Offset, Offset)> lines;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (final (from, to) in lines) {
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(_Stems old) => old.lines != lines || old.color != color;
}
