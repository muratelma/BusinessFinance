import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_breakpoints.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/network/client_request_id.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_date_leaf.dart';
import '../../../core/widgets/app_form_error.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_segment_rail.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';
import 'debt_entry_sheet.dart';
import 'debt_person_parts.dart';

/// Takvim önizlemesinin bir satırı; tutar ve gün sunucudandır.
class DebtPreviewInstallment {
  const DebtPreviewInstallment({
    required this.sequence,
    required this.dueDate,
    required this.amount,
  });

  final int sequence;
  final String dueDate;
  final String amount;
}

/// Formun gönderdiği kayıt; hangi uca gideceğini sayfa bilir (K1: kaydın
/// nereye yazılacağını uygulama bilir).
class DebtEntryDraft {
  const DebtEntryDraft({
    required this.kind,
    required this.side,
    required this.amount,
    required this.date,
    required this.clientRequestId,
    this.person,
    this.categoryId,
    this.scope,
    this.accountId,
    this.dueDate,
    this.description,
    this.upfrontAmount,
    this.upfrontAccountId,
    this.installmentCount,
    this.firstDueDate,
    this.installmentAmount,
    this.carriedOver = false,
    this.isCredit = false,
    this.openingFee,
    this.openingFeeCategoryId,
  });

  final DebtEntryKind kind;

  /// Kaydın açtığı taraf (avansta seçilen yön).
  final DebtSide side;
  final DebtPersonChoice? person;
  final String amount;
  final String date;
  final String? categoryId;
  final TransactionScope? scope;
  final String? accountId;
  final String? dueDate;
  final String? description;
  final String? upfrontAmount;
  final String? upfrontAccountId;

  /// Doluysa taksitli kayıt.
  final int? installmentCount;
  final String? firstDueDate;
  final String? installmentAmount;
  final bool carriedOver;

  /// Banka kredisi (`Kredi çektim`).
  final bool isCredit;

  /// Kredinin açılış masrafı ve gider kategorisi: hesaba çekilen eksi
  /// masraf geçer, masraf o gün gider yazılır.
  final String? openingFee;
  final String? openingFeeCategoryId;
  final String clientRequestId;

  bool get isInstallments => installmentCount != null;
}

/// Yeni borç ya da alacak formu (`05-EKRAN-TASARIMI.md` §3.4). Tam sayfa,
/// alt çubuksuz. Ana alanlar her zaman görünür; isteğe bağlı üç blok
/// (`Peşin / avans`, `Taksitli`, `Uygulamadan önce oluştu`) kapalı satır olarak
/// durur ve açılınca genişler. Sunucuya bağlama Faz 7'dedir.
class DebtEntryFormView extends StatefulWidget {
  const DebtEntryFormView({
    required this.kind,
    required this.today,
    super.key,
    this.personName,
    this.personLocked = false,
    this.accountOptions = const [],
    this.categoryOptions = const [],
    this.initialCategoryId,
    this.initialAccountId,
    this.initialAmount,
    this.initialDate,
    this.initialDueDate,
    this.initialDescription,
    this.notices = const [],
    this.initialUpfront = false,
    this.initialUpfrontAmount,
    this.initialInstallments = false,
    this.initialInstallmentCount,
    this.initialCarriedOver = false,
    this.initialAdvanceSide = DebtSide.payable,
    this.credit = false,
    this.preview = const [],
    this.previewTotalCount,
    this.previewLastDate,
    this.onBack,
    this.onPickPerson,
    this.initialPerson,
    this.onPreview,
    this.onSubmit,
  });

  /// Kişi sayfasından açıldığında kişi (kimliğiyle).
  final DebtPersonChoice? initialPerson;

  /// Sunucunun takvim önizlemesi (taksit sayısı, ilk vade, tutar ya da taksit
  /// tutarı); okunamazsa `null`.
  final Future<DebtSchedulePreview?> Function(Map<String, Object?> query)?
  onPreview;

  /// Yazıldıysa `null`, reddedildiyse formun içinde gösterilecek cümle.
  final Future<String?> Function(DebtEntryDraft draft)? onSubmit;

  final DebtEntryKind kind;
  final DateTime today;
  final String? personName;

  /// Kişi sayfasından açıldı: kişi değiştirilemez.
  final bool personLocked;
  final List<AppAccountOption> accountOptions;
  final List<AppCategoryOption> categoryOptions;
  final String? initialCategoryId;
  final String? initialAccountId;
  final String? initialAmount;

  /// Belgeden okunan gün, vade ve ad (fiş, dekont); kullanıcı değiştirebilir.
  final String? initialDate;
  final String? initialDueDate;
  final String? initialDescription;

  /// Belge okumasının uyarıları (ör. aynı faturanın daha önce girilmiş
  /// olması); formun başında yazılır, kaydı engellemez.
  final List<String> notices;
  final bool initialUpfront;
  final String? initialUpfrontAmount;
  final bool initialInstallments;

  /// `Kredi çektim`: taslak kredi olarak işaretlenir.
  final bool credit;
  final int? initialInstallmentCount;
  final bool initialCarriedOver;

  /// Avansta tarafın ön değeri: `payable` aldım (kişiye borçlusunuz).
  final DebtSide initialAdvanceSide;

  /// Sunucunun takvim önizlemesi (ilk üç taksit) ve toplamı.
  final List<DebtPreviewInstallment> preview;
  final int? previewTotalCount;
  final String? previewLastDate;
  final VoidCallback? onBack;
  final Future<DebtPersonChoice?> Function()? onPickPerson;

  @override
  State<DebtEntryFormView> createState() => _DebtEntryFormViewState();
}

class _DebtEntryFormViewState extends State<DebtEntryFormView> {
  late final TextEditingController _amount = TextEditingController(
    text: widget.initialAmount == null
        ? null
        : MoneyText.field(widget.initialAmount!),
  );
  late final TextEditingController _upfrontAmount = TextEditingController(
    text: widget.initialUpfrontAmount == null
        ? null
        : MoneyText.field(widget.initialUpfrontAmount!),
  );
  late final TextEditingController _count = TextEditingController(
    text: widget.initialInstallmentCount?.toString(),
  );
  late final TextEditingController _description = TextEditingController(
    text: widget.initialDescription,
  );
  late final TextEditingController _installmentAmount = TextEditingController(
    text: widget.preview.isEmpty
        ? null
        : MoneyText.field(widget.preview.first.amount),
  );
  late String _date = widget.initialDate ?? _iso(widget.today);
  late String? _due = widget.initialDueDate;
  late String? _firstDue = widget.preview.firstOrNull?.dueDate;
  late String? _account = widget.initialAccountId;
  late String? _upfrontAccount = widget.initialAccountId;
  late AppCategoryValue? _category = widget.initialCategoryId == null
      ? null
      : AppCategoryValue(widget.initialCategoryId!);
  late bool _upfront = widget.initialUpfront;
  late bool _installments = widget.initialInstallments;
  late bool _carriedOver = widget.initialCarriedOver;
  late DebtSide _advanceSide = widget.initialAdvanceSide;
  late DebtPersonChoice? _person =
      widget.initialPerson ??
      (widget.personName == null
          ? null
          : DebtPersonChoice(name: widget.personName!));
  late List<DebtPreviewInstallment> _preview = widget.preview;
  late int? _previewCount = widget.previewTotalCount;
  late String? _previewLast = widget.previewLastDate;
  String? _previewTotal;
  int _previewGeneration = 0;
  final String _requestId = newClientRequestId();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Taksitli açılan formun özeti ilk açılışta da sunucudan gelir
    // (`Taksitli satış` / `Taksitli alım` ve belge önerileri).
    if (_installments) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshPreview());
    }
  }

  Future<void> _pickPerson() async {
    final picked = await widget.onPickPerson?.call();
    if (picked != null && mounted) setState(() => _person = picked);
  }

  /// Takvim önizlemesi sunucudan; alanlar değiştikçe yeniden istenir ve
  /// yalnız son isteğin cevabı yazılır.
  Future<void> _refreshPreview() async {
    final load = widget.onPreview;
    final count = int.tryParse(_count.text.trim());
    final first = _firstDue;
    final amount = MoneyText.normalizeInput(_amount.text);
    final perInstallment = _isTrade
        ? null
        : MoneyText.normalizeInput(_installmentAmount.text);
    if (load == null ||
        !_installments ||
        count == null ||
        count < 1 ||
        first == null ||
        (amount == null && perInstallment == null)) {
      if (_preview.isNotEmpty) setState(() => _preview = const []);
      return;
    }
    final generation = ++_previewGeneration;
    final result = await load({
      'firstDueDate': first,
      'installmentCount': count,
      if (perInstallment != null)
        'installmentAmount': perInstallment
      else
        'amount': amount,
    });
    if (!mounted || generation != _previewGeneration) return;
    setState(() {
      _preview = [
        for (final item
            in result?.items ??
                const <({int sequence, String dueDate, String amount})>[])
          DebtPreviewInstallment(
            sequence: item.sequence,
            dueDate: item.dueDate,
            amount: item.amount,
          ),
      ];
      _previewCount = result?.items.length;
      _previewLast = result?.items.lastOrNull?.dueDate;
      _previewTotal = result?.totalRepayment;
    });
  }

  /// Kişi zorunlu mu: kişisiz kayıt yalnız alımda (fatura) ve taksitli borç
  /// parada olur (`02-TASARIM.md` §5). Taksitli satış bir müşteriden
  /// taksitle alınacak paradır, kişisiz anlamı yoktur (§6.44 önerisi,
  /// kullanıcı onayı 30 Kasım 2026).
  bool get _personRequired =>
      _kind == DebtEntryKind.sale ||
      (!_installments && _kind != DebtEntryKind.purchase);

  String? _validate() {
    final amount = MoneyText.normalizeInput(_amount.text);
    if (amount == null || !isPositiveAmount(amount)) return 'Tutarı yazın.';
    if (_person == null && _personRequired) return 'Kişiyi seçin.';
    if (_isTrade && !_carriedOver && _category == null) {
      return 'Kategoriyi seçin.';
    }
    if (!_isTrade && !_carriedOver && _account == null) {
      return 'Hesabı seçin.';
    }
    if (_installments) {
      final count = int.tryParse(_count.text.trim());
      if (count == null || count < 1) return 'Taksit sayısını yazın.';
      if (_firstDue == null) return 'İlk taksit gününü seçin.';
      // Taksit tutarıyla yazılan kayıtta toplam geri ödeme alınan paradan az
      // olamaz (`debt.repayment_below_principal`); istek gitmeden söylenir.
      final per = MoneyText.normalizeInput(_installmentAmount.text);
      if (!_isTrade && per != null && isPositiveAmount(per)) {
        final total = (double.parse(per) * count * 10000).round();
        if (total < (double.parse(amount) * 10000).round()) {
          return 'Taksitlerin toplamı aldığınız tutardan az olamaz. '
              'Bankanın söylediği taksit tutarını yazın; faiz bu tutarın '
              'içindedir.';
        }
      }
    }
    if (_upfront && _isTrade && !_carriedOver) {
      final upfront = MoneyText.normalizeInput(_upfrontAmount.text);
      if (upfront == null || !isPositiveAmount(upfront)) {
        return 'Peşin tutarı yazın.';
      }
      if (_upfrontAccount == null) return 'Peşin tutarın hesabını seçin.';
    }
    // F1 (§6.49): taksitli ya da kişisiz kayıt ayrı kayıttır ve adı
    // listede onu ayırt eden tek şeydir; soru zorunlu olur (A2).
    if (!_isAdvance && _nameRequired && _description.text.trim().isEmpty) {
      return switch (_kind) {
        DebtEntryKind.sale => 'Ne sattığınızı yazın.',
        DebtEntryKind.purchase => 'Ne aldığınızı yazın.',
        _ => 'Ne için olduğunu yazın.',
      };
    }
    if (_isAdvance && _person == null && _description.text.trim().isEmpty) {
      return 'Kişisiz kayıtta açıklama yazın.';
    }
    return null;
  }

  /// Ayrı kayıt (taksitli ya da kişisiz): adı zorunlu (A2).
  bool get _nameRequired => _installments || _person == null;

  /// Türe göre soru ve örnek (A3, §6.49).
  (String, String) get _question => switch (_kind) {
    DebtEntryKind.sale => ('Ne sattınız?', 'Koltuk takımı'),
    DebtEntryKind.purchase => ('Ne aldınız?', '10 koli ambalaj'),
    _ => ('Ne için?', 'Araba tamiri'),
  };

  Future<void> _submit() async {
    final submit = widget.onSubmit;
    if (submit == null || _saving) return;
    final invalid = _validate();
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    final side = _kind.side ?? _advanceSide;
    final trade = _isTrade && !_carriedOver;
    final draft = DebtEntryDraft(
      kind: _kind,
      side: side,
      person: _person,
      amount: MoneyText.normalizeInput(_amount.text)!,
      date: _date,
      categoryId: trade ? _category?.categoryId : null,
      scope: trade ? _category?.scope : null,
      accountId: !_isTrade && !_carriedOver ? _account : null,
      dueDate: _installments || _isAdvance ? null : _due,
      description: _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      upfrontAmount: _upfront && trade
          ? MoneyText.normalizeInput(_upfrontAmount.text)
          : null,
      upfrontAccountId: _upfront && trade ? _upfrontAccount : null,
      installmentCount: _installments ? int.parse(_count.text.trim()) : null,
      firstDueDate: _installments ? _firstDue : null,
      installmentAmount: _installments && !_isTrade
          ? MoneyText.normalizeInput(_installmentAmount.text)
          : null,
      carriedOver: _carriedOver,
      isCredit: widget.credit && _installments,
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

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _amount.dispose();
    _upfrontAmount.dispose();
    _count.dispose();
    _description.dispose();
    _installmentAmount.dispose();
    super.dispose();
  }

  DebtEntryKind get _kind => widget.kind;
  bool get _isTrade =>
      _kind == DebtEntryKind.sale || _kind == DebtEntryKind.purchase;
  bool get _isAdvance => _kind == DebtEntryKind.advance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fields = <Widget>[
      for (final notice in widget.notices) ...[
        AppInlineNotice(
          margin: EdgeInsets.zero,
          icon: Icons.error_outline,
          message: notice,
        ),
        const SizedBox(height: AppGaps.notice),
      ],
      if (_isAdvance)
        AppFormField(
          child: AppSegmentRail<DebtSide>(
            values: const [DebtSide.payable, DebtSide.receivable],
            selected: _advanceSide,
            onChanged: (side) => setState(() => _advanceSide = side),
            semanticLabel: 'Avansın yönü',
            segmentBuilder: (context, side, selected) => Text(
              side == DebtSide.payable ? 'Aldım' : 'Verdim',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      AppFormField(
        child: DebtPersonField(
          name: _person?.name,
          locked: widget.personLocked,
          onTap: widget.onPickPerson == null ? null : _pickPerson,
          optional: !_personRequired,
        ),
      ),
      // F1 (§6.49): soru kişinin hemen altında (kredideki `Kredinin adı`
      // gibi); ayrı kayıtta zorunlu, kişinin hesabında isteğe bağlı.
      if (!_isAdvance)
        AppFormField(
          child: TextFormField(
            controller: _description,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: _nameRequired
                  ? _question.$1
                  : '${_question.$1} (isteğe bağlı)',
              hintText: _question.$2,
            ),
          ),
        ),
      if (_isTrade && !_carriedOver)
        AppFormField(
          child: AppCategoryField(
            options: widget.categoryOptions,
            value: _category,
            onChanged: (value) => setState(() => _category = value),
          ),
        ),
      if (!_isAdvance) ...[
        const AppSectionHeader.form(title: 'Tutar'),
        const SizedBox(height: AppGaps.sectionTitle),
      ],
      AppFormField(
        child: TextFormField(
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [TurkishAmountInputFormatter()],
          onChanged: (_) => _refreshPreview(),
          decoration: InputDecoration(
            labelText: _carriedOver ? 'Kalan tutar' : 'Tutar',
            prefixText: '₺',
          ),
        ),
      ),
      if (!_isTrade && !_carriedOver)
        AppFormField(
          child: AppAccountField(
            label: _accountLabel,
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
      if (!_installments && !_isAdvance)
        AppFormField(
          child: AppDateField(
            label: 'Vade (isteğe bağlı)',
            value: _due,
            firstDate: widget.today,
            onChanged: (value) => setState(() => _due = value),
          ),
        ),
      // Avansta son alan budur: alt boşluğu yoktur, düğmeye uzaklığı öbür
      // formlardaki gibi `AppGaps.section` (kullanıcı, 30 Kasım 2026).
      if (_isAdvance)
        TextFormField(
          controller: _description,
          decoration: const InputDecoration(
            labelText: 'Açıklama (isteğe bağlı)',
          ),
        ),
      if (!_isAdvance) ...[
        const SizedBox(height: AppSpacing.xSmall),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _optionBlocks(context),
          ),
        ),
      ],
      // Özet yalnız sunucunun önizlemesi gelince (toplam ve günler ondan).
      if (_installments && _preview.isNotEmpty && _previewTotal != null) ...[
        const SizedBox(height: AppGaps.section),
        _summary(),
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
        AppPageHeader(
          title: widget.credit
              ? 'Kredi çektim'
              : _kind.titleFor(installments: _installments),
          onBack: widget.onBack,
        ),
        Expanded(
          child: ListView(padding: AppPageInsets.form, children: fields),
        ),
      ],
    );
  }

  // Kredideki `Paranın yattığı hesap` dili (30 Kasım 2026).
  String get _accountLabel => switch (_kind) {
    DebtEntryKind.lend => 'Paranın çıktığı hesap',
    DebtEntryKind.borrow => 'Paranın yattığı hesap',
    _ =>
      _advanceSide == DebtSide.payable
          ? 'Paranın yattığı hesap'
          : 'Paranın çıktığı hesap',
  };

  /// Taksitli kaydın özeti (§6.49): kayıt sayfasının özet kartı, taksitler
  /// aynı kartta (kredi formundaki gibi). Toplam ve günler sunucunun
  /// önizlemesinden; peşin tutar kullanıcının yazdığıdır.
  Widget _summary() {
    final items = _preview;
    final side = _kind.side ?? _advanceSide;
    final sourceType = switch (_kind) {
      DebtEntryKind.sale => 'income',
      DebtEntryKind.purchase => 'expense',
      _ => 'cash',
    };
    final count = _previewCount ?? items.length;
    final last = _previewLast ?? items.last.dueDate;
    final upfront = _upfront && _isTrade && !_carriedOver
        ? MoneyMath.fromInput(_upfrontAmount.text)
        : null;
    final rest = count - items.length.clamp(0, 3);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AppSectionHeader.form(title: 'Özet'),
        DebtSummaryCard(
          leading: DebtSideMark(
            icon: debtRecordIcon(isCredit: false, sourceType: sourceType),
            side: side,
            count: count,
          ),
          kind:
              '${debtRecordKind(isCredit: false, sourceType: sourceType, side: side, isInstallment: true)}'
              ' · $count taksit',
          amount: _previewTotal ?? '0',
          cells: [
            if (upfront != null && isPositiveAmount(upfront))
              DebtInfoCell(
                icon: side == DebtSide.receivable
                    ? Icons.south_west
                    : Icons.north_east,
                label: side == DebtSide.receivable
                    ? 'Peşin alınan'
                    : 'Peşin ödenen',
                value: MoneyText.format(upfront, 'TRY'),
              )
            else
              DebtInfoCell(
                icon: Icons.event_outlined,
                label: 'İlk taksit',
                value: DateText.dayMonthYear(items.first.dueDate),
              ),
            DebtInfoCell(
              icon: Icons.event_available_outlined,
              label: 'Son taksit',
              value: DateText.dayMonthYear(last),
            ),
          ],
          footer: rest > 0
              ? DebtMoreRow(
                  label: '$rest taksit daha',
                  detail: 'son taksit ${DateText.dayMonthYear(last)}',
                  onTap: null,
                )
              : null,
          rows: [
            for (final item in items.take(3))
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

  List<Widget> _optionBlocks(BuildContext context) {
    final blocks = <Widget>[
      if (_isTrade && !_carriedOver)
        DebtOptionBlock(
          title: _kind == DebtEntryKind.sale
              ? 'Peşin / avans alındı'
              : 'Peşin ödendi',
          hint: _kind == DebtEntryKind.sale
              ? 'Bugün alınan kısım'
              : 'Bugün ödenen kısım',
          value: _upfront,
          onChanged: (value) => setState(() => _upfront = value),
          children: [
            AppFormField(
              child: TextFormField(
                controller: _upfrontAmount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [TurkishAmountInputFormatter()],
                decoration: InputDecoration(
                  labelText: _kind == DebtEntryKind.sale
                      ? 'Alınan tutar'
                      : 'Ödenen tutar',
                  prefixText: '₺',
                ),
              ),
            ),
            AppAccountField(
              label: _kind == DebtEntryKind.sale
                  ? 'Paranın yattığı hesap'
                  : 'Paranın çıktığı hesap',
              options: widget.accountOptions,
              value: _upfrontAccount,
              onChanged: (value) => setState(() => _upfrontAccount = value),
            ),
            // Teslim sonraysa doğru kayıt avanstır. Kısa ve renkli kutu
            // (kullanıcı, 30 Kasım 2026: düz gri not uzun ve sönük
            // kalıyordu; "bugünün geliri sayılır" cümlesi çıkarıldı).
            const SizedBox(height: AppGaps.notice),
            AppInlineNotice(
              margin: EdgeInsets.zero,
              icon: Icons.local_shipping_outlined,
              message: _kind == DebtEntryKind.sale
                  ? "Mal henüz teslim edilmediyse bu kayıt yerine Avans aldım'ı "
                        'kullanın.'
                  : 'Mal henüz teslim alınmadıysa bu kayıt yerine Avans '
                        "verdim'i kullanın.",
              emphasis: _kind == DebtEntryKind.sale
                  ? 'Avans aldım'
                  : 'Avans verdim',
            ),
          ],
        ),
      DebtOptionBlock(
        title: 'Taksitli',
        hint: 'Kendi takvimiyle takip edilir',
        value: _installments,
        onChanged: (value) {
          setState(() => _installments = value);
          _refreshPreview();
        },
        children: [
          AppFormField(
            child: TextFormField(
              controller: _count,
              keyboardType: TextInputType.number,
              onChanged: (_) => _refreshPreview(),
              decoration: const InputDecoration(labelText: 'Taksit sayısı'),
            ),
          ),
          // K17: kredide uygulama faiz hesaplamaz; bankanın taksit tutarı
          // yazılır.
          if (!_isTrade)
            AppFormField(
              child: TextFormField(
                controller: _installmentAmount,
                onChanged: (_) {
                  setState(() {});
                  _refreshPreview();
                },
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [TurkishAmountInputFormatter()],
                decoration: InputDecoration(
                  labelText: _installmentAmount.text.trim().isEmpty
                      ? 'Taksit tutarı (faiz dahil)'
                      : 'Taksit tutarı',
                  prefixText: '₺',
                ),
              ),
            ),
          AppDateField(
            label: 'İlk taksit günü',
            value: _firstDue ?? widget.preview.firstOrNull?.dueDate,
            onChanged: (value) {
              setState(() => _firstDue = value);
              _refreshPreview();
            },
          ),
        ],
      ),
      DebtOptionBlock(
        title: 'Uygulamadan önce oluştu',
        hint: 'Yalnız kalan tutar yazılır',
        value: _carriedOver,
        onChanged: (value) => setState(() => _carriedOver = value),
        children: [
          DebtFieldNote(
            _person != null && !_installments
                ? 'Kişinin açılış bakiyesi bu tutar olur; hesap bakiyesi ve '
                      'raporlar değişmez.'
                : 'Hesap bakiyesi ve raporlar değişmez.',
          ),
        ],
      ),
    ];
    return [
      for (final (index, block) in blocks.indexed) ...[
        if (index > 0) const Divider(height: 1, indent: AppSpacing.medium),
        block,
      ],
    ];
  }
}

/// Kişi alanı: küçük baş harf ve ad; kişi sayfasından açılınca kilitli.
/// Öbür alanlarla aynı boydadır (`AppSizes.fieldHeight`). Kredi formunda
/// etiketi `Banka`.
class DebtPersonField extends StatelessWidget {
  const DebtPersonField({
    required this.name,
    required this.locked,
    super.key,
    this.onTap,
    this.optional = false,
    this.label = 'Kişi',
    this.placeholder = 'Kişi seçin ya da ekleyin',
    this.detail,
  });

  /// Adın altındaki soluk satır (kapsam); hesap alanındaki tür satırı gibi.

  final String? name;
  final bool locked;
  final VoidCallback? onTap;
  final String label;
  final String placeholder;
  final String? detail;

  /// Kişisiz kayıt olabilir (taksitli ya da fatura).
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final value = name;
    return Semantics(
      button: !locked,
      label: value == null ? '$label, seçilmedi' : '$label, $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: locked ? null : onTap,
        borderRadius: BorderRadius.circular(AppRadius.field),
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: optional ? '$label (isteğe bağlı)' : label,
            enabled: !locked,
            floatingLabelBehavior: FloatingLabelBehavior.always,
            // Dolu alan hesap alanının ölçüsünde: 8 + 40 + 8 (56 dp).
            contentPadding: value == null
                ? null
                : const EdgeInsets.fromLTRB(
                    AppSpacing.compact,
                    AppSpacing.small,
                    AppSpacing.step6,
                    AppSpacing.small,
                  ),
            suffixIcon: locked
                ? null
                : Icon(Icons.chevron_right, color: surfaces.inkMuted),
          ),
          child: value == null
              ? Text(
                  placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: surfaces.inkFaint,
                  ),
                )
              : SizedBox(
                  height: context.usesLargeText ? null : AppSizes.menuButton,
                  child: Row(
                    children: [
                      PersonInitials.field(name: value),
                      const SizedBox(width: AppSpacing.compact),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontSize: AppTextSizes.compact,
                                height: 20 / 15,
                                fontWeight: FontWeight.w600,
                                color: surfaces.ink,
                              ),
                            ),
                            if (detail != null)
                              Text(
                                detail!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: AppTextSizes.caption,
                                  height: 16 / 13,
                                  color: surfaces.inkMuted,
                                ),
                              ),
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
}

/// Kapalı satır: başlık, soluk ipucu, anahtar; açılınca altındaki alanlar
/// kartın içinde görünür.
class DebtOptionBlock extends StatelessWidget {
  const DebtOptionBlock({
    super.key,
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
    required this.children,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MergeSemantics(
          child: InkWell(
            onTap: () => onChanged(!value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.medium,
                  AppSpacing.small,
                  AppSpacing.compact,
                  AppSpacing.small,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: theme.textTheme.titleSmall),
                          const SizedBox(height: AppGaps.rowText),
                          Text(
                            hint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: surfaces.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.compact),
                    Switch(value: value, onChanged: onChanged),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (value)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium,
              AppSpacing.small,
              AppSpacing.medium,
              AppSpacing.medium,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
      ],
    );
  }
}
