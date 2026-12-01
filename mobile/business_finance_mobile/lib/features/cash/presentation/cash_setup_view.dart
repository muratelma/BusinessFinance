import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/formatters/money_math.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/theme/app_finance_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../data/cash_register_models.dart';
import 'cash_controller.dart';
import 'cash_parts.dart';

/// Kasanın kurulumu (KY2; pano 40–42, K-D): kasanın neye benzeyeceğini
/// gösteren örnek, `Kasanızı kuralım`, tek soru, seçenekler ve düğme;
/// blok ekranın ortasında.
///
/// Kasa olabilecek nakit hesap varsa hangisinin kasa olacağı sorulur (artı
/// `Yeni kasa hesabı`); yoksa kasada şu an ne kadar para olduğu.
class CashSetupView extends StatefulWidget {
  const CashSetupView({required this.controller, super.key, this.onDone});

  final CashCountController controller;

  /// Kurulum bitti (gün sonundan açıldıysa panel kapanır).
  final VoidCallback? onDone;

  @override
  State<CashSetupView> createState() => _CashSetupViewState();
}

class _CashSetupViewState extends State<CashSetupView> {
  final amountController = TextEditingController();

  /// Seçili aday; `null` ise yeni kasa hesabı.
  String? selectedId;
  bool initialized = false;
  bool submitted = false;

  List<CashRegisterCandidate> get candidates =>
      widget.controller.overview?.candidates ?? const [];

  bool get hasCandidates => candidates.isNotEmpty;

  bool get isNew => !hasCandidates || selectedId == null;

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!initialized) {
      initialized = true;
      selectedId = hasCandidates ? candidates.first.id : null;
    }
    final surfaces = AppSurfaces.of(context);
    final controller = widget.controller;
    final amountWire = MoneyMath.fromInput(amountController.text);
    final amountMissing = submitted && isNew && amountWire == null;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(
              0,
              constraints.maxHeight -
                  AppPageInsets.aboveBar(context, AppPageInsets.list).vertical,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SetupPreview(),
              const SizedBox(height: AppSpacing.medium),
              Text(
                'Kasanızı kuralım',
                textAlign: TextAlign.center,
                style: cashText(
                  context,
                  AppTextSizes.screenTitle,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                'Kasaya giren ve çıkan her şey burada toplanır; akşam gün '
                'sonunu girip kasayı sayarsınız.',
                textAlign: TextAlign.center,
                style: cashText(
                  context,
                  AppTextSizes.body,
                  color: surfaces.inkMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              Text(
                hasCandidates
                    ? 'Kasa olarak hangi hesap kullanılsın?'
                    : 'Kasada şu an ne kadar para var?',
                style: cashText(
                  context,
                  AppTextSizes.compact,
                  weight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              if (hasCandidates) _options(context),
              if (isNew) ...[
                if (hasCandidates) ...[
                  const SizedBox(height: AppSpacing.medium),
                  Text(
                    'Kasada şu an ne kadar para var?',
                    style: cashText(
                      context,
                      AppTextSizes.compact,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
                _AmountField(
                  controller: amountController,
                  missing: amountMissing,
                  onChanged: () => setState(() {}),
                ),
                if (amountMissing)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xSmall),
                    child: Text(
                      'Tutarı yazın; bilmiyorsanız 0 yazın.',
                      textAlign: TextAlign.center,
                      style: cashText(
                        context,
                        AppTextSizes.caption,
                        color: AppFinanceColors.of(context).expense,
                      ),
                    ),
                  ),
              ],
              if (controller.errorMessage case final message?
                  when !controller.isLoading)
                AppInlineNotice(
                  message: message,
                  icon: Icons.error_outline,
                  margin: const EdgeInsets.only(top: AppSpacing.small),
                ),
              const SizedBox(height: AppSpacing.medium),
              FilledButton(
                key: const ValueKey('cash-setup-submit'),
                onPressed: controller.isSubmitting ? null : _submit,
                child: Text(isNew ? 'Kasayı aç' : 'Bu hesabı kullan'),
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                isNew
                    ? 'Bilmiyorsanız 0 yazın, ilk sayımda düzeltilir.'
                    : 'Sonra hesap ayarlarından değiştirebilirsiniz.',
                textAlign: TextAlign.center,
                style: cashText(
                  context,
                  AppTextSizes.caption,
                  color: surfaces.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _options(BuildContext context) {
    final rows = <Widget>[
      for (final candidate in candidates)
        _OptionRow(
          key: ValueKey('cash-setup-${candidate.id}'),
          icon: Icons.payments_outlined,
          title: candidate.name,
          subtitle: switch (candidate.defaultScope) {
            TransactionScope.business => 'Nakit · İşletme',
            TransactionScope.personal => 'Nakit · Şahsi',
            null => 'Nakit · kapsam yok',
          },
          amount: MoneyText.format(candidate.balance, 'TRY'),
          selected: selectedId == candidate.id,
          onTap: () => setState(() => selectedId = candidate.id),
        ),
      _OptionRow(
        key: const ValueKey('cash-setup-new'),
        icon: Icons.add,
        title: 'Yeni kasa hesabı',
        subtitle: 'Kasadaki tutarı sorar',
        selected: selectedId == null,
        onTap: () => setState(() => selectedId = null),
      ),
    ];
    return CashCard(
      child: Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              const Divider(height: 1, indent: AppIconCapsule.rowInset),
            row,
          ],
        ],
      ),
    );
  }

  Future<void> _submit() async {
    setState(() => submitted = true);
    final String? accountId;
    final String? opening;
    if (isNew) {
      opening = MoneyMath.fromInput(amountController.text);
      if (opening == null) return;
      accountId = null;
    } else {
      accountId = selectedId;
      opening = null;
    }
    final done = await widget.controller.setUp(
      accountId: accountId,
      openingBalance: opening,
    );
    if (done) widget.onDone?.call();
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    super.key,
    this.amount,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.step10,
          ),
          child: Row(
            children: [
              AppIconCapsule(icon: icon),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: cashText(
                        context,
                        AppTextSizes.row,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppGaps.rowText),
                    Text(
                      subtitle,
                      style: cashText(
                        context,
                        AppTextSizes.body,
                        color: surfaces.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (amount case final value?) ...[
                Text(
                  value,
                  style: cashText(
                    context,
                    AppTextSizes.compact,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppSpacing.compact),
              ],
              selected
                  ? Icon(Icons.check_circle, color: surfaces.ink)
                  : Icon(
                      Icons.radio_button_unchecked,
                      color: surfaces.borderStrong,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kasadaki tutarın alanı: ortada, `₺` soluk, tutar kalın (pano 41: kutu
/// 64 dp, yazı `AppTextSizes.amount`).
class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    required this.missing,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool missing;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final style = cashText(
      context,
      AppTextSizes.amount,
      weight: FontWeight.w700,
      height: 1.1,
    );
    return Container(
      height: AppSizes.setupAmount,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      decoration: BoxDecoration(
        color: surfaces.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: missing
            ? Border.all(color: AppFinanceColors.of(context).expense)
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '₺',
            style: style.copyWith(
              fontWeight: FontWeight.w300,
              color: surfaces.inkMuted,
            ),
          ),
          const SizedBox(width: AppSpacing.step6),
          IntrinsicWidth(
            child: TextField(
              key: const ValueKey('cash-setup-amount'),
              controller: controller,
              autofocus: false,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                TurkishAmountInputFormatter(),
              ],
              style: style,
              cursorColor: surfaces.ink,
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: '0',
                hintStyle: style.copyWith(color: surfaces.borderStrong),
              ),
              onChanged: (_) => onChanged(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kasanın neye benzeyeceğini gösteren örnek kart (soluk biter). Tutarı
/// örnektir; ekran okuyucuya okunmaz.
class _SetupPreview extends StatelessWidget {
  const _SetupPreview();

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    Widget dot(Color color, IconData icon) => Container(
      width: AppSpacing.compact,
      height: AppSpacing.compact,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, size: AppSpacing.small, color: surfaces.card),
    );
    return ExcludeSemantics(
      child: SizedBox(
        height: 168,
        child: Stack(
          children: [
            Positioned(
              left: AppSpacing.xLarge - AppSpacing.xSmall,
              right: AppSpacing.xLarge - AppSpacing.xSmall,
              top: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.step14,
                  AppSpacing.compact,
                  AppSpacing.step14,
                  AppSpacing.step10,
                ),
                decoration: BoxDecoration(
                  color: surfaces.card,
                  borderRadius: BorderRadius.circular(AppRadius.field),
                  boxShadow: [
                    BoxShadow(
                      color: surfaces.overlay,
                      blurRadius: AppSpacing.medium,
                      offset: const Offset(0, AppSpacing.step6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kasada olması gereken',
                      style: cashText(
                        context,
                        AppTextSizes.micro,
                        color: surfaces.inkMuted,
                      ),
                    ),
                    Text(
                      '₺12.480,00',
                      style: cashText(
                        context,
                        AppTextSizes.section,
                        weight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.step6),
                    CustomPaint(
                      size: const Size(double.infinity, 44),
                      painter: _SampleCurve(surfaces.ink),
                    ),
                    const SizedBox(height: AppSpacing.xSmall),
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: i == 6
                                  ? Container(
                                      width: AppSpacing.step20,
                                      height: AppSpacing.compact,
                                      decoration: BoxDecoration(
                                        color: surfaces.ink,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.xSmall,
                                        ),
                                      ),
                                    )
                                  : i == 3
                                  ? dot(colors.expense, Icons.arrow_downward)
                                  : dot(colors.income, Icons.check),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: AppSpacing.xxLarge,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      surfaces.canvas.withValues(alpha: 0),
                      surfaces.canvas,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleCurve extends CustomPainter {
  _SampleCurve(this.ink);

  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    const values = [0.35, 0.5, 0.42, 0.7, 0.55, 0.62, 0.85];
    double x(int i) => (i + 0.5) * size.width / values.length;
    double y(int i) => size.height * (1 - values[i]);
    final path = Path()..moveTo(x(0), y(0));
    for (var i = 1; i < values.length; i++) {
      final mid = (x(i - 1) + x(i)) / 2;
      path.cubicTo(mid, y(i - 1), mid, y(i), x(i), y(i));
    }
    final area = Path.from(path)
      ..lineTo(x(values.length - 1), size.height)
      ..lineTo(x(0), size.height)
      ..close();
    canvas
      ..drawPath(area, Paint()..color = ink.withValues(alpha: 0.08))
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ink,
      )
      ..drawCircle(
        Offset(x(values.length - 1), y(values.length - 1)),
        4,
        Paint()..color = ink,
      );
  }

  @override
  bool shouldRepaint(covariant _SampleCurve oldDelegate) =>
      oldDelegate.ink != ink;
}
