import '../../../core/formatters/money_math.dart';
import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_date_field.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_category_field.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_state_views.dart';
import '../../categories/presentation/category_create_page.dart';
import '../../categories/presentation/recent_categories.dart';
import '../data/receipt_fee_writer.dart';
import 'quick_add_controller.dart';
import 'quick_add_models.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../features/accounts/presentation/account_directory.dart';

/// Expense and income share one page because they share every field except the
/// source. Expense can be paid from an account or a card; income can only land
/// in an account.
class QuickAddFormPage extends StatefulWidget {
  const QuickAddFormPage({
    required this.controller,
    required this.isExpense,
    super.key,
    this.today,
    this.prefill,
    this.scopeController,
  });

  final QuickAddController controller;
  final bool isExpense;
  final DateTime? today;

  /// Kapsam boyutunun görünüp görünmeyeceğini söyleyen kaynak.
  ///
  /// "İşletmem yok" diyen kullanıcıda alan hiç çizilmez ve istek kapsam
  /// göndermez; sunucu kategoriden türetir. Boş bırakılırsa (test ya da
  /// bağlanmamış kabuk) alan görünmez.
  final ScopeController? scopeController;

  /// Alanların önü dolu açılmasını sağlayan öneriler.
  ///
  /// Fiş akışı buradan giriyor. Ayrı bir onay formu yazılmadı: iki form zamanla
  /// ayrışır ve aynı finansal kural iki yerde durur.
  final QuickAddPrefill? prefill;

  @override
  State<QuickAddFormPage> createState() => _QuickAddFormPageState();
}

class _QuickAddFormPageState extends State<QuickAddFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  PaymentSource? _source;
  bool _sourcePreset = false;
  String? _accountId;

  /// Kategori ve kapsamı. İki kapsama açık kategoride kapsam menüde
  /// kategoriyle birlikte seçilir; hesabın kapsamı ön değer olmaz
  /// (kullanıcı kararı D5, 28 Ekim 2026).
  AppCategoryValue? _category;
  late bool _keepAttachment = widget.prefill?.keepAttachmentByDefault ?? true;
  late DateTime _date = widget.today ?? DateTime.now();

  /// Sayfanın ilk aldığı denetleyici. Rota her yeniden çizildiğinde yeni bir
  /// denetleyici kurar (`Hesap ekle`den dönüş gibi); onu almak yüklenmiş
  /// seçenekleri ve yazılanı kaybettirirdi.
  late final QuickAddController _controller = widget.controller;

  @override
  void initState() {
    super.initState();
    _applyPrefill();
    if (widget.isExpense) {
      _controller.loadExpenseOptions();
    } else {
      _controller.loadIncomeOptions();
    }
  }

  /// Önerileri alanlara yazar.
  ///
  /// Ödeme kaynağı bilerek dışarıda: fiş hangi hesaptan ödendiğini bilmez,
  /// yalnız fişte `NAKİT`/`KREDİ KARTI` yazdığını bilir. Kaynağı seçmek,
  /// kullanıcının onaylaması gereken tek şeyi onun yerine seçmek olurdu.
  void _applyPrefill() {
    final prefill = widget.prefill;
    if (prefill == null) return;
    final amount = prefill.amount;
    if (amount != null) {
      _amountController.text = MoneyText.field(amount.value);
    }
    final description = prefill.description;
    if (description != null) {
      _descriptionController.text = description.value;
    }
    final date = AppDateField.parse(prefill.date?.value ?? '');
    if (date != null) _date = date;
    final categoryId = prefill.categoryId?.value;
    if (categoryId != null) _category = AppCategoryValue(categoryId);
  }

  /// Ad ile önerilen kategoriyi kullanıcının kendi listesinde arar.
  ///
  /// Seçenekler yüklenmeden yapılamaz, bu yüzden burada: kimlik zaten geldiyse
  /// dokunmaz, ad bulunamazsa alan boş kalır — uydurulmuş bir kategori yazmak,
  /// kullanıcının görmediği bir kovaya harcama yazdırmak olurdu.
  void _resolveCategoryNameHint(List<QuickAddChoice> categories) {
    if (_category != null) return;
    final hint = widget.prefill?.categoryNameHint;
    if (hint == null) return;
    for (final category in categories) {
      if (category.name.toLowerCase() == hint.toLowerCase()) {
        _category = AppCategoryValue(category.id);
        return;
      }
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageBar(
        title: Text(widget.isExpense ? 'Gider ekle' : 'Gelir ekle'),
      ),
      body: AnimatedBuilder(
        animation: widget.scopeController == null
            ? _controller
            : Listenable.merge([_controller, widget.scopeController]),
        builder: (context, _) => _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final controller = _controller;
    if (controller.unauthorized) return const AppUnauthorizedView();
    if (controller.isLoading) return const AppLoadingView();

    final ready = widget.isExpense
        ? controller.expenseOptions != null
        : controller.incomeOptions != null;
    if (!ready) {
      return AppErrorView(
        message: controller.errorMessage ?? 'Seçenekler yüklenemedi.',
        onRetry: widget.isExpense
            ? controller.loadExpenseOptions
            : controller.loadIncomeOptions,
      );
    }

    // Teslimle kurulan form: 16 dp yan boşluk, metin harf aralıksız.
    return Form(
      key: _formKey,
      child: ListView(
        padding: AppPageInsets.aboveBar(context, AppPageInsets.form),
        children: [
          ..._buildPrefillNotices(context),
          if (widget.isExpense) _buildSourcePicker() else _buildAccountPicker(),
          const SizedBox(height: AppGaps.field),
          _buildCategoryPicker(),
          const SizedBox(height: AppGaps.field),
          TextFormField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [TurkishAmountInputFormatter()],
            decoration: InputDecoration(
              labelText: 'Tutar',
              suffixText: 'TRY',
              helperText: widget.prefill?.amount?.helperText,
              suffixIcon: _suggestionIcon(widget.prefill?.amount),
            ),
            validator: _validateAmount,
          ),
          const SizedBox(height: AppGaps.field),
          AppDateField(
            label: 'Tarih',
            helperText: widget.prefill?.date?.helperText,
            value: _formattedDate,
            lastDate: widget.today ?? DateTime.now(),
            onChanged: (value) =>
                setState(() => _date = AppDateField.parse(value)!),
          ),
          const SizedBox(height: AppGaps.field),
          TextFormField(
            controller: _descriptionController,
            maxLength: 500,
            // Sayaç gizli: 500 karakterlik bir sayaç kullanıcıyı uzun cümle
            // yazmaya davet ediyordu, oysa bu alan kaydın **adı** oluyor.
            // Sınır sunucu sözleşmesi gereği duruyor, teşviki kalkıyor.
            buildCounter:
                (
                  _, {
                  required currentLength,
                  required isFocused,
                  required maxLength,
                }) => null,
            decoration: InputDecoration(
              labelText: 'Ad (isteğe bağlı)',
              hintText: 'İstanbulkart yükleme',
              helperText:
                  widget.prefill?.description?.helperText ??
                  'Boş bırakılırsa kategori adı kullanılır.',
              // Belgeden gelen açıklama uzun olabilir; yarıda kesilmesin.
              helperMaxLines: 3,
              suffixIcon: _suggestionIcon(widget.prefill?.description),
            ),
          ),
          // Yardımcı metin düğmeye yapışmasın.
          const SizedBox(height: AppSpacing.large),
          ..._buildKeepAttachment(context),
          ..._buildAutoFeeNotice(context),
          ..._buildReplacementNotice(context),
          if (controller.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.medium),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  controller.errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          FilledButton(
            // Disabled while a request is in flight, because a second tap would
            // be a second write.
            onPressed: controller.isSubmitting ? null : _submit,
            child: controller.isSubmitting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  /// Formun tepesinde duran öneri notları.
  ///
  /// Önce alanların nereden geldiğini söyleyen tek cümle, sonra sunucunun
  /// ürettiği uyarılar. Uyarı metni burada yeniden yazılmıyor: doğrulayıcı
  /// değişince iki metin ayrışırdı.
  List<Widget> _buildPrefillNotices(BuildContext context) {
    final prefill = widget.prefill;
    if (prefill == null || prefill.isContextOnly) return const [];
    return [
      if (!prefill.isEmpty)
        const AppInlineNotice(
          icon: Icons.receipt_long_outlined,
          message:
              'Alanlar fişten okundu ve yalnızca öneridir. Kaydetmeden önce '
              'kontrol edin; hepsini değiştirebilirsiniz.',
        ),
      if (prefill.isEmpty)
        const AppInlineNotice(
          icon: Icons.edit_outlined,
          message:
              'Fişten hiçbir alan okunamadı. Bilgileri elle girebilirsiniz.',
        ),
      for (final warning in prefill.warnings)
        AppInlineNotice(icon: Icons.error_outline, message: warning),
      const SizedBox(height: AppSpacing.small),
    ];
  }

  /// **Fişi sakla** anahtarı.
  ///
  /// Yalnız saklanacak bir fotoğraf varken görünür. Kart harcamasında kapalı
  /// ve kapalı olma sebebi yazılı: sunucudaki belge uç noktası işleme bağlanır
  /// (`/transactions/{id}/attachments`), kart harcamasının böyle bir kimliği
  /// yok. Anahtarı sessizce yok saymak, kullanıcıya sakladığını sandırırdı.
  List<Widget> _buildKeepAttachment(BuildContext context) {
    final attachment = widget.prefill?.attachment;
    if (attachment == null) return const [];
    final isCard = _source?.isCard ?? false;
    return [
      SwitchListTile(
        value: _keepAttachment && !isCard,
        onChanged: isCard
            ? null
            : (value) => setState(() => _keepAttachment = value),
        contentPadding: EdgeInsets.zero,
        title: const Text('Fişi sakla'),
        subtitle: Text(
          isCard
              ? 'Kart harcamasına şimdilik belge eklenemiyor; fotoğraf '
                    'kaydedilmeyecek.'
              : 'Fotoğrafın orijinali kaydın belgesi olarak eklenir. '
                    'Kapalıysa hiçbir yere yazılmaz.',
        ),
      ),
      const SizedBox(height: AppGaps.block),
    ];
  }

  /// Ücretin de yazılacağını **kaydetmeden önce** söyler.
  ///
  /// Form açılmadan yazılan bir kayıt, görünmez bir kayıt olmamalı: kullanıcı
  /// karar sayfasında onayladı, burada da ne olacağını okuyor. Kaynak yazmıyor
  /// çünkü ücret her zaman ana kaydın kaynağından çıkıyor.
  List<Widget> _buildAutoFeeNotice(BuildContext context) {
    final fee = widget.prefill?.autoFee;
    if (fee == null) return const [];
    return [
      AppInlineNotice(
        icon: Icons.receipt_long_outlined,
        message:
            'Dekonttaki ${MoneyText.format(fee.amount, 'TRY')} işlem ücreti de '
            'aynı kaynaktan $receiptFeeCategoryName olarak kaydedilecek.',
      ),
      const SizedBox(height: AppGaps.block),
    ];
  }

  /// Kısmi iadede eski harcamanın ne zaman iptal edileceğini söyler.
  List<Widget> _buildReplacementNotice(BuildContext context) {
    final replaces = widget.prefill?.replaces;
    if (replaces == null || !widget.isExpense) return const [];
    return [
      AppInlineNotice(
        icon: Icons.swap_horiz,
        message:
            'Kaydettiğinizde ${DateText.dayMonthYear(replaces.date)} tarihli '
            '${MoneyText.format(replaces.amount, 'TRY')} harcama iptal edilir '
            've yerine bu kayıt kalır. Vazgeçerseniz hiçbir şey değişmez.',
      ),
      const SizedBox(height: AppGaps.block),
    ];
  }

  /// Önerilen alanın yanındaki işaret.
  ///
  /// Bilgi yalnız yardımcı metinde durmuyor: şüpheli alan ayrıca ikonla
  /// ayrılıyor, çünkü uzun formda yardımcı metin gözden kaçıyor.
  Widget? _suggestionIcon(QuickAddSuggestion? suggestion) {
    if (suggestion == null) return null;
    return Icon(
      suggestion.isSuspect ? Icons.help_outline : Icons.receipt_long_outlined,
      semanticLabel: suggestion.helperText,
    );
  }

  /// Accounts and cards are offered together but stay in named groups: they are
  /// separate write models and the user should see which one they are spending
  /// from.
  ///
  /// Fişteki ödeme ipucu grupların **sırasını** değiştirir, seçimi değil.
  /// Kaynak boş başlar ve zorunludur: fiş hangi karttan ödendiğini bilmez,
  /// üstelik kullanıcı fişte yazanın aksine ödemiş olabilir. Diğer grup
  /// gizlenmiyor — gizlemek, meşru bir seçimi kullanıcıdan saklamak olurdu.
  Widget _buildSourcePicker() {
    final options = _controller.expenseOptions!;
    // Bağlamı belli giriş (Kasa'nın `Kasadan öde`si) hesabı bir kez seçili açar.
    final preset = widget.prefill?.accountId;
    if (!_sourcePreset && preset != null) {
      _sourcePreset = true;
      _source ??= options.sources
          .where((source) => !source.isCard && source.id == preset)
          .firstOrNull;
    }
    // Yalnız fişte "kredi kartı" YAZIYORSA kartlar öne alınır. Türü yazmayan
    // kart ödemesinde sıra değişmez: o fiş banka kartı da olabilir ve kartları
    // öne almak, kullanıcıyı okunmamış bir bilgiye doğru itmek olurdu.
    final cardsFirst =
        widget.prefill?.sourceHint == PaymentSourceHint.creditCard;
    final choices = AccountChoices.of(context);
    String keyOf(PaymentSource source) =>
        '${source.isCard ? 'card' : 'account'}:${source.id}';
    return AppAccountField(
      label: 'Ödeme kaynağı',
      helperText: _sourceHintText,
      cardsFirst: cardsFirst,
      value: _source == null ? null : keyOf(_source!),
      validator: (value) => value == null ? 'Ödeme kaynağı seçin.' : null,
      onChanged: (key) => setState(
        () => _source = options.sources
            .where((source) => keyOf(source) == key)
            .firstOrNull,
      ),
      onAdd: _addSource,
      options: [
        for (final source in options.sources)
          source.isCard
              ? choices
                    .card(source.id, source.name, scope: source.defaultScope)
                    .withId(keyOf(source))
              : choices
                    .account(source.id, source.name, scope: source.defaultScope)
                    .withId(keyOf(source)),
      ],
    );
  }

  /// `Hesap ekle`den dönülünce yeni hesap listede ve seçili gelir.
  Future<void> _addSource() async {
    final id = (await addAccountFromForm(context))?.id;
    if (id == null || !mounted) return;
    await _controller.refreshExpenseOptions();
    if (!mounted) return;
    final created = _controller.expenseOptions?.sources
        .where((source) => !source.isCard && source.id == id)
        .firstOrNull;
    if (created != null) setState(() => _source = created);
  }

  Future<void> _addAccount() async {
    final id = (await addAccountFromForm(context))?.id;
    if (id == null || !mounted) return;
    await _controller.refreshIncomeOptions();
    if (!mounted) return;
    final known =
        _controller.incomeOptions?.accounts.any((a) => a.id == id) ?? false;
    if (known) setState(() => _accountId = id);
  }

  String? get _sourceHintText => switch (widget.prefill?.sourceHint) {
    PaymentSourceHint.creditCard =>
      'Fişte kredi kartı yazıyor. Hangi kart olduğunu siz seçin.',
    PaymentSourceHint.debitCard =>
      'Fişte banka kartı yazıyor. Hangi hesaptan çıktığını siz seçin.',
    PaymentSourceHint.cash =>
      'Fişte nakit yazıyor. Hangi hesaptan çıktığını siz seçin.',
    PaymentSourceHint.card =>
      'Fişte kartla ödendiği yazıyor, türü yazmıyor. Banka kartıysa hesabı, '
          'kredi kartıysa kartı seçin.',
    null => null,
  };

  Widget _buildAccountPicker() {
    final options = _controller.incomeOptions!;
    final choices = AccountChoices.of(context);
    return AppAccountField(
      label: 'Hesap',
      value: _accountId,
      validator: (value) => value == null ? 'Hesap seçin.' : null,
      onChanged: (value) => setState(() => _accountId = value),
      onAdd: _addAccount,
      options: [
        for (final account in options.accounts)
          choices.account(
            account.id,
            account.name,
            scope: account.defaultScope,
          ),
      ],
    );
  }

  Widget _buildCategoryPicker() {
    final categories = _categoryChoices;
    _resolveCategoryNameHint(categories);
    return AppCategoryField(
      options: [
        for (final category in categories)
          AppCategoryOption(
            id: category.id,
            name: category.name,
            scope: category.defaultScope,
          ),
      ],
      value: _category,
      recent: RecentCategories.of(context, _categoryType),
      showScope: _showScope,
      helperText: widget.prefill?.categoryId?.categoryHelperText,
      validator: (value) => value == null ? 'Kategori seçin.' : null,
      onChanged: (value) => setState(() => _category = value),
      onAdd: _addCategory,
    );
  }

  String get _categoryType => widget.isExpense ? 'expense' : 'income';

  /// `+ "…" ekle`den dönülünce yeni kategori listede ve seçili gelir. İki
  /// kapsama açıksa alan kapsamı menüde sorar.
  Future<void> _addCategory(String name) async {
    final created = await addCategoryFromForm(
      context,
      type: _categoryType,
      name: name,
    );
    if (created == null || !mounted) return;
    await (widget.isExpense
        ? _controller.refreshExpenseOptions()
        : _controller.refreshIncomeOptions());
    if (!mounted) return;
    final known = _categoryChoices.any((c) => c.id == created.id);
    if (known) {
      setState(
        () => _category = AppCategoryValue(
          created.id,
          _showScope ? created.defaultScope : null,
        ),
      );
    }
  }

  /// Kapsam boyutu bu kullanıcıda görünür mü.
  bool get _showScope => widget.scopeController?.isVisible ?? false;

  /// Yazılacak kapsam: tek kapsamlı kategoride kategorinin, iki kapsama
  /// açıkta menüde seçilen. Kapsamı görmeyen kullanıcıda gönderilmez; sunucu
  /// kategoriden türetir.
  TransactionScope? get _resolvedScope {
    if (!_showScope) return null;
    final id = _category?.categoryId;
    for (final category in _categoryChoices) {
      if (category.id == id) return category.defaultScope ?? _category?.scope;
    }
    return _category?.scope;
  }

  List<QuickAddChoice> get _categoryChoices => widget.isExpense
      ? _controller.expenseOptions?.categories ?? const []
      : _controller.incomeOptions?.categories ?? const [];

  /// Değerin **nereden** geldiğini söyler.
  ///
  /// Öneri olduğunu söylemesi şart: alan dolu açıldığında kullanıcı onu kendi
  /// seçmiş gibi hızla geçiyor ve yanlış etiketlenmiş bir kayıt işletme netini
  /// sessizce bozuyor.

  String? _validateAmount(String? value) {
    final normalized = MoneyText.normalizeInput(value ?? '');
    if (normalized == null) return 'Geçerli bir tutar girin.';
    final parsed = double.tryParse(normalized);
    if (parsed == null || parsed <= 0) return 'Tutar sıfırdan büyük olmalıdır.';
    return null;
  }

  String get _formattedDate {
    final month = _date.month.toString().padLeft(2, '0');
    final day = _date.day.toString().padLeft(2, '0');
    return '${_date.year}-$month-$day';
  }

  Future<void> _submit() async {
    // Kapsamı seçilmemiş iki kapsama açık kategoriyi alan kendisi reddeder;
    // kullanıcı hatayı düzeltebileceği yerde görür.
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amount = MoneyText.normalizeInput(_amountController.text)!;
    final description = _descriptionController.text.trim();

    // Anahtar kapalıysa byte'lar buradan öteye geçmiyor: istek kurulmuyor,
    // dosya hiçbir yere yazılmıyor.
    final attachment = _keepAttachment && !(_source?.isCard ?? false)
        ? widget.prefill?.attachment
        : null;

    final saved = widget.isExpense
        ? await _controller.submitExpense(
            source: _source!,
            categoryId: _category!.categoryId,
            amount: amount,
            date: _formattedDate,
            description: description.isEmpty ? null : description,
            attachment: attachment,
            scope: _resolvedScope,
            replaces: widget.prefill?.replaces,
          )
        : await _controller.submitIncome(
            accountId: _accountId!,
            categoryId: _category!.categoryId,
            amount: amount,
            date: _formattedDate,
            description: description.isEmpty ? null : description,
            scope: _resolvedScope,
          );
    if (!saved || !mounted) return;

    // Ücret ana kayıttan **sonra**: ana kayıt yazılmadıysa harcanmış bir ücret
    // de yoktur. Başarısızlığı ana kaydı geri almaz, yalnız söylenir.
    // Ücret yalnız gider yolunda: banka masrafı bir giderdir, gelir kaydının
    // yanına ücret düşmez.
    final fee = widget.prefill?.autoFee;
    final source = _source;
    if (fee != null && source != null) {
      final result = await _controller.submitAutoFee(
        source: source,
        fee: fee,
        date: _formattedDate,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }

    final warning = _controller.attachmentWarning;
    if (warning != null) {
      // Uyarı sayfa kapanmadan önce gösteriliyor; messenger uygulama
      // seviyesinde olduğu için pop'tan sonra da ekranda kalıyor.
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(warning)));
    }
    Navigator.of(context).pop(true);
  }
}
