import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_animated_menu.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_text_action.dart';
import '../../activities/data/activity_models.dart';
import '../../activities/data/activity_repository.dart';
import '../../activities/presentation/activity_controller.dart';
import '../../activities/presentation/show_activity_detail.dart';
import '../data/planning_models.dart';
import '../data/planning_repository.dart';
import 'planning_controller.dart';
import 'recurring_parts.dart';
import 'recurring_pay_sheet.dart';
import 'recurring_plan_form_page.dart';
import 'subscription_form_page.dart';

/// Planın ve aboneliğin ortak tam sayfa ayrıntısı (24 Kasım 2026 panoları,
/// `tasarim-onizleme/tekrarlayanlar-inceleme-2026-11-24/tur-3/02`).
///
/// Başlıkta ad ve `Düzenle`; tek katlı kimlik kartı (logo ya da kategori
/// simgesi, ritim, büyük tutar, kaynak ve kapsam; deneme, duraklatma ya da
/// bitiş şeridi); `Açık vadeler` zaman çizelgesi; `Geçmiş ödemeler`; en altta
/// yönetim listesi. Deneme bittiyse açık vadelerin yerinde "Abonelik devam
/// ediyor mu?" sorusu durur.
class RecurringPlanDetailPage extends StatelessWidget {
  const RecurringPlanDetailPage({
    required this.planId,
    required this.controller,
    super.key,
  });

  final String planId;
  final PlanningController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final snapshot = controller.snapshot;
          final view = _view(snapshot);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: view?.title ?? 'Plan',
                onBack: () => Navigator.maybePop(context),
                actions: [
                  // Başlıkta iki eş simge: yıldız ve kalem (pano 51 D;
                  // kullanıcı kararı, 27 Kasım 2026). Yazılı `Düzenle` ile
                  // simge yan yana iken hizası tutmuyordu.
                  if (view != null && view.plan.canStar)
                    RecurringStarAction(
                      plan: view.plan,
                      enabled: !controller.isSubmitting,
                      onToggle: (strip) =>
                          _toggleStar(context, snapshot!, view, strip),
                    ),
                  // Biten planın değiştirilecek geleceği yok.
                  if (view != null && view.canEdit)
                    IconButton(
                      tooltip: 'Düzenle',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: controller.isSubmitting
                          ? null
                          : () => _edit(context, snapshot!, view),
                    ),
                ],
              ),
              if (controller.isLoading && snapshot != null)
                const LinearProgressIndicator(),
              Expanded(child: _body(context, snapshot, view)),
            ],
          );
        },
      ),
    ),
  );

  /// Geçmiş ödemenin İşlemler'deki ayrıntısı (pano 02'deki `›`; kullanıcı
  /// kararı, 25 Kasım 2026). Kayıt planın kategorisindeki hareketlerden
  /// kimliğiyle bulunur; iptal edilirse plan yeniden okunur.
  Future<void> _openPayment(
    BuildContext context,
    RecurringOccurrenceItem item,
  ) async {
    final repository = context.read<ActivityRepositoryContract?>();
    final id = item.budgetTransactionId ?? item.creditCardChargeId;
    if (repository == null || id == null) return;
    final messenger = ScaffoldMessenger.of(context);
    FinancialActivity? activity;
    try {
      final page = await repository.list(
        pageSize: 100,
        filter: ActivityFilter(categoryId: item.categoryId),
      );
      activity = page.items.where((a) => a.activityId == id).firstOrNull;
    } on Exception {
      activity = null;
    }
    if (!context.mounted) return;
    if (activity == null) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Ödemenin kaydı açılamadı.')),
      );
      return;
    }
    final activities = ActivityController(
      repository,
      financialDataChanges: controller.financialDataChanges,
      observeChanges: false,
    );
    final changed = await showActivityDetail(
      context,
      activity: activity,
      controller: activities,
      changes: controller.financialDataChanges,
    );
    activities.dispose();
    if (changed) await controller.load();
  }

  RecurringPlanView? _view(PlanningSnapshot? snapshot) {
    final plan = snapshot?.recurringTransactions
        .where((item) => item.id == planId)
        .firstOrNull;
    return snapshot == null || plan == null
        ? null
        : RecurringPlanView.of(plan, snapshot, controller.asOfDate);
  }

  Widget _body(
    BuildContext context,
    PlanningSnapshot? snapshot,
    RecurringPlanView? view,
  ) {
    if (controller.unauthorized) return const AppUnauthorizedView();
    if (snapshot == null) {
      return controller.errorMessage != null
          ? AppErrorView(
              message: controller.errorMessage!,
              onRetry: controller.load,
            )
          : const AppLoadingView(message: 'Plan yükleniyor');
    }
    if (view == null) {
      return const AppErrorView(message: 'Plan artık bulunamıyor.');
    }
    final showScope = context.watch<ScopeController?>()?.isVisible ?? false;
    final history = view.history;
    final enabled = !controller.isSubmitting;
    final dueRows = view.dueRows((due) => _pay(context, view, due));
    return RefreshIndicator(
      onRefresh: controller.load,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.contentMaxWidth,
          ),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppPageInsets.aboveBar(
              context,
              const EdgeInsets.fromLTRB(
                AppPageInsets.edge,
                AppSpacing.small,
                AppPageInsets.edge,
                AppSpacing.large,
              ),
            ),
            children: [
              if (controller.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.small),
                  child: Text(
                    controller.errorMessage!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              RecurringIdentityCard(
                mark: RecurringMark(
                  plan: view.plan,
                  categoryName: view.categoryName,
                  size: AppSizes.button,
                  dimmed: !view.isRunning,
                ),
                kind: view.kindLabel,
                amount: view.plan.amount,
                currency: view.plan.currency,
                perPeriod: view.plan.isSubscription
                    ? perPeriodLabel(view.plan.frequency)
                    : null,
                dayLabel: view.isIncome ? 'Gelir günü' : 'Ödeme günü',
                dayValue: view.rhythmLine,
                sourceLabel: view.sourceTitle(
                  view.isIncome ? 'Hesap' : 'Kaynak',
                  showScope: showScope,
                ),
                sourceValue: view.sourceName ?? 'Seçilmedi',
                sourceIcon: view.isCard
                    ? Icons.credit_card
                    : Icons.account_balance_wallet_outlined,
                effect: view.amountEffect,
                dimmed: !view.isRunning,
                strip: view.strip,
              ),
              if (view.awaitsTrialAnswer) ...[
                _section(view.trialEnded ? 'Deneme bitti' : 'Deneme bitiyor'),
                _TrialQuestion(
                  view: view,
                  enabled: enabled,
                  onContinue: () => openSubscriptionForm(
                    context,
                    controller: controller,
                    snapshot: snapshot,
                    toPaid: view.plan,
                  ),
                  onCancelled: () => _endSubscription(context, view),
                  onLater: () => Navigator.of(context).maybePop(),
                ),
              ] else ...[
                _section(view.dueTitle),
                if (view.plan.isPaused)
                  const RecurringEmptyRow(
                    icon: Icons.pause_circle_outline,
                    text: 'Duraklatıldığı için vade üretilmiyor.',
                  )
                else if (dueRows.isEmpty)
                  const RecurringEmptyRow(
                    icon: Icons.event_available_outlined,
                    text: 'Bekleyen vade yok.',
                  )
                else
                  RecurringDueTimeline(
                    currency: view.plan.currency,
                    rows: dueRows,
                  ),
              ],
              _section(
                'Geçmiş ödemeler',
                trailing: history.length > 2
                    ? AppTextAction(
                        label: 'Tümü',
                        trailingIcon: Icons.chevron_right,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _HistoryPage(
                              title: view.title,
                              history: history,
                              onOpen: (item) => _openPayment(context, item),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
              if (history.isEmpty)
                const RecurringEmptyRow(
                  icon: Icons.history,
                  text: 'Henüz ödeme yok.',
                )
              else
                _HistoryCard(
                  items: history.take(2).toList(),
                  onOpen: (item) => _openPayment(context, item),
                ),
              _section(
                view.plan.isSubscription
                    ? 'Abonelik yönetimi'
                    : 'Plan yönetimi',
              ),
              RecurringRowsCard(
                indent: RecurringManageRow.dividerIndent,
                children: [
                  for (final action in view.actions)
                    RecurringManageRow(
                      icon: action.icon,
                      label: action.label,
                      destructive: action.kind == RecurringAction.delete,
                      onTap: enabled ? () => _act(context, view, action) : null,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Bölüm başlığı. Yazılı yan eylem (`Tümü ›`) kartın sağ kenarında biter:
  /// eylemin iç payı ve okun glif boşluğu kadar sağa kayar.
  Widget _section(String title, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(top: AppGaps.section),
    child: AppSectionHeader(
      title: title,
      padding: trailing == null ? null : EdgeInsets.zero,
      trailing: trailing == null
          ? null
          : Transform.translate(
              offset: const Offset(AppSpacing.small, 0),
              child: trailing,
            ),
    ),
  );

  /// Tek dönemin ödemesi kendi panelinde; sıra atlamada onay sorulur.
  Future<void> _pay(
    BuildContext context,
    RecurringPlanView view,
    RecurringOpenDue due,
  ) async {
    final saved = await payRecurringFromPlanning(
      context,
      controller: controller,
      plan: view.plan,
      title: view.title,
      dueDate: due.date,
      amount: due.amount,
      isIncome: view.isIncome,
      occurrenceId: due.occurrenceId,
      categoryName: view.categoryName,
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${DateText.dayMonth(due.date)} ${view.isIncome ? 'geliri' : 'ödemesi'} kaydedildi.',
          ),
        ),
      );
    }
  }

  Future<void> _edit(
    BuildContext context,
    PlanningSnapshot snapshot,
    RecurringPlanView view,
  ) => view.plan.isSubscription
      ? openSubscriptionForm(
          context,
          controller: controller,
          snapshot: snapshot,
          editing: view.plan,
          effectiveDates: [for (final due in view.allOpen) due.date],
        )
      : openRecurringPlanForm(
          context,
          controller: controller,
          snapshot: snapshot,
          editing: view.plan,
          effectiveDates: [for (final due in view.allOpen) due.date],
        );

  /// Bir şeridin yıldızı. Sınır doluysa istek gitmeden söylenir ve şeritte
  /// yer tutan kayıtlar adlarıyla yazılır; sunucu da aynı sınırı uygular.
  /// Bu ay vadesi olmayan kayıt şeritte görünmez: bildirim bunu söyler
  /// (Exxen: deneme süren abonelik yıldızlanıp şeritte çıkmıyordu).
  Future<void> _toggleStar(
    BuildContext context,
    PlanningSnapshot snapshot,
    RecurringPlanView view,
    SummaryStrip strip,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    // Bildirim panodaki gibi başında simgeyle (kullanıcı, 26 Kasım 2026).
    final accent = Theme.of(context).colorScheme.inversePrimary;
    void say(String text, IconData icon) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(icon, color: accent, size: AppSpacing.step20),
              const SizedBox(width: AppSpacing.small),
              Expanded(child: Text(text)),
            ],
          ),
        ),
      );
    final starring = !view.plan.isStarredIn(strip);
    final starred = [
      for (final plan in snapshot.recurringTransactions)
        if (plan.isActive && plan.isStarredIn(strip)) plan,
    ];
    final limit =
        '${strip.label} şeridinde ${starred.length} kayıt var: '
        '${starred.map(_planName).join(', ')}. Önce birinin yıldızını '
        'kaldırın.';
    if (starring && starred.length >= RecurringTransactionItem.maximumStarred) {
      say(limit, Icons.info_outline);
      return;
    }
    final done = await controller.setRecurringStar(
      view.plan.id,
      strip,
      starring,
    );
    if (!done) {
      say(
        controller.lastErrorCode == 'recurring.star_limit'
            ? 'En fazla ${RecurringTransactionItem.maximumStarred} kayıt '
                  'şeritte gösterilebilir. Önce birinin yıldızını kaldırın.'
            : controller.errorMessage ?? 'Yıldız kaydedilemedi.',
        Icons.info_outline,
      );
      return;
    }
    if (!starring) {
      say('${strip.label} şeridinden kaldırıldı', Icons.star_outline_rounded);
      return;
    }
    final summary = snapshot.recurringSummary;
    final dueThisMonth =
        summary == null ||
        summary.dues.any((due) {
          final date = DateTime.tryParse(due.date);
          return due.planId == view.plan.id && date?.month == summary.month;
        });
    say(
      [
        '${strip.label} şeridine eklendi.',
        if (!dueThisMonth) 'Bu ay vadesi yok; vadesi olan ayda görünür.',
        if (starred.isEmpty) 'Şeritte artık yalnız yıldızlılar görünür.',
      ].join(' '),
      Icons.star_rounded,
    );
  }

  String _planName(RecurringTransactionItem plan) =>
      plan.description ??
      (plan.kind == 'income' ? 'Düzenli gelir' : 'Düzenli gider');

  Future<void> _act(
    BuildContext context,
    RecurringPlanView view,
    RecurringActionItem action,
  ) async {
    switch (action.kind) {
      case RecurringAction.pause:
        await controller.setRecurringActive(view.plan.id, false);
      case RecurringAction.resume:
        await controller.setRecurringActive(view.plan.id, true);
      case RecurringAction.endSubscription:
        await _endSubscription(context, view);
      case RecurringAction.delete:
        await _delete(context, view);
    }
  }

  /// "Aboneliği iptal ettim" / "Denemeyi iptal ettim": sağlayıcıda yapılmış
  /// bir işin kaydı; bugünden sonraki vadeler beklenmez.
  Future<void> _endSubscription(
    BuildContext context,
    RecurringPlanView view,
  ) async {
    final trial = view.plan.isTrial;
    final next = view.nextFutureDue;
    final confirmed = await AppConfirmDialog.show(
      context: context,
      subject: _subject(view),
      title: trial ? 'Deneme iptal edildi mi?' : 'Abonelik iptal edildi mi?',
      lines: trial
          ? const [
              AppConfirmLine.removed('Deneme bitince ödeme beklenmez'),
              AppConfirmLine.note('Abonelik bitenler arasına geçer.'),
            ]
          : [
              AppConfirmLine.removed(
                next == null
                    ? 'Bundan sonra ödeme beklenmez'
                    : '${DateText.dayMonth(next)} ödemesi ve sonrası '
                          'beklenmez',
              ),
              if (view.dueOpenCount > 0)
                AppConfirmLine.kept(
                  view.dueOpenCount == 1
                      ? 'Vadesi gelmiş 1 ödeme açık kalır; ödeyebilirsiniz'
                      : 'Vadesi gelmiş ${view.dueOpenCount} ödeme açık kalır; '
                            'ödeyebilirsiniz',
                ),
              const AppConfirmLine.kept("Geçmiş ödemeler İşlemler'de kalır"),
            ],
      confirmLabel: 'İptal ettim',
    );
    if (!confirmed || !context.mounted) return;
    await controller.endSubscription(view.plan.id);
  }

  /// Geçmişi olan plan da silinir (24 Kasım 2026): plan listelerden kalkar,
  /// ödenmiş kayıtları İşlemler'de kalır.
  Future<void> _delete(BuildContext context, RecurringPlanView view) async {
    final count = view.history.length;
    final subscription = view.plan.isSubscription;
    final open = view.allOpen.length;
    final confirmed = await AppConfirmDialog.show(
      context: context,
      destructive: true,
      subject: _subject(view),
      title: subscription ? 'Abonelik silinsin mi?' : 'Plan silinsin mi?',
      lines: [
        AppConfirmLine.removed(
          subscription
              ? 'Abonelik listelerden kalkar'
              : 'Plan listelerden kalkar',
        ),
        if (open > 0) AppConfirmLine.removed('Bekleyen $open vade silinir'),
        if (count > 0)
          AppConfirmLine.kept("Geçmiş $count ödeme İşlemler'de kalır"),
      ],
      confirmLabel: subscription ? 'Aboneliği sil' : 'Planı sil',
    );
    if (!confirmed || !context.mounted) return;
    final deleted = await controller.deleteRecurring(view.plan.id);
    if (deleted && context.mounted) Navigator.of(context).maybePop();
  }

  /// Onay panelinin başlığı: kimlik kartındaki logo ya da simge, ad ve
  /// `Abonelik · ₺59,99 · Her ayın 10'u`.
  AppConfirmSubject _subject(RecurringPlanView view) {
    final amount = view.plan.amount;
    return AppConfirmSubject(
      title: view.title,
      detail: [
        view.kindLabel,
        if (amount != null) MoneyText.format(amount, view.plan.currency),
        if (view.rhythmLine.isNotEmpty) view.rhythmLine,
      ].join(' · '),
      mark: RecurringMark(
        plan: view.plan,
        categoryName: view.categoryName,
        size: AppSizes.menuButton,
      ),
    );
  }
}

/// Planlananlar'ın `Planı görüntüle`si gibi dışarıdan açılış: sayfa kendi
/// verisini okur.
class RecurringPlanDetailHost extends StatefulWidget {
  const RecurringPlanDetailHost({
    required this.planId,
    required this.repository,
    this.financialDataChanges,
    super.key,
  });

  final String planId;
  final PlanningRepositoryContract repository;
  final FinancialDataChanges? financialDataChanges;

  @override
  State<RecurringPlanDetailHost> createState() =>
      _RecurringPlanDetailHostState();
}

class _RecurringPlanDetailHostState extends State<RecurringPlanDetailHost> {
  late final PlanningController _controller = PlanningController(
    widget.repository,
    financialDataChanges: widget.financialDataChanges,
  )..load();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RecurringPlanDetailPage(planId: widget.planId, controller: _controller);
}

/// Açık bir vade: üretilmiş bekleyen kalem ya da henüz üretilmemiş sıradaki
/// tarih (o zaman [occurrenceId] boştur ve plan + vade ile gerçekleşir).
class RecurringOpenDue {
  const RecurringOpenDue({
    required this.date,
    required this.amount,
    this.occurrenceId,
  });

  final String date;
  final String amount;
  final String? occurrenceId;
}

enum RecurringAction { pause, resume, endSubscription, delete }

class RecurringActionItem {
  const RecurringActionItem(this.kind, this.icon, this.label);

  final RecurringAction kind;
  final IconData icon;
  final String label;
}

/// Ayrıntının okuması: plan, kaynağı, açık vadeleri, geçmişi ve durumu.
class RecurringPlanView {
  const RecurringPlanView({
    required this.plan,
    required this.title,
    required this.categoryName,
    required this.sourceName,
    required this.open,
    required this.allOpen,
    required this.history,
    required this.today,
  });

  factory RecurringPlanView.of(
    RecurringTransactionItem plan,
    PlanningSnapshot snapshot,
    DateTime today,
  ) {
    final mine = snapshot.occurrences
        .where((item) => item.recurringTransactionId == plan.id)
        .toList();
    final pending = mine.where((item) => item.canRealize).toList()
      ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    final open = <RecurringOpenDue>[
      for (final item in pending)
        RecurringOpenDue(
          date: item.scheduledDate,
          amount: item.amount,
          occurrenceId: item.id,
        ),
    ];
    // Henüz üretilmemiş sıradaki vade: yalnız çalışan ve ücret üreten planda
    // ve bekleyen kalemlerle aynı gün değilse. Duraklatılan plan ve iptal
    // edilecek deneme vade üretmez.
    final next = plan.isActive && !plan.holdsForTrial
        ? plan.nextOccurrenceDate
        : null;
    final amount = plan.amount;
    if (next != null &&
        amount != null &&
        pending.every((item) => item.scheduledDate != next)) {
      open.add(RecurringOpenDue(date: next, amount: amount));
    }
    // Gecikenlerin hepsi ve gelecekteki yalnız ilk vade.
    final todayIso = _iso(today);
    final firstFuture = open.indexWhere(
      (due) => due.date.compareTo(todayIso) >= 0,
    );
    final shown = firstFuture < 0 ? open : open.sublist(0, firstFuture + 1);
    final history = mine.where((item) => item.status == 'realized').toList()
      ..sort((a, b) => b.scheduledDate.compareTo(a.scheduledDate));
    final category = snapshot.categories
        .where((item) => item.id == plan.categoryId)
        .firstOrNull
        ?.name;
    final source = [...snapshot.accounts, ...snapshot.creditCards]
        .where((item) => item.id == (plan.accountId ?? plan.creditCardId))
        .firstOrNull;
    return RecurringPlanView(
      plan: plan,
      title:
          plan.description ??
          category ??
          (plan.kind == 'income' ? 'Düzenli gelir' : 'Düzenli gider'),
      categoryName: category,
      sourceName: source?.name,
      open: shown,
      allOpen: open,
      history: history,
      today: today,
    );
  }

  final RecurringTransactionItem plan;
  final String title;
  final String? categoryName;
  final String? sourceName;
  final List<RecurringOpenDue> open;

  /// Bütün bekleyenler ve sıradaki vade; düzenlemenin seçenekleri.
  final List<RecurringOpenDue> allOpen;
  final List<RecurringOccurrenceItem> history;
  final DateTime today;

  bool get isIncome => plan.kind == 'income';
  bool get isCard => plan.creditCardId != null;

  /// Plan çalışıyor: ne duraklatılmış ne bitmiş.
  bool get isRunning => plan.isActive;

  bool get canEdit => !plan.isCompleted && !awaitsTrialAnswer;

  int? get _trialDaysLeft {
    final end = plan.trialEndsOn == null
        ? null
        : DateTime.tryParse(plan.trialEndsOn!);
    if (end == null) return null;
    return DateUtils.dateOnly(end).difference(DateUtils.dateOnly(today)).inDays;
  }

  /// Deneme sonucunun sorulduğu dönem (kullanıcı kararı, 26 Kasım 2026):
  /// hatırlatma gününden başlar, kullanıcı cevaplayana kadar sürer. Böylece
  /// hatırlatma gelince karar ücret başlamadan verilebilir.
  bool get awaitsTrialAnswer =>
      plan.isTrial &&
      plan.isActive &&
      (_trialDaysLeft ?? 0) <= (plan.trialReminderDays ?? 0);

  /// Deneme bitiş günü geçti.
  bool get trialEnded => (_trialDaysLeft ?? 0) < 0;

  /// Sorunun başlığı: `Deneme 18 Kasım günü bitti`, `Deneme yarın bitiyor`,
  /// `Deneme 18 Kasım'da bitiyor`.
  String get trialQuestionTitle {
    final end = plan.trialEndsOn!;
    if (trialEnded) return 'Deneme ${DateText.dayMonth(end)} günü bitti';
    final date = DateTime.parse(end);
    return switch (_trialDaysLeft) {
      0 => 'Deneme bugün bitiyor',
      1 => 'Deneme yarın bitiyor',
      _ => 'Deneme ${date.day} ${DateText.monthLocative(date.month)} bitiyor',
    };
  }

  /// Kartın tutar etiketi: `Abonelik`, kategori ya da `Gelir` / `Gider`.
  String get kindLabel => plan.isSubscription
      ? 'Abonelik'
      : categoryName ?? (isIncome ? 'Gelir' : 'Gider');

  /// Gri bölümün ödeme günü: `Her ayın 28'i` (ritmin ilk harfi büyük).
  String get rhythmLine {
    final rhythm = recurringRhythm(plan);
    return rhythm.isEmpty
        ? rhythm
        : '${rhythm[0].toUpperCase()}${rhythm.substring(1)}';
  }

  /// Kaynak hücresinin başlığı: `Kaynak · Şahsi` (kapsam görünüyorsa).
  String sourceTitle(String label, {required bool showScope}) {
    final scope = switch (plan.scope) {
      'business' => 'İşletme',
      'personal' => 'Şahsi',
      _ => null,
    };
    return showScope && scope != null ? '$label · $scope' : label;
  }

  /// Tutar rengi Planlananlar'ın kuralıdır: gelir yeşil, karta yansıyan
  /// mavi, hesaptan ödeme renksiz.
  AppMoneyEffect? get amountEffect => isIncome
      ? AppMoneyEffect.income
      : isCard
      ? AppMoneyEffect.neutral
      : null;

  Widget? get strip {
    if (plan.isPaused) {
      return const RecurringStrip(
        kind: RecurringStripKind.paused,
        text: 'Duraklatıldı',
      );
    }
    if (plan.isCompleted) {
      return RecurringStrip(
        kind: RecurringStripKind.paused,
        text: plan.isSubscription ? 'İptal edildi' : 'Tamamlandı',
      );
    }
    final days = _trialDaysLeft;
    if (plan.isTrial && days != null && days >= 0) {
      final left = switch (days) {
        0 => 'bugün bitiyor',
        1 => 'yarın bitiyor',
        _ => '$days gün kaldı',
      };
      return RecurringStrip(
        kind: RecurringStripKind.trial,
        text: 'Ücretsiz deneme · $left',
      );
    }
    if (plan.endDate case final end?) {
      return RecurringStrip(
        kind: RecurringStripKind.ending,
        text: 'Son vade · ${DateText.dayMonthYear(end)}',
      );
    }
    return null;
  }

  String get dueTitle => plan.isTrial ? 'Sıradaki' : 'Açık vadeler';

  /// Vadesi gelmiş (bugün ya da önce) açık vadeler: abonelik iptal edilse
  /// de ödenebilir kalırlar; yalnız bugünden sonrakiler silinir.
  int get dueOpenCount {
    final todayIso = _iso(today);
    return allOpen.where((due) => due.date.compareTo(todayIso) <= 0).length;
  }

  /// Bugünden sonraki ilk açık vade (iptal onayının cümlesi).
  String? get nextFutureDue {
    final todayIso = _iso(today);
    return allOpen
        .where((due) => due.date.compareTo(todayIso) > 0)
        .firstOrNull
        ?.date;
  }

  /// Zaman çizelgesinin satırları. Denemede ilk ücretli dönem (ya da iptal
  /// edilecekse deneme bitişi) eylemsiz gösterilir: deneme sürerken ödenecek
  /// bir şey yoktur.
  List<RecurringDueRowData> dueRows(void Function(RecurringOpenDue) onPay) {
    if (plan.isTrial && plan.trialEndsOn != null) {
      final keep = !plan.holdsForTrial;
      return [
        RecurringDueRowData(
          date: keep
              ? (open.firstOrNull?.date ?? plan.trialEndsOn!)
              : plan.trialEndsOn!,
          title: keep ? 'İlk ücretli dönem' : 'Deneme bitişi',
          status: keep ? 'Devam edeceğim dediniz' : 'İptal edeceğim dediniz',
          late: false,
          amount: keep ? (open.firstOrNull?.amount ?? plan.amount) : null,
        ),
      ];
    }
    final todayIso = _iso(today);
    return [
      for (final due in open)
        RecurringDueRowData(
          date: due.date,
          title:
              '${DateText.months[DateTime.parse(due.date).month - 1]} '
              '${plan.isSubscription ? 'ödemesi' : 'vadesi'}',
          status: dueStatus(due.date, today),
          late: due.date.compareTo(todayIso) < 0,
          amount: due.amount,
          action: isIncome ? 'Tahsil ettim' : 'Ödedim',
          onTap: () => onPay(due),
        ),
    ];
  }

  /// Yönetim listesi. Plan: duraklat/sürdür ve sil; abonelik: iptal ettim ve
  /// sil (abonelikte duraklatma yoktur); deneme bitince ya da biten planda
  /// yalnız sil. Bitiş tarihi Düzenle'dedir.
  List<RecurringActionItem> get actions {
    final subscription = plan.isSubscription;
    final delete = RecurringActionItem(
      RecurringAction.delete,
      Icons.delete_outline,
      subscription ? 'Aboneliği sil' : 'Planı sil',
    );
    if (awaitsTrialAnswer || plan.isCompleted) return [delete];
    if (subscription && plan.isActive) {
      return [
        RecurringActionItem(
          RecurringAction.endSubscription,
          Icons.event_busy_outlined,
          plan.isTrial ? 'Denemeyi iptal ettim' : 'Aboneliği iptal ettim',
        ),
        delete,
      ];
    }
    return [
      if (plan.isActive)
        RecurringActionItem(
          RecurringAction.pause,
          Icons.pause_circle_outline,
          subscription ? 'Takibi duraklat' : 'Planı duraklat',
        )
      else
        RecurringActionItem(
          RecurringAction.resume,
          Icons.play_circle_outline,
          subscription ? 'Takibi sürdür' : 'Planı sürdür',
        ),
      delete,
    ];
  }

  static String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}

/// Deneme bitince kartın altında sorulan soru (GPT'nin 16. panosu): sonuç
/// verilene kadar sıradaki dönem gösterilmez.
class _TrialQuestion extends StatelessWidget {
  const _TrialQuestion({
    required this.view,
    required this.enabled,
    required this.onContinue,
    required this.onCancelled,
    required this.onLater,
  });

  final RecurringPlanView view;
  final bool enabled;
  final VoidCallback onContinue;
  final VoidCallback onCancelled;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              AppSpacing.medium,
              AppSpacing.medium,
              AppSpacing.small,
            ),
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    view.trialQuestionTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xxSmall),
                  Text(
                    'Abonelik devam ediyor mu?',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          RecurringManageRow(
            icon: Icons.check_circle_outline,
            label: 'Ücretli devam ediyor',
            onTap: enabled ? onContinue : null,
          ),
          const Divider(height: 1, indent: RecurringManageRow.dividerIndent),
          RecurringManageRow(
            icon: Icons.event_busy_outlined,
            label: 'İptal ettim',
            onTap: enabled ? onCancelled : null,
          ),
          const Divider(height: 1, indent: RecurringManageRow.dividerIndent),
          RecurringManageRow(
            icon: Icons.schedule,
            label: 'Henüz bakmadım',
            onTap: onLater,
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.items, this.onOpen});

  final List<RecurringOccurrenceItem> items;

  /// Satıra dokununca ödemenin ayrıntısı; boşsa satır yalnız okunur.
  final ValueChanged<RecurringOccurrenceItem>? onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RecurringRowsCard(
      children: [
        for (final item in items)
          MergeSemantics(
            child: InkWell(
              onTap: onOpen == null ? null : () => onOpen!(item),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.button + 4,
                ),
                child: Padding(
                  // Ok, yönetim satırlarınınkiyle aynı hizada biter (sağ 12).
                  padding: EdgeInsets.only(
                    left: AppSpacing.medium,
                    right: onOpen == null
                        ? AppSpacing.medium
                        : AppSpacing.compact,
                    top: AppSpacing.small,
                    bottom: AppSpacing.small,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateText.dayMonthYear(item.scheduledDate),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                      AppMoneyText(
                        amount: item.amount,
                        currency: item.currency,
                        size: AppMoneySize.row,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (onOpen != null) ...[
                        const SizedBox(width: AppSpacing.xSmall),
                        Icon(
                          Icons.chevron_right,
                          color: AppSurfaces.of(context).inkMuted,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HistoryPage extends StatelessWidget {
  const _HistoryPage({required this.title, required this.history, this.onOpen});

  final String title;
  final List<RecurringOccurrenceItem> history;
  final ValueChanged<RecurringOccurrenceItem>? onOpen;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: 'Geçmiş ödemeler',
            onBack: () => Navigator.maybePop(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppPageInsets.edge,
              0,
              AppPageInsets.edge,
              AppSpacing.small,
            ),
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppSurfaces.of(context).inkMuted,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: AppPageInsets.fullBleedList,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppPageInsets.edge,
                  ),
                  child: _HistoryCard(items: history, onOpen: onOpen),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Başlığın yıldızı. Planda tek dokunuşla Tekrarlayanlar şeridi; abonelikte
/// iki şerit ayrı seçildiği için dokununca iki satırlı menü açılır (pano 51
/// A'nın menüsü, D'nin yeri). Yıldız, kayıt bir şeritte bile yıldızlıysa
/// doludur.
///
/// Yıldız değişince bir an büyüyüp yerine döner (kullanıcı kararı, 27 Kasım
/// 2026): göz dokunulan yerdeyken "oldu" bilgisini orada alır; bildirim altta
/// kalır ve ek bilgiyi söyler. "Animasyonları kapat" açıksa hareket yoktur.
class RecurringStarAction extends StatefulWidget {
  const RecurringStarAction({
    required this.plan,
    required this.enabled,
    required this.onToggle,
    super.key,
  });

  final RecurringTransactionItem plan;
  final bool enabled;
  final ValueChanged<SummaryStrip> onToggle;

  static const double _menuWidth = 260;

  @override
  State<RecurringStarAction> createState() => _RecurringStarActionState();
}

class _RecurringStarActionState extends State<RecurringStarAction>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.25,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.25,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 60,
    ),
  ]).animate(_pulse);

  static bool _starredOf(RecurringTransactionItem plan) =>
      plan.isStarredInRecurring ||
      (plan.isSubscription && plan.isStarredInSubscriptions);

  @override
  void didUpdateWidget(RecurringStarAction old) {
    super.didUpdateWidget(old);
    final changed =
        old.plan.isStarredInRecurring != widget.plan.isStarredInRecurring ||
        old.plan.isStarredInSubscriptions !=
            widget.plan.isStarredInSubscriptions;
    if (changed && !MediaQuery.of(context).disableAnimations) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final enabled = widget.enabled;
    final onToggle = widget.onToggle;
    final starred = _starredOf(plan);
    Widget button(VoidCallback onPressed, {String? tooltip}) => IconButton(
      tooltip: tooltip,
      onPressed: enabled ? onPressed : null,
      icon: ScaleTransition(
        scale: _scale,
        child: Icon(
          starred ? Icons.star_rounded : Icons.star_outline_rounded,
          color: starred ? AppFinanceColors.of(context).neutral : null,
        ),
      ),
    );
    if (!plan.isSubscription) {
      return button(
        () => onToggle(SummaryStrip.recurring),
        tooltip: plan.isStarredInRecurring
            ? 'Şeritten kaldır'
            : 'Şeritte göster',
      );
    }
    final width = MediaQuery.sizeOf(context).width;
    return AppAnimatedMenu(
      menuWidth: RecurringStarAction._menuWidth,
      menuScreenLeft:
          width - RecurringStarAction._menuWidth - AppSpacing.medium,
      expectedHeight: 140,
      builder: (context, open, toggle) =>
          button(toggle, tooltip: 'Özet şeridinde göster'),
      menuBuilder: (context, close) {
        final theme = Theme.of(context);
        final surfaces = AppSurfaces.of(context);
        final blue = AppFinanceColors.of(context).neutral;
        Widget row(SummaryStrip strip) {
          final on = plan.isStarredIn(strip);
          return Semantics(
            button: true,
            selected: on,
            child: InkWell(
              onTap: () {
                close();
                onToggle(strip);
              },
              child: SizedBox(
                height: AppSizes.button,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.medium,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        on ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: on ? blue : surfaces.inkMuted,
                      ),
                      const SizedBox(width: AppSpacing.compact),
                      Expanded(
                        child: Text(
                          strip.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xSmall),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium,
                  AppSpacing.small,
                  AppSpacing.medium,
                  AppSpacing.xSmall,
                ),
                child: Text(
                  'Özet şeridinde göster',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: surfaces.inkMuted,
                  ),
                ),
              ),
              row(SummaryStrip.recurring),
              row(SummaryStrip.subscriptions),
            ],
          ),
        );
      },
    );
  }
}
