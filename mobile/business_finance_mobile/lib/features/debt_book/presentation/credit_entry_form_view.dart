import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/network/client_request_id.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_date_leaf.dart';
import '../../../core/widgets/app_form_error.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_pick_field.dart';
import '../../../core/widgets/app_section_header.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';
import 'debt_entry_form_view.dart';
import 'debt_entry_sheet.dart';
import 'debt_person_parts.dart';

/// Kredinin türü (`05-EKRAN-TASARIMI.md` §6.48, pano 54): adın ön değerini
/// ve kapsamın ön değerini verir. İhtiyaç ve konut kredisi bankanın bireysel
/// ürünüdür (Şahsi), işletme kredisi ticaridir (İşletme); taşıt kredisi iki
/// türlü de olabilir, kapsamı kullanıcı seçer (kullanıcı, 30 Kasım 2026).
/// Ön değer açıklama satırı taşımaz: kapsam alanı hemen altındadır.
enum CreditKind {
  personal('İhtiyaç', Icons.shopping_bag_outlined, TransactionScope.personal),
  vehicle('Taşıt', Icons.directions_car_outlined, null),
  housing('Konut', Icons.home_outlined, TransactionScope.personal),
  business('İşletme', Icons.storefront_outlined, TransactionScope.business);

  const CreditKind(this.label, this.icon, this.scope);

  final String label;
  final IconData icon;

  /// Türün söylediği kapsam; boşsa kullanıcı seçer.
  final TransactionScope? scope;

  /// Adın ön değeri (`Taşıt kredisi`).
  String get defaultName => '$label kredisi';
}

/// `Kredi çektim` formu (pano 54): banka, tür, ad ve kapsam; çekilen para;
/// geri ödeme; masraf ve uygulamadan önce; sunucudan gelen özet. `Taksitli`
/// anahtarı yoktur (kredi her zaman taksitlidir). Kayıt borç tarafında,
/// kaynağı nakit, kredi işaretli bir taksitli borçtur.
class CreditEntryFormView extends StatefulWidget {
  const CreditEntryFormView({
    required this.today,
    super.key,
    this.scopeVisible = true,
    this.accountOptions = const [],
    this.feeCategoryOptions = const [],
    this.initialAccountId,
    this.initialPerson,
    this.onBack,
    this.onPickBank,
    this.onPreview,
    this.onSubmit,
  });

  final DateTime today;
  final bool scopeVisible;
  final List<AppAccountOption> accountOptions;

  /// Masrafın yazılacağı gider kategorileri.
  final List<AppCategoryOption> feeCategoryOptions;
  final String? initialAccountId;
  final DebtPersonChoice? initialPerson;
  final VoidCallback? onBack;
  final Future<DebtPersonChoice?> Function()? onPickBank;
  final Future<DebtSchedulePreview?> Function(Map<String, Object?> query)?
  onPreview;
  final Future<String?> Function(DebtEntryDraft draft)? onSubmit;

  @override
  State<CreditEntryFormView> createState() => _CreditEntryFormViewState();
}

class _CreditEntryFormViewState extends State<CreditEntryFormView> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _installment = TextEditingController();
  final TextEditingController _count = TextEditingController();
  final TextEditingController _fee = TextEditingController();
  final String _requestId = newClientRequestId();

  late DebtPersonChoice? _bank = widget.initialPerson;
  late String? _account = widget.initialAccountId;
  late String _date = _iso(widget.today);

  /// İlk taksit bir ay sonra (kredinin ilk taksidi çekildiği gün değildir).
  late String _firstDue = _iso(
    DateTime(widget.today.year, widget.today.month + 1, widget.today.day),
  );
  CreditKind? _kind;
  TransactionScope? _scope;

  /// Kapsam türden geldi (kullanıcı değiştirmedi).
  bool _scopeFromKind = false;
  bool _feeOn = false;
  AppCategoryValue? _feeCategory;
  bool _carriedOver = false;
  DebtSchedulePreview? _preview;
  int _previewGeneration = 0;
  bool _saving = false;
  String? _error;

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _installment.dispose();
    _count.dispose();
    _fee.dispose();
    super.dispose();
  }

  void _pickKind(CreditKind kind) {
    setState(() {
      final previous = _kind;
      _kind = kind;
      // Ad boşsa ya da önceki türün ön değeriyse yeni türün adı yazılır;
      // kullanıcının yazdığı ada dokunulmaz.
      final name = _name.text.trim();
      if (name.isEmpty || name == previous?.defaultName) {
        _name.text = kind.defaultName;
      }
      if (kind.scope != null) {
        _scope = kind.scope;
        _scopeFromKind = true;
      } else if (_scopeFromKind) {
        _scope = null;
        _scopeFromKind = false;
      }
    });
  }

  Future<void> _pickBank() async {
    final picked = await widget.onPickBank?.call();
    if (picked != null && mounted) setState(() => _bank = picked);
  }

  String? get _feeAmount {
    if (!_feeOn || _carriedOver) return null;
    final fee = MoneyText.normalizeInput(_fee.text);
    return fee != null && isPositiveAmount(fee) ? fee : null;
  }

  /// Özet sunucudan: taksitler, geri ödenecek, hesaba geçen ve faiz ve
  /// masraflar. Alanlar değiştikçe yeniden istenir; yalnız son cevap yazılır.
  Future<void> _refreshPreview() async {
    final load = widget.onPreview;
    final count = int.tryParse(_count.text.trim());
    final per = MoneyText.normalizeInput(_installment.text);
    final amount = MoneyText.normalizeInput(_amount.text);
    if (load == null ||
        count == null ||
        count < 1 ||
        per == null ||
        !isPositiveAmount(per)) {
      if (_preview != null) setState(() => _preview = null);
      return;
    }
    final generation = ++_previewGeneration;
    final result = await load({
      'firstDueDate': _firstDue,
      'installmentCount': count,
      'installmentAmount': per,
      if (amount != null && isPositiveAmount(amount)) 'principal': amount,
      'openingFee': ?_feeAmount,
    });
    if (!mounted || generation != _previewGeneration) return;
    setState(() => _preview = result);
  }

  String? _validate() {
    if (_bank == null) return 'Bankayı seçin.';
    if (_name.text.trim().isEmpty) return 'Kredinin adını yazın.';
    if (widget.scopeVisible && _scope == null) return 'Kapsamı seçin.';
    final amount = MoneyText.normalizeInput(_amount.text);
    if (amount == null || !isPositiveAmount(amount)) {
      return _carriedOver ? 'Kalan tutarı yazın.' : 'Çekilen tutarı yazın.';
    }
    if (!_carriedOver && _account == null) {
      return 'Paranın yattığı hesabı seçin.';
    }
    final per = MoneyText.normalizeInput(_installment.text);
    if (per == null || !isPositiveAmount(per)) return 'Taksit tutarını yazın.';
    final count = int.tryParse(_count.text.trim());
    if (count == null || count < 1) return 'Taksit sayısını yazın.';
    // Taksitlerin toplamı alınan paradan az olamaz
    // (`debt.repayment_below_principal`); istek gitmeden söylenir.
    if ((double.parse(per) * count * 10000).round() <
        (double.parse(amount) * 10000).round()) {
      return 'Taksitlerin toplamı aldığınız tutardan az olamaz. Bankanın '
          'söylediği taksit tutarını yazın; faiz bu tutarın içindedir.';
    }
    if (_feeOn && !_carriedOver) {
      final fee = _feeAmount;
      if (fee == null) return 'Masrafı yazın.';
      if (_feeCategory == null) return 'Masrafın kategorisini seçin.';
    }
    return null;
  }

  Future<void> _submit() async {
    final submit = widget.onSubmit;
    if (submit == null || _saving) return;
    final invalid = _validate();
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    final draft = DebtEntryDraft(
      kind: DebtEntryKind.borrow,
      side: DebtSide.payable,
      person: _bank,
      amount: MoneyText.normalizeInput(_amount.text)!,
      date: _date,
      scope: widget.scopeVisible ? _scope : null,
      accountId: _carriedOver ? null : _account,
      description: _name.text.trim(),
      installmentCount: int.parse(_count.text.trim()),
      firstDueDate: _firstDue,
      installmentAmount: MoneyText.normalizeInput(_installment.text),
      carriedOver: _carriedOver,
      isCredit: true,
      openingFee: _feeAmount,
      openingFeeCategoryId: _feeAmount == null
          ? null
          : _feeCategory?.categoryId,
      clientRequestId: _requestId,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await submit(draft);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  Widget _money(
    TextEditingController controller,
    String label, {
    String? helper,
  }) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: const [TurkishAmountInputFormatter()],
    onChanged: (_) {
      setState(() {});
      _refreshPreview();
    },
    decoration: InputDecoration(
      labelText: label,
      prefixText: '₺',
      helperText: helper,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    final fields = <Widget>[
      AppFormField(
        child: DebtPersonField(
          name: _bank?.name,
          locked: false,
          onTap: widget.onPickBank == null ? null : _pickBank,
          label: 'Banka',
          placeholder: 'Banka seçin ya da ekleyin',
        ),
      ),
      AppFormField(
        child: CreditKindTiles(selected: _kind, onSelected: _pickKind),
      ),
      AppFormField(
        child: TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Kredinin adı'),
        ),
      ),
      if (widget.scopeVisible)
        AppFormField(
          child: AppPickField<TransactionScope?>(
            label: 'Kapsam',
            value: _scope,
            onChanged: (value) => setState(() {
              _scope = value;
              _scopeFromKind = false;
            }),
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
        ),
      AppSectionHeader.form(
        title: _carriedOver ? 'Kalan borç' : 'Çekilen para',
      ),
      const SizedBox(height: AppGaps.sectionTitle),
      AppFormField(
        child: _money(_amount, _carriedOver ? 'Kalan tutar' : 'Çekilen tutar'),
      ),
      if (!_carriedOver)
        AppFormField(
          child: AppAccountField(
            label: 'Paranın yattığı hesap',
            options: widget.accountOptions,
            value: _account,
            onChanged: (value) => setState(() => _account = value),
          ),
        ),
      AppFormField(
        child: AppDateField(
          label: _carriedOver ? 'İtibarıyla' : 'Gün',
          value: _date,
          lastDate: widget.today,
          onChanged: (value) => setState(() => _date = value),
        ),
      ),
      const AppSectionHeader.form(title: 'Geri ödeme'),
      const SizedBox(height: AppGaps.sectionTitle),
      AppFormField(
        // Boşken etiket faizin içinde olduğunu söyler; yazılınca kısa kalır
        // (kullanıcı, 30 Kasım 2026: ayrı yardım satırı yerine).
        child: _money(
          _installment,
          _installment.text.trim().isEmpty
              ? 'Taksit tutarı (faiz dahil)'
              : 'Taksit tutarı',
        ),
      ),
      AppFormField(
        child: TextFormField(
          controller: _count,
          keyboardType: TextInputType.number,
          onChanged: (_) => _refreshPreview(),
          decoration: InputDecoration(
            labelText: _carriedOver ? 'Kalan taksit sayısı' : 'Taksit sayısı',
          ),
        ),
      ),
      AppFormField(
        child: AppDateField(
          label: _carriedOver ? 'Sıradaki taksit günü' : 'İlk taksit günü',
          value: _firstDue,
          onChanged: (value) {
            setState(() => _firstDue = value);
            _refreshPreview();
          },
        ),
      ),
      const SizedBox(height: AppSpacing.xSmall),
      AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_carriedOver) ...[
              DebtOptionBlock(
                title: 'Masraf kesildi',
                hint: 'Dosya ya da tahsis ücreti',
                value: _feeOn,
                onChanged: (value) {
                  setState(() => _feeOn = value);
                  _refreshPreview();
                },
                children: [
                  AppFormField(child: _money(_fee, 'Masraf')),
                  AppCategoryField(
                    options: widget.feeCategoryOptions,
                    value: _feeCategory,
                    showScope: false,
                    onChanged: (value) => setState(() => _feeCategory = value),
                  ),
                ],
              ),
              const Divider(height: 1, indent: AppSpacing.medium),
            ],
            DebtOptionBlock(
              title: 'Uygulamadan önce oluştu',
              hint: 'Yalnız kalan tutar yazılır',
              value: _carriedOver,
              onChanged: (value) {
                setState(() => _carriedOver = value);
                _refreshPreview();
              },
              children: const [
                DebtFieldNote('Hesap bakiyesi ve raporlar değişmez.'),
              ],
            ),
          ],
        ),
      ),
      if (preview != null && preview.items.isNotEmpty) ...[
        const SizedBox(height: AppGaps.section),
        CreditPreviewCard(preview: preview, carriedOver: _carriedOver),
      ],
      const SizedBox(height: AppGaps.section),
      if (_error != null) ...[
        AppFormError(message: _error!),
        const SizedBox(height: AppGaps.notice),
      ],
      FilledButton(
        onPressed: _saving ? null : _submit,
        child: Text(_saving ? 'Kaydediliyor' : 'Kaydet'),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: 'Kredi çektim', onBack: widget.onBack),
        Expanded(
          child: ListView(padding: AppPageInsets.form, children: fields),
        ),
      ],
    );
  }
}

/// Kredi türü: alan boyunda dört eşit kutu (simge ve ad); üstteki küçük
/// başlık parçalı düğmeninki (`AppChoiceSegments`).
class CreditKindTiles extends StatelessWidget {
  const CreditKindTiles({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final CreditKind? selected;
  final ValueChanged<CreditKind> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kredi türü',
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: AppTextSizes.caption,
            color: surfaces.inkMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Row(
          children: [
            for (final (index, kind) in CreditKind.values.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.small),
              Expanded(child: _tile(context, kind)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _tile(BuildContext context, CreditKind kind) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final on = kind == selected;
    final radius = BorderRadius.circular(AppRadius.field);
    return Semantics(
      button: true,
      selected: on,
      label: 'Kredi türü: ${kind.label}',
      excludeSemantics: true,
      child: Material(
        color: surfaces.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: on ? surfaces.ink : surfaces.borderStrong,
            width: on ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => onSelected(kind),
          child: SizedBox(
            height: AppSizes.fieldHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  kind.icon,
                  size: AppSpacing.step20,
                  color: on ? surfaces.ink : surfaces.inkMuted,
                ),
                const SizedBox(height: AppSpacing.xxSmall),
                Text(
                  kind.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: on ? surfaces.ink : surfaces.inkMuted,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kredinin özeti: kaydedilince açılacak kayıt sayfasının diliyle (30
/// Kasım 2026; kullanıcı: önceki özet "çok beyaz"). Üstte kayıt sayfasının
/// özet kartı — halka ve banka, `Geri ödenecek`, büyük tutar, gri bölümde
/// `Hesaba geçen` ve `Faiz ve masraflar` (sunucudan) — altında `Taksitler`
/// kartı: ilk üç taksit gün yaprağıyla, `N taksit daha · son taksit …`.
class CreditPreviewCard extends StatelessWidget {
  const CreditPreviewCard({
    required this.preview,
    super.key,
    this.carriedOver = false,
  });

  final DebtSchedulePreview preview;
  final bool carriedOver;

  static const _shown = 3;

  @override
  Widget build(BuildContext context) {
    final items = preview.items;
    final net = preview.netToAccount;
    final cost = preview.interestAndFees;
    final rest = items.length - _shown;
    final cells = <DebtInfoCell>[
      if (net != null && !carriedOver)
        DebtInfoCell(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Hesaba geçen',
          value: MoneyText.format(net, 'TRY'),
        )
      else
        DebtInfoCell(
          icon: Icons.event_outlined,
          label: 'İlk taksit',
          value: DateText.dayMonthYear(items.first.dueDate),
        ),
      if (cost != null && !carriedOver)
        DebtInfoCell(
          icon: Icons.percent,
          label: 'Faiz ve masraflar',
          value: MoneyText.format(cost, 'TRY'),
        )
      else
        DebtInfoCell(
          icon: Icons.event_available_outlined,
          label: 'Son taksit',
          value: DateText.dayMonthYear(items.last.dueDate),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader.form(title: 'Özet'),
        DebtSummaryCard(
          leading: DebtSideMark(
            icon: Icons.account_balance_outlined,
            side: DebtSide.payable,
            count: items.length,
          ),
          kind: carriedOver
              ? 'Kalan · ${items.length} taksit'
              : 'Geri ödenecek · ${items.length} taksit',
          amount: preview.totalRepayment,
          cells: cells,
          // Tek kart (kullanıcı, 30 Kasım 2026): taksitler gri bandın altında
          // aynı kartta sürer; iki ayrı kart kopuk görünüyordu.
          footer: rest > 0
              ? DebtMoreRow(
                  label: '$rest taksit daha',
                  detail:
                      'son taksit ${DateText.dayMonthYear(items.last.dueDate)}',
                  onTap: null,
                )
              : null,
          rows: [
            for (final item in items.take(_shown))
              DebtRowFrame(
                leading: AppDateLeaf.fromDate(DateTime.parse(item.dueDate)),
                title: '${item.sequence}. taksit',
                trailing: DebtRowAmount(item.amount),
                semanticLabel: [
                  DateText.dayMonthYear(item.dueDate),
                  '${item.sequence}. taksit',
                  MoneyText.format(item.amount, 'TRY'),
                ].join('. '),
              ),
          ],
        ),
      ],
    );
  }
}
