import 'package:flutter/material.dart';

import '../formatters/date_text.dart';
import '../formatters/money_math.dart';
import '../formatters/money_text.dart';
import '../theme/app_finance_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_typography.dart';
import 'app_date_field.dart';
import 'app_icon_capsule.dart';

// Ödeme ve tahsilat panellerinin ortak parçaları (kullanıcı kararı, 25 Kasım
// 2026; panolar `tasarim-onizleme/tekrarlayanlar-test-2026-11-25/01` ve
// `03`): başlık, tutar bloğu, liste grubu ve satırı, gün kutucukları.
// Tekrarlayan ödeme paneli ile Borç ve alacak'ın Tahsilat/Ödeme paneli aynı
// parçalarla kurulur; iki panel ayrışmaz.

/// Grubun satırlarında simge kapsülünün sütunu; ayraç yazının hizasından
/// başlar.
const double _rowIndent = AppSizes.rowButton + AppSpacing.compact;

/// Panelin başlığı: işaret, ad ve durum satırı; sağda kaydın sayfasına giden
/// belirgin hap (`Plan ›`, `Abonelik ›`).
class AppPayHeader extends StatelessWidget {
  const AppPayHeader({
    required this.title,
    required this.status,
    super.key,
    this.mark,
    this.linkLabel,
    this.onLink,
  });

  final String title;

  /// Durum satırı; gecikme kendi rengiyle yazılır.
  final InlineSpan status;
  final Widget? mark;
  final String? linkLabel;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Row(
      children: [
        if (mark != null) ...[mark!, const SizedBox(width: AppSpacing.compact)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: AppSpacing.xxSmall),
              Text.rich(
                status,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: surfaces.inkMuted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        if (linkLabel != null && onLink != null) ...[
          const SizedBox(width: AppSpacing.small),
          AppPayLinkPill(label: linkLabel!, onPressed: onLink!),
        ],
      ],
    );
  }
}

/// Başlıktaki gri zeminli bağlantı hapı: yazı ve ok.
class AppPayLinkPill extends StatelessWidget {
  const AppPayLinkPill({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: surfaces.cardMuted,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: SizedBox(
            height: AppSizes.rowButton,
            child: Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.compact,
                right: AppSpacing.small,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: surfaces.ink,
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 20, color: surfaces.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tutar bloğunun altındaki kısayol: planın tutarı, kalanın tamamı.
class AppPayShortcut {
  const AppPayShortcut({
    required this.label,
    required this.amount,
    this.returnLabel,
  });

  final String label;

  /// Sunucu biçiminde (`14000.0000`).
  final String amount;

  /// Yazılan tutar farklıyken gösterilen dönüş bağlantısı (`Plan tutarına
  /// dön`); boşsa bağlantı kısayolun kendi adı ve tutarıdır.
  final String? returnLabel;
}

/// Tutar bloğu: gri zeminde büyük, düzenlenebilir tutar; altında kısayollar
/// doğal bir satır olarak (ayrı çip satırı yok).
///
/// Yazılan tutar bir kısayola eşitse o kısayol `✓ Plan tutarı` diye yazılır;
/// değilse dokunulabilir mavi bağlantıdır.
class AppPayAmountBlock extends StatefulWidget {
  const AppPayAmountBlock({
    required this.controller,
    required this.label,
    super.key,
    this.shortcuts = const [],
    this.readOnly = false,
    this.note,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final List<AppPayShortcut> shortcuts;
  final bool readOnly;

  /// Bloğun altındaki not (kalandan fazla, faizli kayıtta sabit tutar).
  final Widget? note;
  final VoidCallback? onChanged;

  @override
  State<AppPayAmountBlock> createState() => _AppPayAmountBlockState();
}

class _AppPayAmountBlockState extends State<AppPayAmountBlock> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(covariant AppPayAmountBlock old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _use(AppPayShortcut shortcut) {
    widget.controller.text = MoneyText.field(shortcut.amount);
    widget.onChanged?.call();
  }

  bool _matches(AppPayShortcut shortcut) {
    final typed = MoneyText.normalizeInput(widget.controller.text);
    if (typed == null) return false;
    return MoneyMath.parse(typed) == MoneyMath.parse(shortcut.amount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppTextSizes.caption,
      color: surfaces.inkMuted,
      height: 1.35,
    );
    final link = muted?.copyWith(
      color: colors.neutral,
      fontWeight: FontWeight.w600,
    );
    final amountStyle = TextStyle(
      fontSize: AppTextSizes.hero,
      fontWeight: FontWeight.w700,
      height: 1.15,
      letterSpacing: -0.3,
      color: surfaces.ink,
      fontFeatures: AppTypography.tabularFigures,
    );

    Widget shortcutsLine() {
      final parts = <Widget>[];
      void separator() => parts.add(Text('  ·  ', style: muted));
      if (widget.shortcuts.length == 1) {
        final only = widget.shortcuts.single;
        if (_matches(only) && only.returnLabel != null) {
          // Tutar planınki (vadeninki): tıklanmayan soluk bilgi; değişince
          // yanında dönüş bağlantısı (kullanıcı, 27 Kasım 2026).
          parts.add(
            Text(
              '${only.label} ${MoneyText.format(only.amount, 'TRY')}',
              style: muted,
            ),
          );
        } else if (_matches(only)) {
          parts.addAll([
            Icon(Icons.check_circle, size: 16, color: colors.income),
            const SizedBox(width: AppSpacing.step6),
            Text(only.label, style: muted),
          ]);
        } else if (only.returnLabel != null) {
          parts.add(
            Text(
              '${only.label} ${MoneyText.format(only.amount, 'TRY')}',
              style: muted,
            ),
          );
          separator();
          parts.add(_Link(only.returnLabel!, link, () => _use(only)));
        } else {
          parts.add(
            _Link(
              '${only.label} ${MoneyText.format(only.amount, 'TRY')}',
              link,
              () => _use(only),
            ),
          );
        }
      } else {
        // Birden çok kısayol: eşit kutular, üstte ad, altta tutar; seçili
        // kutu koyu kenarlı (kutu büyük tutarda da taşmaz; kullanıcı kararı,
        // 27 Kasım 2026, pano 33).
        return Row(
          children: [
            for (final (index, shortcut) in widget.shortcuts.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.small),
              Expanded(
                child: _ShortcutTile(
                  shortcut: shortcut,
                  selected: _matches(shortcut),
                  onTap: () => _use(shortcut),
                ),
              ),
            ],
          ],
        );
      }
      return Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppSpacing.xSmall,
        children: parts,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.compact,
          ),
          decoration: BoxDecoration(
            color: surfaces.cardMuted,
            borderRadius: BorderRadius.circular(AppRadius.field),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(widget.label, style: muted)),
                  if (!widget.readOnly)
                    ExcludeSemantics(
                      child: GestureDetector(
                        onTap: _focus.requestFocus,
                        child: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: surfaces.inkMuted,
                        ),
                      ),
                    ),
                ],
              ),
              // `₺` alanın dışında durur: boşken de görünür ve tutarla aynı
              // hizadan başlar (prefixText yalnız odakta çiziliyordu).
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('₺', style: amountStyle),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      readOnly: widget.readOnly,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: const [TurkishAmountInputFormatter()],
                      onChanged: (_) => widget.onChanged?.call(),
                      style: amountStyle,
                      decoration: InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xxSmall,
                        ),
                        hintText: '0',
                        hintStyle: amountStyle.copyWith(
                          color: surfaces.inkFaint,
                        ),
                        semanticCounterText: widget.label,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.shortcuts.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xSmall),
                shortcutsLine(),
              ],
            ],
          ),
        ),
        if (widget.note != null) ...[
          const SizedBox(height: AppGaps.notice),
          widget.note!,
        ],
      ],
    );
  }
}

/// Kısayol kutusu: üstte soluk ad, altta kalın tutar; seçiliyken koyu kenar.
class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.shortcut,
    required this.selected,
    required this.onTap,
  });

  final AppPayShortcut shortcut;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final amount = MoneyText.format(shortcut.amount, 'TRY');
    return Semantics(
      button: true,
      selected: selected,
      label: '${shortcut.label} $amount',
      excludeSemantics: true,
      child: Material(
        color: surfaces.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.field),
          side: BorderSide(
            color: selected ? surfaces.ink : surfaces.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.small,
              vertical: AppSpacing.step6,
            ),
            child: Column(
              children: [
                Text(
                  shortcut.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: surfaces.inkMuted,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    amount,
                    maxLines: 1,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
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

class _Link extends StatelessWidget {
  const _Link(this.label, this.style, this.onTap);
  final String label;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxSmall),
        child: Text(label, style: style),
      ),
    ),
  );
}

/// Liste grubu: kenarlıklı tek kart, satırlar arasında yazı hizasından ince
/// ayraç.
class AppPayGroup extends StatelessWidget {
  const AppPayGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compact),
      decoration: BoxDecoration(
        border: Border.all(color: surfaces.border),
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 1, indent: _rowIndent, color: surfaces.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Grubun satırı: simge kapsülü; küçük etiket, değer ve isteğe bağlı alt
/// yazı; sağda ek bilgi ve ok.
class AppPayRow extends StatelessWidget {
  const AppPayRow({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
    this.sub,
    this.trailing,
    this.onTap,
    this.end,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? sub;
  final String? trailing;
  final VoidCallback? onTap;

  /// Okun yerine duran parça (anahtar, menü oku).
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppTextSizes.micro,
      color: surfaces.inkMuted,
      height: 1.3,
    );
    return Semantics(
      button: onTap != null,
      label: [label, value, ?sub, ?trailing].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.step10),
            child: Row(
              children: [
                AppIconCapsule(icon: icon, size: AppSizes.rowButton),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: small),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: AppTextSizes.compact,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                      if (sub != null)
                        Text(
                          sub!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: small,
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.small),
                  Text(
                    trailing!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: surfaces.inkMuted,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
                const SizedBox(width: AppSpacing.xSmall),
                end ??
                    (onTap == null
                        ? const SizedBox.shrink()
                        : Icon(Icons.chevron_right, color: surfaces.inkMuted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ödeme gününün satırı: `Bugün · 25 Kasım 2026`; dokununca takvim.
class AppPayDayRow extends StatelessWidget {
  const AppPayDayRow({
    required this.label,
    required this.value,
    required this.today,
    required this.onChanged,
    super.key,
    this.lastDate,
  });

  final String label;

  /// `yyyy-MM-dd`.
  final String value;
  final DateTime today;
  final DateTime? lastDate;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final isToday = value == AppDateField.format(today);
    return AppPayRow(
      icon: Icons.event_outlined,
      label: label,
      value: isToday
          ? 'Bugün · ${DateText.dayMonthYear(value)}'
          : DateText.dayMonthYear(value),
      onTap: () async {
        final picked = await pickPayDay(context, value, lastDate);
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Gecikmiş ödemenin günü: `Bugün`, `Vade günü` ve `Başka gün` kutucukları.
/// Başka bir gün seçilince üçüncü kutu o günü yazar.
class AppPayDayTiles extends StatelessWidget {
  const AppPayDayTiles({
    required this.label,
    required this.value,
    required this.today,
    required this.dueDate,
    required this.onChanged,
    super.key,
    this.lastDate,
  });

  final String label;

  /// Seçili gün, `yyyy-MM-dd`.
  final String value;
  final DateTime today;

  /// Vade günü, `yyyy-MM-dd`.
  final String dueDate;
  final DateTime? lastDate;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final todayIso = AppDateField.format(today);
    final other = value != todayIso && value != dueDate;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.compact),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconCapsule(
                icon: Icons.event_outlined,
                size: AppSizes.rowButton,
              ),
              const SizedBox(width: AppSpacing.compact),
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: AppTextSizes.compact,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.compact),
          Row(
            children: [
              AppChoiceTile(
                top: 'Bugün',
                bottom: DateText.dayShortMonth(todayIso),
                selected: value == todayIso,
                onTap: () => onChanged(todayIso),
              ),
              const SizedBox(width: AppSpacing.small),
              AppChoiceTile(
                top: 'Vade günü',
                bottom: DateText.dayShortMonth(dueDate),
                selected: value == dueDate,
                onTap: () => onChanged(dueDate),
              ),
              const SizedBox(width: AppSpacing.small),
              AppChoiceTile(
                top: other ? 'Seçilen gün' : null,
                bottom: other ? DateText.dayShortMonth(value) : 'Başka gün',
                icon: other ? null : Icons.calendar_month_outlined,
                selected: other,
                onTap: () async {
                  final picked = await pickPayDay(context, value, lastDate);
                  if (picked != null) onChanged(picked);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Seçim kutucuğu (ödeme günü, ilk vade, son vade): üstte küçük etiket ya da
/// simge, altta kalın değer; seçili beyaz zemin ve koyu çerçeve, diğerleri
/// gri zemin. Bir satırda eşit genişlikte dizilir ([Expanded]).
class AppChoiceTile extends StatelessWidget {
  const AppChoiceTile({
    required this.bottom,
    required this.selected,
    required this.onTap,
    super.key,
    this.top,
    this.icon,
    this.height = 60,
  });

  final String? top;
  final String bottom;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius = BorderRadius.circular(AppRadius.inner);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: [?top, bottom].join(', '),
        excludeSemantics: true,
        child: Material(
          color: selected ? surfaces.card : surfaces.cardMuted,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? surfaces.ink : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: SizedBox(
              height: height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null)
                    Icon(icon, size: 18, color: surfaces.ink)
                  else if (top != null)
                    Text(
                      top!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: AppTextSizes.micro,
                        color: surfaces.inkMuted,
                      ),
                    ),
                  if (icon != null || top != null)
                    const SizedBox(height: AppSpacing.xxSmall),
                  Text(
                    bottom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: AppTextSizes.compact,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ödeme gününün takvimi: bugünden ileri seçilemez (kayıt ileri güne
/// yazılmaz).
Future<String?> pickPayDay(
  BuildContext context,
  String value,
  DateTime? lastDate,
) async {
  final last = DateUtils.dateOnly(lastDate ?? DateTime.now());
  var initial = AppDateField.parse(value) ?? last;
  if (initial.isAfter(last)) initial = last;
  final picked = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: last,
  );
  return picked == null ? null : AppDateField.format(picked);
}
