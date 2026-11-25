import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_pay_parts.dart';
import '../../../core/widgets/app_pick_field.dart';
import 'recurring_parts.dart';

// Plan formunun tekrar panelleri (kullanıcı kararı, 25 Kasım 2026; panolar
// `tasarim-onizleme/tekrarlayanlar-test-2026-11-25/23`, `24`, `27`): Sıklık
// seçim menüsünün satırıyla, Vade üstte sonuç cümlesi ve gün kutucuklarıyla,
// Bitiş iki seçenek kartı ve planın vadeleriyle.

/// Az seçenekli soru (Sıklık, Yenilenme, Hatırlatma): seçim menüsünün
/// satırı; simge, ad ve örnekli alt yazı, seçili satırda gri zemin ve soldaki
/// çubuk. Dokununca seçilir ve kapanır.
Future<T?> showRecurringChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required String subtitle,
  required List<AppPickOption<T>> options,
  required T selected,
}) => AppAdaptiveSheet.show<T>(
  context: context,
  builder: (context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.small),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppSheetInsets.header(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxSmall),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: surfaces.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            for (final option in options)
              AppPickMenuRow(
                selected: option.value == selected,
                semanticsLabel: [option.label, ?option.subtitle].join(', '),
                onPressed: () => Navigator.of(context).pop(option.value),
                child: AppPickMenuContent<T>(
                  option: option,
                  selected: option.value == selected,
                  subtitle: option.subtitle != null,
                ),
              ),
          ],
        ),
      ),
    );
  },
);

/// Sıklığın seçenekleri: ad, simge ve örnekli alt yazı.
const recurringFrequencyOptions = [
  AppPickOption(
    value: 'monthly',
    label: 'Aylık',
    icon: Icons.calendar_month_outlined,
    subtitle: 'Her ay aynı gün · kira, fatura',
  ),
  AppPickOption(
    value: 'weekly',
    label: 'Haftalık',
    icon: Icons.view_week_outlined,
    subtitle: 'Her hafta aynı gün',
  ),
  AppPickOption(
    value: 'quarterly',
    label: 'Üç ayda bir',
    icon: Icons.date_range_outlined,
    subtitle: 'Ayın aynı günü · geçici vergi',
  ),
  AppPickOption(
    value: 'yearly',
    label: 'Yıllık',
    icon: Icons.event_outlined,
    subtitle: 'Her yıl aynı tarih · sigorta, üyelik',
  ),
  AppPickOption(
    value: 'selected-months',
    label: 'Seçilen aylarda',
    icon: Icons.checklist_outlined,
    subtitle: 'Yalnız seçtiğiniz aylar · aidat, vergi',
  ),
  AppPickOption(
    value: 'daily',
    label: 'Günlük',
    icon: Icons.today_outlined,
    subtitle: 'Her gün',
  ),
];

/// Vadenin seçimi: gün (ayın günü ya da haftanın günü), yıllıkta ay, seçilen
/// aylarda aylar, kısa aylardaki davranış ve ilk vade.
class DueChoice {
  const DueChoice({
    required this.day,
    required this.firstDue,
    this.month,
    this.months,
    this.monthEnd = 'clamp-to-last-day',
  });

  /// Ayın günü (1–31); haftalıkta haftanın günü (1 Pazartesi).
  final int day;

  /// Yıllıkta ay (1–12).
  final int? month;

  /// Seçilen aylarda aylar (1–12).
  final Set<int>? months;
  final DateTime firstDue;

  /// `clamp-to-last-day` (ayın son günü) ya da `skip-invalid-period`.
  final String monthEnd;

  static DueChoice initial(
    String frequency,
    DateTime today, {
    DueChoice? from,
    Set<int>? months,
  }) {
    final day = switch (frequency) {
      'weekly' => today.weekday,
      'daily' => 1,
      _ => from == null || from.day > 31 ? today.day : from.day,
    };
    final month = frequency == 'yearly' ? today.month : null;
    final picked = frequency == 'selected-months'
        ? (months ?? {today.month})
        : null;
    final firstDues = candidates(
      frequency: frequency,
      day: day,
      month: month,
      monthEnd: from?.monthEnd ?? 'clamp-to-last-day',
      today: today,
      months: picked,
    );
    return DueChoice(
      day: day,
      month: month,
      months: picked,
      firstDue: firstDues.isEmpty ? today : firstDues.first,
      monthEnd: from?.monthEnd ?? 'clamp-to-last-day',
    );
  }

  bool usesDayOfMonth(String frequency) =>
      frequency == 'monthly' ||
      frequency == 'quarterly' ||
      frequency == 'selected-months' ||
      frequency == 'yearly';

  /// Formdaki satırın değeri: `Ayın 5'i · ilk 5 Ara`, `Pazartesi · ilk 1 Ara`.
  String summary(String frequency) {
    final first = DateText.dayShortMonth(AppDateField.format(firstDue));
    return switch (frequency) {
      'daily' => 'İlk $first',
      'weekly' => '${DateText.weekdays[day - 1]} · ilk $first',
      'yearly' =>
        '${DateText.dayMonth(AppDateField.format(firstDue))} · ilk ${firstDue.year}',
      'selected-months' =>
        '${_monthsShort(months ?? const {})} · ayın ${dayWithSuffix(day)}',
      _ => 'Ayın ${dayWithSuffix(day)} · ilk $first',
    };
  }

  /// Panelin üstündeki sonuç cümlesi: `Her ayın 25'i · ilk ödeme 25 Kasım`.
  String sentence(String frequency) {
    final iso = AppDateField.format(firstDue);
    final first = frequency == 'yearly'
        ? DateText.dayMonthYear(iso)
        : DateText.dayMonth(iso);
    final rhythm = switch (frequency) {
      'daily' => 'Her gün',
      'weekly' => 'Her hafta ${DateText.weekdays[day - 1]}',
      'quarterly' => 'Üç ayda bir, ayın ${dayWithSuffix(day)}',
      'yearly' => 'Her yıl ${DateText.dayMonth(iso)}',
      'selected-months' =>
        '${_monthsLocative(months ?? const {})}, ayın ${dayWithSuffix(day)}',
      _ => 'Her ayın ${dayWithSuffix(day)}',
    };
    return '$rhythm · ilk ödeme $first';
  }

  /// İlk vadeden başlayan [count] vade, planın ritmiyle.
  List<DateTime> following(String frequency, int count) {
    final result = <DateTime>[firstDue];
    var cursor = firstDue;
    var guard = 0;
    while (result.length < count && guard < count * 12) {
      guard++;
      final next = _next(frequency, cursor);
      if (next == null) break;
      cursor = next;
      result.add(next);
    }
    return result;
  }

  DateTime? _next(String frequency, DateTime from) {
    switch (frequency) {
      case 'daily':
        return from.add(const Duration(days: 1));
      case 'weekly':
        return from.add(const Duration(days: 7));
      default:
        final step = switch (frequency) {
          'quarterly' => 3,
          'yearly' => 12,
          _ => 1,
        };
        for (var i = 1; i <= 48; i++) {
          final month = DateTime(from.year, from.month + step * i);
          if (frequency == 'selected-months' &&
              !(months ?? const {}).contains(month.month)) {
            continue;
          }
          final date = _dayIn(month.year, month.month, day, monthEnd);
          if (date != null) return date;
        }
        return null;
    }
  }

  /// Seçilen günün bugünden başlayan sıradaki üç tarihi.
  static List<DateTime> candidates({
    required String frequency,
    required int day,
    required String monthEnd,
    required DateTime today,
    int? month,
    Set<int>? months,
  }) {
    final result = <DateTime>[];
    switch (frequency) {
      case 'daily':
        for (var i = 0; i < 2; i++) {
          result.add(today.add(Duration(days: i)));
        }
      case 'weekly':
        final shift = (day - today.weekday) % 7;
        for (var i = 0; i < 3; i++) {
          result.add(today.add(Duration(days: shift + i * 7)));
        }
      case 'yearly':
        for (var year = today.year; result.length < 3; year++) {
          final date = _dayIn(year, month ?? today.month, day, monthEnd);
          if (date != null && !date.isBefore(today)) result.add(date);
        }
      default:
        for (var i = 0; result.length < 3 && i < 48; i++) {
          final first = DateTime(today.year, today.month + i);
          if (months != null && !months.contains(first.month)) continue;
          final date = _dayIn(first.year, first.month, day, monthEnd);
          if (date != null && !date.isBefore(today)) result.add(date);
        }
    }
    return result;
  }

  static DateTime? _dayIn(int year, int month, int day, String monthEnd) {
    final last = DateUtils.getDaysInMonth(year, month);
    if (day <= last) return DateTime(year, month, day);
    return monthEnd == 'clamp-to-last-day' ? DateTime(year, month, last) : null;
  }

  static String _monthsShort(Set<int> months) => (months.toList()..sort())
      .map((m) => DateText.shortMonths[m - 1])
      .join(', ');

  /// `Mayıs ve Kasım'da`, `Mart, Haziran ve Eylül'de`.
  static String _monthsLocative(Set<int> months) {
    final sorted = months.toList()..sort();
    if (sorted.isEmpty) return 'Seçilen aylarda';
    final last = DateText.monthLocative(sorted.last);
    if (sorted.length == 1) return last;
    final rest = sorted
        .take(sorted.length - 1)
        .map((m) => DateText.months[m - 1])
        .join(', ');
    return '$rest ve $last';
  }
}

/// Vade paneli: üstte sonuç cümlesi; sıklığa göre gün ızgarası, haftanın
/// günleri, ay hapları; kısa aylardaki davranış; ilk ödeme kutucukları.
class RecurringDueSheet extends StatefulWidget {
  const RecurringDueSheet({
    required this.frequency,
    required this.initial,
    required this.today,
    super.key,
  });

  final String frequency;
  final DueChoice initial;
  final DateTime today;

  @override
  State<RecurringDueSheet> createState() => _RecurringDueSheetState();
}

class _RecurringDueSheetState extends State<RecurringDueSheet> {
  late int _day = widget.initial.day;
  late int _month = widget.initial.month ?? widget.today.month;
  late Set<int> _months = {
    ...widget.initial.months ?? {widget.initial.firstDue.month},
  };
  late String _monthEnd = widget.initial.monthEnd;
  late DateTime _first = widget.initial.firstDue;

  String get _frequency => widget.frequency;

  List<DateTime> get _candidates => DueChoice.candidates(
    frequency: _frequency,
    day: _day,
    month: _frequency == 'yearly' ? _month : null,
    monthEnd: _monthEnd,
    today: widget.today,
    months: _frequency == 'selected-months' ? _months : null,
  );

  DueChoice get _choice => DueChoice(
    day: _day,
    month: _frequency == 'yearly' ? _month : null,
    months: _frequency == 'selected-months' ? _months : null,
    firstDue: _first,
    monthEnd: _monthEnd,
  );

  void _refit() {
    final dates = _candidates;
    if (_frequency == 'daily') return;
    if (dates.isNotEmpty && !dates.any((d) => DateUtils.isSameDay(d, _first))) {
      _first = dates.first;
    }
  }

  String get _question => switch (_frequency) {
    'weekly' => 'Her hafta hangi gün ödenecek?',
    'daily' => 'Her gün; ilk ödeme hangi gün?',
    'yearly' => 'Her yıl hangi tarihte ödenecek?',
    'quarterly' => 'Üç ayda bir hangi gün ödenecek?',
    'selected-months' => 'Hangi aylarda, ayın kaçında ödenecek?',
    _ => 'Her ay hangi gün ödenecek?',
  };

  @override
  Widget build(BuildContext context) {
    final weekly = _frequency == 'weekly';
    final daily = _frequency == 'daily';
    final yearly = _frequency == 'yearly';
    final selectedMonths = _frequency == 'selected-months';
    final dates = _candidates;
    final valid = daily || dates.isNotEmpty;
    return AppFormSheet<DueChoice>(
      title: 'Vade',
      header: _SheetTitle(title: 'Vade', subtitle: _question),
      fullWidthSubmit: true,
      submitLabel: 'Vadeyi kaydet',
      onSubmit: valid ? () async => _choice : null,
      children: [
        _Summary(text: _choice.sentence(_frequency)),
        if (weekly) ...[
          const _Label('Haftanın günü'),
          _WeekdayRow(
            selected: _day,
            onSelected: (day) => setState(() {
              _day = day;
              _refit();
            }),
          ),
        ] else if (!daily) ...[
          if (yearly || selectedMonths) ...[
            _Label(selectedMonths ? 'Aylar · birden fazla seçilebilir' : 'Ay'),
            _MonthPills(
              columns: selectedMonths ? 6 : 4,
              selected: selectedMonths ? _months : {_month},
              onTap: (month) => setState(() {
                if (selectedMonths) {
                  final next = {..._months};
                  if (!next.remove(month)) next.add(month);
                  if (next.isEmpty) return;
                  _months = next;
                } else {
                  _month = month;
                }
                _refit();
              }),
            ),
          ],
          _Label(yearly ? 'Gün' : 'Ayın günü'),
          _DayGrid(
            selected: _day,
            onSelected: (day) => setState(() {
              _day = day;
              _refit();
            }),
          ),
          if (_day >= 29) ...[
            _Label('$_day gün çekmeyen aylarda'),
            Row(
              children: [
                for (final (index, value) in const [
                  'clamp-to-last-day',
                  'skip-invalid-period',
                ].indexed) ...[
                  if (index > 0) const SizedBox(width: AppSpacing.small),
                  AppChoiceTile(
                    bottom: value == 'clamp-to-last-day'
                        ? 'Ayın son günü'
                        : 'O ayı atla',
                    height: AppSizes.button - AppSpacing.xSmall,
                    selected: _monthEnd == value,
                    onTap: () => setState(() {
                      _monthEnd = value;
                      _refit();
                    }),
                  ),
                ],
              ],
            ),
          ],
        ],
        const _Label('İlk ödeme'),
        Row(
          children: [
            for (final (index, date) in dates.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.small),
              AppChoiceTile(
                top: _tileTop(index, date),
                bottom: DateText.dayShortMonth(AppDateField.format(date)),
                selected: DateUtils.isSameDay(date, _first),
                onTap: () => setState(() => _first = date),
              ),
            ],
            if (daily) ...[
              const SizedBox(width: AppSpacing.small),
              _otherDayTile(dates),
            ],
          ],
        ),
        if (_frequency == 'quarterly' && valid)
          _Note(
            'Sonra ${_choice.following(_frequency, 4).skip(1).map((d) => DateText.dayMonth(AppDateField.format(d))).join(', ')}…',
          ),
      ],
    );
  }

  String _tileTop(int index, DateTime date) => switch (_frequency) {
    'daily' => index == 0 ? 'Bugün' : 'Yarın',
    'weekly' => switch (index) {
      0 => 'Bu hafta',
      1 => 'Gelecek hafta',
      _ => '$index hafta sonra',
    },
    'yearly' => '${date.year}',
    _ => DateText.weekdays[date.weekday - 1],
  };

  Widget _otherDayTile(List<DateTime> shown) {
    final other = !shown.any((d) => DateUtils.isSameDay(d, _first));
    return AppChoiceTile(
      top: other ? 'Seçilen gün' : null,
      icon: other ? null : Icons.calendar_month_outlined,
      bottom: other
          ? DateText.dayShortMonth(AppDateField.format(_first))
          : 'Başka gün',
      selected: other,
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _first,
          firstDate: widget.today,
          lastDate: widget.today.add(const Duration(days: 366)),
        );
        if (picked != null && mounted) setState(() => _first = picked);
      },
    );
  }
}

/// Bitiş paneli. [openEnded] doluysa `Süresiz` ve `Belirli bir vadede
/// bitsin` kartları; boşsa (düzenleme) yalnız vadeler. [dates] planın
/// ritmine uyan vadelerdir; ilk beşi kutucuk, fazlası `Daha ileri`.
/// Süresiz seçilirse boş metin, vade seçilirse `yyyy-MM-dd` döner.
Future<String?> showRecurringEndSheet(
  BuildContext context, {
  required List<DateTime> dates,
  required String? selected,
  required String frequency,
  bool openEnded = true,
  bool counted = true,
}) => AppAdaptiveSheet.show<String>(
  context: context,
  builder: (_) => _EndSheet(
    dates: dates,
    selected: selected,
    frequency: frequency,
    openEnded: openEnded,
    counted: counted,
  ),
);

class _EndSheet extends StatefulWidget {
  const _EndSheet({
    required this.dates,
    required this.selected,
    required this.frequency,
    required this.openEnded,
    required this.counted,
  });

  final List<DateTime> dates;
  final String? selected;
  final String frequency;
  final bool openEnded;

  /// Kutucuk `3. ödeme` yazar (yeni plan); düzenlemede yıl yazar.
  final bool counted;

  @override
  State<_EndSheet> createState() => _EndSheetState();
}

class _EndSheetState extends State<_EndSheet> {
  late bool _dated = widget.selected != null || !widget.openEnded;
  // Ön değer yok: tek ödemelik bir plan iyi bir varsayılan değil; vade
  // seçilince düğme açılır.
  late String? _date = widget.selected;

  int get _index =>
      widget.dates.indexWhere((d) => AppDateField.format(d) == _date);

  @override
  Widget build(BuildContext context) {
    final shown = widget.dates.length > 6
        ? widget.dates.take(5).toList()
        : widget.dates;
    final later = widget.dates.length > 6;
    final index = _index;
    final beyond = later && index >= 5;
    Widget dateTile(int i, DateTime date) => AppChoiceTile(
      top: widget.counted ? '${i + 1}. ödeme' : '${date.year}',
      bottom: DateText.dayShortMonth(AppDateField.format(date)),
      height: AppSizes.button + AppSpacing.small,
      selected: _date == AppDateField.format(date),
      onTap: () => setState(() => _date = AppDateField.format(date)),
    );
    final tiles = <Widget>[
      for (final (i, date) in shown.indexed) dateTile(i, date),
      if (later)
        AppChoiceTile(
          top: beyond
              ? (widget.counted
                    ? '${index + 1}. ödeme'
                    : '${widget.dates[index].year}')
              : null,
          icon: beyond ? null : Icons.calendar_month_outlined,
          bottom: beyond ? DateText.dayShortMonth(_date!) : 'Daha ileri',
          height: AppSizes.button + AppSpacing.small,
          selected: beyond,
          onTap: _pickLater,
        ),
    ];
    final rows = <Widget>[
      for (var i = 0; i < tiles.length; i += 3) ...[
        if (i > 0) const SizedBox(height: AppSpacing.small),
        Row(
          children: [
            for (var j = i; j < i + 3; j++) ...[
              if (j > i) const SizedBox(width: AppSpacing.small),
              if (j < tiles.length) tiles[j] else const Spacer(),
            ],
          ],
        ),
      ],
    ];
    final note = _date == null || index < 0
        ? null
        : widget.counted
        ? 'Son ödeme ${DateText.dayMonthYear(_date!)} · toplam ${index + 1} ödeme'
        : 'Son vade ${DateText.dayMonthYear(_date!)}; sonrasında vade oluşmaz.';
    final datedBody = <Widget>[...rows, if (note != null) _Note(note)];
    return AppFormSheet<String>(
      title: widget.openEnded ? 'Bitiş' : 'Son vade',
      header: _SheetTitle(
        title: widget.openEnded ? 'Bitiş' : 'Son vade',
        subtitle: widget.openEnded
            ? 'Plan ne zamana kadar sürecek?'
            : 'Planın son ödemesi hangi vadede olsun?',
      ),
      fullWidthSubmit: true,
      submitLabel: widget.openEnded ? 'Bitişi kaydet' : 'Son vadeyi kaydet',
      onSubmit: _dated && _date == null
          ? null
          : () async => _dated ? _date : '',
      children: widget.openEnded
          ? [
              _RadioCard(
                title: 'Süresiz',
                subtitle: 'Siz durdurana ya da silene kadar sürer',
                selected: !_dated,
                onTap: () => setState(() => _dated = false),
              ),
              const SizedBox(height: AppSpacing.small),
              _RadioCard(
                title: 'Belirli bir vadede bitsin',
                subtitle: 'Son ödeme hangi vadede olsun?',
                selected: _dated,
                onTap: () => setState(() => _dated = true),
                children: [
                  const SizedBox(height: AppSpacing.compact),
                  ...datedBody,
                ],
              ),
            ]
          : datedBody,
    );
  }

  Future<void> _pickLater() async {
    final picked = await AppAdaptiveSheet.show<String>(
      context: context,
      builder: (_) => _LaterSheet(
        dates: widget.dates,
        selected: _date,
        frequency: widget.frequency,
        counted: widget.counted,
      ),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }
}

/// `Daha ileri`: dönem dönem gezilen sade seçici (kullanıcı, 25 Kasım 2026:
/// bütün vadeleri döken liste ekranı kaplıyordu). Haftalık ve günlük planda
/// ay gezgini, diğerlerinde yıl gezgini; altında yalnız o dönemin vadeleri.
class _LaterSheet extends StatefulWidget {
  const _LaterSheet({
    required this.dates,
    required this.selected,
    required this.frequency,
    required this.counted,
  });

  final List<DateTime> dates;
  final String? selected;
  final String frequency;
  final bool counted;

  @override
  State<_LaterSheet> createState() => _LaterSheetState();
}

class _LaterSheetState extends State<_LaterSheet> {
  late String? _date = widget.selected;

  bool get _byMonth =>
      widget.frequency == 'weekly' || widget.frequency == 'daily';

  /// Dönemin anahtarı: ayda yıl × 12 + ay, yılda yıl.
  int _keyOf(DateTime date) =>
      _byMonth ? date.year * 12 + date.month - 1 : date.year;

  late final List<int> _periods = [
    for (final date in widget.dates)
      if (!_seen.contains(_keyOf(date))) _remember(_keyOf(date)),
  ];
  final Set<int> _seen = {};
  int _remember(int key) {
    _seen.add(key);
    return key;
  }

  late int _period = _initialPeriod();

  int _initialPeriod() {
    final chosen = AppDateField.parse(_date ?? '');
    if (chosen != null && _periods.contains(_keyOf(chosen))) {
      return _keyOf(chosen);
    }
    final later = widget.dates.length > 5 ? widget.dates[5] : widget.dates.last;
    return _keyOf(later);
  }

  String get _periodLabel => _byMonth
      ? '${DateText.months[_period % 12]} ${_period ~/ 12}'
      : '$_period';

  @override
  Widget build(BuildContext context) {
    final index = widget.dates.indexWhere(
      (d) => AppDateField.format(d) == _date,
    );
    final at = _periods.indexOf(_period);
    final inPeriod = [
      for (final (i, date) in widget.dates.indexed)
        if (_keyOf(date) == _period) (i, date),
    ];
    return AppFormSheet<String>(
      title: 'Son vade',
      header: const _SheetTitle(
        title: 'Son vade',
        subtitle: 'Planın son ödemesi hangi tarihte?',
      ),
      fullWidthSubmit: true,
      submitLabel: 'Son vadeyi seç',
      onSubmit: _date == null ? null : () async => _date,
      children: [
        // Satır baştan durur: seçimle panel boy değiştirip zıplamaz.
        _Summary(
          text: _date == null || index < 0
              ? 'Son vadeyi seçin'
              : widget.counted
              ? 'Son ödeme ${DateText.dayMonthYear(_date!)} · toplam ${index + 1} ödeme'
              : 'Son vade ${DateText.dayMonthYear(_date!)}',
        ),
        _PeriodStepper(
          label: _periodLabel,
          onPrevious: at > 0
              ? () => setState(() => _period = _periods[at - 1])
              : null,
          onNext: at >= 0 && at < _periods.length - 1
              ? () => setState(() => _period = _periods[at + 1])
              : null,
        ),
        if (widget.frequency == 'daily')
          _MonthDays(
            dates: [for (final (_, d) in inPeriod) d],
            selected: _date,
            onSelected: (iso) => setState(() => _date = iso),
          )
        else if (_byMonth)
          Row(
            children: [
              for (final (n, (i, date)) in inPeriod.indexed) ...[
                if (n > 0) const SizedBox(width: AppSpacing.small),
                AppChoiceTile(
                  top: widget.counted ? '${i + 1}. ödeme' : '${date.year}',
                  bottom: DateText.dayShortMonth(AppDateField.format(date)),
                  height: AppSizes.button + AppSpacing.small,
                  selected: _date == AppDateField.format(date),
                  onTap: () =>
                      setState(() => _date = AppDateField.format(date)),
                ),
              ],
            ],
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                for (final (_, date) in inPeriod)
                  _Pill(
                    width: (constraints.maxWidth - 3 * AppSpacing.small) / 4,
                    label: DateText.dayShortMonth(AppDateField.format(date)),
                    selected: _date == AppDateField.format(date),
                    onTap: () =>
                        setState(() => _date = AppDateField.format(date)),
                    theme: Theme.of(context),
                    surfaces: AppSurfaces.of(context),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// ‹ Ocak 2027 ›: dönem gezgini; uçta düğme kapalı.
class _PeriodStepper extends StatelessWidget {
  const _PeriodStepper({
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    Widget button(IconData icon, String tip, VoidCallback? onTap) => Material(
      color: surfaces.cardMuted,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tip,
        onPressed: onTap,
        icon: Icon(icon),
        color: surfaces.ink,
        disabledColor: surfaces.inkFaint,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.medium,
        bottom: AppSpacing.compact,
      ),
      child: Row(
        children: [
          button(Icons.chevron_left, 'Önceki', onPrevious),
          Expanded(
            child: Center(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
          button(Icons.chevron_right, 'Sonraki', onNext),
        ],
      ),
    );
  }
}

/// Günlük planın ay takvimi: ayın günleri, yalnız planın vadeleri seçilir.
class _MonthDays extends StatelessWidget {
  const _MonthDays({
    required this.dates,
    required this.selected,
    required this.onSelected,
  });

  final List<DateTime> dates;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final theme = Theme.of(context);
    if (dates.isEmpty) return const SizedBox.shrink();
    final month = dates.first;
    final last = DateUtils.getDaysInMonth(month.year, month.month);
    final open = {for (final d in dates) d.day};
    return Container(
      padding: const EdgeInsets.all(AppSpacing.small),
      decoration: BoxDecoration(
        color: surfaces.cardMuted,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / 7;
          return Wrap(
            children: [
              for (var day = 1; day <= last; day++)
                SizedBox(
                  width: width,
                  height: AppSizes.button - AppSpacing.small,
                  child: Center(
                    child: Builder(
                      builder: (context) {
                        final iso = AppDateField.format(
                          DateTime(month.year, month.month, day),
                        );
                        final on = iso == selected;
                        final enabled = open.contains(day);
                        return InkResponse(
                          onTap: enabled ? () => onSelected(iso) : null,
                          radius: AppSizes.rowButton / 2,
                          child: Container(
                            width: AppSizes.rowButton,
                            height: AppSizes.rowButton,
                            alignment: Alignment.center,
                            decoration: on
                                ? BoxDecoration(
                                    color: surfaces.ink,
                                    shape: BoxShape.circle,
                                  )
                                : null,
                            child: Text(
                              '$day',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: on
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: on
                                    ? surfaces.card
                                    : enabled
                                    ? surfaces.ink
                                    : surfaces.inkFaint,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xxSmall),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppSurfaces.of(context).inkMuted,
          ),
        ),
      ],
    );
  }
}

/// Seçimin sonucu: gri zeminde simgeli tek cümle.
class _Summary extends StatelessWidget {
  const _Summary({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.compact,
          vertical: AppSpacing.step10,
        ),
        decoration: BoxDecoration(
          color: surfaces.cardMuted,
          borderRadius: BorderRadius.circular(AppRadius.inner),
        ),
        child: Row(
          children: [
            Icon(Icons.event_repeat, size: 18, color: surfaces.ink),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                text,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AppSpacing.medium,
      bottom: AppSpacing.small,
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppSurfaces.of(context).ink,
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.compact),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppSurfaces.of(context).inkMuted),
    ),
  );
}

/// İki seçenek kartı: radyo, ad ve alt yazı; seçili kartta koyu çerçeve ve
/// kartın içinde ek içerik.
class _RadioCard extends StatelessWidget {
  const _RadioCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.children = const [],
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius = BorderRadius.circular(AppRadius.field);
    return Material(
      color: surfaces.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? surfaces.ink : surfaces.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.compact),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                selected: selected,
                button: true,
                child: Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selected ? surfaces.ink : surfaces.inkFaint,
                    ),
                    const SizedBox(width: AppSpacing.compact),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontSize: AppTextSizes.compact,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: surfaces.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (selected) ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Haftanın günleri: tek satırda yedi yuvarlak düğme.
class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  static const _short = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var day = 1; day <= 7; day++)
          Semantics(
            button: true,
            selected: day == selected,
            label: DateText.weekdays[day - 1],
            excludeSemantics: true,
            child: Material(
              color: day == selected ? surfaces.ink : surfaces.cardMuted,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => onSelected(day),
                child: SizedBox.square(
                  dimension: AppSizes.button - AppSpacing.xSmall,
                  child: Center(
                    child: Text(
                      _short[day - 1],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: day == selected ? surfaces.card : surfaces.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Ay hapları: [columns] sütunda eşit genişlik.
class _MonthPills extends StatelessWidget {
  const _MonthPills({
    required this.columns,
    required this.selected,
    required this.onTap,
  });

  final int columns;
  final Set<int> selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Wrap(
        spacing: AppSpacing.small,
        runSpacing: AppSpacing.small,
        children: [
          for (var month = 1; month <= 12; month++)
            _Pill(
              width:
                  (constraints.maxWidth - (columns - 1) * AppSpacing.small) /
                  columns,
              label: DateText.shortMonths[month - 1],
              selected: selected.contains(month),
              onTap: () => onTap(month),
              theme: theme,
              surfaces: surfaces,
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.width,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.theme,
    required this.surfaces,
  });

  final double width;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;
  final AppSurfaces surfaces;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: selected ? surfaces.ink : surfaces.cardMuted,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: AppSizes.rowButton + AppSpacing.xSmall,
          child: Center(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? surfaces.card : surfaces.ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Ayın günleri: gri takvim kutusunda yedi sütun; seçili gün koyu daire.
class _DayGrid extends StatelessWidget {
  const _DayGrid({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.small),
      decoration: BoxDecoration(
        color: surfaces.cardMuted,
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth / 7;
          return Wrap(
            children: [
              for (var day = 1; day <= 31; day++)
                SizedBox(
                  width: width,
                  height: AppSizes.button - AppSpacing.small,
                  child: Center(
                    child: Semantics(
                      button: true,
                      selected: day == selected,
                      label: 'Ayın $day. günü',
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => onSelected(day),
                        radius: AppSizes.rowButton / 2,
                        child: Container(
                          width: AppSizes.rowButton,
                          height: AppSizes.rowButton,
                          alignment: Alignment.center,
                          decoration: day == selected
                              ? BoxDecoration(
                                  color: surfaces.ink,
                                  shape: BoxShape.circle,
                                )
                              : null,
                          child: Text(
                            '$day',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: day == selected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: day == selected
                                  ? surfaces.card
                                  : surfaces.ink,
                              fontFeatures: AppTypography.tabularFigures,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
