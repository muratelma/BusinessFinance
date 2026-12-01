import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import 'package:provider/provider.dart';

import '../../../core/presentation/cancelled_visibility.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_filter_menu.dart';
import '../../../core/widgets/app_filter_strip.dart';
import '../../../core/widgets/app_first_use_view.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../data/activity_models.dart';
import '../data/activity_repository.dart';
import '../data/planned_activity_models.dart';
import 'activity_controller.dart';
import '../../day_close/data/day_close_repository.dart';
import '../../pos/data/pos_repository.dart';
import 'show_activity_detail.dart';
import '../../finance_pages/data/finance_page_repository.dart';
import 'activity_filter_sheet.dart';
import 'activity_tile.dart';
import '../../../core/theme/app_typography.dart';

/// The unified history: every realized movement in one chronological list,
/// whichever write model produced it.
///
/// Tasarım teslimi (27 Eylül 2026): arama alanı, tür çipleri, planlananlar
/// şeridi ve güne göre gruplu akış. Gün başlığı kaydırırken üstte durur; her
/// günün kayıtları tam genişlik beyaz bir blokta, ayırıcı yazının
/// başladığı yerden.
class ActivityFeedPage extends StatefulWidget {
  const ActivityFeedPage({
    required this.repository,
    super.key,
    this.changes,
    this.onCreateTransaction,
    this.onShowPlanned,
    this.scopeController,
    this.posRepository,
    this.pageRepository,
    this.dayCloseRepository,
    this.now,
    this.initialAccountId,
    this.initialAccountName,
    this.initialDateRange,
  });

  /// Açılışta uygulanan süzgeç (Kasa'nın girdi/çıktısı: `Kasa · Bugün`).
  final String? initialAccountId;
  final String? initialAccountName;
  final ActivityDateRange? initialDateRange;

  /// Gün sonundan gelen kaydın ayrıntısı gün sonunu (ve geri almayı) bu
  /// depodan açar. Verilmezse eylem çizilmez.
  final DayCloseRepositoryContract? dayCloseRepository;

  final ActivityRepositoryContract repository;
  final FinancialDataChanges? changes;

  /// Yatış satırı kendi ayrıntısını (kapattığı tahsilatlar, kesinti, geri
  /// alma) bu depodan okur. Verilmezse satır genel ayrıntı panelinde açılır.
  final PosRepositoryContract? posRepository;
  final FinancePageRepositoryContract? pageRepository;

  /// Uygulama genelindeki kapsam anahtarı. Bu ekran anahtarı **değiştirmez**,
  /// yalnız uygular ve başlığında yazar; tek anahtar Özet ekranındadır.
  final ScopeController? scopeController;
  final VoidCallback? onCreateTransaction;
  final VoidCallback? onShowPlanned;

  /// Gün başlıklarındaki `Bugün` / `Dün` bu güne göre yazılır.
  final DateTime Function()? now;

  @override
  State<ActivityFeedPage> createState() => _ActivityFeedPageState();
}

class _ActivityFeedPageState extends State<ActivityFeedPage> {
  late final ActivityController _controller;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _controller = ActivityController(
      widget.repository,
      financialDataChanges: widget.changes,
      scopeController: widget.scopeController,
      cancelledVisibility: context.read<CancelledVisibility?>(),
    );
    if (widget.initialAccountId != null || widget.initialDateRange != null) {
      _controller.filter = _controller.filter.copyWith(
        accountId: widget.initialAccountId,
        dateRange: widget.initialDateRange,
      );
    }
    _accountNames = {
      ?widget.initialAccountId: widget.initialAccountName ?? 'Hesap',
    };
    _scrollController.addListener(_handleScroll);
    _controller.load();
    _loadPlannedSummary();
  }

  PlannedActivityPage? _planned;

  /// The summary is a separate, small read. It must not block or fail the
  /// history: a planned outage should not empty the list of what already
  /// happened.
  Future<void> _loadPlannedSummary() async {
    try {
      final page = await widget.repository.listPlanned(
        horizon: PlannedHorizon.month,
        scope: widget.scopeController?.scope,
      );
      if (mounted) setState(() => _planned = page);
    } on Exception {
      if (mounted) setState(() => _planned = null);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _controller.loadMore();
    }
  }

  /// Arama yazarken her tuşta istek gitmez; kısa bir duraklamadan sonra
  /// sunucuda aranır.
  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _controller.search(text),
    );
    setState(() {});
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    _controller.search('');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Column(
            children: [
              // Aktif kapsam başlıkta yazılı durur: bu liste bölünen bir okuma
              // ve filtrenin açık olduğu ekranda görünmezse eksik liste, kayıp
              // kayıt gibi okunur.
              AppPageHeader(
                title: _controller.scope == null
                    ? 'İşlemler'
                    : 'İşlemler · ${_controller.scope!.label}',
                actions: [
                  IconButton(
                    onPressed: _openFilters,
                    tooltip: 'Gelişmiş filtre',
                    icon: Icon(
                      _controller.filter.hasAdvancedFilters
                          ? Icons.filter_alt
                          : Icons.tune,
                    ),
                  ),
                ],
              ),
              if (_controller.unauthorized)
                const Expanded(child: AppUnauthorizedView())
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.medium,
                    0,
                    AppSpacing.medium,
                    0,
                  ),
                  child: _SearchField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onClear: _clearSearch,
                  ),
                ),
                _QuickFilterBar(
                  selected: _controller.filter.quickFilter,
                  onSelected: _controller.selectQuickFilter,
                ),
                if (_controller.isStale) const _StaleBanner(),
                Expanded(child: _buildList(context)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _plannedStrip() => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.medium,
      AppSpacing.xSmall,
      AppSpacing.medium,
      0,
    ),
    child: _PlannedStrip(
      count: _planned!.totalCount,
      hasAttention: _planned!.items.any((item) => item.needsAttention),
      onTap: widget.onShowPlanned!,
    ),
  );

  /// Arama, hızlı süzgeç ya da gelişmiş süzgeç: herhangi biri açıkken boş
  /// liste "kayıt yok" değil, "sonuç yok" demektir. Kapsam istisnadır
  /// (kullanıcı kararı, 11 Kasım 2026): Özet'ten `İşletme` ya da `Şahsi`
  /// seçilerek gelindiğinde de boş liste ilk kullanım olarak çizilir.
  bool get _hasAnyFilter =>
      _controller.filter.search != null ||
      _controller.filter.quickFilter != ActivityQuickFilter.all ||
      _controller.filter.hasAdvancedFilters;

  /// Açık filtrelerin ekrandaki adları, boş durumun cümlesi için. Yeni bir
  /// filtre eklendiğinde buraya bir satır girer.
  List<String> get _filterNames {
    final filter = _controller.filter;
    return [
      if (filter.quickFilter != ActivityQuickFilter.all)
        filter.quickFilter.label,
      if (filter.dateRange != ActivityDateRange.all) filter.dateRange.label,
      if (filter.effect case final effect?)
        switch (effect) {
          ActivityEffect.income => 'Gelir',
          ActivityEffect.expense => 'Gider',
          ActivityEffect.neutral => 'Para hareketi',
        },
      if (filter.accountId case final id?) _accountNames[id] ?? 'Hesap',
      if (filter.creditCardId != null) 'Kart',
      if (filter.categoryId != null) 'Kategori',
    ];
  }

  Widget _buildList(BuildContext context) {
    final showPlanned = _planned != null && widget.onShowPlanned != null;
    Widget withPlanned(Widget child) => showPlanned
        ? Column(
            children: [
              _plannedStrip(),
              Expanded(child: child),
            ],
          )
        : child;

    if (_controller.isLoading && _controller.items.isEmpty) {
      return withPlanned(const AppLoadingView());
    }
    if (_controller.errorMessage != null && _controller.items.isEmpty) {
      return withPlanned(
        AppErrorView(
          message: _controller.errorMessage!,
          onRetry: _controller.load,
        ),
      );
    }
    if (_controller.isEmpty && !_hasAnyFilter) {
      // Hiçbir süzgeç yokken liste boşsa hiç kayıt yoktur: ilk kullanım.
      return withPlanned(
        ListView(
          padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
          children: [
            AppFirstUseView(
              // Üstte arama, süzgeç ve planlanan şeridi, altta çubuk var.
              embedded: true,
              icon: Icons.receipt_long_outlined,
              title: 'Henüz işlem yok',
              message: 'İlk gelir ya da giderinizi ekleyin.',
              actionLabel: widget.onCreateTransaction == null
                  ? null
                  : 'İşlem ekle',
              onAction: widget.onCreateTransaction,
            ),
          ],
        ),
      );
    }
    if (_controller.isEmpty) {
      // Arama ve filtre birlikteyse tek düğme aramayı temizler; filtre
      // şeritte ve panelde görünür kalır.
      final search = _controller.filter.search;
      return withPlanned(
        search != null
            ? AppNoResultsView(
                reason: AppNoResultsReason.search,
                title: '“$search” için sonuç yok',
                message: _filterNames.isEmpty
                    ? 'Yazımı kontrol edin ya da yeniden arayın.'
                    : AppNoResultsView.filterSentence(_filterNames),
                actionLabel: 'Aramayı temizle',
                onAction: _clearSearch,
              )
            : AppNoResultsView(
                reason: AppNoResultsReason.filter,
                title: 'Bu filtreye uyan işlem yok',
                message: AppNoResultsView.filterSentence(_filterNames),
                actionLabel: 'Filtreyi temizle',
                onAction: () => _controller.applyFilter(
                  ActivityFilter(
                    includeCancelled: _controller.filter.includeCancelled,
                  ),
                ),
              ),
      );
    }

    final groups = _groupByDay(_controller.items);
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
          if (showPlanned) SliverToBoxAdapter(child: _plannedStrip()),
          for (final group in groups)
            SliverMainAxisGroup(
              slivers: [
                PinnedHeaderSliver(
                  child: _DayHeader(date: group.date, today: _today),
                ),
                SliverToBoxAdapter(
                  child: _DayBlock(
                    activities: group.items,
                    onOpen: _openDetail,
                    // Kapsam süzülmemişken kaydın tarafı satırda simgeyle
                    // yazılır; süzülmüşken başlık zaten söylüyor.
                    showScope:
                        (widget.scopeController?.isVisible ?? false) &&
                        _controller.scope == null,
                  ),
                ),
              ],
            ),
          SliverToBoxAdapter(child: _buildFooter(context)),
          SliverPadding(
            padding: AppPageInsets.aboveBar(
              context,
              AppPageInsets.fullBleedList,
            ),
          ),
        ],
      ),
    );
  }

  DateTime get _today => (widget.now ?? DateTime.now)();

  static List<({String date, List<FinancialActivity> items})> _groupByDay(
    List<FinancialActivity> items,
  ) {
    final groups = <({String date, List<FinancialActivity> items})>[];
    for (final item in items) {
      if (groups.isNotEmpty && groups.last.date == item.activityDate) {
        groups.last.items.add(item);
      } else {
        groups.add((date: item.activityDate, items: [item]));
      }
    }
    return groups;
  }

  Widget _buildFooter(BuildContext context) {
    if (_controller.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.medium),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_controller.hasMore) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Center(
          child: TextButton(
            onPressed: _controller.loadMore,
            child: const Text('Daha fazla göster'),
          ),
        ),
      );
    }
    final total = _controller.pagination?.totalCount ?? 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.step20,
        AppSpacing.medium,
        0,
      ),
      child: Center(
        child: Text(
          'Toplam $total hareket',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }

  Future<void> _openDetail(FinancialActivity activity) => showActivityDetail(
    context,
    activity: activity,
    controller: _controller,
    pageRepository: widget.pageRepository,
    posRepository: widget.posRepository,
    dayCloseRepository: widget.dayCloseRepository,
    changes: widget.changes,
    reloadOnCancel: true,
  );

  /// Süzgeçteki hesabın adı: boş durum cümlesi ve `Hesap` bölümü için.
  Map<String, String> _accountNames = const {};

  /// `Hesap` bölümünün seçenekleri; ikincil bir okumadır, düşerse bölüm
  /// çizilmez ve panel yine açılır.
  Future<List<AppFilterOption>> _accountOptions() async {
    final pages = widget.pageRepository;
    if (pages == null) return const [];
    try {
      final data = await pages.accounts();
      final options = [
        for (final account in data.items)
          AppFilterOption(
            key: account.id,
            label: account.name,
            icon: account.type == 'cash'
                ? Icons.payments_outlined
                : Icons.account_balance_outlined,
          ),
      ];
      _accountNames = {
        ..._accountNames,
        for (final option in options) option.key!: option.label,
      };
      return options;
    } on Exception {
      return const [];
    }
  }

  Future<void> _openFilters() async {
    final accounts = await _accountOptions();
    if (!mounted) return;
    final result = await AppAdaptiveSheet.show<ActivityFilter>(
      context: context,
      builder: (context) =>
          ActivityFilterSheet(filter: _controller.filter, accounts: accounts),
    );
    if (result != null) await _controller.applyFilter(result);
  }
}

/// Arama alanı: gri zemin, 48 dp, solda büyüteç. Arama sunucuda yapılır.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => AppSearchField(
    controller: controller,
    hint: 'İşlem, kategori veya hesap ara',
    onChanged: onChanged,
    onClear: onClear,
  );
}

class _QuickFilterBar extends StatelessWidget {
  const _QuickFilterBar({required this.selected, required this.onSelected});

  final ActivityQuickFilter selected;
  final ValueChanged<ActivityQuickFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return AppFilterStrip(
      label: 'İşlem türü',
      children: [
        for (final filter in ActivityQuickFilter.values)
          ChoiceChip(
            label: Text(filter.label),
            selected: filter == selected,
            onSelected: (_) => onSelected(filter),
          ),
      ],
    );
  }
}

/// Planlananlar şeridi: sayı ve bakiyeye dahil olmadığı; dokununca
/// Planlananlar açılır.
class _PlannedStrip extends StatelessWidget {
  const _PlannedStrip({
    required this.count,
    required this.hasAttention,
    required this.onTap,
  });

  final int count;
  final bool hasAttention;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppFinanceColors.of(context);
    final foreground = colors.onPlannedContainer;
    final radius = BorderRadius.circular(AppRadius.field);
    final title = '$count planlanan işlem';
    return Semantics(
      button: true,
      label:
          '$title, bakiyeye dahil değil'
          '${hasAttention ? ', dikkat isteyen kalem var' : ''}. '
          'Planlananları açar.',
      excludeSemantics: true,
      child: Material(
        color: colors.plannedContainer,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              // Sağdaki okun görünen ucu kenara, soldaki simgeyle aynı
              // uzaklıkta durur: ok çiziminin kendi iç payı (22 dp'de ~8)
              // sağ boşluktan düşülür (kullanıcı, 1 Aralık 2026).
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.medium,
                AppSpacing.small,
                AppSpacing.step10,
                AppSpacing.small,
              ),
              child: Row(
                children: [
                  Icon(
                    hasAttention ? Icons.error_outline : Icons.event_repeat,
                    size: 20,
                    color: foreground,
                  ),
                  const SizedBox(width: AppSpacing.compact),
                  // Başlık ve not satırın iki ucuna yaslanır; kullanılmayan
                  // pay aralarında kalır, okun sağında değil.
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                              color: foreground,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.small),
                        Flexible(
                          child: Text(
                            'Bakiyeye dahil değil',
                            textAlign: TextAlign.right,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0,
                              color: foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 22, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gün başlığı: `24 Eylül` ve yanında `Dün` / `Bugün` / haftanın günü.
/// Kaydırırken üstte durur; zemini sayfa zeminidir.
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date, required this.today});

  final String date;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final parsed = DateTime.tryParse(date);
    final relative = parsed == null ? null : _relative(parsed);
    return Semantics(
      header: true,
      child: Container(
        width: double.infinity,
        color: surfaces.canvas,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.medium,
          AppSpacing.step20,
          AppSpacing.medium,
          AppSpacing.small,
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: DateText.dayMonth(date),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: AppTextSizes.compact,
                  height: 1.3,
                ),
              ),
              if (relative != null)
                TextSpan(text: '  $relative', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }

  String _relative(DateTime day) {
    final start = DateTime(today.year, today.month, today.day);
    final days = start
        .difference(DateTime(day.year, day.month, day.day))
        .inDays;
    return switch (days) {
      0 => 'Bugün',
      1 => 'Dün',
      _ => DateText.weekdays[day.weekday - 1],
    };
  }
}

/// Bir günün kayıtları: tam genişlik beyaz blok, üst ve alt kenar çizgisi,
/// satırlar arası ayırıcı yazının başladığı yerden (72 dp).
class _DayBlock extends StatelessWidget {
  const _DayBlock({
    required this.activities,
    required this.onOpen,
    this.showScope = false,
  });

  final List<FinancialActivity> activities;
  final ValueChanged<FinancialActivity> onOpen;
  final bool showScope;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: surfaces.card,
        border: Border.symmetric(
          horizontal: BorderSide(color: surfaces.border),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < activities.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.only(left: AppIconCapsule.rowInset),
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: surfaces.border,
                  ),
                ),
              ActivityTile(
                key: ValueKey(activities[i].listKey),
                activity: activities[i],
                showDate: false,
                showScope: showScope,
                onTap: () => onOpen(activities[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  const _StaleBanner();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: colors.secondaryContainer,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.small,
        ),
        child: Text(
          'Bu liste güncel olmayabilir. Aşağı çekerek yenileyin.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colors.onSecondaryContainer),
        ),
      ),
    );
  }
}
