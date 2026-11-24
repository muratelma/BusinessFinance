import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/launch_signals.dart';
import '../../../core/routing/app_locations.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_scope_selector.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../account/presentation/account_status_controller.dart';
import '../../activities/data/planned_activity_models.dart';
import '../../planning/data/planning_models.dart';
import '../data/dashboard_models.dart';
import 'dashboard_sections.dart';
import 'dashboard_view_model.dart';
import '../../../core/theme/app_typography.dart';

/// Özet: ayın akışı (gelir, gider, net, kategori, bütçe, yaklaşanlar) ve şu
/// anki durum (varlık, hesap bakiyeleri).
///
/// Kapsam değişince akış bölümleri o kapsama göre sunucudan yeniden okunur;
/// varlık durumu ve hesap bakiyeleri tek havuzdur ve değişmez (ADR 0013).
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();
    final status = context.watch<AccountStatusController?>();
    final state = _stateView(viewModel);
    // Açılış perdesi Özet'in ilk verisini bekler; boş bir yükleme ekranına
    // açılmasın diye. Veri geldi ya da hata gösteriliyor: perde kalkabilir.
    if (!(viewModel.isLoading && !viewModel.hasLoaded) &&
        !LaunchHandoff.contentReady.value) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => LaunchHandoff.contentReady.value = true,
      );
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppPageHeader(
              title: 'Özet',
              actions: [
                // Hesabın kapısı: e-postanın durumu avatarın köşesinde
                // (doğrulanmamış kırmızı nokta, doğrulanmış yeşil tik).
                // 40 dp: 26 punto başlığın yanında büyük uygulamaların
                // (App Store, Google uygulamaları) dengesi; 32 dp küçük
                // kalıyordu (9 Kasım 2026). Kenarı başlıkla simetrik 16 dp.
                IconButton(
                  tooltip: status?.needsEmailVerification ?? false
                      ? 'Hesabım, e-posta doğrulanmadı'
                      : status?.emailVerified ?? false
                      ? 'Hesabım, e-posta doğrulandı'
                      : 'Hesabım',
                  padding: const EdgeInsets.all(AppSpacing.xSmall),
                  onPressed: () => context.push(accountLocation),
                  icon: AppAvatar(
                    initials: status?.initials ?? '',
                    size: 40,
                    status: status?.needsEmailVerification ?? false
                        ? AppAvatarStatus.unverified
                        : status?.emailVerified ?? false
                        ? AppAvatarStatus.verified
                        : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
              ],
            ),
            // Anahtar kaydırılan gövdenin **dışında**: uygulamanın tek kapsam
            // denetimi bu ve yükleme, hata ya da boş durumda da yerinde durur.
            if (viewModel.isScopeVisible)
              Padding(
                padding: AppPageInsets.headerControl,
                child: AppScopeSwitch(
                  value: viewModel.scope,
                  onChanged: (value) =>
                      context.read<DashboardViewModel>().selectScope(value),
                ),
              ),
            Expanded(child: state ?? _buildReport(context, viewModel)),
          ],
        ),
      ),
    );
  }

  Widget _buildReport(BuildContext context, DashboardViewModel viewModel) {
    final report = viewModel.report!;
    final advanced = viewModel.advanced;
    final budgets = advanced?.budgetVariances ?? const <BudgetVarianceItem>[];
    void openBudgets() => context.push(
      '$budgetsLocation?year=${report.year}&month=${report.month}',
    );
    final asOf = viewModel.plannedAsOf ?? viewModel.today;
    final start = asOf.toIso8601String().substring(0, 10);
    final end = DateTime(
      asOf.year,
      asOf.month,
      asOf.day + 6,
    ).toIso8601String().substring(0, 10);
    void openWeek({bool overdue = false}) => context.push(
      Uri(
        path: plannedLocation,
        queryParameters: {'asOf': start, if (overdue) 'overdue': 'true'},
      ).toString(),
    );
    void openCategories() => context.push(
      Uri(
        path: categorySummaryLocation,
        queryParameters: {
          'year': '${report.year}',
          'month': '${report.month}',
          'scope': ?viewModel.scope?.apiValue,
        },
      ).toString(),
    );

    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: ListView(
        padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
        children: [
          _MonthStepper(
            label: DateText.monthYear(report.year, report.month),
            onPrevious: viewModel.previousMonth,
            onNext: viewModel.nextMonth,
          ),
          // Gecikme varsa ekranın söylemesi gereken ilk şey odur; yokken
          // şerit hiç çizilmez.
          if (viewModel.overdue.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.small,
                bottom: AppSpacing.medium,
              ),
              child: _OverdueBand(
                items: viewModel.overdue,
                onOpen: () => openWeek(overdue: true),
              ),
            )
          else
            const SizedBox(height: AppSpacing.small),
          _HeroCard(viewModel: viewModel, report: report, advanced: advanced),

          DashboardBlock(
            title: 'Kategori giderleri',
            onOpen: openCategories,
            count: report.categoryExpenses.isEmpty
                ? null
                : '${report.categoryExpenses.length} kategori',
            child: DashboardCategoryCard(
              report: report,
              onOpen: openCategories,
              isCurrentMonth:
                  report.year == viewModel.today.year &&
                  report.month == viewModel.today.month,
            ),
          ),
          if (advanced != null)
            DashboardBlock(
              title: 'Bütçeler',
              count: budgets.isEmpty ? null : '${budgets.length} bütçe',
              onOpen: openBudgets,
              child: DashboardBudgetRings(
                items: budgets,
                currency: advanced.currency,
                onOpen: openBudgets,
              ),
            ),
          DashboardBlock(
            title: viewModel.upcomingHiddenCount > 0
                ? 'Sıradaki 4 vade'
                : 'Yaklaşanlar',
            count: DateText.dayRangeShort(start, end),
            onOpen: () => openWeek(),
            child: viewModel.plannedReadFailed
                ? const AppCard(child: Text('Haftanın vadeleri okunamadı.'))
                : DashboardUpcomingCard(
                    items: viewModel.upcoming,
                    paymentCount: viewModel.upcomingPaymentCount,
                    unknownCount: viewModel.unknownAmountCount,
                    total: viewModel.upcomingOutgoingTotal,
                    currency: report.currency,
                    today: asOf,
                    onOpen: () => openWeek(),
                  ),
          ),
          if (advanced != null)
            DashboardBlock(
              title: 'Varlık durumu',
              child: DashboardNetWorthCard(
                report: advanced,
                showScopeNote: viewModel.scope != null,
                today: viewModel.today,
                // Yoldaki paranın ayrıntısı ve `Hesaba geçenleri işaretle`
                // Kasa'nın POS bölümündedir; sayfa oraya kaydırılmış açılır.
                onOpenTransit: () => context.push('$cashLocation?tab=transit'),
              ),
            ),
          DashboardBlock(
            title: 'Hesap bakiyeleri',
            count: DashboardAccountBalances.activeCount(report) == 0
                ? null
                : '${DashboardAccountBalances.activeCount(report)} hesap',
            onOpen: () => context.push(accountsLocation),
            child: DashboardAccountBalances(
              report: report,
              onOpen: () => context.push(accountsLocation),
            ),
          ),
        ],
      ),
    );
  }
}

extension on DashboardPage {
  Widget? _stateView(DashboardViewModel viewModel) {
    if (viewModel.isLoading && viewModel.report == null) {
      return const AppLoadingView(message: 'Finansal özet yükleniyor');
    }
    if (viewModel.error case final error?) {
      if (error.isUnauthorized) return const AppUnauthorizedView();
      return AppErrorView(message: error.message, onRetry: viewModel.load);
    }
    if (viewModel.report == null) {
      // Yükleme bitti, hata yok ama rapor da yok: boş durum değil, hatadır.
      return AppErrorView(
        message: 'Finansal özet alınamadı.',
        onRetry: viewModel.load,
      );
    }
    return null;
  }
}

/// Ay seçici: solda dönem (bölüm başlığı ölçeğinde), sağda iki ok.
class _MonthStepper extends StatelessWidget {
  const _MonthStepper({
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        // Okların glifi sayfa kenarına hizalansın diye dokunma alanı sağa
        // taşar; metin yerinde kalır.
        Transform.translate(
          offset: const Offset(AppSpacing.compact, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Önceki ay',
                onPressed: onPrevious,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Sonraki ay',
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Gecikmiş ödemelerin uyarı şeridi: sayı ve en eski vade. Dokununca
/// Planlananlar açılır.
///
/// **Tutar toplamı yok.** Şeridin taşıdığı bilgi sayı ve en eski vade: ikisi de
/// sayma işidir, para aritmetiği değil. Yalnız ödeme **yükümlülükleri**
/// sayılır; bunu sunucu işaretler.
class _OverdueBand extends StatelessWidget {
  const _OverdueBand({required this.items, required this.onOpen});

  final VoidCallback onOpen;

  final List<PlannedActivity> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppFinanceColors.of(context);
    final oldest = items
        .map((item) => item.dueDate)
        .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final foreground = colors.onExpenseContainer;
    final radius = BorderRadius.circular(AppRadius.card);

    return Semantics(
      container: true,
      liveRegion: true,
      button: true,
      label:
          '${items.length} gecikmiş ödeme var. '
          'En eskisinin vadesi ${DateText.dayMonth(oldest)}. '
          'Onaylanana kadar kayda geçmez. Planlananları açar.',
      child: ExcludeSemantics(
        child: Material(
          color: colors.expenseContainer,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onOpen,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium,
                  AppSpacing.small,
                  AppSpacing.small,
                  AppSpacing.small,
                ),
                child: Row(
                  children: [
                    // Renk tek başına anlam taşımaz: ikon ve metin de var.
                    Icon(
                      Icons.warning_amber_outlined,
                      size: 20,
                      color: foreground,
                    ),
                    const SizedBox(width: AppSpacing.small),
                    // Dar ekranda iki parça yan yana sığmazsa tarih tek başına
                    // yazılır; hiçbir parça alt satıra tek kelime bırakmaz
                    // (kullanıcı, 11 Kasım 2026).
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final countStyle = theme.textTheme.titleSmall
                              ?.copyWith(
                                fontSize: AppTextSizes.compact,
                                height: 1.3,
                                color: foreground,
                              );
                          final dateStyle = theme.textTheme.bodyMedium
                              ?.copyWith(height: 1.3, color: foreground);
                          final scaler = MediaQuery.textScalerOf(context);
                          double widthOf(String text, TextStyle? style) {
                            final painter = TextPainter(
                              text: TextSpan(text: text, style: style),
                              textDirection: TextDirection.ltr,
                              textScaler: scaler,
                              maxLines: 1,
                            )..layout();
                            final width = painter.width;
                            painter.dispose();
                            return width;
                          }

                          final count = '${items.length} gecikmiş ödeme';
                          final date = DateText.dayMonth(oldest);
                          final long = 'En eskisi $date';
                          final room =
                              constraints.maxWidth -
                              widthOf(count, countStyle) -
                              AppSpacing.small;
                          final fitsLong = widthOf(long, dateStyle) <= room;
                          final fitsDate = widthOf(date, dateStyle) <= room;
                          final countText = Text(count, style: countStyle);
                          return Row(
                            children: [
                              // Büyük yazıda ikisi de sığmaz; eski bölüşüm kalır.
                              if (fitsDate)
                                countText
                              else
                                Flexible(child: countText),
                              const SizedBox(width: AppSpacing.small),
                              Expanded(
                                child: Text(
                                  fitsLong || !fitsDate ? long : date,
                                  textAlign: TextAlign.right,
                                  maxLines: fitsDate ? 1 : 2,
                                  style: dateStyle,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    // Ok tarihe yapışık duruyordu (kullanıcı, 30 Eylül).
                    const SizedBox(width: AppSpacing.small),
                    Icon(Icons.chevron_right, size: 22, color: foreground),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ayın gelir, gider ve neti tek kartta.
///
/// Üstte gelir ve gider satırları, kalın bir çizgi, altında net (hero).
/// Kapsam boyutu görünür ve anahtar `Hepsi`'deyse net kartının altında
/// işletme neti ile şahsi taraf ayrı satırlarda durur; üçü de sunucudan gelir
/// (`scopeBreakdown`), istemci çıkarma yapmaz.
class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.viewModel,
    required this.report,
    required this.advanced,
  });

  final DashboardViewModel viewModel;
  final DashboardReport report;
  final AdvancedReport? advanced;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final breakdown = viewModel.isScopeVisible && viewModel.scope == null
        ? report.scopeBreakdown
        : null;
    final caption = viewModel.scope == null ? _netCaption(advanced) : null;

    return AppCard(
      key: const ValueKey('dashboard-hero'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.step20,
        AppSpacing.medium,
        AppSpacing.step20,
        AppSpacing.step20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FlowLine(
            key: const ValueKey('dashboard-summary-Gelir'),
            label: 'Gelir',
            icon: Icons.south_west,
            tone: AppStatusTone.income,
            effect: AppMoneyEffect.income,
            amount: report.totalIncome,
            currency: report.currency,
          ),
          _FlowLine(
            key: const ValueKey('dashboard-summary-Gider'),
            label: 'Gider',
            icon: Icons.north_east,
            tone: AppStatusTone.expense,
            effect: AppMoneyEffect.expense,
            amount: report.totalExpense,
            currency: report.currency,
          ),
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.small,
              bottom: AppSpacing.medium,
            ),
            child: Container(height: 1, color: surfaces.ink),
          ),
          Semantics(
            key: const ValueKey('dashboard-summary-Net'),
            container: true,
            label:
                '${_netLabel(viewModel.scope)}: '
                '${MoneyText.format(report.net, report.currency)}'
                '${caption == null ? '' : '. ${caption.text}'}',
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: AppSpacing.compact,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.small,
                        ),
                        child: Text(
                          _netLabel(viewModel.scope),
                          style: theme.textTheme.titleSmall?.copyWith(
                            height: 1.3,
                          ),
                        ),
                      ),
                      AppMoneyText(
                        amount: report.net,
                        currency: report.currency,
                        size: AppMoneySize.hero,
                      ),
                    ],
                  ),
                  if (caption != null) _caption(context, caption),
                ],
              ),
            ),
          ),
          if (breakdown != null) ...[
            const SizedBox(height: AppSpacing.medium),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.xSmall,
              ),
              decoration: BoxDecoration(
                color: surfaces.cardMuted,
                borderRadius: BorderRadius.circular(AppRadius.field),
              ),
              child: Column(
                children: [
                  _SplitLine(
                    key: const ValueKey('dashboard-summary-Business'),
                    icon: Icons.storefront_outlined,
                    label: 'İşletme neti',
                    amount: breakdown.business.net,
                    currency: report.currency,
                  ),
                  Divider(height: 1, thickness: 1, color: surfaces.border),
                  _SplitLine(
                    key: const ValueKey('dashboard-summary-Personal'),
                    icon: Icons.person_outline,
                    label: _netLabel(TransactionScope.personal),
                    amount: breakdown.personal.net,
                    currency: report.currency,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Geçen ayla karşılaştırma satırı: sağa yaslı, eğilim ikonuyla.
  Widget _caption(
    BuildContext context,
    ({String text, IconData? trend}) caption,
  ) {
    final surfaces = AppSurfaces.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.small),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (caption.trend != null) ...[
            Icon(caption.trend, size: 18, color: surfaces.inkMuted),
            const SizedBox(width: AppSpacing.small),
          ],
          Flexible(
            child: Text(
              caption.text,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  /// Anahtarın konumuna göre netin adı; "kâr" değil — muhasebe kârı satılan
  /// malın maliyetini ister ve ürün sınırının dışındadır.
  static String _netLabel(TransactionScope? scope) => switch (scope) {
    null => 'Bu ayın neti',
    TransactionScope.business => 'İşletme neti',
    TransactionScope.personal => 'Şahsi net',
  };

  /// Geçen ayla karşılaştırma. Fark sunucudan gelir (`netChange`); eski
  /// sunucu göndermiyorsa satır açıklamaya döner.
  static ({String text, IconData? trend})? _netCaption(
    AdvancedReport? advanced,
  ) {
    final change = advanced?.netChange;
    if (advanced == null || change == null) {
      return (text: 'Gelir eksi gider', trend: null);
    }
    if (double.tryParse(change) == 0) {
      return (text: 'Geçen ayla aynı', trend: Icons.trending_flat);
    }
    final worse = MoneyText.isNegative(change);
    final amount = MoneyText.format(
      MoneyText.unsigned(change),
      advanced.currency,
    );
    return (
      text: 'Geçen aya göre $amount ${worse ? 'daha düşük' : 'daha iyi'}',
      trend: worse ? Icons.trending_down : Icons.trending_up,
    );
  }
}

/// Hero kartın gelir veya gider satırı: 32'lik rol kapsülü, ad, işaretli
/// tutar.
class _FlowLine extends StatelessWidget {
  const _FlowLine({
    required this.label,
    required this.icon,
    required this.tone,
    required this.effect,
    required this.amount,
    required this.currency,
    super.key,
  });

  final String label;
  final IconData icon;
  final AppStatusTone tone;
  final AppMoneyEffect effect;
  final String amount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: ${MoneyText.format(amount, currency)}',
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              AppIconCapsule(icon: icon, tone: tone, size: 32),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: _LabelAndAmount(
                  label: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  amount: AppMoneyText(
                    amount: amount,
                    currency: currency,
                    effect: effect,
                    signed: true,
                    size: AppMoneySize.row,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `Hepsi` konumunda netin iki tarafı: işletme neti ve şahsi taraf.
class _SplitLine extends StatelessWidget {
  const _SplitLine({
    required this.icon,
    required this.label,
    required this.amount,
    required this.currency,
    super.key,
  });

  final IconData icon;
  final String label;
  final String amount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      container: true,
      label: '$label: ${MoneyText.format(amount, currency)}',
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(icon, size: 20, color: surfaces.inkMuted),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: _LabelAndAmount(
                  label: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  amount: AppMoneyText(
                    amount: amount,
                    currency: currency,
                    size: AppMoneySize.row,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ad ve tutar yan yana; büyük yazıda tutar adın altına, sağa iner.
class _LabelAndAmount extends StatelessWidget {
  const _LabelAndAmount({required this.label, required this.amount});

  final Widget label;
  final Widget amount;

  @override
  Widget build(BuildContext context) {
    if (context.usesLargeText) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xSmall),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label,
            Align(alignment: Alignment.centerRight, child: amount),
          ],
        ),
      );
    }
    return Row(
      children: [
        Expanded(child: label),
        const SizedBox(width: AppSpacing.small),
        amount,
      ],
    );
  }
}
