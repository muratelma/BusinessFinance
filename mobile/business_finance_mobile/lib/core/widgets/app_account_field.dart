import 'package:flutter/material.dart';

import '../formatters/money_text.dart';
import '../theme/app_breakpoints.dart';
import '../theme/app_finance_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_typography.dart';
import 'app_animated_menu.dart';
import 'app_icon_capsule.dart';
import 'app_money_text.dart';
import 'app_pick_field.dart';
import '../theme/app_radius.dart';

/// Seçilen paranın yeri: nakit, banka, kredi kartı ya da POS.
enum AppAccountKind { cash, bank, card, pos }

/// Hesap seçicinin bir satırı. Tutar sunucudandır; istemci hesaplamaz.
class AppAccountOption {
  const AppAccountOption({
    required this.id,
    required this.name,
    required this.kind,
    this.scope,
    this.amount,
    this.note,
    this.disabledNote,
  });

  /// Bilinen tek şey türü olan kaba seçenek ([AppAccountKind] tahmin edilmez).
  factory AppAccountOption.fromType(String id, String name, String? type) =>
      AppAccountOption(
        id: id,
        name: name,
        kind: type == 'cash' ? AppAccountKind.cash : AppAccountKind.bank,
      );

  final String id;
  final String name;
  final AppAccountKind kind;

  /// `İşletme` / `Şahsi`; boş olması meşrudur.
  final String? scope;

  /// Hesapta bakiye; kartta eksi işaretli kart borcu.
  final String? amount;

  /// Kapsamın yerine yazan bilgi (POS'ta paranın geçeceği hesap).
  final String? note;

  /// Doluysa satır seçilemez ve alt yazısı budur (transferde kaynak hesap).
  final String? disabledNote;

  bool get enabled => disabledNote == null;

  /// Hesap ile kartın aynı alanda durduğu yerde (`account:…`, `card:…`).
  AppAccountOption withId(String key) => AppAccountOption(
    id: key,
    name: name,
    kind: kind,
    scope: scope,
    amount: amount,
    note: note,
    disabledNote: disabledNote,
  );
}

/// Formlardaki hesap ve kart alanı (Claude Design, hesap seçici H1–H7).
///
/// Kapalı alan seçilen hesabı simge, ad, `tür · kapsam` ve bakiyeyle yazar.
/// Dokununca alanın altında, alan genişliğinde, türe göre gruplu bir menü
/// açılır; seçili satır soldaki çubuk ve zeminle ayrılır. Hiç seçenek yoksa
/// menü yerine alanın altında `Henüz hesap yok` kartı açılır ve form aşağı
/// kayar.
class AppAccountField extends StatefulWidget {
  const AppAccountField({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
    this.validator,
    this.helperText,
    this.errorText,
    this.noneLabel,
    this.emptyTitle = 'Henüz hesap yok',
    this.emptyMessage = 'Kayıt için önce bir hesap ekleyin.',
    this.addLabel = 'Hesap ekle',
    this.onAdd,
    this.cardsFirst = false,
    this.manualLabel,
    this.manualNote,
    this.manualValue = 'manual',
    this.asRow = false,
    this.contentStart = AppSpacing.compact,
  });

  /// Seçili değerin soldan payı: 12 (kullanıcı kararı, 25 Kasım 2026).
  /// Simgeli bütün seçim alanları (hesap, kategori, ortak seçim) aynı
  /// hizadan başlar; simge daha solda durur.
  final double contentStart;

  /// Ödeme panelinin liste grubundaki satır görünümü (25 Kasım 2026): kapalı
  /// alan kenarlıksız bir satırdır (simge, etiket, ad, alt yazı, bakiye, ok);
  /// menü ve seçenekler aynıdır.
  final bool asRow;

  final String label;
  final List<AppAccountOption> options;
  final String? value;

  /// Boşsa alan kapalıdır (kayıt sürerken).
  final ValueChanged<String?>? onChanged;
  final FormFieldValidator<String>? validator;
  final String? helperText;

  /// Sunucudan dönen alan hatası; doğrulama hatasının önüne geçer.
  final String? errorText;

  /// Doluysa listenin başında boş seçim satırı (`Seçilmedi`, `Tümü`).
  final String? noneLabel;
  final String emptyTitle;
  final String emptyMessage;
  final String addLabel;
  final VoidCallback? onAdd;

  /// Kart grubu en üstte (fişte "kredi kartı" yazıyorsa); seçim değişmez.
  final bool cardsFirst;

  /// Doluysa listenin sonunda kalem simgeli satır: seçenek değil, onları
  /// atlayan yol (POS'ta `Elle gir`). [manualNote] yalnız menüdeki alt
  /// yazıdır; kapalı alanda ad tek başına durur. Değeri [manualValue].
  final String? manualLabel;
  final String? manualNote;
  final String manualValue;

  /// Menünün en çok boyu, bütün ekranlarda (kullanıcı kararı, 15 Kasım
  /// 2026): `Gider ekle`deki ödeme kaynağı menüsünün boyu. Üç nakit ve üç
  /// banka hesabı olan kullanıcıda menü `Kredi kartı` başlığıyla biter. Daha
  /// az hesap varsa menü içerik kadardır ve kaymaz; fazlası menünün içinde
  /// kayar.
  static const double maxMenuHeight = 439;

  @override
  State<AppAccountField> createState() => _AppAccountFieldState();
}

class _AppAccountFieldState extends State<AppAccountField> {
  bool _emptyOpen = false;

  AppAccountOption? get _selected {
    for (final option in widget.options) {
      if (option.id == widget.value) return option;
    }
    return null;
  }

  bool get _manual =>
      widget.manualLabel != null && widget.value == widget.manualValue;

  bool get _isEmpty =>
      widget.options.isEmpty &&
      widget.noneLabel == null &&
      widget.manualLabel == null;

  void _toggle(VoidCallback toggleMenu) {
    if (widget.onChanged == null) return;
    if (_isEmpty) {
      setState(() => _emptyOpen = !_emptyOpen);
      return;
    }
    toggleMenu();
  }

  void _choose(FormFieldState<String> field, String? id, VoidCallback close) {
    close();
    field.didChange(id);
    widget.onChanged?.call(id);
  }

  @override
  Widget build(BuildContext context) => _field(context);

  Widget _field(BuildContext context) => FormField<String>(
    // Doğrulama alanın kendi kopyasını değil, sayfanın değerini okur.
    validator: widget.validator == null
        ? null
        : (_) => widget.validator!(widget.value),
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Menü alanın üstünde yüzer, hareketle açılır ve ortak boydadır
        // ([AppAnimatedMenu]); ekranı kaplamaz, uzun liste içinde kayar.
        AppAnimatedMenu(
          maxMenuHeight: AppAccountField.maxMenuHeight,
          expectedHeight: _contentHeight,
          anchorHeight:
              (widget.helperText == null &&
                      widget.errorText == null &&
                      field.errorText == null) ||
                  context.usesLargeText
              ? null
              : 56,
          menuBuilder: (context, close) => Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.xSmall,
              bottom: AppSpacing.small,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _menuRows(context, field, close),
            ),
          ),
          builder: (context, open, toggle) =>
              _closed(context, field, open, () => _toggle(toggle)),
        ),
        if (_isEmpty && _emptyOpen) ...[
          const SizedBox(height: AppSpacing.small),
          _EmptyCard(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
            addLabel: widget.addLabel,
            onAdd: widget.onAdd,
          ),
        ],
      ],
    ),
  );

  Widget _closed(
    BuildContext context,
    FormFieldState<String> field,
    bool menuOpen,
    VoidCallback toggle,
  ) {
    final selected = _selected;
    final manual = selected == null && _manual;
    final none = selected == null && !manual && widget.noneLabel != null;
    final blank = selected == null && !none && !manual;
    final open = menuOpen || _emptyOpen;
    final theme = Theme.of(context);
    if (widget.asRow && (selected != null || blank)) {
      return _RowValue(
        label: widget.label,
        option: selected,
        open: open,
        onTap: widget.onChanged == null ? null : toggle,
        sentence: selected == null ? 'Seçilmedi' : _sentence(selected),
      );
    }
    return Semantics(
      button: true,
      expanded: open,
      label: widget.label,
      value: selected != null
          ? _sentence(selected)
          : manual
          ? widget.manualLabel
          : (none ? widget.noneLabel : null),
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.field),
          onTap: widget.onChanged == null ? null : toggle,
          child: InputDecorator(
            isFocused: open,
            isEmpty: blank,
            decoration: InputDecoration(
              // Değer yokken etiket alanın içinde yer tutucu kalır, açıkken de.
              labelText: blank ? null : widget.label,
              hintText: blank ? widget.label : null,
              helperText: widget.helperText,
              helperMaxLines: 3,
              errorText: widget.errorText ?? field.errorText,
              enabled: widget.onChanged != null,
              contentPadding: selected == null && !manual
                  ? null
                  : EdgeInsets.fromLTRB(
                      widget.contentStart,
                      AppSpacing.small,
                      // Değer ile ok arası 6 (teslim, 28 Ekim).
                      AppSpacing.step6,
                      AppSpacing.small,
                    ),
              suffixIcon: AppMenuArrow(open: open),
              // Ok 48 değil 36 dp'lik alanda: bakiye oka yaklaşır, sağa
              // hizalı kalır ve büyüdükçe sola uzar (kullanıcı, 25 Kasım
              // 2026: tutar çok solda duruyordu).
              suffixIconConstraints: const BoxConstraints(
                minWidth: AppSizes.rowButton,
                minHeight: AppSizes.rowButton,
              ),
            ),
            child: manual || selected != null
                // Alan içerik ne olursa olsun 56 dp: 8 + 40 + 8 (teslim,
                // 28 Ekim). Yalnız büyük yazıda büyür. Kutuya değil içeriğe
                // verilir; alttaki yardım ya da hata yazısı ölçüye girmesin.
                ? SizedBox(
                    height: context.usesLargeText ? null : 40,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: manual
                          ? _ManualValue(label: widget.manualLabel!)
                          : _ClosedValue(option: selected!),
                    ),
                  )
                : none
                ? Text(widget.noneLabel!, style: theme.textTheme.bodyLarge)
                : null,
          ),
        ),
      ),
    );
  }

  List<Widget> _menuRows(
    BuildContext context,
    FormFieldState<String> field,
    VoidCallback close,
  ) {
    final rows = <Widget>[];
    if (widget.noneLabel != null) {
      rows.add(
        AppPickMenuRow(
          selected: widget.value == null,
          onPressed: () => _choose(field, null, close),
          child: Text(
            widget.noneLabel!,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontSize: AppTextSizes.compact,
              height: 1.3,
              fontWeight: widget.value == null
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
        ),
      );
    }
    AppAccountKind? group;
    for (final option in _ordered) {
      if (option.kind != group && option.kind != AppAccountKind.pos) {
        rows.add(
          _GroupHeading(
            label: _groupLabel(option.kind),
            divided: rows.isNotEmpty,
          ),
        );
      }
      group = option.kind;
      final selected = option.id == widget.value;
      rows.add(
        AppPickMenuRow(
          selected: selected,
          semanticsLabel: _sentence(option),
          onPressed: option.enabled
              ? () => _choose(field, option.id, close)
              : null,
          child: _OptionContent(option: option, selected: selected),
        ),
      );
    }
    if (widget.manualLabel != null) {
      final selected = _manual;
      rows.add(
        AppPickMenuRow(
          selected: selected,
          semanticsLabel: [widget.manualLabel!, ?widget.manualNote].join(', '),
          onPressed: () => _choose(field, widget.manualValue, close),
          child: _ManualContent(
            label: widget.manualLabel!,
            note: widget.manualNote,
            selected: selected,
          ),
        ),
      );
    }
    return rows;
  }

  /// Menünün içeriğinin yaklaşık boyu (başlıklar ve satırlar); panelde
  /// menüye ayrılacak yer için. Gerçek boy menü çizilince ölçülür.
  double get _contentHeight {
    const row = 56.0;
    const heading = 32.0;
    const divider = 5.0;
    var height = AppSpacing.xSmall + AppSpacing.small;
    var rows = 0;
    if (widget.noneLabel != null) {
      height += row;
      rows++;
    }
    AppAccountKind? group;
    for (final option in _ordered) {
      if (option.kind != group && option.kind != AppAccountKind.pos) {
        height += heading + (rows > 0 ? divider : 0);
      }
      group = option.kind;
      height += row;
      rows++;
    }
    if (widget.manualLabel != null) height += row;
    return height;
  }

  /// Gruplar türe göre: nakit, banka, kart. Grup içi sıra çağıranındır.
  List<AppAccountOption> get _ordered {
    final kinds = <AppAccountKind>[];
    for (final option in widget.options) {
      if (!kinds.contains(option.kind)) kinds.add(option.kind);
    }
    int rank(AppAccountKind kind) =>
        widget.cardsFirst && kind == AppAccountKind.card ? -1 : kind.index;
    kinds.sort((a, b) => rank(a).compareTo(rank(b)));
    return [
      for (final kind in kinds) ...widget.options.where((o) => o.kind == kind),
    ];
  }

  static String _groupLabel(AppAccountKind kind) => switch (kind) {
    AppAccountKind.cash => 'Nakit',
    AppAccountKind.bank => 'Banka',
    AppAccountKind.card => 'Kredi kartı',
    AppAccountKind.pos => 'POS',
  };

  static String _sentence(AppAccountOption option) => [
    option.name,
    accountKindLabel(option.kind),
    ?option.disabledNote,
    if (option.disabledNote == null) ?(option.note ?? option.scope),
    if (option.disabledNote == null && option.amount != null)
      MoneyText.format(option.amount!, 'TRY'),
  ].join(', ');
}

/// Alandaki ve ekran okuyucudaki tür adı.
String accountKindLabel(AppAccountKind kind) => switch (kind) {
  AppAccountKind.cash => 'Nakit',
  AppAccountKind.bank => 'Banka hesabı',
  AppAccountKind.card => 'Kredi kartı',
  AppAccountKind.pos => 'POS',
};

IconData _icon(AppAccountKind kind) => switch (kind) {
  AppAccountKind.cash => Icons.payments_outlined,
  AppAccountKind.bank => Icons.account_balance_outlined,
  AppAccountKind.card => Icons.credit_card,
  AppAccountKind.pos => Icons.point_of_sale_outlined,
};

/// Hesaplar sayfasıyla aynı renkler: nakit ve banka kategori paletinden,
/// kart ve POS nötr.
Color accountKindColor(BuildContext context, AppAccountKind kind) {
  final colors = AppFinanceColors.of(context);
  return switch (kind) {
    AppAccountKind.cash => colors.categorySlice(2),
    AppAccountKind.bank => colors.categorySlice(4),
    AppAccountKind.card || AppAccountKind.pos => colors.neutral,
  };
}

/// Alandaki seçili değer: 32 dp kapsül, ad 15/20 600 ve `tür · kapsam`
/// 13/16, bakiye 14/500 soluk. Ad kısalır, bakiye kısalmaz; büyük yazıda bakiye alta iner.
class _ClosedValue extends StatelessWidget {
  const _ClosedValue({required this.option});
  final AppAccountOption option;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppTextSizes.caption,
      height: 16 / 13,
      color: surfaces.inkMuted,
    );
    final amount = option.amount == null
        ? null
        : Text(
            MoneyText.format(option.amount!, 'TRY'),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: AppTextSizes.body,
              height: 20 / 14,
              fontWeight: FontWeight.w500,
              color: surfaces.inkMuted,
              fontFeatures: AppTypography.tabularFigures,
            ),
          );
    final detail = [
      accountKindLabel(option.kind),
      ?(option.note ?? option.scope),
    ].join(' · ');
    return Row(
      children: [
        AppIconCapsule(
          icon: _icon(option.kind),
          size: AppSizes.fieldMark,
          iconColor: accountKindColor(context, option.kind),
        ),
        const SizedBox(width: AppSpacing.compact),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                option.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: AppTextSizes.compact,
                  height: 20 / 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small,
              ),
              if (context.usesLargeText && amount != null) amount,
            ],
          ),
        ),
        if (!context.usesLargeText && amount != null) ...[
          const SizedBox(width: AppSpacing.small),
          amount,
        ],
      ],
    );
  }
}

/// [AppAccountField.asRow] kapalı hâli: ödeme panelinin grup satırı.
class _RowValue extends StatelessWidget {
  const _RowValue({
    required this.label,
    required this.option,
    required this.open,
    required this.onTap,
    required this.sentence,
  });

  final String label;

  /// Boşsa satır `Seçin` yazar.
  final AppAccountOption? option;
  final bool open;
  final VoidCallback? onTap;
  final String sentence;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      fontSize: AppTextSizes.micro,
      color: surfaces.inkMuted,
      height: 1.3,
    );
    final option = this.option;
    final detail = option == null
        ? null
        : [
            accountKindLabel(option.kind),
            ?(option.note ?? option.scope),
          ].join(' · ');
    return Semantics(
      button: true,
      expanded: open,
      label: label,
      value: sentence,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.step10),
            child: Row(
              children: [
                AppIconCapsule(
                  icon: option == null
                      ? Icons.account_balance_wallet_outlined
                      : _icon(option.kind),
                  size: AppSizes.rowButton,
                  iconColor: option == null
                      ? null
                      : accountKindColor(context, option.kind),
                ),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(label, style: small),
                      Text(
                        option?.name ?? 'Seçin',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontSize: AppTextSizes.compact,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                          color: option == null ? surfaces.inkMuted : null,
                        ),
                      ),
                      if (detail != null)
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: small,
                        ),
                    ],
                  ),
                ),
                if (option?.amount != null) ...[
                  const SizedBox(width: AppSpacing.small),
                  Text(
                    MoneyText.format(option!.amount!, 'TRY'),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: surfaces.inkMuted,
                      fontFeatures: AppTypography.tabularFigures,
                    ),
                  ),
                ],
                const SizedBox(width: AppSpacing.xSmall),
                AppMenuArrow(open: open),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading({required this.label, required this.divided});
  final String label;
  final bool divided;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (divided) ...[
          const SizedBox(height: AppSpacing.xSmall),
          const Divider(height: 1),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.compact,
            AppSpacing.medium,
            AppSpacing.xSmall,
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: AppTextSizes.micro,
              height: 1,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.48,
              color: AppSurfaces.of(context).inkFaint,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Menüdeki hesap: 20 dp renkli simge, ad 15 ve kapsam, tutar 15/600.
/// Kart borcu eksi ve gider rengindedir; kapalı satır soluk, tutarsızdır.
class _OptionContent extends StatelessWidget {
  const _OptionContent({required this.option, required this.selected});
  final AppAccountOption option;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final off = !option.enabled;
    final subtitle =
        option.disabledNote ??
        (option.kind == AppAccountKind.card
            ? ['Kart borcu', ?option.scope].join(' · ')
            : option.note ?? option.scope);
    final amount = off || option.amount == null
        ? null
        : AppMoneyText(
            amount: option.amount!,
            currency: 'TRY',
            size: AppMoneySize.body,
            effect: option.amount!.startsWith('-')
                ? AppMoneyEffect.expense
                : null,
            signedByAmount: option.amount!.startsWith('-'),
            style: TextStyle(
              fontSize: AppTextSizes.compact,
              height: 1.25,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          );
    return Row(
      children: [
        Icon(
          _icon(option.kind),
          size: 20,
          color: off
              ? surfaces.inkFaint
              : accountKindColor(context, option.kind),
        ),
        const SizedBox(width: AppSpacing.compact),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                option.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: AppTextSizes.compact,
                  height: 1.3,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: off ? surfaces.inkFaint : surfaces.ink,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: AppTextSizes.caption,
                    height: 1.35,
                    color: off ? surfaces.inkFaint : surfaces.inkMuted,
                  ),
                ),
              if (context.usesLargeText && amount != null) amount,
            ],
          ),
        ),
        if (!context.usesLargeText && amount != null) ...[
          const SizedBox(width: AppSpacing.compact),
          amount,
        ],
      ],
    );
  }
}

/// Hiç hesap yokken alanın altında açılan kart; hiçbir şeyin üstüne binmez.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.title,
    required this.message,
    required this.addLabel,
    required this.onAdd,
  });
  final String title;
  final String message;
  final String addLabel;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surfaces.card,
          border: Border.all(color: surfaces.border),
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.compact,
            AppSpacing.medium,
            AppSpacing.small,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,
                size: 20,
                color: surfaces.inkMuted,
              ),
              const SizedBox(width: AppSpacing.compact),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: AppTextSizes.compact,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxSmall),
                    Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: AppTextSizes.body,
                        height: 1.35,
                        color: surfaces.inkMuted,
                      ),
                    ),
                    if (onAdd != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xSmall),
                        child: TextButton.icon(
                          onPressed: onAdd,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, AppSizes.menuButton),
                            // Simge başlığın hizasında başlar.
                            padding: const EdgeInsets.only(
                              right: AppSpacing.small,
                            ),
                            foregroundColor: surfaces.ink,
                            alignment: Alignment.centerLeft,
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(addLabel),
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

/// Kapalı alanda `Elle gir`: hesap satırıyla aynı kapsül ve kalınlık, alt
/// yazı yok.
class _ManualValue extends StatelessWidget {
  const _ManualValue({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    return Row(
      children: [
        AppIconCapsule(
          icon: Icons.edit_outlined,
          size: AppSizes.fieldMark,
          iconColor: surfaces.inkMuted,
        ),
        const SizedBox(width: AppSpacing.compact),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: AppTextSizes.compact,
              height: 20 / 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Menünün son satırı: 20 dp kalem simgesi, ad 15 ve alt yazı.
class _ManualContent extends StatelessWidget {
  const _ManualContent({
    required this.label,
    required this.note,
    required this.selected,
  });
  final String label;
  final String? note;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Row(
      children: [
        Icon(Icons.edit_outlined, size: 20, color: surfaces.inkMuted),
        const SizedBox(width: AppSpacing.compact),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: AppTextSizes.compact,
                  height: 1.3,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: surfaces.ink,
                ),
              ),
              if (note != null)
                Text(
                  note!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: AppTextSizes.caption,
                    height: 1.35,
                    color: surfaces.inkMuted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
