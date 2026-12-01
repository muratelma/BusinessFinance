import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/routing/app_locations.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_animated_menu.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_filter_menu.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_range_calendar.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_scope_selector.dart';
import '../../../core/widgets/app_section_empty.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../core/widgets/app_unknown_amount.dart';
import '../../cards/data/finance_repository.dart';
import '../../cards/presentation/finance_controller.dart';
import '../../accounts/presentation/account_directory.dart';
import '../../cards/presentation/finance_page.dart';
import '../../debt_book/data/debt_book_models.dart';
import '../../debt_book/data/debt_book_repository.dart';
import '../../debt_book/presentation/counterparty_page.dart';
import '../../debt_book/presentation/debt_record_page.dart';
import '../../planning/presentation/realize_day_sheet.dart';
import '../../planning/presentation/recurring_parts.dart';
import '../../planning/subscriptions/service_catalog.dart';
import '../../planning/presentation/recurring_pay_sheet.dart';
import '../../taxes/data/tax_repository.dart';
import '../../taxes/presentation/tax_controller.dart';
import '../../taxes/presentation/tax_sheets.dart';
import '../data/activity_models.dart';
import '../data/activity_repository.dart';
import '../data/planned_activity_models.dart';
import 'planned_activity_controller.dart';

/// Planlananlar (Codex 04, 06 ve 18. panolar; 19–20 Kasım 2026 kararları).
///
/// Yukarıdan aşağı: dönem kartı (tarih, kapsam ve ödenecek / beklenen giriş /
/// karta yansıyacak toplamları), seçimden önce gecikenlerin açılır satırı ve
/// gün gün kartlar. Toplamlar sunucudandır ve birbirinden düşülmez. Hiçbir
/// satır bakiyeye girmemiştir.
class PlannedActivityPageView extends StatefulWidget {
  const PlannedActivityPageView({
    required this.repository,
    super.key,
    this.changes,
    this.scopeController,
    this.asOf,
    this.openOverdue = false,
    this.financeRepository,
    this.taxRepository,
    this.debtBookRepository,
  });

  final ActivityRepositoryContract repository;

  /// Ekstre ve taksit satırı kartın kendi ödeme seçimini ve taksit planını
  /// açar; verilmezse Kartlar sayfasına gidilir.
  final FinanceRepositoryContract? financeRepository;

  /// Vergi satırı aynı vadenin `Ödedim` panelini bu ekranda açar; verilmezse
  /// Vergi takibi'ne gidilir.
  final TaxRepositoryContract? taxRepository;

  /// Borç ve alacak satırı kişinin ya da kaydın tahsilat / ödeme panelini bu
  /// ekranda açar; verilmezse kişinin ya da kaydın sayfasına gidilir.
  final DebtBookRepositoryContract? debtBookRepository;

  /// Özet'ten gelindiyse onun günü: dönem bu günden başlayan 7 gündür.
  final DateTime? asOf;

  /// Özet'in gecikme şeridinden gelindiyse gecikenler açık gelir.
  final bool openOverdue;
  final FinancialDataChanges? changes;
  final ScopeController? scopeController;

  @override
  State<PlannedActivityPageView> createState() =>
      _PlannedActivityPageViewState();
}

class _PlannedActivityPageViewState extends State<PlannedActivityPageView> {
  late final PlannedActivityController _controller;
  late bool _earlierOpen = widget.openOverdue;

  /// Hesap seçicisinin satır bilgisi; build içinde okunur ([AccountChoices]).
  late AccountChoices _choices;

  @override
  void initState() {
    super.initState();
    _controller = PlannedActivityController(
      widget.repository,
      asOf: widget.asOf,
      financialDataChanges: widget.changes,
      scopeController: widget.scopeController,
    );
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _choices = AccountChoices.of(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Planlananlar',
              onBack: () => Navigator.maybePop(context),
              actions: [
                // İşlemler'deki gibi: kapalıyken kaydırıcı, tür seçiliyken
                // dolu huni (24 Kasım 2026).
                IconButton(
                  onPressed: _openFilter,
                  tooltip: 'Filtre',
                  icon: Icon(
                    !_controller.hasFilter ? Icons.tune : Icons.filter_alt,
                  ),
                ),
              ],
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: _body(context)),
                  if (_controller.isLoading && _controller.page != null)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Dönem kartın başlığından ya da filtre panelinden seçilir.
  Future<void> _selectPeriod(PlannedPeriodChoice period) =>
      _controller.apply(period: period, type: _controller.typeFilter);

  Future<void> _openFilter() async {
    final result = await AppAdaptiveSheet.show<_PlannedFilterResult>(
      context: context,
      builder: (_) => _PlannedFilterSheet(
        period: _controller.period,
        type: _controller.typeFilter,
        sourceId: _controller.sourceId,
        sources: _choices.sources,
        today: _controller.today,
      ),
    );
    if (result == null) return;
    await _controller.apply(
      period: result.period,
      type: result.type,
      sourceId: result.sourceId,
      sourceName: result.sourceName,
      keepSource: false,
    );
  }

  /// Dönem kartındaki çarpılı etiket: seçili tür ve kaynak.
  String? get _filterLabel {
    final names = [
      if (_controller.typeFilter != PlannedTypeFilter.all)
        _controller.typeFilter.label,
      ?_controller.sourceName,
    ];
    return names.isEmpty ? null : names.join(' · ');
  }

  Future<void> _pickRange() async {
    final today = _controller.today;
    final result = await AppDateRangeDialog.show(
      context,
      start: _controller.period.start(today),
      end: _controller.period.end(today),
      maxDays: 366,
    );
    if (result == null) return;
    await _selectPeriod(PlannedPeriodChoice.range(result.$1, result.$2));
  }

  Widget _body(BuildContext context) {
    if (_controller.unauthorized) return const AppUnauthorizedView();
    final page = _controller.page;
    if (page == null) {
      if (_controller.errorMessage != null) {
        return AppErrorView(
          message: _controller.errorMessage!,
          onRetry: _controller.load,
        );
      }
      return const AppLoadingView(message: 'Planlananlar yükleniyor');
    }
    final earlier = _controller.earlierItems;
    final items = _controller.periodItems;
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.contentMaxWidth,
          ),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.small),
                child: _PeriodCard(
                  label: _controller.periodLabel,
                  period: page.period,
                  scopeVisible: _controller.isScopeVisible,
                  scope: _controller.scope,
                  onScope: _controller.selectScope,
                  typeLabel: _filterLabel,
                  onClearType: _controller.clearType,
                ),
              ),

              if (_controller.refreshFailed)
                AppInlineNotice(
                  message: 'Liste güncellenemedi.',
                  actionLabel: 'Tekrar dene',
                  onAction: _controller.load,
                ),
              if (page.skippedCount > 0)
                AppInlineNotice(
                  message:
                      '${page.skippedCount} kayıt bu sürümde gösterilemiyor. '
                      'Uygulamayı güncelleyince görünür.',
                ),
              if (earlier.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.compact),
                  child: _EarlierCard(
                    period: page.period,
                    items: earlier,
                    today: _controller.today,
                    open: _earlierOpen,
                    onToggle: () =>
                        setState(() => _earlierOpen = !_earlierOpen),
                    onAct: _act,
                  ),
                ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.compact),
                  child: _empty(earlier.isNotEmpty),
                )
              else
                ..._months(items),
            ],
          ),
        ),
      ),
    );
  }

  /// Boş durumlar (06. pano): tür seçiliyse sebep filtredir; değilse dönem.
  /// Önceki gecikenler varken dönem boşsa kartın altında kısa bilgi satırı.
  Widget _empty(bool hasEarlier) {
    if (_controller.hasFilter && !hasEarlier) {
      return AppNoResultsView(
        reason: AppNoResultsReason.filter,
        title: 'Bu filtreye uyan planlanan işlem yok',
        message: AppNoResultsView.filterSentence([
          if (_controller.typeFilter != PlannedTypeFilter.all)
            _controller.typeFilter.label,
          ?_controller.sourceName,
        ]),
        actionLabel: 'Filtreyi temizle',
        onAction: _controller.clearType,
      );
    }
    if (hasEarlier) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppPageInsets.edge),
        child: AppSectionEmpty('Bu dönemde bekleyen kayıt yok.'),
      );
    }
    return AppNoResultsView(
      reason: AppNoResultsReason.period,
      title: 'Bu dönemde bekleyen kayıt yok',
      actionLabel: 'Dönem seç',
      onAction: _pickRange,
    );
  }

  /// Dönemin kayıtları aylara ayrılır: ay başlığı ve tek kart (30 ve 90
  /// günde de düzenli kalır).
  List<Widget> _months(List<PlannedActivity> items) {
    final groups = <String, List<PlannedActivity>>{};
    for (final item in items) {
      groups.putIfAbsent(item.dueDate.substring(0, 7), () => []).add(item);
    }
    final today = _controller.today;
    return [
      for (final entry in groups.entries) ...[
        _MonthHeading(
          month: _monthName(entry.key, today),
          count: entry.value.length,
        ),
        AppCard(
          padding: EdgeInsets.zero,
          child: _Timeline(items: entry.value, today: today, onAct: _act),
        ),
      ],
    ];
  }

  static String _monthName(String yearMonth, DateTime today) {
    final year = int.parse(yearMonth.substring(0, 4));
    final month = int.parse(yearMonth.substring(5, 7));
    final name = DateText.months[month - 1];
    return year == today.year ? name : '$name $year';
  }

  /// Satırın eylemini yürütür. Satırın tamamı ve kısa eylem aynı hedefi
  /// açar; tek dokunuş mali kaydı onaylamaz.
  Future<void> _act(PlannedActivity activity) async {
    // Deneme bitişi bir ödeme değildir: satır aboneliğin ayrıntısını açar;
    // sonucu ("Abonelik devam ediyor mu?") orada sorulur.
    if (activity.isTrialEnd) {
      final planId = activity.recurringTransactionId;
      if (planId != null) await context.push('$recurringLocation/$planId');
      return;
    }
    // Vergi kalemi tutar, gün ve hesap/kart ister; onları vergi ekranının
    // "Ödedim" paneli sorar (ADR 0018 T4).
    if (activity.isTax) {
      await _payTax(activity);
      return;
    }
    // Ödeme, ait olduğu özelliğin kendi panelinde yapılır ve panel bu
    // ekranın üstünde açılır (kullanıcı, 24 Kasım 2026): kişinin vadesi
    // kişinin `Tahsilat` / `Ödeme` paneli, taksitli ya da kişisiz kayıt
    // kaydın ödeme paneli, ekstre kartın ödeme seçimi, taksit kartın taksit
    // planı. Sayfaya gidilmez; panel kapanınca liste yerindedir.
    final target = activity.actionTargetId;
    if (target != null && await _actOnDebt(activity, target)) return;
    if (!mounted) return;
    if (activity.plannedKind == PlannedKind.cardStatement && target != null) {
      await _openCard(target, statementPayment: true);
      return;
    }
    if (activity.plannedKind == PlannedKind.cardInstallment &&
        !activity.isDirectlyRealizable &&
        target != null) {
      await _openCard(activity.sourceId ?? '', planId: target);
      return;
    }
    if (!activity.isDirectlyRealizable) {
      final destination = switch (activity.plannedKind) {
        PlannedKind.cardStatement ||
        PlannedKind.cardInstallment => '/more/cards',
        PlannedKind.recurringOccurrence =>
          activity.recurringTransactionId == null
              ? recurringLocation
              : '$recurringLocation/${activity.recurringTransactionId}',
        _ => null,
      };
      if (destination != null) await context.push(destination);
      return;
    }

    final source = activity.sourceName;
    if (activity.plannedKind == PlannedKind.recurringOccurrence) {
      await _payRecurring(activity);
      return;
    }

    final confirmed = await AppConfirmDialog.show(
      context: context,
      subject: AppConfirmSubject(
        title: activity.displayTitle,
        detail: [
          MoneyText.format(activity.amount!, activity.currency),
          DateText.dayMonth(activity.dueDate),
          ?source,
        ].join(' · '),
        mark: const AppIconCapsule(icon: Icons.credit_card),
      ),
      title: 'Taksit karta yansıtılsın mı?',
      lines: const [
        AppConfirmLine.note('Kart harcaması olarak kendi gününe yazılır.'),
        AppConfirmLine.note('Kart borcuna ve o günün giderine girer.'),
      ],
      confirmLabel: 'Karta yansıt',
    );
    if (!confirmed || !mounted) return;
    await _realize(activity);
  }

  /// Tekrarlayan dönemin ödeme paneli bu ekranın üstünde açılır: tutar,
  /// gün ve kaynak sorulur; kayıt panelin içinde yapılır. Önceki bir dönem
  /// bekliyorsa sıra atlama onayı panelin üstünde sorulur.
  Future<void> _payRecurring(PlannedActivity activity) async {
    final sources = await _paySources();
    if (!mounted) return;
    final planId = activity.recurringTransactionId;
    final saved = await showRecurringPaySheet(
      context,
      title: activity.displayTitle,
      dueDate: activity.dueDate,
      amount: activity.amount,
      isIncome: activity.effect == ActivityEffect.income,
      postsToCard: activity.postsToCard,
      isSubscription: activity.serviceKey != null,
      mark: activity.serviceKey == null
          ? null
          : ServiceMark(
              serviceKey: activity.serviceKey!,
              name: activity.title,
              size: 44,
            ),
      sourceId: activity.sourceId,
      sources: sources,
      today: _controller.today,
      onViewPlan: planId == null
          ? null
          : () => context.push('$recurringLocation/$planId'),
      onSubmit: (payment, {required allowEarlierPending}) async {
        final done = await _controller.realize(
          activity,
          paidOn: payment.paidOn,
          amount: payment.amount,
          accountId: payment.accountId,
          creditCardId: payment.creditCardId,
          allowEarlierPending: allowEarlierPending,
        );
        if (done) return const RecurringPayResult.done();
        if (_controller.earlierItemPending) {
          return RecurringPayResult.earlierPending(
            pendingDate: _controller.earlierPendingDate,
            pendingCount: _controller.earlierPendingCount,
          );
        }
        return RecurringPayResult.failed(
          _controller.errorMessage ?? 'Kaydedilemedi.',
        );
      },
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            activity.effect == ActivityEffect.income
                ? 'Gelir kaydedildi.'
                : 'Ödeme kaydedildi.',
          ),
        ),
      );
    }
  }

  /// Ödeme panelinin hesap ve kart seçenekleri. Okunamazsa boş liste: alan
  /// "Henüz hesap yok" der, panel yine açılır.
  Future<List<RecurringPaySource>> _paySources() async {
    final repository = widget.financeRepository;
    if (repository == null) return const [];
    final controller = FinanceController(repository);
    try {
      await controller.load();
      final snapshot = controller.snapshot;
      if (snapshot == null) return const [];
      return [
        for (final a in snapshot.accounts)
          RecurringPaySource(id: a.id, name: a.name),
        for (final c in snapshot.cards)
          if (c.isActive)
            RecurringPaySource(id: c.id, name: c.name, isCard: true),
      ];
    } on Object {
      return const [];
    } finally {
      controller.dispose();
    }
  }

  /// Borç ve alacak satırı: kişinin ya da kaydın paneli. Satır borç-alacak
  /// satırı değilse `false`.
  Future<bool> _actOnDebt(PlannedActivity activity, String target) async {
    final kind = activity.plannedKind;
    final person =
        kind == PlannedKind.counterpartyPayable ||
        kind == PlannedKind.counterpartyReceivable;
    final record =
        kind == PlannedKind.debtInstallment ||
        kind == PlannedKind.receivableInstallment ||
        kind == PlannedKind.payableObligation ||
        kind == PlannedKind.receivableObligation;
    if (!person && !record) return false;
    final repository = widget.debtBookRepository;
    if (repository == null) {
      await context.push(
        person
            ? '$debtBookLocation/people/$target'
            : '$debtBookLocation/records/$target',
        extra: activity.title,
      );
      return true;
    }
    final saved = person
        ? await openCounterpartySettle(
            context,
            repository: repository,
            counterpartyId: target,
            side: kind == PlannedKind.counterpartyReceivable
                ? DebtSide.receivable
                : DebtSide.payable,
            choices: _choices,
            changes: widget.changes,
            // Tutar vadeninkiyle dolu; sağda kişiye giden hap (§6.8, §6.37).
            dueAmount: activity.amount,
            onPerson: () => context.push(
              '$debtBookLocation/people/$target',
              extra: activity.title,
            ),
          )
        : await openDebtRecordPay(
            context,
            repository: repository,
            debtId: target,
            choices: _choices,
            changes: widget.changes,
          );
    if (saved == true && widget.changes == null && mounted) {
      await _controller.load();
    }
    return true;
  }

  /// Vergi vadesinin `Ödedim` paneli bu ekranda açılır (19 Kasım kararı:
  /// ödeme ilgili özelliğin formunu kullanır, seçilen kayıt yeniden
  /// aranmaz). Panelin seçenekleri (hesap, kart) okunamazsa Vergi takibi'ne
  /// gidilir.
  Future<void> _payTax(PlannedActivity activity) async {
    final repository = widget.taxRepository;
    if (repository == null) {
      await context.push(taxesLocation);
      return;
    }
    final controller = TaxController(repository, changes: widget.changes);
    try {
      await controller.load();
      if (!mounted) return;
      if (controller.options == null) {
        await context.push(taxesLocation);
        return;
      }
      final saved = await showTaxPaySheet(
        context,
        controller,
        activity,
        onViewTaxes: () => context.push(taxesLocation),
      );
      if (saved == true && widget.changes == null) await _controller.load();
    } finally {
      controller.dispose();
    }
  }

  /// Kartın ekstre ödeme seçimi ya da taksit planı bu ekranın üstünde
  /// açılır; kart sayfası açılmaz (24 Kasım 2026). Depo verilmemişse
  /// Kartlar'a gidilir.
  Future<void> _openCard(
    String cardId, {
    bool statementPayment = false,
    String? planId,
  }) async {
    final repository = widget.financeRepository;
    if (repository == null) {
      await context.push('/more/cards');
      return;
    }
    final controller = FinanceController(
      repository,
      financialDataChanges: widget.changes,
    );
    try {
      if (statementPayment) {
        final saved = await openCardStatementPayment(
          context,
          controller: controller,
          cardId: cardId,
        );
        if (saved && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kart ödemesi kaydedildi.')),
          );
        }
      } else if (planId != null) {
        await openCardInstallmentPlan(
          context,
          controller: controller,
          planId: planId,
        );
      }
    } finally {
      controller.dispose();
    }
    if (widget.changes == null && mounted) await _controller.load();
  }

  Future<void> _realize(PlannedActivity activity, {String? paidOn}) async {
    var success = await _controller.realize(activity, paidOn: paidOn);
    if (!mounted) return;
    if (!success && _controller.earlierItemPending && paidOn != null) {
      final confirmed = await confirmSkippingEarlierItem(
        context,
        title: activity.displayTitle,
        dueDate: activity.dueDate,
        paidOn: paidOn,
        pendingDate: _controller.earlierPendingDate,
        pendingCount: _controller.earlierPendingCount,
      );
      if (!confirmed || !mounted) return;
      success = await _controller.realize(
        activity,
        paidOn: paidOn,
        allowEarlierPending: true,
      );
      if (!mounted) return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Kayıt gerçekleşti ve bakiyeye girdi.'
              : _controller.errorMessage ?? 'Gerçekleştirilemedi.',
        ),
      ),
    );
  }
}

/// Dönem kartı: gri başlıkta takvim simgesi, dönem (dokununca 7 / 30 / 90
/// gün ya da tarih aralığı) ve kapsam; beyaz gövdede yalnız ilgili kaydı olan
/// toplamlar. Dönem ve kapsam bu kartta seçilir; filtre paneli yoktur
/// (kullanıcı, 24 Kasım 2026).
class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.label,
    required this.period,
    required this.scopeVisible,
    required this.scope,
    required this.onScope,
    this.typeLabel,
    this.onClearType,
  });

  final String label;

  /// Seçili tür; toplamlar ve liste ona göre süzülür. Etiket kartın içinde,
  /// toplamların üstünde durur (kullanıcı, 24 Kasım 2026: kartın altındaki
  /// tek başına satır doğal durmuyordu).
  final String? typeLabel;
  final VoidCallback? onClearType;
  final PlannedPeriod? period;
  final bool scopeVisible;
  final TransactionScope? scope;
  final ValueChanged<TransactionScope?> onScope;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final p = period;
    final lines = <Widget>[
      if (p != null && p.paymentCount > 0)
        _TotalLine(
          label: 'Ödenecek',
          amount: p.paymentCount == p.unknownAmountCount
              ? null
              : p.paymentTotal,
          note: p.unknownAmountCount == 0
              ? null
              : 'Tutarı eksik: ${p.unknownAmountCount} ödeme',
        ),
      if (p != null && p.incomingCount > 0)
        _TotalLine(label: 'Beklenen giriş', amount: p.incomingTotal),
      if (p != null && p.cardPostingCount > 0)
        _TotalLine(label: 'Karta yansıyacak', amount: p.cardPostingTotal),
    ];
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.compact,
              AppSpacing.xSmall,
              AppSpacing.xSmall,
              AppSpacing.xSmall,
            ),
            color: surfaces.cardMuted,
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _PeriodTitle(
                      label: label,
                      typeLabel: typeLabel,
                      onClearType: onClearType,
                    ),
                  ),
                ),
                // Uygulamanın genel kapsamını değiştirir; diğer ekranlar da
                // aynı seçimle açılır.
                if (scopeVisible)
                  AppScopeMenuButton(value: scope, onChanged: onScope),
              ],
            ),
          ),
          if (lines.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.small,
              ),
              child: Column(children: lines),
            ),
        ],
      ),
    );
  }
}

/// Dönemin adı ve takvim simgesi; tür seçiliyse altında mavi `Yalnız
/// vergiler ✕` (dokununca tür kalkar). Dönem `Filtre`'den seçilir.
class _PeriodTitle extends StatelessWidget {
  const _PeriodTitle({required this.label, this.typeLabel, this.onClearType});

  final String label;
  final String? typeLabel;
  final VoidCallback? onClearType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blue = AppFinanceColors.of(context).neutral;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.step6),
      child: Row(
        children: [
          const AppIconCapsule(
            icon: Icons.calendar_today_outlined,
            size: 36,
            tone: AppStatusTone.neutral,
          ),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: AppTextSizes.section,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
                if (typeLabel != null)
                  Semantics(
                    button: true,
                    label: '${_only(typeLabel!)} süzgecini kaldır',
                    excludeSemantics: true,
                    child: InkWell(
                      onTap: onClearType,
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xxSmall),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _only(typeLabel!),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: AppTextSizes.caption,
                                  fontWeight: FontWeight.w600,
                                  color: blue,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xSmall),
                            Icon(Icons.close, size: 15, color: blue),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// `Vergi` → `Yalnız vergiler`.
  static String _only(String type) => switch (type) {
    'Tekrarlayan' => 'Yalnız tekrarlayanlar',
    'Kart ekstresi' => 'Yalnız kart ekstreleri',
    'Kart taksidi' => 'Yalnız kart taksitleri',
    'Borç ödemesi' => 'Yalnız borç ödemeleri',
    'Alacak tahsilatı' => 'Yalnız alacak tahsilatları',
    'Vergi' => 'Yalnız vergiler',
    _ => 'Yalnız $type',
  };
}

class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.label, required this.amount, this.note});

  final String label;

  /// Hiçbir tutar bilinmiyorsa `null`: sıfır yazılmaz.
  final String? amount;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.step6),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: AppTextSizes.compact,
                      height: 1.3,
                    ),
                  ),
                ),
                if (amount == null)
                  const AppUnknownAmount()
                else
                  AppMoneyText(
                    amount: amount!,
                    currency: 'TRY',
                    size: AppMoneySize.row,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
              ],
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xxSmall),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: AppTextSizes.caption,
                      color: surfaces.inkMuted,
                    ),
                    const SizedBox(width: AppSpacing.xSmall),
                    Flexible(
                      child: Text(
                        note!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: AppTextSizes.caption,
                          color: surfaces.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Seçimden önce gecikenler: bir kayıt değil, bir özettir (kullanıcı,
/// 24 Kasım 2026). Kapalıyken 60 dp'lik gider tonlu şerit: saat simgesi,
/// `N geciken kayıt`, en eski vade, bilinen ödeme toplamı ve ok. Açılınca
/// kayıtlar aynı kartın beyaz gövdesinde, ay kartlarıyla aynı satırlarla.
/// Dönem toplamına girmez.
class _EarlierCard extends StatelessWidget {
  const _EarlierCard({
    required this.period,
    required this.items,
    required this.today,
    required this.open,
    required this.onToggle,
    required this.onAct,
  });

  final PlannedPeriod? period;
  final List<PlannedActivity> items;
  final DateTime today;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<PlannedActivity> onAct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppFinanceColors.of(context);
    final ink = colors.onExpenseContainer;
    final total = period?.earlierOverduePaymentTotal;
    final showTotal = total != null && total != '0.0000';
    final oldest = items
        .map((item) => item.dueDate)
        .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final band = Semantics(
      button: true,
      expanded: open,
      label:
          '${items.length} geciken kayıt, en eskisi '
          '${DateText.dayMonth(oldest)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onToggle,
        child: Container(
          color: colors.expenseContainer,
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.step10,
            AppSpacing.step10,
            AppSpacing.step10,
          ),
          child: Row(
            children: [
              Icon(Icons.schedule, size: 22, color: ink),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${items.length} geciken kayıt',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: AppTextSizes.compact,
                        height: 1.3,
                        color: ink,
                      ),
                    ),
                    Text(
                      'En eskisi ${DateText.dayMonth(oldest)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: AppTextSizes.caption,
                        height: 1.3,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              ),
              if (showTotal) ...[
                const SizedBox(width: AppSpacing.small),
                AppMoneyText(
                  amount: total,
                  currency: 'TRY',
                  size: AppMoneySize.row,
                  style: TextStyle(fontWeight: FontWeight.w700, color: ink),
                ),
              ],
              const SizedBox(width: AppSpacing.xSmall),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: AppMenuMotion.open,
                child: Icon(Icons.expand_more, color: ink),
              ),
            ],
          ),
        ),
      ),
    );
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          band,
          if (open) _Timeline(items: items, today: today, onAct: onAct),
        ],
      ),
    );
  }
}

/// Ay başlığı: ay adı (başka yıldaysa yılıyla) ve kayıt sayısı.
class _MonthHeading extends StatelessWidget {
  const _MonthHeading({required this.month, required this.count});

  final String month;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      // Sağda kartın kenarıyla aynı yerde biter.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxSmall,
        AppSpacing.step20,
        0,
        AppSpacing.small,
      ),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(
              child: Text(
                month,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '$count kayıt',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppSurfaces.of(context).inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bir kartın satırları: solda zaman çizgisi. Gün ve nokta günün ilk
/// satırında bir kez; aynı günün devamında çizgi sürer, nokta yoktur; günler
/// ince çizgiyle ayrılır (kullanıcı, 24 Kasım 2026, F seçeneği: gün ortada
/// durunca üç kayıtlı günde hangi satıra ait olduğu okunmuyordu). Özet'in
/// Yaklaşanlar kartıyla aynı dil.
class _Timeline extends StatelessWidget {
  const _Timeline({
    required this.items,
    required this.today,
    required this.onAct,
  });

  final List<PlannedActivity> items;
  final DateTime today;
  final ValueChanged<PlannedActivity> onAct;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final children = <Widget>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final firstOfDay = i == 0 || items[i - 1].dueDate != item.dueDate;
      if (i > 0 && firstOfDay) {
        // Ayraç zaman çizgisini kesmez: çizgi ayracın satırından da geçer.
        children.add(
          Row(
            children: [
              const SizedBox(width: _lineLead),
              Container(width: 2, height: 1, color: surfaces.border),
              const SizedBox(width: _lineTrail),
              Expanded(
                child: Divider(height: 1, thickness: 1, color: surfaces.border),
              ),
            ],
          ),
        );
      }
      children.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 28,
                child: firstOfDay
                    ? Padding(
                        padding: const EdgeInsets.only(top: _leafTop),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: _DayLeaf(
                            date: item.dueDate,
                            late: _isLate(item.dueDate),
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.xxSmall),
              Expanded(
                child: _PlannedRow(
                  key: ValueKey(item.listKey),
                  activity: item,
                  today: today,
                  first: i == 0,
                  last: i == items.length - 1,
                  dot: firstOfDay,
                  onAct: onAct,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.compact,
        AppSpacing.xSmall,
        AppSpacing.compact,
        AppSpacing.xSmall,
      ),
      child: Column(children: children),
    );
  }

  /// Ayracın içinden geçen çizgi parçasının yeri: yaprak (28), ara ve
  /// çizginin sütununda (14) ortası; sonra yazının başladığı yere kadar.
  static const double _lineLead = 28 + AppSpacing.xxSmall + 6;
  static const double _lineTrail = 6 + AppSpacing.small;

  /// Gün yaprağının üst payı: gün sayısı adın ilk satırıyla hizalanır.
  static const double _leafTop = 11;

  bool _isLate(String iso) {
    final due = DateTime.tryParse(iso);
    return due != null && due.isBefore(today);
  }
}

/// Gün yaprağı: gün 18/700, kısa ay 12/600 soluk; gecikmişte gün kırmızı.
class _DayLeaf extends StatelessWidget {
  const _DayLeaf({required this.date, required this.late});

  final String date;
  final bool late;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final due = DateTime.tryParse(date);
    if (due == null) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${due.day}',
            style: TextStyle(
              fontSize: AppTextSizes.section,
              height: 1.1,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTypography.tabularFigures,
              color: late ? AppFinanceColors.of(context).expense : surfaces.ink,
            ),
          ),
          Text(
            DateText.shortMonths[due.month - 1],
            style: TextStyle(
              fontSize: AppTextSizes.micro,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: surfaces.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bir vade: zaman çizgisinde nokta; ad (en çok iki satır) ve tutar; altında
/// tür (bugün, yarın ya da gecikme ile) ve tutarın altında kısa eylem. Satırın
/// tamamı ve eylem aynı paneli açar.
class _PlannedRow extends StatelessWidget {
  const _PlannedRow({
    required this.activity,
    required this.today,
    required this.first,
    required this.last,
    required this.onAct,
    super.key,
    this.dot = true,
  });

  final PlannedActivity activity;
  final DateTime today;
  final bool first;
  final bool last;

  /// Nokta günün ilk satırında; aynı günün devamında yalnız çizgi.
  final bool dot;
  final ValueChanged<PlannedActivity> onAct;

  /// Satırın bir eylemi var mı. Borç ve alacak satırları adresi yoksa bilgi
  /// satırıdır.
  static bool hasAction(PlannedActivity a) => switch (a.plannedKind) {
    PlannedKind.counterpartyPayable ||
    PlannedKind.counterpartyReceivable ||
    PlannedKind.payableObligation ||
    PlannedKind.receivableObligation => a.actionTargetId != null,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final a = activity;
    final tappable = hasAction(a);
    final action = tappable ? _actionLabel(a) : null;
    final days = _daysUntil(a.dueDate);
    final isToday = days == 0;
    // Alt satır kısa kalır (360 dp'de tek satır): gecikmede `9 gün gecikti ·
    // Ödeme`, bugün ve yarın `Yarın · Tekrarlayan gelir`, diğerlerinde tür.
    final String? lead = days == null
        ? null
        : days < 0
        ? '${-days} gün gecikti'
        : days == 0
        ? 'Bugün'
        : days == 1
        ? 'Yarın'
        : null;
    final kind = days != null && days < 0 ? _shortKind(a) : _kindLabel(a);
    final amount = a.isTrialEnd
        ? const RecurringTrialTag()
        : a.amount == null
        ? Text(
            'Tutar bekliyor',
            style: theme.textTheme.titleSmall?.copyWith(
              color: surfaces.inkMuted,
            ),
          )
        : AppMoneyText(
            amount: a.amount!,
            currency: a.currency,
            effect: _effect(a),
            textAlign: TextAlign.end,
            size: AppMoneySize.row,
            style: const TextStyle(height: 1.25, fontWeight: FontWeight.w700),
          );
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(height: 1.35);
    return Semantics(
      container: true,
      button: tappable,
      label: [
        DateText.dayMonth(a.dueDate),
        a.displayTitle,
        if (!a.isTrialEnd)
          a.amount == null
              ? AppUnknownAmount.text
              : MoneyText.format(a.amount!, a.currency),
        ?lead,
        kind,
        ?action,
        if (a.attentionCode != null) a.attentionCode!.message,
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: tappable ? () => onAct(a) : null,
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 14,
                  child: CustomPaint(
                    painter: _TimelinePainter(
                      first: first,
                      last: last,
                      dot: dot,
                      filled: isToday,
                      line: surfaces.border,
                      ink: days != null && days < 0
                          ? colors.expense
                          : surfaces.ink,
                      fill: surfaces.card,
                      minor: surfaces.inkFaint,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.step10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.displayTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxSmall),
                        Text.rich(
                          TextSpan(
                            children: [
                              if (lead != null) ...[
                                TextSpan(
                                  text: lead,
                                  style: days! < 0
                                      ? TextStyle(
                                          color: colors.expense,
                                          fontWeight: FontWeight.w600,
                                        )
                                      : null,
                                ),
                                const TextSpan(text: ' · '),
                              ],
                              TextSpan(text: kind),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: subtitleStyle,
                        ),
                        if (a.attentionCode != null) ...[
                          const SizedBox(height: AppSpacing.xSmall),
                          Text(
                            a.attentionCode!.message,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                // Tutar ve eylem satırın dikey ortasında: ad iki satıra
                // indiğinde yukarıda kalmasın (kullanıcı, 24 Kasım 2026).
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.step10,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Eylemi olmayan ama açılan satır (günü gelmemiş kart
                      // taksidi): yazı tekrar etmesin diye yalnız ok, tutarın
                      // sonunda ve aynı satırda (kullanıcı kararı, 25 Kasım
                      // 2026); tutar satırın dikey ortasında kalır.
                      if (action == null && tappable && !a.isTrialEnd)
                        // Simgenin iç boşluğu kadar sağa: okun ucu diğer
                        // satırların tutarlarıyla aynı kenarda biter.
                        Transform.translate(
                          offset: const Offset(AppSpacing.step6, 0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              amount,
                              Icon(
                                Icons.chevron_right,
                                size: 20,
                                color: surfaces.inkMuted,
                              ),
                            ],
                          ),
                        )
                      else
                        amount,
                      if (action != null) ...[
                        const SizedBox(height: AppSpacing.xxSmall),
                        Text(
                          '$action ›',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: AppTextSizes.caption,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: colors.neutral,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int? _daysUntil(String iso) {
    final due = DateTime.tryParse(iso);
    if (due == null) return null;
    return DateTime(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime(today.year, today.month, today.day)).inDays;
  }

  static bool _isCardPosting(PlannedActivity a) =>
      a.postsToCard || a.plannedKind == PlannedKind.cardInstallment;

  static String _kindLabel(PlannedActivity a) => switch (a.plannedKind) {
    PlannedKind.recurringOccurrence when a.isTrialFirstPayment =>
      'Deneme bitiyor · ilk ödeme',
    PlannedKind.recurringOccurrence when a.isTax => 'Vergi',
    PlannedKind.recurringOccurrence when a.effect == ActivityEffect.income =>
      'Tekrarlayan gelir',
    PlannedKind.recurringOccurrence when a.postsToCard => 'Tekrarlayan harcama',
    PlannedKind.recurringOccurrence => 'Tekrarlayan ödeme',
    PlannedKind.cardStatement =>
      a.isMixedStatement ? 'Kart ekstresi · Karma' : 'Kart ekstresi',
    PlannedKind.trialEnd => 'Ücretsiz deneme bitiyor',
    PlannedKind.debtInstallment when a.isCredit => 'Kredi taksidi',
    _ => a.plannedKind.label,
  };

  /// Gecikmede türün kısa adı: alt satır `9 gün gecikti · Ödeme` olarak tek
  /// satıra sığar.
  static String _shortKind(PlannedActivity a) => switch (a.plannedKind) {
    PlannedKind.recurringOccurrence when a.isTax => 'Vergi',
    PlannedKind.recurringOccurrence when a.effect == ActivityEffect.income =>
      'Gelir',
    PlannedKind.recurringOccurrence when a.postsToCard => 'Harcama',
    PlannedKind.recurringOccurrence => 'Ödeme',
    PlannedKind.cardStatement => 'Ekstre',
    PlannedKind.cardInstallment => 'Taksit',
    PlannedKind.debtInstallment when a.isCredit => 'Kredi',
    PlannedKind.counterpartyPayable ||
    PlannedKind.debtInstallment ||
    PlannedKind.payableObligation => 'Borç',
    PlannedKind.counterpartyReceivable ||
    PlannedKind.receivableInstallment ||
    PlannedKind.receivableObligation => 'Alacak',
    PlannedKind.trialEnd => 'Deneme',
  };

  /// Kısa eylem: olayı onaylayan fiil (kullanıcı, 24 Kasım 2026). Uygulama
  /// parayı göndermez, kaydeder; panelin başlığı ve düğmesi ayrıntıyı söyler.
  /// 360 dp'de tutarın sütununu genişletmeyecek kadar kısadır.
  /// Günü gelmemiş kart taksidinde yapılacak bir şey yoktur, yalnız
  /// bakılır: eylem yazılmaz, satırın tamamı taksit planını açar (24 Kasım
  /// 2026: aynı kartın taksitlerinde `Planı gör ›` art arda tekrar ediyordu).
  static String? _actionLabel(PlannedActivity a) => switch (a.plannedKind) {
    PlannedKind.cardStatement => 'Ekstreyi öde',
    PlannedKind.cardInstallment =>
      a.isRealizableNow && !a.needsAttention ? 'Karta yansıt' : null,
    PlannedKind.trialEnd => null,
    PlannedKind.recurringOccurrence
        when !a.isTax && a.effect == ActivityEffect.income =>
      'Tahsil ettim',
    PlannedKind.counterpartyReceivable ||
    PlannedKind.receivableInstallment ||
    PlannedKind.receivableObligation => 'Tahsil ettim',
    _ => 'Ödedim',
  };

  /// Tutarın rengi: gelir ve tahsilat yeşil, karta yansıyan mavi; ödeme
  /// renksizdir (kırmızı gecikmenin rengidir).
  static AppMoneyEffect? _effect(PlannedActivity a) {
    if (_isCardPosting(a)) return AppMoneyEffect.neutral;
    if (a.plannedKind == PlannedKind.cardStatement) return null;
    if (a.effect == ActivityEffect.income || !a.isPaymentObligation) {
      return AppMoneyEffect.income;
    }
    return null;
  }
}

/// Zaman çizgisi ve nokta: kartın ilk satırında çizgi noktadan başlar,
/// sonuncusunda noktada biter; bugünün kaydı dolu nokta. Günün diğer
/// kayıtları küçük gri noktayla çizgiye bağlanır (pano 57 B, 27 Kasım 2026):
/// önceden günün son kaydında çizgi hiçbir şeye varmadan yarıda bitiyordu.
class _TimelinePainter extends CustomPainter {
  const _TimelinePainter({
    required this.first,
    required this.last,
    required this.filled,
    required this.line,
    required this.ink,
    required this.fill,
    required this.minor,
    this.dot = true,
  });

  final bool first;
  final bool last;
  final bool dot;
  final bool filled;
  final Color line;
  final Color ink;
  final Color fill;

  /// Günün diğer kayıtlarının küçük noktası.
  final Color minor;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    // Nokta adın ilk satırının ortasında (10 üst pay + satırın yarısı).
    const y = 21.0;
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 2;
    canvas.drawLine(
      Offset(x, first ? y : 0),
      Offset(x, last ? y : size.height),
      stroke,
    );
    if (!dot) {
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = minor);
      return;
    }
    canvas.drawCircle(Offset(x, y), 5, Paint()..color = filled ? ink : fill);
    canvas.drawCircle(
      Offset(x, y),
      5,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TimelinePainter old) =>
      old.first != first ||
      old.last != last ||
      old.dot != dot ||
      old.filled != filled ||
      old.line != line ||
      old.ink != ink ||
      old.minor != minor ||
      old.fill != fill;
}

/// Filtre paneli (18-02, 18-04, 18-05): tür menüsü ve dönem. Seçimler
/// taslaktır; `Sonuçları göster` uygular, `Sıfırla` 30 gün ve tüm türlere
/// döner, paneli kapatmak değişiklikleri bırakır. Kapsam ana ekrandadır.
typedef _PlannedFilterResult = ({
  PlannedPeriodChoice period,
  PlannedTypeFilter type,
  String? sourceId,
  String? sourceName,
});

class _PlannedFilterSheet extends StatefulWidget {
  const _PlannedFilterSheet({
    required this.period,
    required this.type,
    required this.today,
    this.sourceId,
    this.sources = const [],
  });

  final PlannedPeriodChoice period;
  final PlannedTypeFilter type;
  final DateTime today;

  /// `Hesap` bölümü (backlog 28): ödemenin çıkacağı hesap ya da kart. Liste
  /// boşsa bölüm çizilmez.
  final String? sourceId;
  final List<({String id, String name, AppAccountKind kind})> sources;

  @override
  State<_PlannedFilterSheet> createState() => _PlannedFilterSheetState();
}

class _PlannedFilterSheetState extends State<_PlannedFilterSheet> {
  late PlannedPeriodChoice _period = widget.period;
  late PlannedTypeFilter _type = widget.type;
  late String? _sourceId = widget.sourceId;

  String? get _sourceName {
    for (final source in widget.sources) {
      if (source.id == _sourceId) return source.name;
    }
    return null;
  }

  static IconData _sourceIcon(AppAccountKind kind) => switch (kind) {
    AppAccountKind.cash => Icons.payments_outlined,
    AppAccountKind.card => Icons.credit_card,
    _ => Icons.account_balance_outlined,
  };

  static const _default = PlannedPeriodChoice.days(30);

  static const _typeIcons = {
    PlannedTypeFilter.all: Icons.layers_outlined,
    PlannedTypeFilter.recurring: Icons.event_repeat,
    PlannedTypeFilter.statement: Icons.receipt_long_outlined,
    PlannedTypeFilter.installment: Icons.credit_card,
    PlannedTypeFilter.payable: Icons.north_east,
    PlannedTypeFilter.receivable: Icons.south_west,
    PlannedTypeFilter.tax: Icons.account_balance_outlined,
  };

  Future<void> _pickRange() async {
    final result = await AppDateRangeDialog.show(
      context,
      start: _period.start(widget.today),
      end: _period.end(widget.today),
      maxDays: 366,
    );
    if (result == null) return;
    setState(() => _period = PlannedPeriodChoice.range(result.$1, result.$2));
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final options = [
      for (final type in PlannedTypeFilter.values)
        AppFilterOption(
          key: type == PlannedTypeFilter.all ? null : type.name,
          label: type.label,
          icon: _typeIcons[type]!,
        ),
    ];
    return AppFilterSheet(
      title: 'Planlananları filtrele',
      onReset:
          _period == _default &&
              _type == PlannedTypeFilter.all &&
              _sourceId == null
          ? null
          : () => setState(() {
              _period = _default;
              _type = PlannedTypeFilter.all;
              _sourceId = null;
            }),
      onSubmit: () => Navigator.of(context).pop((
        period: _period,
        type: _type,
        sourceId: _sourceName == null ? null : _sourceId,
        sourceName: _sourceName,
      )),
      sections: [
        AppFilterSection(
          title: 'Tür',
          child: AppFilterSelectField(
            label: _type.label,
            semanticLabel: 'Tür',
            icon: _typeIcons[_type]!,
            options: options,
            selected: _type == PlannedTypeFilter.all ? null : _type.name,
            onSelected: (key) => setState(
              () => _type = key == null
                  ? PlannedTypeFilter.all
                  : PlannedTypeFilter.values.byName(key),
            ),
          ),
        ),
        if (widget.sources.isNotEmpty)
          AppFilterSection(
            title: 'Hesap',
            child: AppFilterSelectField(
              key: const ValueKey('planned-filter-source'),
              label: _sourceName ?? 'Tüm hesaplar',
              semanticLabel: 'Hesap',
              icon: Icons.account_balance_wallet_outlined,
              options: [
                const AppFilterOption(key: null, label: 'Tüm hesaplar'),
                for (final source in widget.sources)
                  AppFilterOption(
                    key: source.id,
                    label: source.name,
                    icon: _sourceIcon(source.kind),
                  ),
              ],
              selected: _sourceName == null ? null : _sourceId,
              onSelected: (key) => setState(() => _sourceId = key),
            ),
          ),
        AppFilterSection(
          title: 'Dönem',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
            child: Column(
              children: [
                for (final days in PlannedPeriodChoice.presets)
                  AppFilterRadioRow(
                    label: 'Önümüzdeki $days gün',
                    selected: _period == PlannedPeriodChoice.days(days),
                    onTap: () => setState(
                      () => _period = PlannedPeriodChoice.days(days),
                    ),
                  ),
                AppFilterRangeRow(
                  label: _period.isRange
                      ? DateText.dayRangeShort(
                          _iso(_period.from!),
                          _iso(_period.to!),
                        )
                      : 'Tarih aralığı seç…',
                  selected: _period.isRange,
                  onTap: _pickRange,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
