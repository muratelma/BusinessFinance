import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/loadable_view_model.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_money_text.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_fill_list.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_state_views.dart';
import '../data/debt_book_models.dart';
import '../data/debt_book_repository.dart';
import 'debt_book_parts.dart';

/// `Kapanan alacaklar` / `Kapanan borçlar`: seçili taraftaki kapanmış
/// taksitli ve kişisiz kayıtlar, kapanış ayına göre (`05-EKRAN-TASARIMI.md`
/// §6.17–§6.18, pano 16). Kayıt sayfası buradan da açılır; ödeme geri alınırsa
/// kayıt yeniden açık listeye döner. Süzgeç: Kapsam · Tür (kullanıcı, 27 Kasım
/// 2026); kapsam yalnız bu sayfada süzer, ana sayfanın kapsamını değiştirmez.
class DebtClosedPage extends StatefulWidget {
  const DebtClosedPage({
    required this.repository,
    required this.side,
    super.key,
    this.recordPage,
    this.scopeVisible = false,
  });

  final DebtBookRepositoryContract repository;
  final DebtSide side;
  final Widget Function(String debtId, String title)? recordPage;

  /// Kullanıcının işletmesi var: satırda kapsam simgesi, süzgeçte `Kapsam`.
  final bool scopeVisible;

  @override
  State<DebtClosedPage> createState() => _DebtClosedPageState();
}

class _DebtClosedPageState extends State<DebtClosedPage> {
  late final _DebtClosedController _controller = _DebtClosedController(
    widget.repository,
  );
  final TextEditingController _query = TextEditingController();
  DebtClosedType _type = DebtClosedType.all;
  TransactionScope? _scope;

  bool get _filterActive => _type != DebtClosedType.all;

  Future<void> _openFilter() async {
    final result =
        await AppAdaptiveSheet.show<(DebtClosedType, TransactionScope?)>(
          context: context,
          builder: (_) => _ClosedFilterSheet(
            side: widget.side,
            type: _type,
            scope: _scope,
            scopeVisible: widget.scopeVisible,
          ),
        );
    if (result == null || !mounted) return;
    setState(() {
      _type = result.$1;
      _scope = result.$2;
    });
  }

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _open(DebtClosedItem item) async {
    final builder = widget.recordPage;
    if (builder == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => builder(item.id, item.title)),
    );
    if (mounted) await _controller.load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: widget.side == DebtSide.receivable
                ? 'Kapanan alacaklar'
                : 'Kapanan borçlar',
            onBack: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _body(),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _body() {
    final items = _controller.items;
    if (_controller.unauthorized) return const AppUnauthorizedView();
    if (items == null) {
      return _controller.errorMessage != null
          ? AppErrorView(
              message: _controller.errorMessage!,
              onRetry: _controller.load,
            )
          : const AppLoadingView(message: 'Kapananlar yükleniyor');
    }
    final sideRows = [
      for (final item in items)
        if (item.side == widget.side) item,
    ];
    if (sideRows.isEmpty) {
      return AppNoResultsView(
        reason: AppNoResultsReason.filter,
        title: widget.side == DebtSide.receivable
            ? 'Kapanan alacak yok'
            : 'Kapanan borç yok',
      );
    }
    final query = _query.text.trim().toLowerCase();
    final rows = [
      for (final item in sideRows)
        if ((query.isEmpty ||
                item.title.toLowerCase().contains(query) ||
                (item.counterpartyName?.toLowerCase().contains(query) ??
                    false)) &&
            _type.matches(item) &&
            (_scope == null || item.scope == _scope))
          item,
    ];
    final control = DebtListControl(
      label: widget.scopeVisible ? scopeFilterLabel(_scope) : 'Süzgeç',
      active: _filterActive,
      highlighted: _filterActive || _scope != null,
      onTap: _openFilter,
    );
    final showScope = widget.scopeVisible && _scope == null;
    // Sunucu en yeni kapanışı üstte gönderir; aylar o sırayla.
    final months = <String, List<DebtClosedItem>>{};
    for (final item in rows) {
      final day = DateTime.parse(item.closedOn);
      months
          .putIfAbsent(DateText.monthYear(day.year, day.month), () => [])
          .add(item);
    }
    // Boş süzgeç: blok kalan alanda göze göre ortalı (27 Kasım 2026).
    final Widget? fill = rows.isEmpty && query.isEmpty
        ? AppEmptyFill(
            footer: const DebtFootnote(
              icon: Icons.task_alt,
              text: 'Ödemesi biten taksitli ve kişisiz kayıtlar.',
            ),
            child: AppNoResultsView(
              reason: AppNoResultsReason.filter,
              inSection: true,
              title: 'Bu filtreye uyan kayıt yok',
              message: AppNoResultsView.filterSentence([
                if (_scope != null) _scope!.label,
                if (_type != DebtClosedType.all) _type.label,
              ]),
              actionLabel: 'Filtreyi temizle',
              onAction: () => setState(() {
                _type = DebtClosedType.all;
                _scope = null;
              }),
            ),
          )
        : null;
    return RefreshIndicator(
      onRefresh: _controller.load,
      child: DebtPersonTones(
        names: [
          for (final item in rows)
            if (item.counterpartyName != null && !item.isInstallment)
              item.counterpartyName!,
        ],
        child: AppFillList(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
          fill: fill,
          children: [
            AppSearchField(
              controller: _query,
              hint: 'Kapanan kayıt ara',
              onChanged: (_) => setState(() {}),
              onClear: () => setState(_query.clear),
            ),
            if (rows.isEmpty) ...[
              const SizedBox(height: AppGaps.block),
              if (query.isNotEmpty)
                AppNoResultsView(
                  reason: AppNoResultsReason.search,
                  title: '“${_query.text.trim()}” için sonuç yok',
                  actionLabel: 'Aramayı temizle',
                  onAction: () => setState(_query.clear),
                )
              else
                DebtSectionTitle(title: 'Kayıtlar', trailing: control),
            ],
            for (final (index, entry) in months.entries.indexed) ...[
              SizedBox(height: index == 0 ? AppGaps.block : AppGaps.section),
              DebtSectionTitle(
                title: entry.key,
                trailing: index == 0 ? control : null,
              ),
              DebtSectionCard(
                children: [
                  for (final item in entry.value)
                    _ClosedRow(
                      item: item,
                      showScope: showScope,
                      onTap: () => _open(item),
                    ),
                ],
              ),
            ],
            // Boş süzgeçte açıklama sayfanın dibine iner (kullanıcı, 27
            // Kasım 2026).
            if (fill == null) ...[
              const SizedBox(height: AppGaps.block),
              const DebtFootnote(
                icon: Icons.task_alt,
                text: 'Ödemesi biten taksitli ve kişisiz kayıtlar.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClosedRow extends StatelessWidget {
  const _ClosedRow({
    required this.item,
    required this.onTap,
    this.showScope = false,
  });

  final DebtClosedItem item;
  final VoidCallback onTap;

  /// `Hepsi` görünümünde ikinci satırın başında kapsam simgesi.
  final bool showScope;

  /// Tutar soluk ve ince (kapanmış kayıt); ikinci satırda tür ya da kişi,
  /// sağda kapandığı gün.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(color: surfaces.inkMuted);
    final day = DateText.dayMonth(item.closedOn);
    final scope = showScope ? item.scope : null;
    return DebtRowFrame(
      leading: item.counterpartyName != null && !item.isInstallment
          ? PersonInitials(name: item.counterpartyName!)
          : AppIconCapsule(
              icon: item.isInstallment
                  ? Icons.event_repeat
                  : Icons.receipt_long_outlined,
            ),
      title: item.title,
      trailing: AppMoneyText(
        amount: item.amount,
        currency: 'TRY',
        size: AppMoneySize.row,
        style: TextStyle(fontWeight: FontWeight.w500, color: surfaces.inkMuted),
      ),
      subtitle: Row(
        children: [
          if (scope != null) DebtScopeIcon(scope),
          Expanded(
            child: Text(
              item.kindLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          ),
        ],
      ),
      subtitleTrailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: AppTextSizes.caption,
            color: surfaces.inkMuted,
          ),
          const SizedBox(width: AppSpacing.xxSmall),
          Text(day, style: small),
        ],
      ),
      onTap: onTap,
      semanticLabel: [
        item.title,
        MoneyText.format(item.amount, 'TRY'),
        item.kindLabel,
        ?scope?.label,
        'Kapandı $day',
      ].join('. '),
    );
  }
}

class _DebtClosedController extends LoadableViewModel {
  _DebtClosedController(this._repository);

  final DebtBookRepositoryContract _repository;
  List<DebtClosedItem>? items;

  bool get unauthorized => error?.isUnauthorized ?? false;
  String? get errorMessage => error?.message;

  Future<void> load() => loadSafely(() async {
    items = await _repository.loadClosed();
  });
}

/// Kapananların `Tür` süzgeci: taksitli ya da tek ödemeli (kişisiz) kayıt.
enum DebtClosedType {
  all('Tüm türler', Icons.layers_outlined),
  installment('Taksitli', Icons.event_repeat),
  single('Kişisiz', Icons.receipt_long_outlined);

  const DebtClosedType(this.label, this.icon);
  final String label;
  final IconData icon;

  bool matches(DebtClosedItem item) => switch (this) {
    all => true,
    installment => item.isInstallment,
    single => !item.isInstallment,
  };
}

/// Kapananların süzgeç paneli: Kapsam · Tür.
class _ClosedFilterSheet extends StatefulWidget {
  const _ClosedFilterSheet({
    required this.side,
    required this.type,
    required this.scope,
    required this.scopeVisible,
  });

  final DebtSide side;
  final DebtClosedType type;
  final TransactionScope? scope;
  final bool scopeVisible;

  @override
  State<_ClosedFilterSheet> createState() => _ClosedFilterSheetState();
}

class _ClosedFilterSheetState extends State<_ClosedFilterSheet> {
  late DebtClosedType _type = widget.type;
  late TransactionScope? _scope = widget.scope;

  @override
  Widget build(BuildContext context) => AppFilterSheet(
    title: widget.side == DebtSide.receivable
        ? 'Kapanan alacakları filtrele'
        : 'Kapanan borçları filtrele',
    onReset: _type == DebtClosedType.all && _scope == null
        ? null
        : () => setState(() {
            _type = DebtClosedType.all;
            _scope = null;
          }),
    onSubmit: () => Navigator.of(context).pop((_type, _scope)),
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
        child: AppFilterSegments<DebtClosedType>(
          values: DebtClosedType.values,
          selected: _type,
          label: (type) => type == DebtClosedType.all ? 'Hepsi' : type.label,
          onChanged: (value) => setState(() => _type = value),
          semanticLabel: 'Tür',
        ),
      ),
    ],
  );
}
