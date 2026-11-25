import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dashed_add_box.dart';
import '../../../core/widgets/app_first_use_view.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../data/planning_models.dart';
import '../data/planning_repository.dart';
import 'planning_controller.dart';
import 'planning_page.dart';
import 'recurring_parts.dart';
import 'recurring_plan_detail_page.dart';
import 'subscription_form_page.dart';
import '../subscriptions/service_catalog.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_summary_card.dart';

/// Tekrarlayanlar (Codex 09, 10, 11. panolar; 19–20 Kasım 2026 kararları).
///
/// Planların kendi sayfası: arama, plan başına tek satır (ad ve tutar;
/// altında yön ve sıklık; sağda en eski gecikme ya da sıradaki vade) ve en
/// altta duraklatılan ve biten planlara giriş. Plan tanımı para üretmez;
/// satır yalnız planı anlatır.
class RecurringPlansPage extends StatefulWidget {
  const RecurringPlansPage({
    required this.repository,
    this.financialDataChanges,
    super.key,
  });

  final PlanningRepositoryContract repository;
  final FinancialDataChanges? financialDataChanges;

  @override
  State<RecurringPlansPage> createState() => _RecurringPlansPageState();
}

class _RecurringPlansPageState extends State<RecurringPlansPage> {
  late final PlanningController _controller = PlanningController(
    widget.repository,
    financialDataChanges: widget.financialDataChanges,
  );

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final snapshot = _controller.snapshot;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Tekrarlayanlar',
                onBack: () => Navigator.maybePop(context),
                actions: [
                  if (snapshot != null &&
                      snapshot.recurringTransactions.isNotEmpty)
                    IconButton(
                      tooltip: 'Ekle',
                      onPressed: _controller.isSubmitting
                          ? null
                          : () => chooseRecurringAdd(
                              context,
                              snapshot: snapshot,
                              controller: _controller,
                            ),
                      icon: const Icon(Icons.add),
                    ),
                ],
              ),
              if (_controller.isLoading && snapshot != null)
                const LinearProgressIndicator(),
              Expanded(child: _body(snapshot)),
            ],
          );
        },
      ),
    ),
  );

  Widget _body(PlanningSnapshot? snapshot) {
    if (_controller.unauthorized) return const AppUnauthorizedView();
    if (snapshot == null) {
      return _controller.errorMessage != null
          ? AppErrorView(
              message: _controller.errorMessage!,
              onRetry: _controller.load,
            )
          : const AppLoadingView(message: 'Planlar yükleniyor');
    }
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.contentMaxWidth,
          ),
          child: RecurringPlanList(
            snapshot: snapshot,
            controller: _controller,
            showAddButton: false,
            showSummary: true,
          ),
        ),
      ),
    );
  }
}

/// Planların listesi; Tekrarlayanlar sayfası ve Planlama'nın sekmesi ortak.
class RecurringPlanList extends StatefulWidget {
  const RecurringPlanList({
    required this.snapshot,
    required this.controller,
    super.key,
    this.showAddButton = true,
    this.subscriptionsOnly = false,
    this.showSummary = false,
  });

  final PlanningSnapshot snapshot;
  final PlanningController controller;

  /// Kendi sayfasında ekleme başlıktaki `+`; sekmede listenin üstünde düğme.
  final bool showAddButton;

  /// Abonelikler sayfası: yalnız abonelikler, kendi özeti ve araması.
  final bool subscriptionsOnly;

  /// Listenin üstünde bu ayın özeti ve aramanın yanında `Abonelikler ›`.
  final bool showSummary;

  @override
  State<RecurringPlanList> createState() => _RecurringPlanListState();
}

class _RecurringPlanListState extends State<RecurringPlanList> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  PlanningSnapshot get _snapshot => widget.snapshot;
  DateTime get _today => widget.controller.asOfDate;

  @override
  Widget build(BuildContext context) {
    final plans = widget.subscriptionsOnly
        ? _snapshot.recurringTransactions
              .where((plan) => plan.isSubscription)
              .toList()
        : _snapshot.recurringTransactions;
    final busy = widget.controller.isSubmitting;
    if (plans.isEmpty) {
      // İlk kullanım: uygulamanın ortak boş ekranı; arama çizilmez.
      return ListView(
        padding: AppPageInsets.underTabs,
        children: [
          if (widget.subscriptionsOnly)
            AppFirstUseView(
              title: 'Henüz abonelik yok',
              message:
                  'Netflix, Spotify, ChatGPT gibi aboneliklerinizi ekleyin.',
              icon: Icons.subscriptions_outlined,
              actionLabel: 'Abonelik ekle',
              onAction: busy ? null : _addSubscription,
            )
          else
            AppFirstUseView(
              title: 'Henüz tekrarlayan plan yok',
              message: 'Kira, fatura, maaş ve aboneliklerinizi ekleyin.',
              icon: Icons.event_repeat,
              actionLabel: 'Tekrarlayan plan ekle',
              onAction: busy ? null : () => _add(),
              secondaryLabel: 'Abonelik ekle',
              onSecondary: busy ? null : _addSubscription,
            ),
        ],
      );
    }
    final rows = [
      for (final plan in plans)
        RecurringPlanRowData.of(plan, _snapshot, _today),
    ];
    final running = rows.where((row) => row.isRunning).toList()..sort(_order);
    final stopped = rows.where((row) => !row.isRunning).toList()
      ..sort((a, b) => _key(a.title).compareTo(_key(b.title)));
    final query = _key(_query.trim());
    final matches =
        query.isEmpty
              ? running
              : rows.where((row) => _key(row.title).contains(query)).toList()
          ..sort(_order);

    final summary = _snapshot.recurringSummary;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppPageInsets.aboveBar(context, AppPageInsets.fullBleedList),
      children: [
        if (widget.showSummary && summary != null && query.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppPageInsets.edge,
              AppSpacing.small,
              AppPageInsets.edge,
              0,
            ),
            child: widget.subscriptionsOnly
                ? _SubscriptionSummary(summary: summary)
                : _MonthSummary(summary: summary),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppPageInsets.edge,
            AppSpacing.compact,
            AppPageInsets.edge,
            AppSpacing.compact,
          ),
          child: Row(
            children: [
              Expanded(
                child: _SearchField(
                  hint: widget.subscriptionsOnly ? 'Abonelik ara' : 'Plan ara',
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  onClear: () => setState(() {
                    _search.clear();
                    _query = '';
                  }),
                ),
              ),
              if (widget.showSummary && !widget.subscriptionsOnly) ...[
                const SizedBox(width: AppSpacing.step10),
                _SubscriptionsLink(
                  plans: _snapshot.recurringTransactions,
                  onTap: _openSubscriptions,
                ),
              ],
            ],
          ),
        ),
        if (widget.showAddButton && query.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppPageInsets.edge,
              0,
              AppPageInsets.edge,
              AppSpacing.compact,
            ),
            child: FilledButton.icon(
              onPressed: widget.controller.isSubmitting ? null : () => _add(),
              icon: const Icon(Icons.add),
              label: const Text('Tekrarlayan plan ekle'),
            ),
          ),
        if (matches.isEmpty && query.isNotEmpty)
          // Sonuçsuz arama: aramanın altında Hizmet seç'teki ekleme alanı;
          // yazılan ad forma taşınır ve düzenlenebilir (26 Kasım 2026).
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppPageInsets.edge,
              AppSpacing.xSmall,
              AppPageInsets.edge,
              0,
            ),
            child: AppDashedAddBox(
              label: widget.subscriptionsOnly
                  ? '“${_query.trim()}” adıyla abonelik ekle'
                  : '“${_query.trim()}” adıyla plan ekle',
              detail: widget.subscriptionsOnly
                  ? '“${_query.trim()}” adında abonelik yok'
                  : '“${_query.trim()}” adında plan yok',
              onTap: widget.controller.isSubmitting
                  ? null
                  : () => _add(name: _query.trim()),
            ),
          )
        else if (matches.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppPageInsets.edge),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (index, row) in matches.indexed) ...[
                    if (index > 0)
                      const Divider(
                        height: 1,
                        indent: AppIconCapsule.rowInset - AppSpacing.small,
                        endIndent: AppSpacing.medium,
                      ),
                    RecurringPlanRow(
                      row: row,
                      subtitle: widget.subscriptionsOnly
                          ? row.rhythmLine(
                              subscriptions: true,
                              sourceName: _sourceName(row.plan),
                            )
                          : null,
                      onTap: () => _open(row),
                    ),
                  ],
                ],
              ),
            ),
          ),
        if (query.isEmpty && stopped.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppPageInsets.edge,
              AppSpacing.compact,
              AppPageInsets.edge,
              0,
            ),
            child: _StoppedLink(
              label: widget.subscriptionsOnly
                  ? 'İptal edilenler'
                  : 'Duraklatılan ve bitenler',
              icon: widget.subscriptionsOnly
                  ? Icons.event_busy_outlined
                  : Icons.pause_circle_outline,
              count: stopped.length,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _StoppedPlansPage(
                    controller: widget.controller,
                    onOpen: _open,
                    subscriptionsOnly: widget.subscriptionsOnly,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _add({String? name}) => widget.subscriptionsOnly
      ? _addSubscription(name: name)
      : showRecurringPlanForm(
          context,
          snapshot: _snapshot,
          controller: widget.controller,
          initialName: name,
        );

  Future<void> _addSubscription({String? name}) => openSubscriptionForm(
    context,
    controller: widget.controller,
    snapshot: _snapshot,
    name: name,
  );

  Future<void> _openSubscriptions() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SubscriptionsPage(controller: widget.controller),
    ),
  );

  /// Satır planın tam sayfa ayrıntısını açar (07. pano); sayfa aynı
  /// denetleyiciyi kullanır, dönüşte liste günceldir.
  Future<void> _open(RecurringPlanRowData row) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RecurringPlanDetailPage(
        planId: row.plan.id,
        controller: widget.controller,
      ),
    ),
  );

  String? _sourceName(RecurringTransactionItem plan) =>
      [..._snapshot.accounts, ..._snapshot.creditCards]
          .where((item) => item.id == (plan.accountId ?? plan.creditCardId))
          .firstOrNull
          ?.name;

  /// Önce gecikenler (en eskisi önce), sonra sıradaki vade; eşitlikte ad.
  static int _order(RecurringPlanRowData a, RecurringPlanRowData b) {
    final byDate = (a.date ?? '9999').compareTo(b.date ?? '9999');
    return byDate != 0 ? byDate : _key(a.title).compareTo(_key(b.title));
  }

  /// Aramada harf büyüklüğü ve Türkçe i/ı farkı ad farkı değildir.
  static String _key(String value) =>
      value.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
}

/// Satırın verisi: planın adı, gösterilecek vade ve tutarı.
class RecurringPlanRowData {
  const RecurringPlanRowData({
    required this.plan,
    required this.title,
    required this.categoryName,
    required this.date,
    required this.amount,
    required this.isOverdue,
    required this.isToday,
    required this.isRunning,
  });

  /// En eski açık vade (üretilmiş bekleyen kalem ya da henüz üretilmemiş
  /// sıradaki tarih). Gecikme vadeden okunur; oluşturma gününden ya da son
  /// ödemeden tahmin edilmez (19 Kasım kararı).
  factory RecurringPlanRowData.of(
    RecurringTransactionItem plan,
    PlanningSnapshot snapshot,
    DateTime today,
  ) {
    RecurringOccurrenceItem? earliest;
    for (final occurrence in snapshot.occurrences) {
      if (occurrence.recurringTransactionId != plan.id ||
          !occurrence.canRealize) {
        continue;
      }
      if (earliest == null ||
          occurrence.scheduledDate.compareTo(earliest.scheduledDate) < 0) {
        earliest = occurrence;
      }
    }
    final projected = plan.isPaused ? null : plan.nextOccurrenceDate;
    final usesOccurrence =
        earliest != null &&
        (projected == null || earliest.scheduledDate.compareTo(projected) <= 0);
    final date = usesOccurrence ? earliest.scheduledDate : projected;
    final due = date == null ? null : DateTime.tryParse(date);
    final category = snapshot.categories
        .where((item) => item.id == plan.categoryId)
        .firstOrNull
        ?.name;
    final running = plan.isActive || (plan.isCompleted && earliest != null);
    return RecurringPlanRowData(
      plan: plan,
      title: plan.description ?? category ?? _kindTitle(plan.kind),
      categoryName: category,
      date: running ? date : null,
      // Daha eski bekleyen kalemin tutarı plan tarifesinden farklı olabilir;
      // satır gösterdiği vadenin tutarını yazar (19 Kasım kararı).
      amount: usesOccurrence ? earliest.amount : plan.amount,
      isOverdue: running && due != null && due.isBefore(today),
      isToday: running && due != null && DateUtils.isSameDay(due, today),
      isRunning: running,
    );
  }

  final RecurringTransactionItem plan;
  final String title;
  final String? categoryName;
  final String? date;

  /// Boşsa (iptal edilecek deneme) satırda tutar yerine `Deneme` yazar.
  final String? amount;
  final bool isOverdue;
  final bool isToday;
  final bool isRunning;

  bool get isIncome => plan.kind == 'income';

  /// `Aylık gider`, `Haftalık gelir`, `Aylık abonelik`; Abonelikler'de
  /// sıklık ve kaynak (`Aylık · Ortak kart`).
  String rhythmLine({required bool subscriptions, String? sourceName}) {
    if (subscriptions) {
      return [_frequency(plan.frequency), ?sourceName].join(' · ');
    }
    final kind = plan.isSubscription
        ? 'abonelik'
        : isIncome
        ? 'gelir'
        : 'gider';
    return '${_frequency(plan.frequency)} $kind';
  }

  String get rhythm => rhythmLine(subscriptions: false);

  static String _kindTitle(String kind) =>
      kind == 'income' ? 'Düzenli gelir' : 'Düzenli gider';

  static String _frequency(String frequency) => switch (frequency) {
    'daily' => 'Günlük',
    'weekly' => 'Haftalık',
    'monthly' => 'Aylık',
    'quarterly' => 'Üç ayda bir',
    'yearly' => 'Yıllık',
    'selected-months' => 'Seçilen aylarda',
    _ => frequency,
  };
}

/// Plan başına tek satır (11. pano): sol üst ad, sağ üst tutar; sol alt yön
/// ve sıklık, sağ alt vade (`Vade 13 Şub`, `Bugün`, kırmızı `5 Şub gecikti`).
class RecurringPlanRow extends StatelessWidget {
  const RecurringPlanRow({
    required this.row,
    required this.onTap,
    super.key,
    this.subtitle,
  });

  final RecurringPlanRowData row;
  final VoidCallback onTap;

  /// Sol alt satır; verilmezse yön ve sıklık (`Aylık gider`).
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final plan = row.plan;
    final trialEnd = plan.trialEndsOn;
    final status = !row.isRunning
        ? (plan.isPaused
              ? 'Duraklatıldı'
              : plan.isSubscription
              ? 'İptal edildi'
              : 'Tamamlandı')
        : plan.isTrial && trialEnd != null
        ? 'Bitiş ${DateText.dayShortMonth(trialEnd)}'
        : row.date == null
        ? 'Tamamlandı'
        : row.isOverdue
        ? '${DateText.dayShortMonth(row.date!)} gecikti'
        : row.isToday
        ? 'Bugün'
        : 'Vade ${DateText.dayShortMonth(row.date!)}';
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    return Semantics(
      button: true,
      label: [
        row.title,
        if (plan.isTrial)
          'Ücretsiz deneme'
        else if (row.amount != null)
          MoneyText.format(row.amount!, plan.currency),
        subtitle ?? row.rhythm,
        status,
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.compact,
            AppSpacing.medium,
            AppSpacing.compact,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Abonelikte hizmetin logosu; planda kategori simgesi. Gider
              // simgesi gri kalır: gecikmeyi kırmızı tarih söyler.
              RecurringMark(
                plan: plan,
                categoryName: row.categoryName,
                size: AppSizes.menuButton,
                dimmed: !row.isRunning,
              ),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            row.title,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.small),
                        if (plan.isTrial)
                          const RecurringTrialTag()
                        else if (row.amount != null)
                          AppMoneyText(
                            amount: row.amount!,
                            currency: plan.currency,
                            effect: row.isIncome ? AppMoneyEffect.income : null,
                            size: AppMoneySize.row,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppGaps.rowText),
                    Row(
                      children: [
                        Expanded(
                          child: Text(subtitle ?? row.rhythm, style: small),
                        ),
                        const SizedBox(width: AppSpacing.small),
                        Text(
                          status,
                          style: row.isOverdue
                              ? small?.copyWith(color: colors.expense)
                              : small,
                        ),
                      ],
                    ),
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

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.hint = 'Plan ara',
  });

  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: surfaces.cardMuted,
        hintText: hint,
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          color: surfaces.inkFaint,
        ),
        prefixIcon: Icon(Icons.search, size: 20, color: surfaces.inkMuted),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Aramayı temizle',
                onPressed: onClear,
                icon: const Icon(Icons.close, size: 20),
              ),
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.compact,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }
}

class _StoppedLink extends StatelessWidget {
  const _StoppedLink({
    required this.count,
    required this.onTap,
    this.label = 'Duraklatılan ve bitenler',
    this.icon = Icons.pause_circle_outline,
  });

  final int count;
  final VoidCallback onTap;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.button + 8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
            child: Row(
              children: [
                Icon(icon, size: 20, color: surfaces.inkMuted),
                const SizedBox(width: AppSpacing.medium),
                Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
                Text(
                  '$count',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: surfaces.inkMuted,
                  ),
                ),
                const SizedBox(width: AppSpacing.xSmall),
                Icon(Icons.chevron_right, color: surfaces.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Duraklatılan ve biten planlar; gelecek vade varmış gibi tarih yazılmaz.
class _StoppedPlansPage extends StatelessWidget {
  const _StoppedPlansPage({
    required this.controller,
    required this.onOpen,
    this.subscriptionsOnly = false,
  });

  final PlanningController controller;
  final Future<void> Function(RecurringPlanRowData row) onOpen;
  final bool subscriptionsOnly;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final snapshot = controller.snapshot;
          final rows = snapshot == null
              ? const <RecurringPlanRowData>[]
              : [
                  for (final plan in snapshot.recurringTransactions)
                    if (!subscriptionsOnly || plan.isSubscription)
                      RecurringPlanRowData.of(
                        plan,
                        snapshot,
                        controller.asOfDate,
                      ),
                ].where((row) => !row.isRunning).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: subscriptionsOnly
                    ? 'İptal edilenler'
                    : 'Duraklatılan ve bitenler',
                onBack: () => Navigator.maybePop(context),
              ),
              Expanded(
                child: rows.isEmpty
                    ? AppNoResultsView(
                        reason: AppNoResultsReason.filter,
                        title: subscriptionsOnly
                            ? 'İptal edilen abonelik yok'
                            : 'Duraklatılan ya da biten plan yok',
                      )
                    : ListView(
                        padding: AppPageInsets.fullBleedList,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppPageInsets.edge,
                            ),
                            child: AppCard(
                              padding: EdgeInsets.zero,
                              child: Column(
                                children: [
                                  for (final (index, row) in rows.indexed) ...[
                                    if (index > 0)
                                      const Divider(
                                        height: 1,
                                        indent:
                                            AppIconCapsule.rowInset -
                                            AppSpacing.small,
                                        endIndent: AppSpacing.medium,
                                      ),
                                    RecurringPlanRow(
                                      row: row,
                                      onTap: () => onOpen(row),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// `+`: önce ne ekleneceği sorulur (24 Kasım 2026 panosu `tur-3/04a`).
Future<void> chooseRecurringAdd(
  BuildContext context, {
  required PlanningSnapshot snapshot,
  required PlanningController controller,
}) async {
  final choice = await AppAdaptiveSheet.show<String>(
    context: context,
    builder: (context) => const _AddChoiceSheet(),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'subscription') {
    await openSubscriptionForm(
      context,
      controller: controller,
      snapshot: snapshot,
    );
  } else {
    await showRecurringPlanForm(
      context,
      snapshot: snapshot,
      controller: controller,
    );
  }
}

class _AddChoiceSheet extends StatelessWidget {
  const _AddChoiceSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    Widget option(Widget mark, String title, String subtitle, String value) =>
        AppCard(
          padding: EdgeInsets.zero,
          child: InkWell(
            onTap: () => Navigator.of(context).pop(value),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.step14,
              ),
              child: Row(
                children: [
                  mark,
                  const SizedBox(width: AppSpacing.step14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.xxSmall),
                        Text(subtitle, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: surfaces.inkMuted),
                ],
              ),
            ),
          ),
        );
    return SafeArea(
      child: Padding(
        padding: AppSheetInsets.body.add(
          const EdgeInsets.only(
            top: AppSpacing.medium,
            bottom: AppSpacing.medium,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Ne eklemek istiyorsunuz?', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.medium),
            option(
              const AppIconCapsule(icon: Icons.event_repeat),
              'Tekrarlayan plan',
              'Kira, fatura, maaş, sigorta',
              'plan',
            ),
            const SizedBox(height: AppSpacing.small),
            option(
              const _LogoStack(keys: ['netflix', 'spotify']),
              'Abonelik',
              'Netflix, Spotify, ChatGPT ve diğerleri',
              'subscription',
            ),
          ],
        ),
      ),
    );
  }
}

/// Üst üste binmiş küçük logolar (`Abonelikler ›` ve ekleme seçimi).
class _LogoStack extends StatelessWidget {
  const _LogoStack({required this.keys, this.size = 26});

  final List<String> keys;
  final double size;

  @override
  Widget build(BuildContext context) {
    final card = AppSurfaces.of(context).card;
    return SizedBox(
      width: size + (keys.length - 1) * size * 0.6,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < keys.length; i++)
            Positioned(
              left: i * size * 0.6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: card, width: 2),
                  borderRadius: BorderRadius.circular(
                    size * AppRadius.logoRatio + 2,
                  ),
                ),
                child: ServiceMark(serviceKey: keys[i], size: size - 4),
              ),
            ),
        ],
      ),
    );
  }
}

/// Aramanın yanındaki `Abonelikler ›` düğmesi: kullanıcının aboneliklerinin
/// logoları (yoksa katalogdan üç tanesi).
class _SubscriptionsLink extends StatelessWidget {
  const _SubscriptionsLink({required this.plans, required this.onTap});

  final List<RecurringTransactionItem> plans;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final own = <String>{
      for (final plan in plans)
        if (plan.isSubscription &&
            plan.isActive &&
            serviceOf(plan.serviceKey) != null)
          plan.serviceKey!,
    }.take(3).toList();
    final keys = own.isEmpty ? const ['netflix', 'spotify', 'chatgpt'] : own;
    return Semantics(
      button: true,
      label: 'Abonelikler',
      excludeSemantics: true,
      child: Material(
        color: surfaces.card,
        shape: StadiumBorder(side: BorderSide(color: surfaces.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.button),
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.compact,
                right: AppSpacing.small,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LogoStack(keys: keys, size: 24),
                  const SizedBox(width: AppSpacing.small),
                  Text(
                    'Abonelikler',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tekrarlayanlar'ın özeti: bu ay hesaptan ödenecek tekrarlayanlar; karta
/// yansıyacak ve gelecek ayrı yazılır, birbirinden düşülmez (Planlananlar'ın
/// dönem özetiyle aynı okuma).
class _MonthSummary extends StatelessWidget {
  const _MonthSummary({required this.summary});

  final RecurringSummary summary;

  @override
  Widget build(BuildContext context) {
    final month = DateText.monthLocative(summary.month);
    return AppSummaryCard(
      label: '$month ödenecek',
      amount: summary.paymentTotal,
      subtitle: summary.unknownAmountCount > 0
          ? 'Tutarı belli olmayan: ${summary.unknownAmountCount} ödeme'
          : null,
      footer: summary.cardPostingCount == 0 && summary.incomingCount == 0
          ? null
          : _SummaryCells(
              cells: [
                if (summary.cardPostingCount > 0)
                  (
                    'Karta yansıyacak',
                    MoneyText.format(summary.cardPostingTotal, 'TRY'),
                  ),
                if (summary.incomingCount > 0)
                  (
                    '$month gelecek',
                    MoneyText.format(summary.incomingTotal, 'TRY'),
                  ),
              ],
            ),
    );
  }
}

/// Abonelikler'in özeti: aboneliklere ayda giden para (yıllık ücret aya
/// bölünür, deneme sayılmaz; sunucudan).
class _SubscriptionSummary extends StatelessWidget {
  const _SubscriptionSummary({required this.summary});

  final RecurringSummary summary;

  @override
  Widget build(BuildContext context) {
    final trial = summary.nextTrialEndsOn;
    return AppSummaryCard(
      label: 'Aboneliklere aylık',
      amount: summary.subscriptionMonthlyTotal,
      footer: _SummaryCells(
        cells: [
          ('Abonelik', '${summary.subscriptionCount}'),
          if (trial != null)
            (
              'Deneme',
              '${DateTime.parse(trial).day} ${DateText.monthLocative(DateTime.parse(trial).month)} biter',
            ),
        ],
      ),
    );
  }
}

class _SummaryCells extends StatelessWidget {
  const _SummaryCells({required this.cells});

  final List<(String, String)> cells;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (label, value) in cells)
        Expanded(
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppSummaryCard.smallStyle(context)),
                const SizedBox(height: AppSpacing.xxSmall),
                Text(value, style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Abonelikler sayfası: aynı denetleyici, yalnız abonelikler; `+` hizmet
/// kataloğunu açar.
class SubscriptionsPage extends StatelessWidget {
  const SubscriptionsPage({required this.controller, super.key});

  final PlanningController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final snapshot = controller.snapshot;
          final hasAny =
              snapshot?.recurringTransactions.any((p) => p.isSubscription) ??
              false;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Abonelikler',
                onBack: () => Navigator.maybePop(context),
                actions: [
                  if (snapshot != null && hasAny)
                    IconButton(
                      tooltip: 'Abonelik ekle',
                      onPressed: controller.isSubmitting
                          ? null
                          : () => openSubscriptionForm(
                              context,
                              controller: controller,
                              snapshot: snapshot,
                            ),
                      icon: const Icon(Icons.add),
                    ),
                ],
              ),
              if (controller.isLoading && snapshot != null)
                const LinearProgressIndicator(),
              Expanded(
                child: snapshot == null
                    ? const AppLoadingView(message: 'Abonelikler yükleniyor')
                    : RefreshIndicator(
                        onRefresh: controller.load,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AppBreakpoints.contentMaxWidth,
                            ),
                            child: RecurringPlanList(
                              snapshot: snapshot,
                              controller: controller,
                              showAddButton: false,
                              subscriptionsOnly: true,
                              showSummary: true,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
