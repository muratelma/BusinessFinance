import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_form_error.dart';
import '../../../core/widgets/app_manage_rows.dart';
import '../../../core/widgets/app_fill_list.dart';
import '../../../core/widgets/app_no_results_view.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_pick_field.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_text_action.dart';
import '../../activities/data/activity_models.dart';
import '../data/debt_book_models.dart';
import 'counterparty_page_view.dart';
import 'debt_book_parts.dart';
import 'debt_person_parts.dart';

/// Kişiyi düzenle (kalem; §6.25, pano 24): ad, kapsam (abonelikteki açılır
/// alan), not, uygulamadan önceki bakiye; `Kişi yönetimi` kaydet düğmesinin
/// üstünde (Hesabı düzenle gibi). Kaydedince `true` döner.
class CounterpartyEditPage extends StatefulWidget {
  const CounterpartyEditPage({
    required this.page,
    required this.scopeVisible,
    required this.onSave,
    required this.onToggleActive,
    required this.onDelete,
    super.key,
  }) : initialScope = null;

  /// `Kişi oluştur` (Kişiler başlığındaki simge; 27 Kasım 2026): aynı form,
  /// not ve kişi yönetimi yok, düğme `Kişiyi oluştur`.
  const CounterpartyEditPage.create({
    required this.scopeVisible,
    required this.onSave,
    super.key,
    this.initialScope,
  }) : page = null,
       onToggleActive = null,
       onDelete = null;

  /// Düzenlenen kişi; `null` ise yeni kişi.
  final CounterpartyPageData? page;

  /// Yeni kişide kapsamın ön değeri.
  final TransactionScope? initialScope;
  final bool scopeVisible;

  /// Ad, not, kapsam ve iki açılış tutarı (sunucu biçiminde); yazıldıysa
  /// `null`, reddedildiyse formda gösterilecek cümle.
  final Future<String?> Function(
    String name,
    String? note,
    TransactionScope? scope,
    String receivable,
    String payable,
  )
  onSave;
  final Future<void> Function()? onToggleActive;
  final Future<void> Function()? onDelete;

  @override
  State<CounterpartyEditPage> createState() => _CounterpartyEditPageState();
}

class _CounterpartyEditPageState extends State<CounterpartyEditPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.page?.name ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.page?.note ?? '',
  );
  late final TextEditingController _receivable = TextEditingController(
    text: _initial(widget.page?.openingReceivable ?? '0'),
  );
  late final TextEditingController _payable = TextEditingController(
    text: _initial(widget.page?.openingPayable ?? '0'),
  );
  late TransactionScope? _scope =
      widget.page?.scope ?? widget.initialScope ?? TransactionScope.business;

  bool get _creating => widget.page == null;
  String? _error;
  bool _saving = false;

  static String _initial(String amount) =>
      isPositiveAmount(amount) ? MoneyText.field(amount) : '';

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _receivable.dispose();
    _payable.dispose();
    super.dispose();
  }

  String? _amount(TextEditingController controller) =>
      controller.text.trim().isEmpty
      ? '0.0000'
      : MoneyText.normalizeInput(controller.text);

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Kişinin adını yazın.');
      return;
    }
    final receivable = _amount(_receivable);
    final payable = _amount(_payable);
    if (receivable == null || payable == null) {
      setState(() => _error = 'Tutarı rakamla yazın.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final note = _note.text.trim();
    final error = await widget.onSave(
      name,
      note.isEmpty ? null : note,
      widget.scopeVisible ? _scope : null,
      receivable,
      payable,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  Widget _money(TextEditingController controller, String label) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: const [TurkishAmountInputFormatter()],
    decoration: InputDecoration(labelText: label, suffixText: 'TRY'),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppPageHeader(
            title: _creating ? 'Kişi oluştur' : 'Kişiyi düzenle',
            onBack: () => Navigator.maybePop(context),
          ),
          Expanded(
            child: ListView(
              padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
              children: [
                TextField(
                  controller: _name,
                  autofocus: _creating,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Ad'),
                ),
                if (widget.scopeVisible) ...[
                  const SizedBox(height: AppGaps.field),
                  AppPickField<TransactionScope?>(
                    label: 'Kapsam',
                    value: _scope,
                    onChanged: (value) => setState(() => _scope = value),
                    options: const [
                      AppPickOption<TransactionScope?>(
                        value: TransactionScope.business,
                        label: 'İşletme',
                        icon: Icons.storefront_outlined,
                      ),
                      AppPickOption<TransactionScope?>(
                        value: TransactionScope.personal,
                        label: 'Şahsi',
                        icon: Icons.person_outline,
                      ),
                    ],
                  ),
                ],
                // Not öbür alanlarla aynı boyda, tek satır (kullanıcı, 27
                // Kasım 2026); oluştururken de yazılır.
                const SizedBox(height: AppGaps.field),
                TextField(
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: 'Not (isteğe bağlı)',
                  ),
                ),
                const SizedBox(height: AppGaps.section),
                const AppSectionHeader.form(title: 'Uygulamadan önceki bakiye'),
                _money(_receivable, 'Size borcu'),
                const SizedBox(height: AppGaps.field),
                _money(_payable, 'Sizin borcunuz'),
                if (widget.page case final page?) ...[
                  const SizedBox(height: AppGaps.section),
                  const AppSectionHeader.form(title: 'Kişi yönetimi'),
                  AppRowsCard(
                    indent: AppManageRow.dividerIndent,
                    children: [
                      AppManageRow(
                        icon: page.isActive
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        label: page.isActive
                            ? 'Kişiyi pasife al'
                            : 'Kişiyi etkinleştir',
                        onTap: _saving ? null : widget.onToggleActive,
                      ),
                      AppManageRow(
                        icon: Icons.delete_outline,
                        label: 'Kişiyi sil',
                        destructive: true,
                        onTap: _saving ? null : widget.onDelete,
                      ),
                    ],
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.medium),
                  AppFormError(message: _error!),
                ],
                const SizedBox(height: AppSpacing.large),
                SizedBox(
                  height: AppSizes.button,
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _creating
                                ? 'Kişiyi oluştur'
                                : 'Değişiklikleri kaydet',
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

/// Kişinin bütün hareketleri (`Tümü`; pano 26–30 T1): başlık `Hareketler`,
/// sağ üstte filtre; arama ve altında kişi; aylara göre defter satırları.
class CounterpartyMovementsPage extends StatefulWidget {
  const CounterpartyMovementsPage({
    required this.name,
    required this.listenable,
    required this.movements,
    required this.runningBalances,
    required this.hasMore,
    required this.isLoadingMore,
    super.key,
    this.filterActive = false,
    this.onFilter,
    this.onClearFilter,
    this.filterLabels,
    this.onLoadMore,
    this.onOpen,
  });

  final String name;

  /// Kişi sayfasının denetleyicisi: yeniden okununca liste tazelenir.
  final Listenable listenable;
  final List<FinancialActivity> Function() movements;
  final Map<String, String> Function() runningBalances;
  final bool Function() hasMore;
  final bool Function() isLoadingMore;
  final bool filterActive;
  final VoidCallback? onFilter;

  /// Süzgeç boş sonuç verince `Filtreyi temizle`; seçili süzgeçlerin adları
  /// cümlede yazar.
  final VoidCallback? onClearFilter;
  final List<String> Function()? filterLabels;
  final VoidCallback? onLoadMore;
  final ValueChanged<FinancialActivity>? onOpen;

  @override
  State<CounterpartyMovementsPage> createState() =>
      _CounterpartyMovementsPageState();
}

class _CounterpartyMovementsPageState extends State<CounterpartyMovementsPage> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: widget.listenable,
        builder: (context, _) => _body(context),
      ),
    ),
  );

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final query = _query.text.trim().toLowerCase();
    final balances = widget.runningBalances();
    final rows = [
      for (final activity in widget.movements())
        if (query.isEmpty ||
            activity.title.toLowerCase().contains(query) ||
            personMovementTitle(activity).toLowerCase().contains(query))
          activity,
    ];
    final months = <String, List<FinancialActivity>>{};
    for (final activity in rows) {
      final day = DateTime.parse(activity.activityDate);
      months
          .putIfAbsent(DateText.monthYear(day.year, day.month), () => [])
          .add(activity);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(
          title: 'Hareketler',
          onBack: () => Navigator.maybePop(context),
          actions: [
            IconButton(
              tooltip: 'Filtre',
              icon: Icon(widget.filterActive ? Icons.filter_alt : Icons.tune),
              onPressed: widget.onFilter,
            ),
          ],
        ),
        Expanded(
          child: AppFillList(
            padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
            // Boş süzgeç: blok kalan alanda göze göre ortalı (27 Kasım 2026).
            fill: rows.isEmpty && query.isEmpty
                ? AppEmptyFill(
                    child: AppNoResultsView(
                      reason: AppNoResultsReason.filter,
                      inSection: true,
                      title: 'Bu filtreye uyan hareket yok',
                      message: switch (widget.filterLabels?.call() ??
                          const []) {
                        [] => null,
                        final names => AppNoResultsView.filterSentence(names),
                      },
                      actionLabel: widget.onClearFilter == null
                          ? null
                          : 'Filtreyi temizle',
                      onAction: widget.onClearFilter,
                    ),
                  )
                : null,
            children: [
              AppSearchField(
                controller: _query,
                hint: 'Hareket ara',
                onChanged: (_) => setState(() {}),
                onClear: () => setState(_query.clear),
              ),
              const SizedBox(height: AppSpacing.compact),
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xxSmall),
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: AppSizes.infoCapsule,
                      child: FittedBox(
                        child: PersonInitials(name: widget.name),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.small),
                    Flexible(
                      child: Text(
                        widget.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: surfaces.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (rows.isEmpty) ...[
                const SizedBox(height: AppGaps.block),
                if (query.isNotEmpty)
                  AppNoResultsView(
                    reason: AppNoResultsReason.search,
                    title: '“${_query.text.trim()}” için sonuç yok',
                    actionLabel: 'Aramayı temizle',
                    onAction: () => setState(_query.clear),
                  ),
              ],
              for (final entry in months.entries) ...[
                const SizedBox(height: AppGaps.block),
                DebtSectionTitle(title: entry.key),
                DebtRowsCard(
                  children: [
                    for (final activity in entry.value)
                      debtLedgerRow(
                        activity,
                        personName: widget.name,
                        balanceAfter: balances[activity.activityId],
                        onTap: widget.onOpen == null
                            ? null
                            : () => widget.onOpen!(activity),
                      ),
                  ],
                ),
              ],
              if (widget.hasMore() && query.isEmpty) ...[
                const SizedBox(height: AppGaps.card),
                Center(
                  child: widget.isLoadingMore()
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.compact),
                          child: CircularProgressIndicator(),
                        )
                      : AppTextAction(
                          label: 'Daha eski hareketler',
                          onPressed: widget.onLoadMore,
                        ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// `Diğer işlemler` ve `Ne oldu?` panellerinin seçeneği.
enum DebtAction {
  sale('Satış', 'Veresiye', Icons.sell_outlined, DebtSide.receivable),
  purchase('Alım', 'Vadeli', Icons.shopping_bag_outlined, DebtSide.payable),
  collect('Tahsilat', 'Para aldım', Icons.south_west, DebtSide.receivable),
  pay('Ödeme', 'Para verdim', Icons.north_east, DebtSide.payable),
  lend(
    'Borç verdim',
    'Geri alacağım',
    Icons.volunteer_activism_outlined,
    DebtSide.receivable,
  ),
  borrow(
    'Borç aldım',
    'Geri vereceğim',
    Icons.payments_outlined,
    DebtSide.payable,
  ),
  advanceOut(
    'Avans verdim',
    'İşten düşülecek',
    Icons.outbox_outlined,
    DebtSide.receivable,
  ),
  advanceIn(
    'Avans aldım',
    'Satıştan düşülecek',
    Icons.move_to_inbox_outlined,
    DebtSide.payable,
  ),
  installmentSale(
    'Taksitli satış',
    'Her ay tahsilat',
    Icons.event_repeat,
    DebtSide.receivable,
  ),
  installmentPurchase(
    'Taksitli alım',
    'Her ay ödeme',
    Icons.event_repeat,
    DebtSide.payable,
  ),
  writeOff(
    'Alacağı sildim',
    'Beklemiyorum',
    Icons.money_off_outlined,
    DebtSide.receivable,
  ),
  forgiven(
    'Borç silindi',
    'Ödemeyeceğim',
    Icons.money_off_outlined,
    DebtSide.payable,
  ),
  credit(
    'Kredi çektim',
    'Bankadan, taksitle',
    Icons.account_balance_outlined,
    DebtSide.payable,
  );

  const DebtAction(this.label, this.hint, this.icon, this.side);

  /// Kaydın her yerdeki işareti (`05-EKRAN-TASARIMI.md` §6.45): taksitli
  /// kayıtta halka, avans ve borç parada ₺'li para; diğerlerinde simge
  /// yeterlidir (`null`).
  Widget? glyph(Color color) => switch (this) {
    lend || borrow => DebtActionGlyph(color: color, badge: Icons.replay),
    advanceOut ||
    advanceIn => DebtActionGlyph(color: color, badge: Icons.schedule),
    installmentSale => DebtActionGlyph(
      color: color,
      icon: Icons.sell_outlined,
      ring: true,
    ),
    installmentPurchase => DebtActionGlyph(
      color: color,
      icon: Icons.shopping_bag_outlined,
      ring: true,
    ),
    credit => DebtActionGlyph(
      color: color,
      icon: Icons.account_balance_outlined,
      ring: true,
    ),
    _ => null,
  };

  final String label;
  final String hint;
  final IconData icon;
  final DebtSide side;

  /// Yeni borç doğuran seçenek: pasif kişiye yazılmaz.
  bool get createsDebt => switch (this) {
    collect || pay || writeOff || forgiven => false,
    _ => true,
  };
}

/// İki sütunlu seçim paneli (D1; §6.38–§6.40): sol alacak tarafı (yeşil),
/// sağ borç tarafı (kırmızı). [title] kişi sayfasında `Diğer işlemler`,
/// genel `+`ta `Ne oldu?`. Seçilen seçeneği döner.
class DebtActionSheet extends StatelessWidget {
  const DebtActionSheet({
    required this.title,
    required this.rows,
    super.key,
    this.wide,
    this.personActive = true,
  });

  final String title;

  /// Satır satır çiftler (alacak, borç).
  final List<(DebtAction, DebtAction)> rows;

  /// En altta tam satır, içerik ortada (`Kredi çektim`; K1).
  final DebtAction? wide;
  final bool personActive;

  /// Kişi sayfasının `Diğer işlemler` satırları.
  static const personRows = [
    (DebtAction.lend, DebtAction.borrow),
    (DebtAction.advanceOut, DebtAction.advanceIn),
    (DebtAction.installmentSale, DebtAction.installmentPurchase),
    (DebtAction.writeOff, DebtAction.forgiven),
  ];

  /// Genel `Ne oldu?` satırları.
  static const generalRows = [
    (DebtAction.sale, DebtAction.purchase),
    (DebtAction.collect, DebtAction.pay),
    (DebtAction.lend, DebtAction.borrow),
    (DebtAction.advanceOut, DebtAction.advanceIn),
    (DebtAction.installmentSale, DebtAction.installmentPurchase),
    (DebtAction.writeOff, DebtAction.forgiven),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget tile(DebtAction action, {bool centered = false}) => DebtQuickTile(
      icon: action.icon,
      iconColor: debtSideColor(context, action.side),
      glyph: action.glyph(debtSideColor(context, action.side)),
      label: action.label,
      hint: action.hint,
      centered: centered,
      onTap: !personActive && action.createsDebt
          ? null
          : () => Navigator.of(context).pop(action),
    );
    Widget head(DebtSide side, String label) => Expanded(
      child: Row(
        children: [
          Icon(
            side == DebtSide.receivable ? Icons.south_west : Icons.north_east,
            size: AppTextSizes.row,
            color: debtSideColor(context, side),
          ),
          const SizedBox(width: AppSpacing.xSmall),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: debtSideColor(context, side),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: AppSheetInsets.detail(context),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Görünen başlık yok (kullanıcı, 27 Kasım 2026): panel `+` ya da
            // kişinin `Diğer` düğmesinden açılır, bağlam belli; `Alacak
            // tarafı` / `Borç tarafı` başlık görevini görür. Ekran okuyucu
            // paneli yine adıyla duyurur.
            Semantics(
              header: true,
              label: title,
              child: const SizedBox.shrink(),
            ),
            Row(
              children: [
                head(DebtSide.receivable, 'Alacak tarafı'),
                const SizedBox(width: AppSpacing.small),
                head(DebtSide.payable, 'Borç tarafı'),
              ],
            ),
            const SizedBox(height: AppSpacing.small),
            for (final (left, right) in rows) ...[
              Row(
                children: [
                  Expanded(child: tile(left)),
                  const SizedBox(width: AppSpacing.small),
                  Expanded(child: tile(right)),
                ],
              ),
              const SizedBox(height: AppSpacing.small),
            ],
            if (wide != null) tile(wide!, centered: true),
            if (!personActive) ...[
              const SizedBox(height: AppSpacing.small),
              const DebtFieldNote(
                'Pasif kişiye yeni borç yazılmaz; tahsilat, ödeme ve silme yazılır.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// `Ne oldu?` seçeneğinin küçük işareti: zeminsiz, seçenekteki simgeyle aynı
/// boyda. Halka taksitli planı, ₺'li para avans ve borç parayı söyler.
class DebtActionGlyph extends StatelessWidget {
  const DebtActionGlyph({
    required this.color,
    super.key,
    this.icon,
    this.badge,
    this.ring = false,
  });

  final Color color;
  final IconData? icon;
  final IconData? badge;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final Widget inner = icon != null
        ? Icon(
            icon,
            size: ring ? AppSpacing.step14 : AppSpacing.step20,
            color: color,
          )
        : Container(
            width: AppSpacing.medium,
            height: AppSpacing.medium,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 1.6),
            ),
            alignment: Alignment.center,
            child: Text(
              '₺',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: color,
                fontSize: AppSpacing.medium * AppTextSizes.glyphRatio,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: AppSpacing.large,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (ring)
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: 0.35,
                  strokeWidth: 2,
                  strokeCap: StrokeCap.round,
                  backgroundColor: color.withValues(alpha: 0.2),
                  color: color,
                ),
              ),
            Transform.translate(
              offset: badge == null ? Offset.zero : const Offset(-2, -2),
              child: inner,
            ),
            if (badge != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: Icon(badge, size: AppSpacing.compact, color: color),
              ),
          ],
        ),
      ),
    );
  }
}
