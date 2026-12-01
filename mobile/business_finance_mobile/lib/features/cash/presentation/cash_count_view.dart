import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/widgets/app_category_field.dart';
import '../../categories/presentation/category_create_page.dart';
import '../../categories/presentation/recent_categories.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/data_choice.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_segment_rail.dart';
import '../../../core/widgets/app_submit_button.dart';
import 'cash_controller.dart';
import 'cash_parts.dart';
import 'cash_withdrawal_sheet.dart';

/// Sayım panelini açar; kaydedilirse `true`.
Future<bool?> showCashCountSheet(
  BuildContext context,
  CashCountController controller,
) => AppAdaptiveSheet.show<bool>(
  context: context,
  builder: (_) => CashCountSheet(controller: controller),
);

/// Farkı kaydetme formunu açar. Eksik farkta `Kendime aldım` da sayımın
/// açıklamasıdır (KS2, 8 Ekim 2026): alanları **aynı panelde** açılır, tutar
/// farkın tamamı ve gün sayımın günüdür, kayıt sayıma bağlanır. Başka bir gün
/// ya da tutar için Kasa'daki ayrı `Kendime aldım` kullanılır.
Future<bool?> showCashDifferenceForm(
  BuildContext context,
  CashCountController controller, {
  VoidCallback? onOpenPersonalAccount,
}) async {
  final result = await AppFormSheet.show<CashDifferenceResult>(
    context: context,
    builder: (_) => _DifferenceForm(
      controller: controller,
      onOpenPersonalAccount: onOpenPersonalAccount,
    ),
  );
  return result == null ? null : true;
}

/// Fark formunun sonucu: bir kayıt yazıldı (fark kaydı ya da kendime aldım).
enum CashDifferenceResult { saved }

/// Eksik farkın sebebi. Sunucu sebep ya da kategori seçmez.
enum CashShortageReason {
  expense('Gider'),
  withdrawal('Kendime aldım'),
  unknown('Bilmiyorum');

  const CashShortageReason(this.label);

  final String label;
}

/// Sebebi bilinmeyen eksiğin yazıldığı standart kategorinin adı; kategoriyi
/// sunucu bulur ya da açar.
const cashDifferenceCategoryName = 'Kasa farkı';

enum CashCountMode { total, notes }

/// `Kasayı say` paneli (pano 24): açılışta toplam tutar; altında fiş gibi
/// `Olmalı / Sayılan / Fark` (rozet yok), `Banknotla say ›` ve kaydet.
/// Banknotla sayım aynı panelin ikinci sayfasıdır (pano 18 S2): banknot
/// adedi, madeni para tek tutar, `Bu tutarı kullan` toplamı ilk sayfaya
/// taşır.
///
/// Fiş yalnız **önizlemedir** ve tam aritmetikle (`MoneyMath`, 10⁴ ölçekli
/// tam sayı) hesaplanır; kaydedilen fark sunucudan gelir. Sayım bir
/// gözlemdir: kaydetmek hiçbir bakiyeyi değiştirmez. Kapsam sorulmaz (D3).
class CashCountSheet extends StatefulWidget {
  const CashCountSheet({
    required this.controller,
    super.key,
    this.initialMode = CashCountMode.total,
    this.initialNotes,
    this.initialCoins,
  });

  final CashCountController controller;
  final CashCountMode initialMode;

  /// Banknot adetleri ([banknotes] sırasıyla) ve madeni para metni: panel
  /// yarım kalmış bir sayımla açılabilir.
  final List<int>? initialNotes;
  final String? initialCoins;

  static const banknotes = [200, 100, 50, 20, 10, 5];

  @override
  State<CashCountSheet> createState() => _CashCountSheetState();
}

class _CashCountSheetState extends State<CashCountSheet> {
  late CashCountMode mode = widget.initialMode;
  final totalController = TextEditingController();
  late final coinsController = TextEditingController(text: widget.initialCoins);
  late final List<int> noteCounts = [
    for (var i = 0; i < CashCountSheet.banknotes.length; i++)
      widget.initialNotes?.elementAtOrNull(i) ?? 0,
  ];
  bool amountMissing = false;

  @override
  void initState() {
    super.initState();
    totalController.addListener(_changed);
    coinsController.addListener(_changed);
  }

  @override
  void dispose() {
    totalController.dispose();
    coinsController.dispose();
    super.dispose();
  }

  void _changed() => setState(() => amountMissing = false);

  BigInt? get _typed {
    final wire = MoneyMath.fromInput(totalController.text);
    return wire == null ? null : MoneyMath.parse(wire);
  }

  BigInt get _noteSum {
    var sum = BigInt.zero;
    for (var i = 0; i < noteCounts.length; i++) {
      sum +=
          MoneyMath.lira(CashCountSheet.banknotes[i]) *
          BigInt.from(noteCounts[i]);
    }
    final coins = MoneyMath.fromInput(coinsController.text);
    if (coins != null) sum += MoneyMath.parse(coins) ?? BigInt.zero;
    return sum;
  }

  /// Banknot toplamını ilk sayfanın alanına yazar.
  void _useNotes() {
    totalController.text = MoneyText.field(MoneyMath.wire(_noteSum));
    setState(() => mode = CashCountMode.total);
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return CashPalette(
      child: Builder(
        builder: (context) => Material(
          color: AppSurfaces.of(context).card,
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              padding: AppSheetInsets.detail(context, keyboard: keyboard),
              child: mode == CashCountMode.total
                  ? _totalPage(context)
                  : _notesPage(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _totalPage(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final controller = widget.controller;
    final today = controller.today;
    final currency = today?.currency ?? 'TRY';
    final value = _typed;
    final accountName =
        controller.selectedAccount?.name ?? today?.accountName ?? 'Kasa';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Kasayı say',
            style: cashText(
              context,
              AppTextSizes.metric,
              weight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xxSmall),
        Text(
          '${DateText.dayMonth(controller.todayIso)} · $accountName',
          style: cashText(context, AppTextSizes.body, color: surfaces.inkMuted),
        ),
        const SizedBox(height: AppSpacing.large),
        Text(
          'Kasada ne kadar var?',
          style: cashText(context, AppTextSizes.body, color: surfaces.inkMuted),
        ),
        const SizedBox(height: AppSpacing.xSmall),
        _TotalField(controller: totalController),
        if (amountMissing) ...[
          const SizedBox(height: AppSpacing.small),
          Text(
            'Sayılan tutarı yazın; kasa boşsa 0 yazın.',
            style: cashText(
              context,
              AppTextSizes.caption,
              color: AppFinanceColors.of(context).expense,
            ),
          ),
        ],
        if (value != null && today != null) ...[
          const SizedBox(height: AppSpacing.compact),
          _Receipt(
            counted: value,
            expected: today.expectedBalance,
            currency: currency,
          ),
        ],
        const SizedBox(height: AppSpacing.small),
        InkWell(
          key: const ValueKey('cash-count-notes'),
          onTap: () => setState(() {
            mode = CashCountMode.notes;
            amountMissing = false;
          }),
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.compact),
            child: Row(
              children: [
                Icon(Icons.payments_outlined, size: 22, color: surfaces.ink),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Text(
                    'Banknotla say',
                    style: cashText(
                      context,
                      AppTextSizes.row,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: surfaces.inkMuted),
              ],
            ),
          ),
        ),
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final error = controller.errorMessage;
            if (error == null || controller.isSubmitting) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.small),
              child: Text(
                error,
                style: cashText(
                  context,
                  AppTextSizes.caption,
                  color: AppFinanceColors.of(context).expense,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.small),
        AppSubmitButton(label: 'Sayımı kaydet', onSubmit: _submit),
      ],
    );
  }

  Widget _notesPage(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final today = widget.controller.today;
    final currency = today?.currency ?? 'TRY';
    final sum = _noteSum;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Başlık tutamacın hemen altından başlar (ortak kural: panelin üstü
        // 0) ve panellerin ortak başlığıdır. Gün ve hesap ilk sayfada yazar,
        // burada tekrarlanmaz. Satırın boyunu geri düğmesi (48 dp) verir;
        // simge başlığın hizasında, sola kayarak sayfa kenarıyla hizalı.
        // Başlığın altında kalan pay ilk satıra kadarki boşluktur.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.translate(
              offset: const Offset(-AppSpacing.compact, 0),
              child: IconButton(
                tooltip: 'Geri',
                alignment: Alignment.topCenter,
                padding: EdgeInsets.zero,
                onPressed: () => setState(() => mode = CashCountMode.total),
                icon: const Icon(Icons.arrow_back),
              ),
            ),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Banknotla say',
                  style: cashText(
                    context,
                    AppTextSizes.metric,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        for (var i = 0; i < noteCounts.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xSmall),
            child: Row(
              children: [
                _NoteChip(text: '₺${CashCountSheet.banknotes[i]}'),
                const SizedBox(width: AppSpacing.compact),
                _NoteStepper(
                  value: noteCounts[i],
                  label: '${CashCountSheet.banknotes[i]} lira',
                  onChanged: (count) => setState(() => noteCounts[i] = count),
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Text(
                    cashWholeAmount(
                      MoneyMath.wire(
                        MoneyMath.lira(CashCountSheet.banknotes[i]) *
                            BigInt.from(noteCounts[i]),
                      ),
                    ),
                    textAlign: TextAlign.right,
                    style: cashText(
                      context,
                      AppTextSizes.compact,
                      weight: FontWeight.w600,
                      color: noteCounts[i] == 0 ? surfaces.inkFaint : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.small),
        _CoinsField(controller: coinsController),
        if (today != null) ...[
          const SizedBox(height: AppSpacing.compact),
          _Receipt(
            counted: sum,
            expected: today.expectedBalance,
            currency: currency,
          ),
        ],
        const SizedBox(height: AppSpacing.medium),
        FilledButton(
          key: const ValueKey('cash-count-use-notes'),
          onPressed: _useNotes,
          child: const Text('Bu tutarı kullan'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final value = _typed;
    if (value == null) {
      setState(() => amountMissing = true);
      return;
    }
    final saved = await widget.controller.recordCount(
      countedAmount: MoneyMath.wire(value),
      countDate: widget.controller.todayIso,
    );
    if (saved && mounted) Navigator.of(context).pop(true);
  }
}

/// Toplamın alanı: sola yaslı, `₺` soluk, tutar büyük; altında koyu çizgi.
class _TotalField extends StatelessWidget {
  const _TotalField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final style = cashText(
      context,
      AppTextSizes.hero + AppSpacing.small,
      weight: FontWeight.w700,
      height: 1.15,
    );
    return Container(
      padding: const EdgeInsets.only(bottom: AppSpacing.xSmall),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: surfaces.ink, width: 2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          ExcludeSemantics(
            child: Text(
              '₺',
              style: style.copyWith(
                fontWeight: FontWeight.w300,
                color: surfaces.inkMuted,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Semantics(
              label: 'Kasada sayılan tutar',
              child: TextField(
                key: const ValueKey('cash-count-total'),
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: const [TurkishAmountInputFormatter()],
                style: style,
                cursorColor: surfaces.ink,
                decoration: InputDecoration(
                  hintText: '0',
                  hintStyle: style.copyWith(color: surfaces.borderStrong),
                  isCollapsed: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fiş gibi sonuç (pano 24): `Olmalı`, `Sayılan`, çizgi, `Fark` (kırmızı,
/// işaretli) ya da yeşil `Tuttu`. Rozet yok; büyük tutarda da sığar.
class _Receipt extends StatelessWidget {
  const _Receipt({
    required this.counted,
    required this.expected,
    required this.currency,
  });

  final BigInt counted;
  final String expected;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final expectedValue = MoneyMath.parse(expected) ?? BigInt.zero;
    final difference = counted - expectedValue;
    Widget line(String label, String amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxSmall),
      child: Row(
        children: [
          Text(
            label,
            style: cashText(
              context,
              AppTextSizes.body,
              color: surfaces.inkMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                style: cashText(
                  context,
                  AppTextSizes.body,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    final bad = difference.sign != 0;
    final tone = bad ? colors.expense : colors.income;
    return Semantics(
      liveRegion: true,
      child: MergeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.compact,
            AppSpacing.medium,
            AppSpacing.compact,
          ),
          decoration: BoxDecoration(
            color: surfaces.cardMuted,
            borderRadius: BorderRadius.circular(AppRadius.field),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              line('Olmalı', MoneyText.format(expected, currency)),
              line(
                'Sayılan',
                MoneyText.format(MoneyMath.wire(counted), currency),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
                child: Divider(height: 1, color: surfaces.border),
              ),
              Row(
                children: [
                  Icon(
                    bad ? Icons.error : Icons.check_circle,
                    size: 18,
                    color: tone,
                  ),
                  const SizedBox(width: AppSpacing.small),
                  Text(
                    bad ? 'Fark' : 'Tuttu',
                    style: cashText(
                      context,
                      AppTextSizes.compact,
                      weight: FontWeight.w600,
                      color: tone,
                    ),
                  ),
                  if (bad) ...[
                    const SizedBox(width: AppSpacing.small),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          MoneyText.format(
                            MoneyMath.wire(difference),
                            currency,
                          ).replaceFirst('-', '−'),
                          style: cashText(
                            context,
                            AppTextSizes.compact,
                            weight: FontWeight.w700,
                            color: tone,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Madeni paraların toplamı (pano 18): çerçeveli kutu, solda simge, üstte
/// ad, altında tutar; altında açıklama yoktur. Kutu ortak alan yüksekliğinde
/// (en az 56 dp) ve tamamına dokununca yazılır; ekran okuyucu kutuyu tek
/// parça okur, dokunma alanı kutunun kendisidir.
class _CoinsField extends StatefulWidget {
  const _CoinsField({required this.controller});

  final TextEditingController controller;

  @override
  State<_CoinsField> createState() => _CoinsFieldState();
}

class _CoinsFieldState extends State<_CoinsField> {
  final focus = FocusNode();

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final valueStyle = cashText(
      context,
      AppTextSizes.row,
      weight: FontWeight.w600,
    );
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: focus.requestFocus,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.fieldHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.compact,
            vertical: AppSpacing.xSmall,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.field),
            border: Border.all(color: surfaces.borderStrong),
          ),
          child: Row(
            children: [
              Icon(Icons.toll_outlined, color: surfaces.inkMuted),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Madeni paraların toplamı',
                      style: cashText(
                        context,
                        AppTextSizes.caption,
                        color: surfaces.inkMuted,
                      ),
                    ),
                    TextField(
                      key: const ValueKey('cash-count-coins'),
                      controller: widget.controller,
                      focusNode: focus,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: const [TurkishAmountInputFormatter()],
                      style: valueStyle,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        hintText: '0',
                        hintStyle: valueStyle.copyWith(
                          color: surfaces.inkFaint,
                        ),
                        prefixText: '₺',
                        prefixStyle: valueStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Banknot satırının solundaki değer kutusu.
class _NoteChip extends StatelessWidget {
  const _NoteChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: AppSizes.quickTile + AppSpacing.small,
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.step6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.small),
      border: Border.all(color: AppSurfaces.of(context).borderStrong),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        maxLines: 1,
        style: cashText(context, AppTextSizes.body, weight: FontWeight.w700),
      ),
    ),
  );
}

/// Adet alanının görünümü: kapsülün içinde kenarsız. Alan 48 dp (dokunma
/// kapısı) ve yazı dikeyde ortada: satırın yüksekliği ölçülür, kalan pay üste
/// ve alta eşit bölünür (büyük yazıda da tutar).
InputDecoration _capsule(BuildContext context, {String hint = '0'}) {
  final surfaces = AppSurfaces.of(context);
  final line = TextPainter(
    text: TextSpan(text: '0', style: _capsuleText(context)),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final vertical = ((AppSizes.button - line.height) / 2).clamp(
    0.0,
    AppSpacing.large,
  );
  line.dispose();
  return InputDecoration(
    isDense: true,
    contentPadding: EdgeInsets.symmetric(vertical: vertical),
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    filled: false,
    hintText: hint,
    hintStyle: _capsuleText(context).copyWith(color: surfaces.inkFaint),
  );
}

TextStyle _capsuleText(BuildContext context) =>
    cashText(context, AppTextSizes.compact, weight: FontWeight.w600);

/// Banknot adedi: −/+ düğmeleri ve adet, tek kapsülde. Adede dokununca
/// klavyeyle de yazılır (`25`); boş bırakılan adet sıfırdır.
class _NoteStepper extends StatefulWidget {
  const _NoteStepper({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  /// İki düğme ve adet alanı, üçü de 48 dp (dokunma kapısı); madeni para
  /// alanı da bu genişliktedir.
  static const width = AppSizes.button * 3;

  final int value;
  final String label;
  final ValueChanged<int> onChanged;

  @override
  State<_NoteStepper> createState() => _NoteStepperState();
}

class _NoteStepperState extends State<_NoteStepper> {
  late final controller = TextEditingController(text: _text(widget.value));

  static String _text(int value) => value == 0 ? '' : '$value';

  @override
  void didUpdateWidget(_NoteStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    // −/+ ile değişen adet alana yazılır; yazılan adet zaten aynıdır.
    if ((int.tryParse(controller.text) ?? 0) != widget.value) {
      controller.value = TextEditingValue(
        text: _text(widget.value),
        selection: TextSelection.collapsed(offset: _text(widget.value).length),
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final value = widget.value;
    return Container(
      width: _NoteStepper.width,
      height: AppSizes.button,
      decoration: BoxDecoration(
        color: surfaces.cardMuted,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: '${widget.label} azalt',
            onPressed: value == 0 ? null : () => widget.onChanged(value - 1),
            icon: const Icon(Icons.remove, size: 20),
          ),
          Expanded(
            child: Semantics(
              label: '${widget.label} adedi',
              child: TextField(
                key: ValueKey('cash-count-note-${widget.label}'),
                controller: controller,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
                style: cashText(
                  context,
                  AppTextSizes.compact,
                  weight: FontWeight.w600,
                ),
                decoration: _capsule(context),
              ),
            ),
          ),
          IconButton(
            tooltip: '${widget.label} artır',
            onPressed: () => widget.onChanged(value + 1),
            icon: const Icon(Icons.add, size: 20),
          ),
        ],
      ),
    );
  }
}

class _DifferenceForm extends StatefulWidget {
  const _DifferenceForm({required this.controller, this.onOpenPersonalAccount});

  final CashCountController controller;
  final VoidCallback? onOpenPersonalAccount;

  @override
  State<_DifferenceForm> createState() => _DifferenceFormState();
}

class _DifferenceFormState extends State<_DifferenceForm> {
  final formKey = GlobalKey<FormState>();
  final withdrawalFields = GlobalKey<CashWithdrawalFieldsState>();
  late Future<List<DataChoice>> categories;
  String? categoryId;
  CashShortageReason reason = CashShortageReason.expense;

  /// Sunucunun reddettiği son kaydın cümlesi.
  String? submitError;

  @override
  void initState() {
    super.initState();
    categories = widget.controller.loadDifferenceCategories();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final isIncome = widget.controller.differenceCategoryType == 'income';
    final withdrawal = !isIncome && reason == CashShortageReason.withdrawal;
    final unknown = !isIncome && reason == CashShortageReason.unknown;
    // Teslimle kurulan panel: 16 dp yan boşluk, metin harf aralıksız.
    return Form(
      key: formKey,
      child: AppFormSheet<CashDifferenceResult>(
        title: isIncome ? 'Fazlayı kaydet' : 'Eksiği kaydet',
        description: isIncome
            ? 'Kasada beklenenden fazla nakit çıktı; bu tek bir gelir kaydı '
                  'olarak yazılır.'
            : 'Kasada beklenenden az nakit çıktı. Neden eksik?',
        submitLabel: 'Kaydet',
        onSubmit: _submit,
        children: [
          // Fazla çıkan farkta sebep sorulmaz.
          if (!isIncome) ...[
            AppSegmentRail<CashShortageReason>(
              values: CashShortageReason.values,
              selected: reason,
              semanticLabel: 'Neden eksik?',
              segmentLabel: (value) => value.label,
              onChanged: (value) => setState(() => reason = value),
              segmentBuilder: (context, value, isSelected) => Text(
                value.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isSelected ? surfaces.ink : surfaces.inkMuted,
                ),
              ),
            ),
            const SizedBox(height: AppGaps.field),
          ],
          // Ne yazılacağı açıkça söylenir: tutar ve gün sorulmuyor ama
          // gizli de değil.
          if (_recordedAs(withdrawal) case final summary?) ...[
            Text(
              summary,
              style: theme.textTheme.bodySmall?.copyWith(
                color: surfaces.inkMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
          ],
          // Aynı alanlar `Kendime aldım` panelinde de durur; burada ikinci
          // bir panel açılmaz. Tutar ve gün sorulmaz; kaydı sunucu sayıma
          // bağlayarak yazar.
          if (withdrawal)
            CashWithdrawalFields(
              key: withdrawalFields,
              controller: widget.controller,
              onOpenPersonalAccount: widget.onOpenPersonalAccount,
              showDate: false,
              onRecord: ({personalAccountId, categoryId}) =>
                  widget.controller.confirmDifference(
                    categoryId,
                    tookForMyself: true,
                    personalAccountId: personalAccountId,
                  ),
            )
          // Sebebi bilmeyen kullanıcıya kategori sorulmaz.
          else if (unknown)
            Text(
              '"$cashDifferenceCategoryName" kategorisine gider olarak '
              'yazılır.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: surfaces.inkMuted,
              ),
            )
          else
            FutureBuilder<List<DataChoice>>(
              future: categories,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text(
                    'Kategoriler yüklenemedi. Paneli kapatıp yeniden deneyin.',
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final type = widget.controller.differenceCategoryType;
                // Kaydın kapsamını sunucu sayımdan alır; burada sorulmaz.
                return AppCategoryField(
                  showScope: false,
                  options: [
                    for (final category in snapshot.data!)
                      AppCategoryOption(id: category.id, name: category.name),
                  ],
                  value: categoryId == null
                      ? null
                      : AppCategoryValue(categoryId!),
                  recent: RecentCategories.of(context, type),
                  onChanged: (value) =>
                      setState(() => categoryId = value?.categoryId),
                  onAdd: (name) async {
                    final created = await addCategoryFromForm(
                      context,
                      type: type,
                      name: name,
                    );
                    if (created == null || !mounted) return;
                    setState(() {
                      categories = widget.controller.loadDifferenceCategories();
                      categoryId = created.id;
                    });
                  },
                  validator: (value) =>
                      value == null ? 'Kategori seçin.' : null,
                );
              },
            ),
          if (submitError != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.small),
              child: Text(
                submitError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// `₺100,00, 8 Ekim tarihine yazılır.`: fark kaydının tutarı ve günü.
  /// `Kendime aldım`da başka gün ya da tutar için nereye gidileceği de yazar.
  String? _recordedAs(bool withdrawal) {
    final count = widget.controller.todayCount;
    final difference = count?.difference;
    if (count == null || difference == null) return null;
    final amount = MoneyText.format(
      difference.replaceFirst('-', ''),
      count.currency,
    );
    final summary =
        '$amount, ${DateText.dayMonth(count.countDate)} tarihine yazılır.';
    if (!withdrawal) return summary;
    return '$summary Parayı başka bir gün ya da farklı tutarda aldıysanız bu '
        'paneli kapatıp Kasa\'daki “Kendime aldım”ı kullanın.';
  }

  Future<CashDifferenceResult?> _submit() async {
    final isIncome = widget.controller.differenceCategoryType == 'income';
    if (!isIncome && reason == CashShortageReason.withdrawal) {
      if (!formKey.currentState!.validate()) return null;
      return await withdrawalFields.currentState!.submit()
          ? CashDifferenceResult.saved
          : null;
    }
    final unknown = !isIncome && reason == CashShortageReason.unknown;
    if (!unknown && !formKey.currentState!.validate()) return null;
    setState(() => submitError = null);
    final saved = await widget.controller.confirmDifference(
      unknown ? null : categoryId,
      unknownReason: unknown,
    );
    if (saved) return CashDifferenceResult.saved;
    if (mounted) {
      setState(() => submitError = widget.controller.errorMessage);
    }
    return null;
  }
}
