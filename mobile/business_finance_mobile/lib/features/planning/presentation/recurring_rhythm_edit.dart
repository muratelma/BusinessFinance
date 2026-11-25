import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/widgets/app_date_field.dart';
import '../data/planning_models.dart';
import 'recurring_repeat_sheets.dart';

/// Düzenlemede ritim (kullanıcı kararı, 26 Kasım 2026): sıklık ve vade
/// düzenlemede de değişir. Sunucu ritim değişince bekleyen vadeleri siler ve
/// planı yeni ilk vadeden yeniden kurar; yeni ilk vade son ödenen vadeden
/// sonra olmalıdır ve dönemden itibaren değişiklikle (`effectiveFrom`)
/// birlikte gönderilemez.
///
/// İstemci ritmi kendisi hesaplamaz; yalnız planın bugünkü ritmini seçicinin
/// diliyle kurar, değişip değişmediğini söyler ve silinecek ödenmemiş
/// vadeleri sayar.
class RecurringRhythmEdit {
  RecurringRhythmEdit({
    required this.plan,
    required PlanningSnapshot snapshot,
    required DateTime today,
    required List<String> openDates,
  }) : _pending = {
         for (final item in snapshot.occurrences)
           if (item.recurringTransactionId == plan.id && item.canRealize)
             item.scheduledDate,
         // Henüz üretilmemiş sıradaki vade de ritimle birlikte kayar.
         ...openDates,
       }.toList()..sort(),
       _today = today,
       earliest = _earliest(plan, snapshot, today) {
    final first =
        AppDateField.parse(openDates.firstOrNull ?? '') ??
        AppDateField.parse(plan.nextOccurrenceDate ?? '') ??
        AppDateField.parse(plan.startDate) ??
        today;
    original = DueChoice(
      day: plan.frequency == 'weekly'
          ? first.weekday
          : (plan.dayOfMonth ?? first.day),
      month: plan.frequency == 'yearly' ? first.month : null,
      months: plan.frequency == 'selected-months'
          ? (plan.months ?? const []).toSet()
          : null,
      monthEnd: plan.monthEndBehavior,
      firstDue: first,
    );
  }

  final RecurringTransactionItem plan;

  /// Planın bugünkü ritmi, seçicinin diliyle.
  late final DueChoice original;

  /// Yeni ilk vadenin en erkeni: bugün ya da son ödenen vadenin ertesi günü,
  /// hangisi daha geçse. Geçmişe kurulan ritim kendiliğinden gecikmiş vade
  /// üretirdi.
  final DateTime earliest;

  final List<String> _pending;
  final DateTime _today;

  static DateTime _earliest(
    RecurringTransactionItem plan,
    PlanningSnapshot snapshot,
    DateTime today,
  ) {
    DateTime? lastSettled;
    for (final item in snapshot.occurrences) {
      if (item.recurringTransactionId != plan.id || item.canRealize) continue;
      final date = AppDateField.parse(item.scheduledDate);
      if (date != null && (lastSettled == null || date.isAfter(lastSettled))) {
        lastSettled = date;
      }
    }
    final after = lastSettled?.add(const Duration(days: 1));
    return after != null && after.isAfter(today) ? after : today;
  }

  /// Ritim, planın bugünkü ritminden farklı mı.
  bool changed(String frequency, DueChoice due) {
    if (frequency != plan.frequency) return true;
    if (!DateUtils.isSameDay(due.firstDue, original.firstDue)) return true;
    if (due.monthEnd != original.monthEnd) return true;
    return switch (frequency) {
      'daily' => false,
      'yearly' => due.day != original.day || due.month != original.month,
      'selected-months' =>
        due.day != original.day || !_sameMonths(due.months, original.months),
      _ => due.day != original.day,
    };
  }

  static bool _sameMonths(Set<int>? a, Set<int>? b) =>
      (a ?? const {}).length == (b ?? const {}).length &&
      (a ?? const {}).containsAll(b ?? const {});

  /// Yeni ilk vadeden önceki ödenmemiş vadeler: ritim değişince silinir ve
  /// yeniden oluşmaz. Sonrakiler yeni ritimle yeniden oluşur.
  List<String> dropped(DueChoice due) {
    final first = AppDateField.format(due.firstDue);
    return [
      for (final date in _pending)
        if (date.compareTo(first) < 0) date,
    ];
  }

  /// Kaydetmeden önceki not: günü geçmiş vade varsa `Ödenmemiş 5 Kasım
  /// vadesi silinir.`; yalnız gelmemiş vadeler kalkıyorsa `28 Kasım vadesi
  /// silinir.` ("ödenmemiş" gecikmiş borç gibi okunur).
  String? notice(DueChoice due) {
    final dates = dropped(due);
    if (dates.isEmpty) return null;
    final todayIso = AppDateField.format(_today);
    final overdue = dates.any((date) => date.compareTo(todayIso) < 0);
    final prefix = overdue ? 'Ödenmemiş ' : '';
    return dates.length == 1
        ? '$prefix${DateText.dayMonth(dates.single)} vadesi silinir.'
        : '$prefix${dates.length} vade silinir: '
              '${dates.map(DateText.dayMonth).join(', ')}.';
  }

  /// Bitiş yeni ritimde kalır mı: yeni ilk vadeden önceyse kalkar.
  String? keptEnd(DueChoice due) {
    final end = plan.endDate;
    if (end == null) return null;
    return end.compareTo(AppDateField.format(due.firstDue)) < 0 ? null : end;
  }

  /// Ritmi değişen planın gönderilecek alanları.
  static Map<String, Object?> fields(
    String frequency,
    DueChoice due, {
    required String? endDate,
  }) => {
    'frequency': frequency,
    'startDate': AppDateField.format(due.firstDue),
    'endDate': endDate,
    'monthEndBehavior': due.monthEnd,
    'dayOfMonth': due.usesDayOfMonth(frequency) ? due.day : null,
    'months': frequency == 'selected-months'
        ? ((due.months ?? const <int>{}).toList()..sort())
        : null,
  };
}
