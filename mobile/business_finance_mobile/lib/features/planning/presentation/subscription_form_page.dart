import 'dart:math' as math;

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
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dashed_add_box.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_pick_field.dart';
import '../../../core/widgets/app_text_action.dart';
import '../../accounts/presentation/account_directory.dart';
import '../data/planning_models.dart';
import '../subscriptions/service_catalog.dart';
import 'planning_controller.dart';
import 'recurring_parts.dart';
import 'recurring_repeat_sheets.dart';
import 'recurring_rhythm_edit.dart';

/// Abonelik ekleme, düzenleme ve denemeden ücretliye geçiş (24 Kasım 2026
/// panoları, `tur-3/04b`, `05`, `06`).
///
/// Yeni abonelik önce hizmet kataloğunu açar; hizmet seçilince form gelir.
/// Düzenleme ve ücretliye geçiş doğrudan formu açar.
Future<void> openSubscriptionForm(
  BuildContext context, {
  required PlanningController controller,
  required PlanningSnapshot snapshot,
  RecurringTransactionItem? editing,
  RecurringTransactionItem? toPaid,
  List<String> effectiveDates = const [],
  String? name,
}) {
  final plan = editing ?? toPaid;
  if (plan != null) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionFormPage(
          controller: controller,
          snapshot: snapshot,
          serviceKey: plan.serviceKey ?? customServiceKey,
          serviceName: plan.description ?? 'Abonelik',
          editing: editing,
          toPaid: toPaid,
          effectiveDates: effectiveDates,
        ),
      ),
    );
  }
  // Abonelikler aramasında yazılan adla: katalogdaki hizmetse onun formu,
  // değilse listede olmayan hizmet o adla (26 Kasım 2026).
  final typed = name?.trim() ?? '';
  if (typed.isNotEmpty) {
    final key = serviceSearchKey(typed);
    final service = serviceCatalog
        .where(
          (item) => [
            item.name,
            ...item.aliases,
          ].any((alias) => serviceSearchKey(alias) == key),
        )
        .firstOrNull;
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SubscriptionFormPage(
          controller: controller,
          snapshot: snapshot,
          serviceKey: service?.key ?? customServiceKey,
          serviceName: service?.name ?? typed,
        ),
      ),
    );
  }
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          ServiceCatalogPage(controller: controller, snapshot: snapshot),
    ),
  );
}

/// Hizmet kataloğu: arama, gruplar halinde iki sütunlu logolu hücreler,
/// en altta listede olmayan hizmet.
class ServiceCatalogPage extends StatefulWidget {
  const ServiceCatalogPage({
    required this.controller,
    required this.snapshot,
    super.key,
  });

  final PlanningController controller;
  final PlanningSnapshot snapshot;

  @override
  State<ServiceCatalogPage> createState() => _ServiceCatalogPageState();
}

class _ServiceCatalogPageState extends State<ServiceCatalogPage> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(String key, String name) => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => SubscriptionFormPage(
        controller: widget.controller,
        snapshot: widget.snapshot,
        serviceKey: key,
        serviceName: name,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final query = serviceSearchKey(_query);
    final matches = serviceCatalog.where((service) {
      if (query.isEmpty) return true;
      return [
        service.name,
        ...service.aliases,
      ].any((name) => serviceSearchKey(name).contains(query));
    }).toList();
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide.none,
    );
    return Scaffold(
      appBar: const AppPageBar(title: Text('Hizmet seç')),
      body: ListView(
        padding: AppPageInsets.aboveBar(context, AppPageInsets.form),
        children: [
          TextField(
            controller: _search,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: surfaces.cardMuted,
              hintText: 'Hizmet ara',
              prefixIcon: Icon(Icons.search, color: surfaces.inkMuted),
              border: border,
              enabledBorder: border,
              focusedBorder: border,
              constraints: const BoxConstraints(minHeight: AppSizes.button),
            ),
          ),
          for (final group in ServiceGroup.values)
            if (matches.any((s) => s.group == group)) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.medium,
                  bottom: AppSpacing.small,
                ),
                child: Text(
                  group.label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: surfaces.inkMuted,
                  ),
                ),
              ),
              _ServiceGrid(
                services: [
                  for (final s in matches)
                    if (s.group == group) s,
                ],
                onTap: (service) => _open(service.key, service.name),
              ),
            ],
          SizedBox(
            height: matches.isEmpty ? AppSpacing.medium : AppSpacing.large,
          ),
          if (matches.isEmpty && _query.trim().isNotEmpty)
            AppDashedAddBox(
              label: '“${_query.trim()}” adıyla ekle',
              detail: '“${_query.trim()}” listede yok',
              onTap: () => _open(customServiceKey, _query.trim()),
            )
          else
            AppDashedAddBox(
              label: 'Listede olmayan hizmet',
              detail: 'Adını yazarak ekleyin',
              onTap: () => _open(customServiceKey, _query.trim()),
            ),
        ],
      ),
    );
  }
}

class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({required this.services, required this.onTap});

  final List<ServiceInfo> services;
  final ValueChanged<ServiceInfo> onTap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < services.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: AppSpacing.small));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ServiceTile(service: services[i], onTap: onTap),
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: i + 1 < services.length
                    ? _ServiceTile(service: services[i + 1], onTap: onTap)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({required this.service, required this.onTap});

  final ServiceInfo service;
  final ValueChanged<ServiceInfo> onTap;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      button: true,
      label: service.name,
      excludeSemantics: true,
      child: Material(
        color: surfaces.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.inner + 2),
          side: BorderSide(color: surfaces.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onTap(service),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.catalogTile),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.compact,
                vertical: AppSpacing.small,
              ),
              child: Row(
                children: [
                  ServiceMark(
                    serviceKey: service.key,
                    size: AppSizes.catalogLogo,
                  ),
                  const SizedBox(width: AppSpacing.step10),
                  Expanded(
                    child: Text(
                      service.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontSize: AppTextSizes.row,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Aboneliğin formu. Ücretli abonelikte ücret, kaynak, yenilenme, sıradaki
/// ödeme ve kapsam; `Ücretsiz deneme sürümündeyim` açılınca deneme bitişi,
/// hatırlatma ve niyet (alt alta iki seçenek); ücret ve kaynak yalnız
/// devam edilecekse sorulur. Kategori sorulmaz: abonelikler "Abonelikler"
/// kategorisine yazılır (sunucu rolüyle bulur).
class SubscriptionFormPage extends StatefulWidget {
  const SubscriptionFormPage({
    required this.controller,
    required this.snapshot,
    required this.serviceKey,
    required this.serviceName,
    super.key,
    this.editing,
    this.toPaid,
    this.effectiveDates = const [],
    this.today,
  });

  final PlanningController controller;
  final PlanningSnapshot snapshot;
  final String serviceKey;
  final String serviceName;
  final RecurringTransactionItem? editing;

  /// Deneme bitti ve "Ücretli devam ediyor" denildi.
  final RecurringTransactionItem? toPaid;
  final List<String> effectiveDates;
  final DateTime? today;

  @override
  State<SubscriptionFormPage> createState() => _SubscriptionFormPageState();
}

class _SubscriptionFormPageState extends State<SubscriptionFormPage> {
  late final DateTime _today = DateUtils.dateOnly(
    widget.today ?? DateTime.now(),
  );
  late final _name = TextEditingController(text: widget.serviceName);
  late final _amount = TextEditingController(
    text: _plan?.amount == null ? null : MoneyText.field(_plan!.amount!),
  );

  RecurringTransactionItem? get _plan => widget.editing ?? widget.toPaid;
  bool get _custom => widget.serviceKey == customServiceKey;
  bool get _editing => widget.editing != null;
  bool get _toPaid => widget.toPaid != null;
  bool get _creating => !_editing && !_toPaid;

  bool _trial = false;
  bool _keep = true;
  late DateTime _trialEnd = _today.add(const Duration(days: 7));
  int _reminderDays = 1;
  String _frequency = 'monthly';
  late DateTime _firstPayment = _initialFirstPayment();
  String? _source;
  TransactionScope? _scope;
  String? _effectiveFrom;
  String? _error;
  bool _busy = false;

  DateTime _initialFirstPayment() {
    final trialEnd = widget.toPaid?.trialEndsOn;
    if (trialEnd != null) return DateTime.parse(trialEnd);
    return _rhythm?.original.firstDue ?? _today;
  }

  /// Düzenlemede (deneme değilse) yenilenme ve sıradaki ödeme de değişir
  /// (26 Kasım 2026); kural plan formuyla aynı (`RecurringRhythmEdit`).
  late final RecurringRhythmEdit? _rhythm =
      widget.editing == null || widget.editing!.isTrial
      ? null
      : RecurringRhythmEdit(
          plan: widget.editing!,
          snapshot: widget.snapshot,
          today: _today,
          openDates: widget.effectiveDates,
        );

  /// Kullanıcı yenilenmeye ya da sıradaki ödemeye dokundu mu. Dokunulmadıysa
  /// ritim aynen gider (ayın 31'i gibi kısa ayda kayan gün yanlışlıkla
  /// değişiklik sayılmaz).
  bool _rhythmTouched = false;

  DueChoice? get _editDue {
    final rhythm = _rhythm;
    if (rhythm == null) return null;
    if (!_rhythmTouched) return rhythm.original;
    final first = _firstPayment;
    return DueChoice(
      day: _frequency == 'weekly' ? first.weekday : first.day,
      month: _frequency == 'yearly' ? first.month : null,
      monthEnd: rhythm.original.monthEnd,
      firstDue: first,
    );
  }

  bool get _rhythmChanged {
    final due = _editDue;
    return due != null && _rhythm!.changed(_frequency, due);
  }

  @override
  void initState() {
    super.initState();
    final plan = _plan;
    if (plan != null) {
      _frequency = plan.frequency;
      _source = plan.creditCardId != null
          ? 'card:${plan.creditCardId}'
          : plan.accountId != null
          ? 'account:${plan.accountId}'
          : null;
      _scope = TransactionScope.values
          .where((value) => value.apiValue == plan.scope)
          .firstOrNull;
      _effectiveFrom = widget.effectiveDates.firstOrNull;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  /// Ücret ve kaynak sorulur mu: ücretli abonelikte ve devam edilecek
  /// denemede evet; iptal edilecek denemede hayır.
  bool get _asksPayment => !_trial || _keep;

  String get _feeLabel => switch (_frequency) {
    'yearly' => 'Yıllık ücret',
    'quarterly' => 'Üç aylık ücret',
    'weekly' => 'Haftalık ücret',
    _ => 'Aylık ücret',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final showScope = context.watch<ScopeController?>()?.isVisible ?? false;
    final service = serviceOf(widget.serviceKey);
    final title = _editing
        ? 'Aboneliği düzenle'
        : _toPaid
        ? 'Ücretliye geç'
        : 'Abonelik';
    Widget gap([double size = AppGaps.field]) => SizedBox(height: size);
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
    return Scaffold(
      appBar: AppPageBar(title: Text(title)),
      body: ListView(
        padding: AppPageInsets.aboveBar(context, AppPageInsets.form),
        children: [
          _ServiceCard(
            serviceKey: widget.serviceKey,
            name: service?.name ?? widget.serviceName,
            customName: _custom ? _name : null,
            subtitle: _toPaid
                ? 'Deneme ${DateText.dayMonth(widget.toPaid!.trialEndsOn!)} günü bitti'
                : _editing
                ? 'Abonelik · ${recurringRhythm(widget.editing!)}'
                : service?.group.label ?? 'Listede olmayan hizmet',
            onChange: _creating ? () => _changeService(context) : null,
          ),
          if ((_creating || _editing) && _custom) ...[
            gap(),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Hizmetin adı'),
            ),
          ],
          if (_creating) ...[
            gap(AppSpacing.compact),
            AppCard(
              padding: EdgeInsets.zero,
              child: MergeSemantics(
                child: InkWell(
                  onTap: () => _setTrial(!_trial),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpacing.medium,
                      right: AppSpacing.small,
                      top: AppSpacing.xSmall,
                      bottom: AppSpacing.xSmall,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.hourglass_bottom,
                          size: 20,
                          color: surfaces.inkMuted,
                        ),
                        const SizedBox(width: AppSpacing.medium),
                        Expanded(
                          child: Text(
                            'Ücretsiz deneme sürümündeyim',
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        Switch(value: _trial, onChanged: _setTrial),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (_creating && _trial) ...[
            gap(AppSpacing.compact),
            RecurringRowsCard(
              indent: RecurringManageRow.dividerIndent,
              children: [
                RecurringManageRow(
                  icon: Icons.hourglass_bottom,
                  label: 'Deneme bitişi',
                  value: DateText.dayMonthYear(AppDateField.format(_trialEnd)),
                  onTap: _pickTrialEnd,
                ),
                RecurringManageRow(
                  icon: Icons.notifications_none,
                  label: 'Hatırlatma',
                  value: _reminderLabel(_reminderDays),
                  onTap: _pickReminder,
                ),
              ],
            ),
            label('Deneme bitince'),
            RecurringRowsCard(
              indent: AppSpacing.medium + 22 + AppSpacing.medium,
              children: [
                _IntentRow(
                  selected: _keep,
                  title: 'Devam edeceğim',
                  subtitle: 'Ücret deneme bitince planlanır',
                  onTap: () => setState(() => _keep = true),
                ),
                _IntentRow(
                  selected: !_keep,
                  title: 'İptal edeceğim',
                  subtitle: 'Bitişten önce hatırlatılır, ücret planlanmaz',
                  onTap: () => setState(() => _keep = false),
                ),
              ],
            ),
          ],
          if (_asksPayment) ...[
            gap(),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: const [TurkishAmountInputFormatter()],
              decoration: InputDecoration(
                labelText: _feeLabel,
                suffixText: 'TRY',
              ),
            ),
            gap(),
            _sourceField(context),
            // Kapsam hesap formundaki gibi açılır seçim alanıdır (kullanıcı,
            // 25 Kasım 2026); alt yazı yok, seçeneğin adı yeterli.
            if (showScope) ...[
              gap(),
              AppPickField<TransactionScope>(
                label: 'Kapsam',
                value: _effectiveScope,
                onChanged: (value) => setState(() => _scope = value),
                options: const [
                  AppPickOption(
                    value: TransactionScope.business,
                    label: 'İşletme',
                    icon: Icons.storefront_outlined,
                  ),
                  AppPickOption(
                    value: TransactionScope.personal,
                    label: 'Şahsi',
                    icon: Icons.person_outline,
                  ),
                ],
              ),
            ],
          ],
          // Tekrar ayarları ve kapsam tek liste grubunda: her satır kendi
          // seçicisini açar (ayrı başlık ve yüzen çipler yok).
          if ((_creating && !_trial) || _toPaid || _rhythm != null) ...[
            gap(AppSpacing.compact),
            RecurringRowsCard(
              indent: RecurringManageRow.dividerIndent,
              children: [
                if ((_creating && !_trial) || _toPaid || _rhythm != null) ...[
                  RecurringManageRow(
                    icon: Icons.event_repeat,
                    label: 'Yenilenme',
                    value: _renewalLabel(_frequency),
                    onTap: _pickFrequency,
                  ),
                  RecurringManageRow(
                    icon: Icons.event_outlined,
                    label: _toPaid ? 'İlk ödeme' : 'Sıradaki ödeme',
                    value: DateText.dayMonthYear(
                      AppDateField.format(_firstPayment),
                    ),
                    onTap: _pickFirstPayment,
                  ),
                ],
              ],
            ),
          ],
          if (_rhythmChanged)
            if (_rhythm!.notice(_editDue!) case final notice?)
              AppInlineNotice(
                message: notice,
                icon: Icons.event_busy_outlined,
                margin: const EdgeInsets.only(top: AppSpacing.small),
              ),
          if (_editing &&
              !_rhythmChanged &&
              // Tek açık vade varsa alan çizilmez; o vade kullanılır.
              widget.effectiveDates.length > 1) ...[
            gap(AppSpacing.compact),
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
          gap(AppSpacing.large),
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
                : Text(
                    _editing
                        ? 'Değişiklikleri kaydet'
                        : _toPaid
                        ? 'Ücretliye geçir'
                        : 'Aboneliği kaydet',
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sourceField(BuildContext context) {
    final choices = AccountChoices.of(context);
    return AppAccountField(
      label: 'Ödeme kaynağı',
      value: _source,
      options: [
        for (final card in widget.snapshot.creditCards)
          choices
              .card(card.id, card.name, scope: card.defaultScope)
              .withId('card:${card.id}'),
        for (final account in widget.snapshot.accounts)
          choices
              .account(
                account.id,
                account.name,
                type: account.type,
                scope: account.defaultScope,
              )
              .withId('account:${account.id}'),
      ],
      cardsFirst: true,
      onChanged: (value) => setState(() => _source = value),
    );
  }

  TransactionScope get _effectiveScope =>
      _scope ?? _sourceScope ?? TransactionScope.personal;

  /// Kapsamın ön değeri ödeme kaynağının etiketidir.
  TransactionScope? get _sourceScope {
    final source = _source;
    if (source == null) return null;
    final isCard = source.startsWith('card:');
    final id = source.substring(isCard ? 5 : 8);
    final list = isCard
        ? widget.snapshot.creditCards
        : widget.snapshot.accounts;
    return list.where((item) => item.id == id).firstOrNull?.defaultScope;
  }

  void _setTrial(bool value) => setState(() {
    _trial = value;
    if (value) _firstPayment = _trialEnd;
  });

  static String _reminderLabel(int days) => switch (days) {
    0 => 'Aynı gün',
    1 => '1 gün önce',
    _ => '$days gün önce',
  };

  static String _renewalLabel(String frequency) => switch (frequency) {
    'yearly' => 'Her yıl',
    'quarterly' => 'Üç ayda bir',
    'weekly' => 'Her hafta',
    _ => 'Her ay',
  };

  void _changeService(BuildContext context) =>
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ServiceCatalogPage(
            controller: widget.controller,
            snapshot: widget.snapshot,
          ),
        ),
      );

  Future<void> _pickTrialEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _trialEnd,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 366)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _trialEnd = picked;
      _firstPayment = picked;
      // Hatırlatma günü geçmişe düştüyse olabilecek en erken güne çekilir.
      final valid = _reminderChoices.where(_reminderAhead);
      if (!valid.contains(_reminderDays)) {
        _reminderDays = valid.isEmpty ? 0 : valid.reduce(math.max);
      }
    });
  }

  static const _reminderChoices = [0, 1, 3];

  DateTime _reminderDate(int days) => DateUtils.addDaysToDate(_trialEnd, -days);

  /// Hatırlatma günü bugünden önce değil mi.
  bool _reminderAhead(int days) => !_reminderDate(days).isBefore(_today);

  Future<void> _pickReminder() async {
    final picked = await showRecurringChoiceSheet<int>(
      context,
      title: 'Hatırlatma',
      subtitle: 'Deneme bitmeden ne zaman hatırlatılsın?',
      selected: _reminderDays,
      // Alt yazı hatırlatmanın günüdür (26 Kasım 2026); günü geçmişe düşen
      // seçenek listelenmez.
      options: [
        for (final days in _reminderChoices)
          if (_reminderAhead(days))
            AppPickOption(
              value: days,
              label: _reminderLabel(days),
              icon: Icons.notifications_none,
              subtitle: DateText.dayMonthWeekday(
                AppDateField.format(_reminderDate(days)),
              ),
            ),
      ],
    );
    if (picked != null) setState(() => _reminderDays = picked);
  }

  Future<void> _pickFrequency() async {
    final picked = await showRecurringChoiceSheet<String>(
      context,
      title: 'Yenilenme',
      subtitle: 'Abonelik ne sıklıkla yenileniyor?',
      selected: _frequency,
      options: const [
        AppPickOption(
          value: 'monthly',
          label: 'Her ay',
          icon: Icons.calendar_month_outlined,
          subtitle: 'Aylık ücret',
        ),
        AppPickOption(
          value: 'yearly',
          label: 'Her yıl',
          icon: Icons.event_outlined,
          subtitle: 'Yıllık ücret',
        ),
        AppPickOption(
          value: 'quarterly',
          label: 'Üç ayda bir',
          icon: Icons.date_range_outlined,
          subtitle: 'Üç aylık ücret',
        ),
        AppPickOption(
          value: 'weekly',
          label: 'Her hafta',
          icon: Icons.view_week_outlined,
          subtitle: 'Haftalık ücret',
        ),
      ],
    );
    if (picked != null) {
      setState(() {
        _frequency = picked;
        _rhythmTouched = true;
      });
    }
  }

  Future<void> _pickFirstPayment() async {
    // Düzenlemede yeni ritim son ödemeden sonra ve bugünden başlar.
    final earliest =
        _rhythm?.earliest ?? _today.subtract(const Duration(days: 365));
    final picked = await showDatePicker(
      context: context,
      initialDate: _firstPayment.isBefore(earliest) ? earliest : _firstPayment,
      firstDate: earliest,
      lastDate: _today.add(const Duration(days: 366)),
    );
    if (picked != null && mounted) {
      setState(() {
        _firstPayment = picked;
        _rhythmTouched = true;
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    final amount = MoneyMath.fromInput(_amount.text);
    final source = _source;
    if (_asksPayment && (amount == null || source == null)) {
      setState(() => _error = 'Ücreti ve ödeme kaynağını seçin.');
      return;
    }
    final name = (_custom ? _name.text : widget.serviceName).trim();
    if (!_toPaid && _custom && name.isEmpty) {
      setState(() => _error = 'Hizmetin adını yazın.');
      return;
    }
    final showScope = context.read<ScopeController?>()?.isVisible ?? false;
    final isCard = source?.startsWith('card:') ?? false;
    final sourceId = source?.substring(isCard ? 5 : 8);
    final scope = _scope ?? _sourceScope ?? TransactionScope.personal;
    final sourceFields = <String, Object?>{
      'sourceType': source == null
          ? null
          : (isCard ? 'credit-card' : 'account'),
      'accountId': isCard ? null : sourceId,
      'creditCardId': isCard ? sourceId : null,
    };
    setState(() => _busy = true);
    try {
      final bool done;
      final plan = _plan;
      if (plan != null) {
        final first = _toPaid ? _firstPayment : null;
        final moneyChanged =
            amount != plan.amount ||
            sourceId != (plan.creditCardId ?? plan.accountId) ||
            scope.apiValue != plan.scope;
        done = await widget.controller.updateRecurring(plan.id, {
          ...sourceFields,
          'categoryId': plan.categoryId,
          'scope': showScope ? scope.apiValue : plan.scope,
          'amount': amount,
          if (_rhythmChanged)
            ...RecurringRhythmEdit.fields(
              _frequency,
              _editDue!,
              endDate: _rhythm!.keptEnd(_editDue!),
            )
          else ...{
            'frequency': _toPaid ? _frequency : plan.frequency,
            'startDate': first == null
                ? plan.startDate
                : AppDateField.format(first),
            'endDate': plan.endDate,
            'monthEndBehavior': plan.monthEndBehavior,
            'dayOfMonth': first == null
                ? plan.dayOfMonth
                : (_frequency == 'weekly' ? null : first.day),
            'months': plan.months,
          },
          'description': _editing && _custom ? name : plan.description,
          if (_editing && moneyChanged && !_rhythmChanged)
            'effectiveFrom':
                _effectiveFrom ?? widget.effectiveDates.firstOrNull,
          if (_toPaid) 'resolveTrial': true,
        });
      } else {
        final start = _trial ? _trialEnd : _firstPayment;
        done = await widget.controller.createRecurring({
          ...sourceFields,
          // Kategori boş: sunucu aboneliğin kategorisini rolüyle bulur.
          'categoryId': '00000000-0000-0000-0000-000000000000',
          if (showScope) 'scope': scope.apiValue,
          'amount': _asksPayment ? amount : null,
          'currency': 'TRY',
          'kind': 'expense',
          'frequency': _frequency,
          'startDate': AppDateField.format(start),
          'endDate': null,
          'monthEndBehavior': 'clamp-to-last-day',
          if (_frequency != 'weekly') 'dayOfMonth': start.day,
          'description': name,
          'serviceKey': widget.serviceKey,
          if (_trial) ...{
            'trialEndsOn': AppDateField.format(_trialEnd),
            'trialIntent': _keep ? 'continue' : 'cancel',
            'trialReminderDays': _reminderDays,
          },
        });
      }
      if (done && mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// Formun başındaki hizmet kartı: logo, ad, grup; yeni kayıtta `Değiştir`.
class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.serviceKey,
    required this.name,
    required this.subtitle,
    this.customName,
    this.onChange,
  });

  final String serviceKey;
  final String name;
  final String subtitle;

  /// Listede olmayan hizmette formdaki ad alanı: başlık ve baş harf yazıldıkça
  /// değişir.
  final TextEditingController? customName;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final field = customName;
    if (field == null) return _card(context, name);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: field,
      builder: (context, value, _) {
        final typed = value.text.trim();
        return _card(context, typed.isEmpty ? 'Yeni hizmet' : typed);
      },
    );
  }

  Widget _card(BuildContext context, String name) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.compact,
        AppSpacing.small,
        AppSpacing.compact,
      ),
      child: Row(
        children: [
          ServiceMark(serviceKey: serviceKey, name: name),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.titleSmall),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (onChange != null)
            AppTextAction(label: 'Değiştir', onPressed: onChange),
        ],
      ),
    );
  }
}

/// Denemenin niyeti: alt alta iki seçenek (bir sayfada iki seçim rayı
/// olmasın diye; kullanıcı, 24 Kasım 2026).
class _IntentRow extends StatelessWidget {
  const _IntentRow({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.compact,
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 22,
                color: selected ? surfaces.ink : surfaces.inkMuted,
              ),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxSmall),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
