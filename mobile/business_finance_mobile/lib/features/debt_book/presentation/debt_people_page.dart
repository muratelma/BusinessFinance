import 'package:flutter/material.dart';

import '../../../core/models/transaction_scope.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_fill_list.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_section_empty.dart';
import '../../../core/widgets/app_state_views.dart';
import '../data/debt_book_models.dart';
import '../data/debt_book_repository.dart';
import 'counterparty_subpages.dart';
import 'debt_book_controller.dart';
import 'debt_book_parts.dart';

/// Kişiler sayfasının `Göster` süzgeci.
enum DebtPeopleShow {
  all('Hepsi'),
  owedToYou('Size borçlu olanlar'),
  owedByYou('Borçlu olduklarınız');

  const DebtPeopleShow(this.label);
  final String label;
}

/// Kişiler süzgecinin sonucu.
class DebtPeopleFilter {
  const DebtPeopleFilter({
    this.show = DebtPeopleShow.all,
    this.byAmount = false,
    this.scope,
  });

  final DebtPeopleShow show;
  final bool byAmount;
  final TransactionScope? scope;
}

/// Kişinin listede yazılan tutarı (iki yönlüde net) ve yönü; sunucunun
/// sayılarından seçilir, hesaplanmaz.
(String, DebtSide) debtPersonAmount(DebtBookPerson person) {
  if (person.isTwoWay) {
    return (person.netAmount, person.netSide ?? DebtSide.receivable);
  }
  return isPositiveAmount(person.owedToYou)
      ? (person.owedToYou, DebtSide.receivable)
      : (person.owedByYou, DebtSide.payable);
}

/// Adın ilk harfi, Türkçe büyük harfle (harf başlıkları).
String _letterOf(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '#';
  final first = String.fromCharCode(trimmed.runes.first);
  return switch (first) {
    'i' => 'İ',
    'ı' => 'I',
    _ => first.toUpperCase(),
  };
}

/// `Kişiler` sayfası (`05-EKRAN-TASARIMI.md` §6.16–§6.19, pano 16):
/// bakiyesi olan kişiler harf başlıklarıyla; süzgeç ilk harf satırında; en
/// altta `Aktif olmayan kişiler`. Liste `Borç ve alacak` ile aynı uçtan okunur.
class DebtPeoplePage extends StatefulWidget {
  const DebtPeoplePage({
    required this.repository,
    super.key,
    this.scopeController,
    this.changes,
    this.personPage,
  });

  final DebtBookRepositoryContract repository;
  final ScopeController? scopeController;
  final FinancialDataChanges? changes;
  final Widget Function(String counterpartyId, String name)? personPage;

  @override
  State<DebtPeoplePage> createState() => _DebtPeoplePageState();
}

class _DebtPeoplePageState extends State<DebtPeoplePage> {
  late final DebtBookController _controller = DebtBookController(
    widget.repository,
    scopeController: widget.scopeController,
    changes: widget.changes,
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

  Future<void> _openPerson(DebtBookPerson person) async {
    final builder = widget.personPage;
    if (builder == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => builder(person.counterpartyId, person.name),
      ),
    );
    if (mounted) await _controller.load();
  }

  /// Aktif olmayanlar sayfası açıkken kişi sayfasında yapılan değişiklik
  /// (yeniden etkinleştirme, yeni kayıt) listeye yansısın diye sayfa
  /// denetleyicinin güncel verisini okur, açıldığı anın kopyasını değil.
  List<DebtBookPerson> _inactivePeople() => [
    for (final person in _controller.book?.people ?? const <DebtBookPerson>[])
      if (debtPersonIsInactive(person)) person,
  ];

  /// `Kişi oluştur`: kaydedilince liste yenilenir ve yeni kişinin sayfası
  /// açılır. Uygulamadan önceki bakiye yazıldıysa kişi açıldıktan sonra
  /// yazılır.
  Future<void> _create() async {
    String? createdId;
    String createdName = '';
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CounterpartyEditPage.create(
          scopeVisible: _controller.scopeVisible,
          initialScope: _controller.scope,
          onSave: (name, note, scope, receivable, payable) async {
            try {
              final id =
                  createdId ??
                  await widget.repository.createCounterparty(
                    name,
                    scope: scope,
                    note: note,
                  );
              createdId = id;
              createdName = name;
              if (isPositiveAmount(receivable) || isPositiveAmount(payable)) {
                await widget.repository.setOpeningBalance(
                  id,
                  receivable: receivable,
                  payable: payable,
                );
              }
            } on ApiException catch (error) {
              return error.message;
            }
            widget.changes?.counterpartyLedgerChanged();
            return null;
          },
        ),
      ),
    );
    if (!mounted || created != true) return;
    await _controller.load();
    final id = createdId;
    final builder = widget.personPage;
    if (id == null || builder == null || !mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => builder(id, createdName)));
    if (mounted) await _controller.load();
  }

  Future<void> _openInactive(List<DebtBookPerson> _) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DebtInactivePeoplePage(
            people: _inactivePeople,
            changes: _controller,
            showScope: _controller.scopeVisible && _controller.scope == null,
            scopeVisible: _controller.scopeVisible && _controller.scope == null,
            onOpenPerson: _openPerson,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final book = _controller.book;
          void back() => Navigator.maybePop(context);
          if (_controller.unauthorized) {
            return _framed(back, const AppUnauthorizedView());
          }
          if (book == null) {
            return _framed(
              back,
              _controller.errorMessage != null
                  ? AppErrorView(
                      message: _controller.errorMessage!,
                      onRetry: _controller.load,
                    )
                  : const AppLoadingView(message: 'Kişiler yükleniyor'),
            );
          }
          return DebtPeopleView(
            people: book.people,
            scope: _controller.scope,
            scopeVisible: _controller.scopeVisible,
            onScope: _controller.selectScope,
            onBack: back,
            onOpenPerson: _openPerson,
            onOpenInactive: _openInactive,
            onAdd: _create,
            onRefresh: _controller.load,
            notice: _controller.isStale
                ? AppInlineNotice(
                    margin: EdgeInsets.zero,
                    message: 'Liste güncellenemedi.',
                    actionLabel: 'Tekrar dene',
                    onAction: _controller.load,
                  )
                : null,
          );
        },
      ),
    ),
  );

  Widget _framed(VoidCallback back, Widget body) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppPageHeader(title: 'Kişiler', onBack: back),
      Expanded(child: body),
    ],
  );
}

/// Kişiler listesinin görünümü; veriyi okumaz.
class DebtPeopleView extends StatefulWidget {
  const DebtPeopleView({
    required this.people,
    super.key,
    this.scope,
    this.scopeVisible = false,
    this.onScope,
    this.onBack,
    this.onOpenPerson,
    this.onOpenInactive,
    this.onAdd,
    this.onRefresh,
    this.notice,
  });

  final List<DebtBookPerson> people;
  final TransactionScope? scope;
  final bool scopeVisible;
  final ValueChanged<TransactionScope?>? onScope;
  final VoidCallback? onBack;
  final ValueChanged<DebtBookPerson>? onOpenPerson;
  final ValueChanged<List<DebtBookPerson>>? onOpenInactive;

  /// Başlıktaki `Kişi oluştur` simgesi.
  final VoidCallback? onAdd;
  final Future<void> Function()? onRefresh;
  final Widget? notice;

  @override
  State<DebtPeopleView> createState() => _DebtPeopleViewState();
}

class _DebtPeopleViewState extends State<DebtPeopleView> {
  final TextEditingController _query = TextEditingController();
  DebtPeopleShow _show = DebtPeopleShow.all;
  bool _byAmount = false;

  bool get _filterActive => _show != DebtPeopleShow.all || _byAmount;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final result = await AppAdaptiveSheet.show<DebtPeopleFilter>(
      context: context,
      builder: (_) => DebtPeopleFilterSheet(
        scopeVisible: widget.scopeVisible,
        initial: DebtPeopleFilter(
          show: _show,
          byAmount: _byAmount,
          scope: widget.scope,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _show = result.show;
      _byAmount = result.byAmount;
    });
    if (widget.scopeVisible && result.scope != widget.scope) {
      widget.onScope?.call(result.scope);
    }
  }

  Widget _control() => DebtListControl(
    label: widget.scopeVisible ? scopeFilterLabel(widget.scope) : 'Süzgeç',
    active: _filterActive,
    highlighted: _filterActive || widget.scope != null,
    onTap: _openFilter,
  );

  Widget _inactiveGate(List<DebtBookPerson> inactive) => DebtGateRow(
    label: 'Aktif olmayan kişiler',
    count: inactive.length,
    icon: Icons.person_off_outlined,
    onTap: () => widget.onOpenInactive?.call(inactive),
  );

  bool _matches(DebtBookPerson person) {
    final (_, side) = debtPersonAmount(person);
    return switch (_show) {
      DebtPeopleShow.all => true,
      DebtPeopleShow.owedToYou => side == DebtSide.receivable,
      DebtPeopleShow.owedByYou => side == DebtSide.payable,
    };
  }

  @override
  Widget build(BuildContext context) {
    final showScope = widget.scopeVisible && widget.scope == null;
    final query = _query.text.trim().toLowerCase();
    // Baş harf dairelerinin sırası (komşu renkler ayrılır).
    final names = <String>[];
    final open = [
      for (final person in widget.people)
        if (!person.isSettled && _matches(person)) person,
    ];
    // Aktif olmayanlar: hesabı kapananlar ve bütün pasif kişiler.
    final inactive = [
      for (final person in widget.people)
        if (debtPersonIsInactive(person)) person,
    ];
    Widget? fill;
    final children = <Widget>[
      if (widget.notice != null) ...[
        widget.notice!,
        const SizedBox(height: AppGaps.notice),
      ],
      AppSearchField(
        controller: _query,
        hint: 'Kişi ara',
        onChanged: (_) => setState(() {}),
        onClear: () => setState(_query.clear),
      ),
    ];

    if (query.isNotEmpty) {
      final found = [
        for (final person in widget.people)
          if (person.name.toLowerCase().contains(query)) person,
      ];
      names.addAll([for (final person in found) person.name]);
      children
        ..add(const SizedBox(height: AppGaps.block))
        ..add(
          found.isEmpty
              ? AppNoResultsView(
                  reason: AppNoResultsReason.search,
                  title: '“${_query.text.trim()}” için sonuç yok',
                  actionLabel: 'Aramayı temizle',
                  onAction: () => setState(_query.clear),
                )
              : DebtSectionCard(
                  children: [
                    for (final person in found)
                      DebtPersonRow(
                        person: person,
                        showScope: showScope,
                        onTap: () => widget.onOpenPerson?.call(person),
                      ),
                  ],
                ),
        );
    } else if (open.isEmpty) {
      children.addAll([
        const SizedBox(height: AppGaps.block),
        DebtSectionTitle(title: 'Hesabı açık', trailing: _control()),
        if (!(_filterActive || widget.scope != null))
          const AppSectionEmpty('Hesabı açık kişi yok.'),
      ]);
      // Boş süzgeç: blok kalan alanda ortalı, `Aktif olmayan kişiler`
      // dipte (ana sayfadaki kapananlar gibi; üstü kısa olduğu için ortalı).
      if (_filterActive || widget.scope != null) {
        fill = AppEmptyFill(
          footer: query.isEmpty && inactive.isNotEmpty
              ? _inactiveGate(inactive)
              : null,
          child: AppNoResultsView(
            reason: AppNoResultsReason.filter,
            inSection: true,
            title: 'Bu filtreye uyan kişi yok',
            message: AppNoResultsView.filterSentence([
              if (widget.scope != null) widget.scope!.label,
              if (_show != DebtPeopleShow.all) _show.label,
              if (_byAmount) 'Tutara göre',
            ]),
            actionLabel: 'Filtreyi temizle',
            onAction: () {
              setState(() {
                _show = DebtPeopleShow.all;
                _byAmount = false;
              });
              if (widget.scope != null) widget.onScope?.call(null);
            },
          ),
        );
      }
    } else if (_byAmount) {
      double value(DebtBookPerson person) =>
          double.tryParse(debtPersonAmount(person).$1) ?? 0;
      final sorted = [...open]..sort((a, b) => value(b).compareTo(value(a)));
      names.addAll([for (final person in sorted) person.name]);
      children.addAll([
        const SizedBox(height: AppGaps.block),
        DebtSectionTitle(title: 'Hesabı açık', trailing: _control()),
        DebtSectionCard(
          children: [
            for (final person in sorted)
              DebtPersonRow(
                person: person,
                showScope: showScope,
                onTap: () => widget.onOpenPerson?.call(person),
              ),
          ],
        ),
      ]);
    } else {
      final groups = <String, List<DebtBookPerson>>{};
      for (final person in open) {
        groups.putIfAbsent(_letterOf(person.name), () => []).add(person);
      }
      for (final group in groups.values) {
        names.addAll([for (final person in group) person.name]);
      }
      for (final (index, entry) in groups.entries.indexed) {
        children
          ..add(
            SizedBox(height: index == 0 ? AppGaps.block : AppSpacing.compact),
          )
          ..add(
            _LetterTitle(entry.key, trailing: index == 0 ? _control() : null),
          )
          ..add(
            DebtSectionCard(
              children: [
                for (final person in entry.value)
                  DebtPersonRow(
                    person: person,
                    showScope: showScope,
                    onTap: () => widget.onOpenPerson?.call(person),
                  ),
              ],
            ),
          );
      }
    }

    if (fill == null && query.isEmpty && inactive.isNotEmpty) {
      children
        ..add(const SizedBox(height: AppGaps.section))
        ..add(_inactiveGate(inactive));
    }

    final list = DebtPersonTones(
      names: names,
      child: AppFillList(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
        fill: fill,
        children: children,
      ),
    );
    final refresh = widget.onRefresh;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'Kişiler',
          onBack: widget.onBack,
          actions: [
            if (widget.onAdd != null)
              IconButton(
                tooltip: 'Kişi oluştur',
                icon: const Icon(Icons.person_add_alt_1_outlined),
                onPressed: widget.onAdd,
              ),
          ],
        ),
        Expanded(
          child: refresh == null
              ? list
              : RefreshIndicator(onRefresh: refresh, child: list),
        ),
      ],
    );
  }
}

/// Harf başlığı: soluk ve kalın; ilk harf listenin denetimini taşır.
class _LetterTitle extends StatelessWidget {
  const _LetterTitle(this.letter, {this.trailing});

  final String letter;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xxSmall,
        bottom: AppSpacing.xSmall,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                letter,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppSurfaces.of(context).inkMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// `Aktif olmayan kişiler`e giren kişi: hesabı kapanan ya da pasif.
bool debtPersonIsInactive(DebtBookPerson person) =>
    person.isSettled || !person.isActive;

/// Kişilerin süzgeç paneli: Kapsam · Göster · Sıra.
class DebtPeopleFilterSheet extends StatefulWidget {
  const DebtPeopleFilterSheet({
    required this.initial,
    super.key,
    this.scopeVisible = false,
  });

  final DebtPeopleFilter initial;
  final bool scopeVisible;

  @override
  State<DebtPeopleFilterSheet> createState() => _DebtPeopleFilterSheetState();
}

class _DebtPeopleFilterSheetState extends State<DebtPeopleFilterSheet> {
  late DebtPeopleShow _show = widget.initial.show;
  late bool _byAmount = widget.initial.byAmount;
  late TransactionScope? _scope = widget.initial.scope;

  bool get _isDefault =>
      _show == DebtPeopleShow.all && !_byAmount && _scope == null;

  @override
  Widget build(BuildContext context) => AppFilterSheet(
    title: 'Kişileri filtrele',
    onReset: _isDefault
        ? null
        : () => setState(() {
            _show = DebtPeopleShow.all;
            _byAmount = false;
            _scope = null;
          }),
    onSubmit: () => Navigator.of(
      context,
    ).pop(DebtPeopleFilter(show: _show, byAmount: _byAmount, scope: _scope)),
    sections: [
      if (widget.scopeVisible)
        AppFilterSection(
          title: 'Kapsam',
          child: AppFilterSegments<TransactionScope?>(
            values: const [null, ...TransactionScope.values],
            selected: _scope,
            label: scopeFilterLabel,
            onChanged: (value) => setState(() => _scope = value),
            semanticLabel: 'Kapsam',
          ),
        ),
      AppFilterSection(
        title: 'Göster',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
          child: Column(
            children: [
              for (final show in DebtPeopleShow.values)
                AppFilterRadioRow(
                  label: show.label,
                  selected: _show == show,
                  onTap: () => setState(() => _show = show),
                ),
            ],
          ),
        ),
      ),
      AppFilterSection(
        title: 'Sıra',
        child: AppFilterSegments<bool>(
          values: const [false, true],
          selected: _byAmount,
          label: (value) => value ? 'Tutara göre' : 'Ada göre',
          onChanged: (value) => setState(() => _byAmount = value),
          semanticLabel: 'Sıra',
        ),
      ),
    ],
  );
}

/// `Aktif olmayan kişiler` sayfasının `Göster` süzgeci.
enum DebtInactiveShow {
  all('Hepsi'),
  closed('Hesabı kapananlar'),
  passive('Pasif kişiler');

  const DebtInactiveShow(this.label);
  final String label;
}

/// `Aktif olmayan kişiler`: hesabı kapananlar ve bütün pasif kişiler. Bakiyesi
/// olan pasif kişi Kişiler listesinde de kalır (parası bekliyor; §6.18), ama
/// pasif kişilerin hepsi burada bir arada bulunur (kullanıcı, 27 Kasım 2026).
class DebtInactivePeoplePage extends StatefulWidget {
  const DebtInactivePeoplePage({
    required this.people,
    super.key,
    this.changes,
    this.showScope = false,
    this.scopeVisible = false,
    this.onOpenPerson,
  });

  /// Güncel liste; [changes] değişince yeniden okunur.
  final List<DebtBookPerson> Function() people;
  final Listenable? changes;
  final bool showScope;

  /// Süzgeçte `Kapsam` bölümü.
  final bool scopeVisible;
  final ValueChanged<DebtBookPerson>? onOpenPerson;

  @override
  State<DebtInactivePeoplePage> createState() => _DebtInactivePeoplePageState();
}

class _DebtInactivePeoplePageState extends State<DebtInactivePeoplePage> {
  final TextEditingController _query = TextEditingController();
  DebtInactiveShow _show = DebtInactiveShow.all;
  TransactionScope? _scope;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final result =
        await AppAdaptiveSheet.show<(DebtInactiveShow, TransactionScope?)>(
          context: context,
          builder: (_) => _InactiveFilterSheet(
            show: _show,
            scope: _scope,
            scopeVisible: widget.scopeVisible,
          ),
        );
    if (result == null || !mounted) return;
    setState(() {
      _show = result.$1;
      _scope = result.$2;
    });
  }

  @override
  Widget build(BuildContext context) {
    final changes = widget.changes;
    return changes == null
        ? _build(context)
        : ListenableBuilder(
            listenable: changes,
            builder: (context, _) => _build(context),
          );
  }

  Widget _build(BuildContext context) {
    final people = widget.people();
    final query = _query.text.trim().toLowerCase();
    bool shown(DebtBookPerson person) =>
        (query.isEmpty || person.name.toLowerCase().contains(query)) &&
        (_scope == null || person.scope == _scope);
    final closed = [
      if (_show != DebtInactiveShow.passive)
        for (final person in people)
          if (person.isActive && shown(person)) person,
    ];
    final passive = [
      if (_show != DebtInactiveShow.closed)
        for (final person in people)
          if (!person.isActive && shown(person)) person,
    ];
    final filterActive = _show != DebtInactiveShow.all;
    final control = DebtListControl(
      label: widget.scopeVisible ? scopeFilterLabel(_scope) : 'Süzgeç',
      active: filterActive,
      highlighted: filterActive || _scope != null,
      onTap: _openFilter,
    );
    Widget section(String title, List<DebtBookPerson> people, bool first) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DebtSectionTitle(title: title, trailing: first ? control : null),
            DebtSectionCard(
              children: [
                for (final person in people)
                  DebtPersonRow(
                    person: person,
                    showScope: widget.showScope && _scope == null,
                    inactiveSection: true,
                    onTap: () => widget.onOpenPerson?.call(person),
                  ),
              ],
            ),
          ],
        );
    final empty = closed.isEmpty && passive.isEmpty;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Aktif olmayan kişiler',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: DebtPersonTones(
                names: [
                  for (final person in [...closed, ...passive]) person.name,
                ],
                child: AppFillList(
                  padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
                  // Boş süzgeç: blok kalan alanda göze göre ortalı.
                  fill: empty && query.isEmpty
                      ? AppEmptyFill(
                          footer: const DebtFootnote(
                            icon: Icons.person_off_outlined,
                            text: 'Bakiyesi kalmayan ve pasife alınan kişiler.',
                          ),
                          child: AppNoResultsView(
                            reason: AppNoResultsReason.filter,
                            inSection: true,
                            title: 'Bu filtreye uyan kişi yok',
                            message: AppNoResultsView.filterSentence([
                              if (_scope != null) _scope!.label,
                              if (_show != DebtInactiveShow.all) _show.label,
                            ]),
                            actionLabel: 'Filtreyi temizle',
                            onAction: () => setState(() {
                              _show = DebtInactiveShow.all;
                              _scope = null;
                            }),
                          ),
                        )
                      : null,
                  children: [
                    AppSearchField(
                      controller: _query,
                      hint: 'Kişi ara',
                      onChanged: (_) => setState(() {}),
                      onClear: () => setState(_query.clear),
                    ),
                    if (empty) ...[
                      const SizedBox(height: AppGaps.block),
                      if (query.isNotEmpty)
                        AppNoResultsView(
                          reason: AppNoResultsReason.search,
                          title: '“${_query.text.trim()}” için sonuç yok',
                          actionLabel: 'Aramayı temizle',
                          onAction: () => setState(_query.clear),
                        )
                      else
                        DebtSectionTitle(title: 'Kişiler', trailing: control),
                    ],
                    if (closed.isNotEmpty) ...[
                      const SizedBox(height: AppGaps.block),
                      section('Hesabı kapananlar', closed, true),
                    ],
                    if (passive.isNotEmpty) ...[
                      SizedBox(
                        height: closed.isEmpty
                            ? AppGaps.block
                            : AppGaps.section,
                      ),
                      section('Pasif kişiler', passive, closed.isEmpty),
                    ],
                    if (!(empty && query.isEmpty)) ...[
                      const SizedBox(height: AppGaps.block),
                      const DebtFootnote(
                        icon: Icons.person_off_outlined,
                        text: 'Bakiyesi kalmayan ve pasife alınan kişiler.',
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `Aktif olmayan kişiler` süzgeci: Kapsam · Göster.
class _InactiveFilterSheet extends StatefulWidget {
  const _InactiveFilterSheet({
    required this.show,
    required this.scope,
    required this.scopeVisible,
  });

  final DebtInactiveShow show;
  final TransactionScope? scope;
  final bool scopeVisible;

  @override
  State<_InactiveFilterSheet> createState() => _InactiveFilterSheetState();
}

class _InactiveFilterSheetState extends State<_InactiveFilterSheet> {
  late DebtInactiveShow _show = widget.show;
  late TransactionScope? _scope = widget.scope;

  @override
  Widget build(BuildContext context) => AppFilterSheet(
    title: 'Kişileri filtrele',
    onReset: _show == DebtInactiveShow.all && _scope == null
        ? null
        : () => setState(() {
            _show = DebtInactiveShow.all;
            _scope = null;
          }),
    onSubmit: () => Navigator.of(context).pop((_show, _scope)),
    sections: [
      if (widget.scopeVisible)
        AppFilterSection(
          title: 'Kapsam',
          child: AppFilterSegments<TransactionScope?>(
            values: const [null, ...TransactionScope.values],
            selected: _scope,
            label: scopeFilterLabel,
            onChanged: (value) => setState(() => _scope = value),
            semanticLabel: 'Kapsam',
          ),
        ),
      AppFilterSection(
        title: 'Göster',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
          child: Column(
            children: [
              for (final show in DebtInactiveShow.values)
                AppFilterRadioRow(
                  label: show.label,
                  selected: _show == show,
                  onTap: () => setState(() => _show = show),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}
