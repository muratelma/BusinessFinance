import 'package:flutter/material.dart';

import '../../../core/models/transaction_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_filter_menu.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_first_use_view.dart';
import '../../../core/widgets/app_fill_list.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_section_empty.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';

/// Ana listenin `Tür` süzgeci.
enum DebtBookTypeFilter {
  all('Tüm türler', Icons.layers_outlined),
  ledger('Kişi hesabı', Icons.person_outline),
  installment('Taksitli', Icons.event_repeat),
  single('Kişisiz', Icons.receipt_long_outlined);

  const DebtBookTypeFilter(this.label, this.icon);
  final String label;
  final IconData icon;

  bool matches(DebtBookItem item) => switch (this) {
    all => true,
    ledger => item.isLedger,
    installment => item.isInstallment,
    single => !item.isLedger && !item.isInstallment,
  };
}

/// Ana listenin `Göster` süzgeci; `Kapananlar` kapanan kayıtlar sayfasını açar.
enum DebtBookShow {
  all('Hepsi'),
  dated('Vadesi gelmemiş'),
  undated('Vadesiz'),
  closed('Kapananlar');

  const DebtBookShow(this.label);
  final String label;
}

/// Süzgeç panelinin sonucu.
class DebtBookFilter {
  const DebtBookFilter({
    this.type = DebtBookTypeFilter.all,
    this.show = DebtBookShow.all,
    this.byAmount = false,
    this.scope,
  });

  final DebtBookTypeFilter type;
  final DebtBookShow show;
  final bool byAmount;
  final TransactionScope? scope;

  /// Kapsam dışında bir seçim var (simgede nokta).
  bool get isActive =>
      type != DebtBookTypeFilter.all || show != DebtBookShow.all || byAmount;
}

/// `Borç ve alacak` listesi (`stages/06.3-borc-alacak/05-EKRAN-TASARIMI.md`
/// §6.10–§6.21, pano 13). Veriyi okumaz; sunucunun cevabını ([book]) çizer.
/// Taraf, arama ve süzgeç bu ekranın kendi durumudur; kapsam uygulamanın
/// genel kapsamıdır ([onScope]).
class DebtBookView extends StatefulWidget {
  const DebtBookView({
    required this.book,
    super.key,
    this.scope,
    this.scopeVisible = false,
    this.onScope,
    this.initialSide = DebtSide.receivable,
    this.initialQuery,
    this.onBack,
    this.onAdd,
    this.onOpenItem,
    this.onOpenPerson,
    this.onOpenPeople,
    this.onOpenClosed,
    this.notice,
    this.onRefresh,
  });

  final DebtBook book;
  final TransactionScope? scope;
  final bool scopeVisible;
  final ValueChanged<TransactionScope?>? onScope;
  final DebtSide initialSide;

  /// Dolu verilirse ekran aramayla açılır.
  final String? initialQuery;
  final VoidCallback? onBack;
  final VoidCallback? onAdd;
  final ValueChanged<DebtBookItem>? onOpenItem;
  final ValueChanged<DebtBookPerson>? onOpenPerson;

  /// `Kişiler ›` hapı.
  final VoidCallback? onOpenPeople;
  final ValueChanged<DebtSide>? onOpenClosed;

  /// Listenin üstündeki not (`Liste güncellenemedi.`).
  final Widget? notice;

  /// Aşağı çekerek yenileme.
  final Future<void> Function()? onRefresh;

  @override
  State<DebtBookView> createState() => _DebtBookViewState();
}

class _DebtBookViewState extends State<DebtBookView> {
  late DebtSide _side = widget.initialSide;
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );
  final ScrollController _scroll = ScrollController();
  DebtBookTypeFilter _type = DebtBookTypeFilter.all;
  DebtBookShow _show = DebtBookShow.all;
  bool _byAmount = false;

  bool get _filterActive =>
      _type != DebtBookTypeFilter.all || _show != DebtBookShow.all || _byAmount;

  /// Seçili süzgeçlerin adları (`AppNoResultsView.filterSentence`).
  List<String> get _filterNames => [
    if (widget.scope != null) widget.scope!.label,
    if (_type != DebtBookTypeFilter.all) _type.label,
    if (_show != DebtBookShow.all) _show.label,
    if (_byAmount) 'Tutara göre',
  ];

  void _clearFilter() {
    setState(() {
      _type = DebtBookTypeFilter.all;
      _show = DebtBookShow.all;
      _byAmount = false;
    });
    if (widget.scope != null) widget.onScope?.call(null);
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _selectSide(DebtSide side) {
    if (side == _side) return;
    setState(() => _side = side);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _openFilter() async {
    final result = await AppAdaptiveSheet.show<DebtBookFilter>(
      context: context,
      builder: (_) => DebtBookFilterSheet(
        side: _side,
        scopeVisible: widget.scopeVisible,
        initial: DebtBookFilter(
          type: _type,
          show: _show,
          byAmount: _byAmount,
          scope: widget.scope,
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result.show == DebtBookShow.closed) {
      widget.onOpenClosed?.call(_side);
    }
    setState(() {
      _type = result.type;
      _show = result.show == DebtBookShow.closed
          ? DebtBookShow.all
          : result.show;
      _byAmount = result.byAmount;
    });
    if (widget.scopeVisible && result.scope != widget.scope) {
      widget.onScope?.call(result.scope);
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstUse = widget.book.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'Borç ve alacak',
          onBack: widget.onBack,
          actions: [
            if (!firstUse)
              IconButton(
                tooltip: 'Borç veya alacak ekle',
                icon: const Icon(Icons.add),
                onPressed: widget.onAdd,
              ),
          ],
        ),
        Expanded(
          child: firstUse
              ? AppFirstUseView(
                  title: 'Henüz borç ya da alacak yok',
                  message: 'Veresiye, borç para ya da krediyi ekleyin.',
                  icon: Icons.swap_horiz,
                  actionLabel: 'Borç veya alacak ekle',
                  onAction: widget.onAdd,
                )
              : _body(context),
        ),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final searching = _query.text.trim().isNotEmpty;
    // Baş harf dairelerinin sırası: hap, sonra satırlar (komşu renkler ayrılır).
    final pillNames = [
      for (final person in widget.book.people.take(3)) person.name,
    ];
    final names = [...pillNames];
    _fill = null;
    final children = <Widget>[
      if (widget.notice != null) ...[
        widget.notice!,
        const SizedBox(height: AppGaps.notice),
      ],
      DebtSideRail(book: widget.book, side: _side, onSide: _selectSide),
      const SizedBox(height: AppSpacing.compact),
      Row(
        children: [
          Expanded(
            child: AppSearchField(
              controller: _query,
              hint: 'Kişi ya da kayıt ara',
              onChanged: (_) => setState(() {}),
              onClear: () => setState(_query.clear),
            ),
          ),
          if (widget.onOpenPeople != null) ...[
            const SizedBox(width: AppSpacing.step10),
            DebtPeoplePill(names: pillNames, onTap: widget.onOpenPeople!),
          ],
        ],
      ),
      if (searching)
        ..._searchResults(context, names)
      else
        ..._sections(context, names),
    ];
    final list = DebtPersonTones(
      names: names,
      child: AppFillList(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
        fill: searching ? null : _fill,
        children: children,
      ),
    );
    final refresh = widget.onRefresh;
    return refresh == null
        ? list
        : RefreshIndicator(onRefresh: refresh, child: list);
  }

  Widget _control() => DebtListControl(
    label: widget.scopeVisible ? scopeFilterLabel(widget.scope) : 'Filtrele',
    active: _filterActive,
    highlighted: _filterActive || widget.scope != null,
    onTap: _openFilter,
  );

  List<Widget> _sections(BuildContext context, List<String> names) {
    final showScope = widget.scopeVisible && widget.scope == null;
    final items = [
      for (final item in widget.book.itemsOf(_side))
        if (_type.matches(item)) item,
    ];
    final sections = switch (_show) {
      DebtBookShow.dated => [DebtBookSection.dated],
      DebtBookShow.undated => [DebtBookSection.undated],
      _ => DebtBookSection.values,
    };
    final children = <Widget>[];
    for (final section in sections) {
      final rows = [
        for (final item in items)
          if (item.section == section) item,
      ];
      if (rows.isEmpty) continue;
      if (_byAmount) {
        rows.sort(
          (a, b) => (double.tryParse(b.remaining) ?? 0).compareTo(
            double.tryParse(a.remaining) ?? 0,
          ),
        );
      }
      names.addAll([
        for (final item in rows)
          if (item.isLedger) item.title,
      ]);
      final first = children.isEmpty;
      children
        ..add(SizedBox(height: first ? AppGaps.block : AppGaps.section))
        ..add(
          DebtSectionTitle(
            title: section.title,
            trailing: first ? _control() : null,
          ),
        )
        ..add(
          DebtSectionCard(
            children: [
              for (final item in rows)
                DebtBookItemRow(
                  item: item,
                  showScope: showScope,
                  onTap: () => widget.onOpenItem?.call(item),
                ),
            ],
          ),
        );
    }
    if (children.isEmpty) {
      final receivable = _side == DebtSide.receivable;
      children.addAll([
        const SizedBox(height: AppGaps.block),
        DebtSectionTitle(
          title: receivable ? 'Alacaklar' : 'Borçlar',
          trailing: _control(),
        ),
        if (!(_filterActive || widget.scope != null))
          AppSectionEmpty(
            receivable ? 'Açık alacağınız yok.' : 'Açık borcunuz yok.',
          ),
      ]);
      // Süzgeç doluysa uygulamanın ortak `sonuç yok` görünümü kalan alanda:
      // blok başlıktan 78 dp aşağıda, kapananlar satırı ekranın dibinde
      // (kullanıcı, 27 Kasım 2026; kısa ekranda sayfa kayar).
      if (_filterActive || widget.scope != null) {
        _fill = AppEmptyFill(
          topGap: AppSpacing.step14 + AppSpacing.medium,
          footer: _closedGate(),
          child: AppNoResultsView(
            reason: AppNoResultsReason.filter,
            inSection: true,
            title: receivable
                ? 'Bu filtreye uyan alacak yok'
                : 'Bu filtreye uyan borç yok',
            message: AppNoResultsView.filterSentence(_filterNames),
            actionLabel: 'Filtreyi temizle',
            onAction: _clearFilter,
          ),
        );
        return children;
      }
    }
    final gate = _closedGate();
    if (gate != null) {
      children
        ..add(const SizedBox(height: AppGaps.section))
        ..add(gate);
    }
    return children;
  }

  Widget? _closedGate() =>
      widget.book.closedCountOf(_side) > 0 && widget.onOpenClosed != null
      ? DebtGateRow(
          label: _side == DebtSide.receivable
              ? 'Kapanan alacaklar'
              : 'Kapanan borçlar',
          onTap: () => widget.onOpenClosed?.call(_side),
        )
      : null;

  /// Boş süzgeç hâlinde listenin altında kalan alanı dolduran yerleşim
  /// (`_sections` kurar, `_body` okur).
  Widget? _fill;

  List<Widget> _searchResults(BuildContext context, List<String> names) {
    final query = _query.text.trim().toLowerCase();
    final showScope = widget.scopeVisible && widget.scope == null;
    final people = [
      for (final person in widget.book.people)
        if (person.name.toLowerCase().contains(query)) person,
    ];
    final records = [
      for (final item in widget.book.items)
        if (!item.isLedger && item.title.toLowerCase().contains(query)) item,
    ];
    if (people.isEmpty && records.isEmpty) {
      return [
        const SizedBox(height: AppGaps.block),
        AppNoResultsView(
          reason: AppNoResultsReason.search,
          title: '“${_query.text.trim()}” için sonuç yok',
          actionLabel: 'Aramayı temizle',
          onAction: () => setState(_query.clear),
        ),
      ];
    }
    names.addAll([for (final person in people) person.name]);
    return [
      const SizedBox(height: AppGaps.block),
      DebtSectionCard(
        children: [
          for (final person in people)
            DebtPersonRow(
              person: person,
              showScope: showScope,
              onTap: () => widget.onOpenPerson?.call(person),
            ),
          for (final item in records)
            DebtBookItemRow(
              item: item,
              showScope: showScope,
              onTap: () => widget.onOpenItem?.call(item),
            ),
        ],
      ),
    ];
  }
}

/// `Kişiler ›` hapı: ilk üç kişinin baş harfi üst üste, ad ve ok.
class DebtPeoplePill extends StatelessWidget {
  const DebtPeoplePill({required this.names, required this.onTap, super.key});

  final List<String> names;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    const dot = AppSizes.menuButton / 2 + AppSpacing.xxSmall;
    const step = AppSpacing.compact + AppSpacing.xxSmall;
    final shown = names.take(3).toList();
    return Semantics(
      button: true,
      label: 'Kişiler',
      excludeSemantics: true,
      child: Material(
        color: surfaces.card,
        shape: StadiumBorder(side: BorderSide(color: surfaces.border)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: AppSizes.button,
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.compact,
                right: AppSpacing.small,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (shown.isNotEmpty) ...[
                    SizedBox(
                      width: dot + (shown.length - 1) * step,
                      height: dot,
                      child: Stack(
                        children: [
                          for (final (index, name) in shown.indexed)
                            Positioned(
                              left: index * step,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: surfaces.card,
                                    width: 1.5,
                                  ),
                                ),
                                child: SizedBox.square(
                                  dimension: dot,
                                  child: FittedBox(
                                    child: PersonInitials(name: name),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.step6),
                  ],
                  Text(
                    'Kişiler',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: AppTextSizes.section),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ana listenin süzgeç paneli (pano 15 · 5): Kapsam · Tür · Göster · Sıra.
class DebtBookFilterSheet extends StatefulWidget {
  const DebtBookFilterSheet({
    required this.side,
    required this.initial,
    super.key,
    this.scopeVisible = false,
  });

  final DebtSide side;
  final DebtBookFilter initial;
  final bool scopeVisible;

  @override
  State<DebtBookFilterSheet> createState() => _DebtBookFilterSheetState();
}

class _DebtBookFilterSheetState extends State<DebtBookFilterSheet> {
  late DebtBookTypeFilter _type = widget.initial.type;
  late DebtBookShow _show = widget.initial.show;
  late bool _byAmount = widget.initial.byAmount;
  late TransactionScope? _scope = widget.initial.scope;

  bool get _isDefault =>
      _type == DebtBookTypeFilter.all &&
      _show == DebtBookShow.all &&
      !_byAmount &&
      _scope == null;

  @override
  Widget build(BuildContext context) => AppFilterSheet(
    title: widget.side == DebtSide.receivable
        ? 'Alacakları filtrele'
        : 'Borçları filtrele',
    onReset: _isDefault
        ? null
        : () => setState(() {
            _type = DebtBookTypeFilter.all;
            _show = DebtBookShow.all;
            _byAmount = false;
            _scope = null;
          }),
    onSubmit: () => Navigator.of(context).pop(
      DebtBookFilter(
        type: _type,
        show: _show,
        byAmount: _byAmount,
        scope: _scope,
      ),
    ),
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
        title: 'Tür',
        child: AppFilterSelectField(
          label: _type.label,
          semanticLabel: 'Tür',
          icon: _type.icon,
          selected: _type == DebtBookTypeFilter.all ? null : _type.name,
          options: [
            for (final type in DebtBookTypeFilter.values)
              AppFilterOption(
                key: type == DebtBookTypeFilter.all ? null : type.name,
                label: type.label,
                icon: type.icon,
              ),
          ],
          onSelected: (key) => setState(
            () => _type = key == null
                ? DebtBookTypeFilter.all
                : DebtBookTypeFilter.values.byName(key),
          ),
        ),
      ),
      AppFilterSection(
        title: 'Göster',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
          child: Column(
            children: [
              for (final show in DebtBookShow.values)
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
          label: (value) => value ? 'Tutara göre' : 'Vadeye göre',
          onChanged: (value) => setState(() => _byAmount = value),
          semanticLabel: 'Sıra',
        ),
      ),
    ],
  );
}
