import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_month_chips.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_pick_field.dart';
import '../../../core/widgets/app_segment_rail.dart';
import '../../accounts/presentation/account_directory.dart';
import '../../categories/presentation/category_create_page.dart';
import '../../categories/presentation/recent_categories.dart';
import '../data/planning_models.dart';
import 'planning_controller.dart';
import 'recurring_parts.dart';

/// Tekrarlayan planın tam sayfa formu (24 Kasım 2026 panoları, `tur-3/04a`
/// ve `05`): Gider ekle'nin düzeni. Asıl girdiler (ad, tutar, kaynak,
/// kategori) form alanıdır; tekrar ayarları tek liste grubundadır (`Sıklık`,
/// `Vade`, `Bitiş`). Vade günü ve ilk vade tek panelde seçilir ve
/// birbiriyle çelişemez.
///
/// Düzenlemede tür ve ritim değişmez (ritim değişikliği dönemden itibaren
/// değişiklikle birlikte yapılamaz; ritmi değişecek plan sona erdirilip
/// yenisi açılır). Bitiş tarihi açık vadelerden seçilir ve planı o vadeden
/// sonra bitirir.
Future<void> openRecurringPlanForm(
  BuildContext context, {
  required PlanningController controller,
  required PlanningSnapshot snapshot,
  RecurringTransactionItem? editing,
  List<String> effectiveDates = const [],
  String? initialName,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => RecurringPlanFormPage(
      controller: controller,
      snapshot: snapshot,
      editing: editing,
      effectiveDates: effectiveDates,
      initialName: initialName,
    ),
  ),
);

class RecurringPlanFormPage extends StatefulWidget {
  const RecurringPlanFormPage({
    required this.controller,
    required this.snapshot,
    super.key,
    this.editing,
    this.effectiveDates = const [],
    this.initialName,
    this.today,
  });

  final PlanningController controller;
  final PlanningSnapshot snapshot;
  final RecurringTransactionItem? editing;

  /// Düzenlemede `Değişiklik hangi vadeden geçerli` ve bitişin seçenekleri:
  /// planın açık vadeleri.
  final List<String> effectiveDates;
  final String? initialName;
  final DateTime? today;

  @override
  State<RecurringPlanFormPage> createState() => _RecurringPlanFormPageState();
}

class _RecurringPlanFormPageState extends State<RecurringPlanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.editing?.description ?? widget.initialName,
  );
  late final _amount = TextEditingController(
    text: widget.editing?.amount == null
        ? null
        : MoneyText.field(widget.editing!.amount!),
  );
  late final DateTime _today = DateUtils.dateOnly(
    widget.today ?? DateTime.now(),
  );

  String _kind = 'expense';
  String? _accountId;
  String? _creditCardId;
  String? _categoryId;
  TransactionScope? _categoryScope;
  late List<PlanningChoice> _accounts = widget.snapshot.accounts;
  late List<PlanningChoice> _categories = widget.snapshot.categories;

  String _frequency = 'monthly';
  late DueChoice _due = DueChoice.initial('monthly', _today);
  Set<int> _months = {DateTime.now().month};
  String? _endDate;

  /// Düzenlemede: değişikliğin ilk vadesi ve seçilen son vade.
  String? _effectiveFrom;
  String? _lastDue;
  String? _error;
  bool _busy = false;

  bool get _editing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    final plan = widget.editing;
    if (plan == null) return;
    _kind = plan.kind == 'income' ? 'income' : 'expense';
    _accountId = plan.accountId;
    _creditCardId = plan.creditCardId;
    _categoryId = plan.categoryId;
    _categoryScope = TransactionScope.values
        .where((value) => value.apiValue == plan.scope)
        .firstOrNull;
    _effectiveFrom = widget.effectiveDates.firstOrNull;
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  bool get _income => _kind == 'income';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final showScope = context.watch<ScopeController?>()?.isVisible ?? false;
    final plan = widget.editing;
    return Scaffold(
      appBar: AppPageBar(
        title: Text(_editing ? 'Planı düzenle' : 'Tekrarlayan plan'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppPageInsets.aboveBar(context, AppPageInsets.form),
          children: [
            if (!_editing) ...[
              AppSegmentRail<String>(
                values: const ['expense', 'income'],
                selected: _kind,
                semanticLabel: 'Tür',
                segmentLabel: (value) => value == 'income' ? 'Gelir' : 'Gider',
                onChanged: (value) => setState(() {
                  _kind = value;
                  if (_income) _creditCardId = null;
                  if (!_availableCategories.any((c) => c.id == _categoryId)) {
                    _categoryId = null;
                    _categoryScope = null;
                  }
                }),
                segmentBuilder: (context, value, selected) => Text(
                  value == 'income' ? 'Gelir' : 'Gider',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: selected ? surfaces.ink : surfaces.inkMuted,
                  ),
                ),
              ),
              const SizedBox(height: AppGaps.field),
            ],
            TextFormField(
              controller: _name,
              maxLength: 200,
              buildCounter:
                  (
                    _, {
                    required currentLength,
                    required isFocused,
                    required maxLength,
                  }) => null,
              decoration: const InputDecoration(
                labelText: 'Plan adı',
                hintText: 'Dükkân kirası',
              ),
            ),
            const SizedBox(height: AppGaps.field),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const [TurkishAmountInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Tutar',
                suffixText: 'TRY',
              ),
              validator: _amountError,
            ),
            const SizedBox(height: AppGaps.field),
            _sourceField(context),
            const SizedBox(height: AppGaps.field),
            AppCategoryField(
              options: _categoryOptions,
              value: _categoryValue,
              recent: RecentCategories.of(context, _categoryType),
              showScope: showScope,
              onChanged: (value) => setState(() {
                _categoryId = value?.categoryId;
                _categoryScope = value?.scope;
              }),
              onAdd: _addCategory,
              validator: (value) => value == null ? 'Kategori seçin.' : null,
            ),
            const SizedBox(height: AppGaps.section),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.small),
              child: Text(
                'Tekrar',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: surfaces.inkMuted,
                ),
              ),
            ),
            RecurringRowsCard(
              indent: RecurringManageRow.dividerIndent,
              children: [
                if (!_editing) ...[
                  RecurringManageRow(
                    icon: Icons.event_repeat,
                    label: 'Sıklık',
                    value: frequencyLabel(_frequency),
                    onTap: _pickFrequency,
                  ),
                  RecurringManageRow(
                    icon: Icons.event_outlined,
                    label: 'Vade',
                    value: _due.summary(_frequency),
                    onTap: _pickDue,
                  ),
                ],
                RecurringManageRow(
                  icon: Icons.flag_outlined,
                  label: 'Bitiş',
                  value: _endValue(plan),
                  onTap: _pickEnd,
                ),
              ],
            ),
            if (!_editing && _frequency == 'selected-months') ...[
              const SizedBox(height: AppSpacing.compact),
              AppMonthChips(
                selected: _months,
                onChanged: (value) => setState(() {
                  _months = value;
                  _due = _due.fitMonths(_months, _today);
                }),
              ),
            ],
            if (_editing && widget.effectiveDates.isNotEmpty) ...[
              const SizedBox(height: AppGaps.section),
              AppPickField<String>(
                label: 'Değişiklik hangi vadeden geçerli',
                value: _effectiveFrom ?? widget.effectiveDates.first,
                options: [
                  for (final date in widget.effectiveDates)
                    AppPickOption(
                      value: date,
                      label: DateText.dayMonthYear(date),
                      icon: Icons.event_outlined,
                    ),
                ],
                helperText: 'Önceki vadeler ve geçmiş ödemeler değişmez.',
                onChanged: (value) => setState(() => _effectiveFrom = value),
              ),
            ],
            const SizedBox(height: AppSpacing.large),
            if (_error != null || widget.controller.errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.medium),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error ?? widget.controller.errorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_editing ? 'Değişiklikleri kaydet' : 'Planı kaydet'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sourceField(BuildContext context) {
    final choices = AccountChoices.of(context);
    if (_income) {
      return AppAccountField(
        label: 'Hesap',
        value: _accountId,
        options: [
          for (final account in _accounts)
            choices.account(
              account.id,
              account.name,
              type: account.type,
              scope: account.defaultScope,
            ),
        ],
        onChanged: (value) => setState(() {
          _accountId = value;
          _creditCardId = null;
        }),
        onAdd: _addAccount,
        validator: (value) => value == null ? 'Hesap seçin.' : null,
      );
    }
    return AppAccountField(
      label: 'Ödeme kaynağı',
      value: _creditCardId != null
          ? 'card:$_creditCardId'
          : (_accountId == null ? null : 'account:$_accountId'),
      options: [
        for (final account in _accounts)
          choices
              .account(
                account.id,
                account.name,
                type: account.type,
                scope: account.defaultScope,
              )
              .withId('account:${account.id}'),
        for (final card in widget.snapshot.creditCards)
          choices
              .card(card.id, card.name, scope: card.defaultScope)
              .withId('card:${card.id}'),
      ],
      onChanged: (value) => setState(() {
        if (value == null) return;
        final isCard = value.startsWith('card:');
        _creditCardId = isCard ? value.substring(5) : null;
        _accountId = isCard ? null : value.substring(8);
      }),
      onAdd: _addAccount,
      validator: (value) => value == null ? 'Ödeme kaynağı seçin.' : null,
    );
  }

  String _endValue(RecurringTransactionItem? plan) {
    if (_editing) {
      final last = _lastDue ?? plan?.endDate;
      return last == null ? 'Süresiz' : DateText.dayMonthYear(last);
    }
    return _endDate == null ? 'Süresiz' : DateText.dayMonthYear(_endDate!);
  }

  Future<void> _pickFrequency() async {
    const options = [
      'monthly',
      'weekly',
      'quarterly',
      'yearly',
      'selected-months',
      'daily',
    ];
    final picked = await AppAdaptiveSheet.show<String>(
      context: context,
      builder: (context) => _ChoiceSheet<String>(
        title: 'Sıklık',
        values: options,
        selected: _frequency,
        labelOf: frequencyLabel,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _frequency = picked;
      _due = DueChoice.initial(picked, _today, from: _due);
      if (picked == 'selected-months') {
        _months = {_due.firstDue.month};
      }
    });
  }

  Future<void> _pickDue() async {
    final picked = await AppAdaptiveSheet.show<DueChoice>(
      context: context,
      builder: (context) => DueSheet(
        frequency: _frequency,
        initial: _due,
        today: _today,
        months: _frequency == 'selected-months' ? _months : null,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _due = picked);
  }

  Future<void> _pickEnd() async {
    if (_editing) {
      final dates = widget.effectiveDates;
      if (dates.isEmpty) return;
      final picked = await AppAdaptiveSheet.show<String>(
        context: context,
        builder: (context) => _ChoiceSheet<String>(
          title: 'Son vade',
          subtitle: 'Sonraki vadeler oluşmaz; önceki vadeler bekler.',
          values: dates,
          selected: _lastDue ?? widget.editing?.endDate ?? '',
          labelOf: DateText.dayMonthYear,
        ),
      );
      if (picked == null || !mounted) return;
      setState(() => _lastDue = picked);
      return;
    }
    final picked = await AppAdaptiveSheet.show<String>(
      context: context,
      builder: (context) => _ChoiceSheet<String>(
        title: 'Bitiş',
        values: const ['none', 'date'],
        selected: _endDate == null ? 'none' : 'date',
        labelOf: (value) => value == 'none' ? 'Süresiz' : 'Son vadeyi seç',
      ),
    );
    if (picked == null || !mounted) return;
    if (picked == 'none') {
      setState(() => _endDate = null);
      return;
    }
    final date = await showDatePicker(
      context: context,
      initialDate: _due.firstDue,
      firstDate: _due.firstDue,
      lastDate: DateTime(_today.year + 30),
    );
    if (date == null || !mounted) return;
    setState(() => _endDate = AppDateField.format(date));
  }

  Future<void> _addAccount() async {
    final created = await addAccountFromForm(context);
    if (created == null || !mounted) return;
    setState(() {
      _accounts = [
        ..._accounts,
        PlanningChoice(
          id: created.id,
          name: created.name,
          type: created.type,
          defaultScope: created.defaultScope,
        ),
      ];
      _accountId = created.id;
      _creditCardId = null;
    });
  }

  String get _categoryType => _income ? 'income' : 'expense';

  Iterable<PlanningChoice> get _availableCategories => _categories.where(
    (category) => category.type == null || category.type == _categoryType,
  );

  List<AppCategoryOption> get _categoryOptions => [
    for (final category in _availableCategories)
      AppCategoryOption(
        id: category.id,
        name: category.name,
        scope: category.defaultScope,
      ),
  ];

  AppCategoryValue? get _categoryValue => _categoryId == null
      ? null
      : AppCategoryValue(_categoryId!, _categoryScope);

  Future<void> _addCategory(String name) async {
    final created = await addCategoryFromForm(
      context,
      type: _categoryType,
      name: name,
    );
    if (created == null || !mounted) return;
    final showScope = context.read<ScopeController?>()?.isVisible ?? false;
    setState(() {
      _categories = [
        ..._categories,
        PlanningChoice(
          id: created.id,
          name: created.name,
          type: created.type,
          defaultScope: created.defaultScope,
        ),
      ];
      _categoryId = created.id;
      _categoryScope = showScope ? created.defaultScope : null;
    });
  }

  String? _amountError(String? value) {
    final wire = MoneyMath.fromInput(value ?? '');
    final parsed = wire == null ? null : MoneyMath.parse(wire);
    if (parsed == null || parsed <= BigInt.zero) {
      return 'Sıfırdan büyük tutar girin.';
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (!_editing &&
        _frequency == 'selected-months' &&
        (_months.isEmpty || !_months.contains(_due.firstDue.month))) {
      setState(() => _error = 'İlk vade seçilen aylardan birinde olmalı.');
      return;
    }
    final showScope = context.read<ScopeController?>()?.isVisible ?? false;
    final scope = AppCategoryField.scopeOf(_categoryOptions, _categoryValue);
    final amount = MoneyMath.fromInput(_amount.text)!;
    final name = _name.text.trim();
    setState(() => _busy = true);
    try {
      final plan = widget.editing;
      if (plan != null) {
        final moneyChanged =
            amount != plan.amount ||
            _accountId != plan.accountId ||
            _creditCardId != plan.creditCardId ||
            _categoryId != plan.categoryId ||
            scope?.apiValue != plan.scope;
        final updated = await widget.controller.updateRecurring(plan.id, {
          'sourceType': _creditCardId == null ? 'account' : 'credit-card',
          'accountId': _accountId,
          'creditCardId': _creditCardId,
          'categoryId': _categoryId,
          'scope': showScope ? scope?.apiValue : plan.scope,
          'amount': amount,
          // Ritim aynen geri gider; değişirse sunucu dönemden itibaren
          // değişikliği reddeder.
          'frequency': plan.frequency,
          'startDate': plan.startDate,
          'endDate': plan.endDate,
          'monthEndBehavior': plan.monthEndBehavior,
          'dayOfMonth': plan.dayOfMonth,
          'months': plan.months,
          'description': name.isEmpty ? null : name,
          if (moneyChanged)
            'effectiveFrom':
                _effectiveFrom ?? widget.effectiveDates.firstOrNull,
        });
        if (!updated) return;
        if (_lastDue != null && _lastDue != plan.endDate) {
          final ended = await widget.controller.endRecurring(
            plan.id,
            _lastDue!,
          );
          if (!ended) return;
        }
      } else {
        final created = await widget.controller.createRecurring({
          'sourceType': _creditCardId == null ? 'account' : 'credit-card',
          'accountId': _accountId,
          'creditCardId': _creditCardId,
          'categoryId': _categoryId,
          if (showScope) 'scope': scope?.apiValue,
          'amount': amount,
          'currency': 'TRY',
          'kind': _kind,
          'frequency': _frequency,
          'startDate': AppDateField.format(_due.firstDue),
          'endDate': _endDate,
          'monthEndBehavior': _due.monthEnd,
          if (_due.usesDayOfMonth(_frequency)) 'dayOfMonth': _due.day,
          if (_frequency == 'selected-months')
            'months': (_months.toList()..sort()),
          'description': name.isEmpty ? null : name,
        });
        if (!created) return;
      }
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// Vade seçimi: ayın günü (ya da haftanın günü, yılın günü) ve ilk vade.
/// İlk vade seçilen günün sıradaki tarihlerinden seçilir; ikisi çelişemez.
class DueChoice {
  const DueChoice({
    required this.day,
    required this.firstDue,
    this.month,
    this.monthEnd = 'clamp-to-last-day',
  });

  /// Ayın günü (1–31); haftalıkta haftanın günü (1 Pazartesi).
  final int day;

  /// Yıllıkta ay (1–12).
  final int? month;
  final DateTime firstDue;

  /// `clamp-to-last-day` (ayın son günü) ya da `skip-invalid-period`.
  final String monthEnd;

  static DueChoice initial(
    String frequency,
    DateTime today, {
    DueChoice? from,
  }) {
    final day = switch (frequency) {
      'weekly' => today.weekday,
      'daily' => 1,
      _ => from == null || from.day > 31 ? today.day : from.day,
    };
    final month = frequency == 'yearly' ? today.month : null;
    final firstDues = candidates(
      frequency: frequency,
      day: day,
      month: month,
      monthEnd: from?.monthEnd ?? 'clamp-to-last-day',
      today: today,
    );
    return DueChoice(
      day: day,
      month: month,
      firstDue: firstDues.first,
      monthEnd: from?.monthEnd ?? 'clamp-to-last-day',
    );
  }

  bool usesDayOfMonth(String frequency) =>
      frequency == 'monthly' ||
      frequency == 'quarterly' ||
      frequency == 'selected-months' ||
      frequency == 'yearly';

  /// Satırın değeri: `Ayın 5'i · ilk 5 Ara`, `Pazartesi · ilk 1 Ara`.
  String summary(String frequency) {
    final first = DateText.dayShortMonth(AppDateField.format(firstDue));
    return switch (frequency) {
      'daily' => 'İlk $first',
      'weekly' => '${DateText.weekdays[day - 1]} · ilk $first',
      'yearly' =>
        '${DateText.dayMonth(AppDateField.format(firstDue))} · ilk ${firstDue.year}',
      _ => 'Ayın ${dayWithSuffix(day)} · ilk $first',
    };
  }

  /// Seçilen aylara uyan ilk vade.
  DueChoice fitMonths(Set<int> months, DateTime today) {
    final dates = candidates(
      frequency: 'selected-months',
      day: day,
      monthEnd: monthEnd,
      today: today,
      months: months,
    );
    return dates.isEmpty
        ? this
        : DueChoice(day: day, firstDue: dates.first, monthEnd: monthEnd);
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
        for (var i = 0; i < 3; i++) {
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
}

/// Vade paneli (24 Kasım 2026 panosu `tur-3/04a`): üstte günün seçimi, 29–31
/// seçilince kısa aylardaki davranış, altta ilk vade; tam genişlik `Seç`.
class DueSheet extends StatefulWidget {
  const DueSheet({
    required this.frequency,
    required this.initial,
    required this.today,
    super.key,
    this.months,
  });

  final String frequency;
  final DueChoice initial;
  final DateTime today;
  final Set<int>? months;

  @override
  State<DueSheet> createState() => _DueSheetState();
}

class _DueSheetState extends State<DueSheet> {
  late int _day = widget.initial.day;
  late int _month = widget.initial.month ?? widget.today.month;
  late String _monthEnd = widget.initial.monthEnd;
  late DateTime _first = widget.initial.firstDue;

  List<DateTime> get _candidates => DueChoice.candidates(
    frequency: widget.frequency,
    day: _day,
    month: widget.frequency == 'yearly' ? _month : null,
    monthEnd: _monthEnd,
    today: widget.today,
    months: widget.months,
  );

  void _refit() {
    final dates = _candidates;
    if (dates.isNotEmpty && !dates.any((d) => DateUtils.isSameDay(d, _first))) {
      _first = dates.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final weekly = widget.frequency == 'weekly';
    final daily = widget.frequency == 'daily';
    final yearly = widget.frequency == 'yearly';
    final dates = _candidates;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.medium,
        bottom: AppSpacing.small,
      ),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(color: surfaces.inkMuted),
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: AppSheetInsets.body.add(
          const EdgeInsets.only(top: AppSpacing.medium),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Vade', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xxSmall),
            Text(
              switch (widget.frequency) {
                'weekly' => 'Her hafta ödenecek gün',
                'daily' => 'Her gün; ilk vadeyi seçin',
                'yearly' => 'Her yıl ödenecek gün',
                _ => 'Her ay ödenecek gün',
              },
              style: theme.textTheme.bodyMedium?.copyWith(
                color: surfaces.inkMuted,
              ),
            ),
            if (weekly) ...[
              label('Haftanın günü'),
              Wrap(
                spacing: AppSpacing.small,
                runSpacing: AppSpacing.small,
                children: [
                  for (var d = 1; d <= 7; d++)
                    ChoiceChip(
                      label: Text(DateText.weekdays[d - 1]),
                      showCheckmark: false,
                      selected: _day == d,
                      onSelected: (_) => setState(() {
                        _day = d;
                        _refit();
                      }),
                    ),
                ],
              ),
            ] else if (!daily) ...[
              if (yearly) ...[
                label('Ay'),
                AppMonthChips(
                  multiple: false,
                  selected: {_month},
                  onChanged: (value) => setState(() {
                    if (value.isEmpty) return;
                    _month = value.first;
                    _refit();
                  }),
                ),
              ],
              label(yearly ? 'Gün' : 'Ayın günü'),
              _DayGrid(
                selected: _day,
                onSelected: (day) => setState(() {
                  _day = day;
                  _refit();
                }),
              ),
              if (_day >= 29) ...[
                label('$_day gün çekmeyen aylarda'),
                Wrap(
                  spacing: AppSpacing.small,
                  children: [
                    for (final value in const [
                      'clamp-to-last-day',
                      'skip-invalid-period',
                    ])
                      ChoiceChip(
                        label: Text(
                          value == 'clamp-to-last-day'
                              ? 'Ayın son günü'
                              : 'O ayı atla',
                        ),
                        showCheckmark: false,
                        selected: _monthEnd == value,
                        onSelected: (_) => setState(() {
                          _monthEnd = value;
                          _refit();
                        }),
                      ),
                  ],
                ),
              ],
            ],
            label('İlk vade'),
            Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                for (final date in dates)
                  ChoiceChip(
                    label: Text(
                      DateText.dayShortMonthYear(AppDateField.format(date)),
                    ),
                    showCheckmark: false,
                    selected: DateUtils.isSameDay(date, _first),
                    onSelected: (_) => setState(() => _first = date),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.large),
            FilledButton(
              onPressed: dates.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(
                      DueChoice(
                        day: _day,
                        month: yearly ? _month : null,
                        firstDue: _first,
                        monthEnd: _monthEnd,
                      ),
                    ),
              child: const Text('Seç'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ayın günleri: yedi sütun, seçili gün dolu daire (takvimin dili).
class _DayGrid extends StatelessWidget {
  const _DayGrid({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth / 7;
        return Wrap(
          children: [
            for (var day = 1; day <= 31; day++)
              SizedBox(
                width: width,
                height: AppSizes.button - AppSpacing.xSmall,
                child: Center(
                  child: Semantics(
                    button: true,
                    selected: day == selected,
                    label: 'Ayın $day. günü',
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => onSelected(day),
                      radius: AppSizes.rowButton / 2 + AppSpacing.xxSmall,
                      child: Container(
                        width: AppSizes.rowButton + AppSpacing.xxSmall,
                        height: AppSizes.rowButton + AppSpacing.xxSmall,
                        alignment: Alignment.center,
                        decoration: day == selected
                            ? BoxDecoration(
                                color: surfaces.ink,
                                shape: BoxShape.circle,
                              )
                            : null,
                        child: Text(
                          '$day',
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(
                                fontWeight: day == selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: day == selected
                                    ? surfaces.card
                                    : surfaces.ink,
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
    );
  }
}

/// Seçeneklerin alttan açılan listesi; seçili satırda onay işareti.
class _ChoiceSheet<T> extends StatelessWidget {
  const _ChoiceSheet({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelOf,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.medium,
          bottom: AppSpacing.small,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
              ),
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium,
                  AppSpacing.xxSmall,
                  AppSpacing.medium,
                  0,
                ),
                child: Text(
                  subtitle!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppSurfaces.of(context).inkMuted,
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.small),
            for (final value in values)
              ListTile(
                title: Text(labelOf(value)),
                trailing: value == selected ? const Icon(Icons.check) : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.inner),
                ),
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
  }
}
