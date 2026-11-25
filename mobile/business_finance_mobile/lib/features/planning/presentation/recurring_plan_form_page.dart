import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_pick_field.dart';
import '../../../core/widgets/app_segment_rail.dart';
import '../../accounts/presentation/account_directory.dart';
import '../../categories/presentation/category_create_page.dart';
import '../../categories/presentation/recent_categories.dart';
import '../data/planning_models.dart';
import 'planning_controller.dart';
import 'recurring_parts.dart';
import 'recurring_repeat_sheets.dart';
import 'recurring_rhythm_edit.dart';

/// Tekrarlayan planın tam sayfa formu (24 Kasım 2026 panoları, `tur-3/04a`
/// ve `05`): Gider ekle'nin düzeni. Asıl girdiler (ad, tutar, kaynak,
/// kategori) form alanıdır; tekrar ayarları tek liste grubundadır (`Sıklık`,
/// `Vade`, `Bitiş`). Vade günü ve ilk vade tek panelde seçilir ve
/// birbiriyle çelişemez.
///
/// Düzenlemede tür değişmez. Sıklık ve vade değişebilir (26 Kasım 2026,
/// `RecurringRhythmEdit`): ritim değişince `Değişiklik hangi vadeden geçerli`
/// kalkar, yeni ilk vadeden önceki ödenmemiş vadelerin silineceği söylenir.
/// Ritim aynıysa bitiş tarihi açık vadelerden seçilir ve planı o vadeden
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
  Set<int> get _months => _due.months ?? {_due.firstDue.month};
  String? _endDate;

  /// Düzenlemede: değişikliğin ilk vadesi ve seçilen son vade.
  String? _effectiveFrom;
  String? _lastDue;
  String? _error;
  bool _busy = false;

  bool get _editing => widget.editing != null;

  /// Düzenlemede planın bugünkü ritmi ve değişikliğin sonucu.
  RecurringRhythmEdit? _rhythm;

  bool get _rhythmChanged => _rhythm?.changed(_frequency, _due) ?? false;

  /// Yeni vadenin en erkeni: düzenlemede son ödemeden sonrası.
  DateTime get _earliest => _rhythm?.earliest ?? _today;

  @override
  void initState() {
    super.initState();
    final plan = widget.editing;
    if (plan == null) return;
    final rhythm = RecurringRhythmEdit(
      plan: plan,
      snapshot: widget.snapshot,
      today: _today,
      openDates: widget.effectiveDates,
    );
    _rhythm = rhythm;
    _frequency = plan.frequency;
    _due = rhythm.original;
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
                RecurringManageRow(
                  icon: Icons.flag_outlined,
                  label: 'Bitiş',
                  value: _endValue(plan),
                  onTap: _pickEnd,
                ),
              ],
            ),
            if (_rhythmChanged)
              if (_rhythm!.notice(_due) case final notice?)
                AppInlineNotice(
                  message: notice,
                  icon: Icons.event_busy_outlined,
                  margin: const EdgeInsets.only(top: AppSpacing.small),
                ),
            if (_editing &&
                !_rhythmChanged &&
                // Tek açık vade varsa seçilecek bir şey yoktur; o vade
                // sessizce kullanılır (kullanıcı kararı, 26 Kasım 2026).
                widget.effectiveDates.length > 1) ...[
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
    if (_editing && !_rhythmChanged) {
      final last = _lastDue ?? plan?.endDate;
      return last == null ? 'Süresiz' : DateText.dayMonthYear(last);
    }
    return _endDate == null ? 'Süresiz' : DateText.dayMonthYear(_endDate!);
  }

  Future<void> _pickFrequency() async {
    final picked = await showRecurringChoiceSheet<String>(
      context,
      title: 'Sıklık',
      subtitle: 'Ne sıklıkla ödenecek?',
      options: recurringFrequencyOptions,
      selected: _frequency,
    );
    if (picked == null || !mounted || picked == _frequency) return;
    setState(() {
      _frequency = picked;
      _due = DueChoice.initial(picked, _earliest, from: _due);
      // Ritim değişince seçilen bitiş artık bir vade olmayabilir; düzenlemede
      // planın bitişi yeni ilk vadeden sonraysa kalır.
      _endDate = _rhythm?.keptEnd(_due);
      _lastDue = null;
    });
  }

  Future<void> _pickDue() async {
    final picked = await AppAdaptiveSheet.show<DueChoice>(
      context: context,
      builder: (context) => RecurringDueSheet(
        frequency: _frequency,
        initial: _due,
        today: _earliest,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _due = picked;
      _endDate = _rhythm?.keptEnd(_due);
      _lastDue = null;
    });
  }

  /// Bitiş: yeni planda süresiz ya da planın vadelerinden biri; düzenlemede
  /// açık vadelerden ve sonrasından son vade (pano 23, 27).
  Future<void> _pickEnd() async {
    if (_editing && !_rhythmChanged) {
      final dates = _editDates();
      if (dates.isEmpty) return;
      final picked = await showRecurringEndSheet(
        context,
        dates: dates,
        selected: _lastDue ?? widget.editing?.endDate,
        frequency: widget.editing?.frequency ?? _frequency,
        openEnded: false,
        counted: false,
      );
      if (picked == null || picked.isEmpty || !mounted) return;
      setState(() => _lastDue = picked);
      return;
    }
    final picked = await showRecurringEndSheet(
      context,
      dates: _due.following(_frequency, _horizon(_frequency)),
      selected: _endDate,
      frequency: _frequency,
    );
    if (picked == null || !mounted) return;
    setState(() => _endDate = picked.isEmpty ? null : picked);
  }

  /// Son vadenin seçenekleri kaç vade ileri gider: günlükte üç ay, haftalıkta
  /// iki yıl, diğerlerinde üç yıl.
  static int _horizon(String frequency) => switch (frequency) {
    'daily' => 90,
    'weekly' => 104,
    'quarterly' => 12,
    'yearly' => 5,
    _ => 36,
  };

  /// Düzenlemede son vadenin seçenekleri: planın açık vadeleri ve ritmiyle
  /// devamı.
  List<DateTime> _editDates() {
    final plan = widget.editing;
    final open = [
      for (final date in widget.effectiveDates) ?AppDateField.parse(date),
    ];
    if (plan == null || open.isEmpty) return open;
    final start = DateTime.tryParse(plan.startDate) ?? open.first;
    final rhythm = DueChoice(
      day: plan.frequency == 'weekly'
          ? start.weekday
          : (plan.dayOfMonth ?? start.day),
      month: plan.frequency == 'yearly' ? start.month : null,
      months: plan.months?.toSet(),
      monthEnd: plan.monthEndBehavior,
      firstDue: open.last,
    );
    return [
      ...open,
      ...rhythm.following(plan.frequency, _horizon(plan.frequency)).skip(1),
    ];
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
    if ((!_editing || _rhythmChanged) &&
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
          // Ritim değişmediyse aynen geri gider. Değiştiyse sunucu bekleyen
          // vadeleri yeniden kurar; dönemden itibaren değişiklik ve ayrı
          // bitirme gönderilmez (bitiş ritimle birlikte gider).
          if (_rhythmChanged)
            ...RecurringRhythmEdit.fields(_frequency, _due, endDate: _endDate)
          else ...{
            'frequency': plan.frequency,
            'startDate': plan.startDate,
            'endDate': plan.endDate,
            'monthEndBehavior': plan.monthEndBehavior,
            'dayOfMonth': plan.dayOfMonth,
            'months': plan.months,
          },
          'description': name.isEmpty ? null : name,
          if (moneyChanged && !_rhythmChanged)
            'effectiveFrom':
                _effectiveFrom ?? widget.effectiveDates.firstOrNull,
        });
        if (!updated) return;
        if (!_rhythmChanged && _lastDue != null && _lastDue != plan.endDate) {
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
