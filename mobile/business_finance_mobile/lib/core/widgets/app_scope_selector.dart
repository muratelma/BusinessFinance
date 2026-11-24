import 'package:flutter/material.dart';

import '../models/transaction_scope.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_typography.dart';
import 'app_animated_menu.dart';
import 'app_segment_rail.dart';
import 'app_filter_menu.dart';
import 'app_pick_field.dart';

/// `Hepsi · İşletme · Şahsi` anahtarı.
///
/// Uygulamanın **tek** kapsam anahtarıdır; sekme başına ayrı filtre yoktur
/// (ADR 0013). Boş değer `Hepsi` demektir: iki tarafı birden oku.
///
/// Tek parça raydır ([AppSegmentRail]): seçili dilim beyaz yüzey, diğerleri
/// gri zemin. Etiket büyük yazıda dilim içinde küçülür, ray taşmaz.
class AppScopeSwitch extends StatelessWidget {
  const AppScopeSwitch({
    required this.value,
    required this.onChanged,
    this.compact = false,
    super.key,
  });

  final TransactionScope? value;
  final ValueChanged<TransactionScope?> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Wrap(
        spacing: AppSpacing.small,
        children: [
          for (final scope in const [
            null,
            TransactionScope.business,
            TransactionScope.personal,
          ])
            AppFilterChip(
              label: scopeFilterLabel(scope),
              selected: value == scope,
              onSelected: () => onChanged(scope),
            ),
        ],
      );
    }
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return AppSegmentRail<TransactionScope?>(
      semanticLabel: 'Kapsam filtresi',
      values: const [
        null,
        TransactionScope.business,
        TransactionScope.personal,
      ],
      selected: value,
      onChanged: onChanged,
      segmentLabel: scopeFilterLabel,
      segmentBuilder: (context, option, selected) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xSmall),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            scopeFilterLabel(option),
            maxLines: 1,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.2,
              color: selected ? surfaces.ink : surfaces.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// Taraf bölümlerinin yatay girintisi: üstlerindeki ve altlarındaki kutuların
/// sol kenarının bir tık içinden başlarlar. Kutuların köşesi yuvarlak olduğu
/// için tam kenarda duran yazı dışarı taşmış, alanın yazısıyla hizalanan yazı
/// ise fazla içeride görünüyordu.
const EdgeInsets _scopeInset = EdgeInsets.symmetric(
  horizontal: AppSpacing.small,
);

/// Formdaki kapsam alanı: ayrı bir zorunlu soru değil, **düzeltilebilir** iki
/// çip.
///
/// Değer türetme zincirinden dolu gelir (kaynağın etiketi → kategorinin
/// varsayılanı). Boş kalması yalnız zincir çözülemediğinde olur; o zaman alan
/// zorunludur, çünkü sunucu kapsam uydurmaz ve kayıt yazılmaz.
class AppScopeField extends StatelessWidget {
  const AppScopeField({
    required this.value,
    required this.onChanged,
    this.helperText,
    this.errorText,
    super.key,
  });

  final TransactionScope? value;
  final ValueChanged<TransactionScope> onChanged;
  final String? helperText;

  /// Zincir çözülemedi ve kullanıcı da seçmeden kaydetmeye çalıştı.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: _scopeInset,
      child: Semantics(
        container: true,
        label: 'Kapsam',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kapsam', style: theme.textTheme.labelMedium),
            const SizedBox(height: AppSpacing.xSmall),
            Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                for (final scope in TransactionScope.values)
                  AppScopeChoiceChip(
                    label: scope.label,
                    selected: value == scope,
                    onSelected: () => onChanged(scope),
                  ),
              ],
            ),
            if (helperText != null || errorText != null) ...[
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                errorText ?? helperText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: errorText == null
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Formdaki taraf bölümü (ADR 0020): tek taraflı kategoride **bilgi satırı**,
/// iki tarafa açık kategoride iki çip.
///
/// Kategori tarafı söylüyorsa sorulacak bir şey yoktur; çip çizmek kullanıcıya
/// değiştiremeyeceği bir seçim göstermek olurdu. İki tarafa açık kategoride
/// çipin ön değeri kaynağın (hesap/kart) etiketidir.
class AppScopeSection extends StatelessWidget {
  const AppScopeSection({
    required this.onChanged,
    this.explicit,
    this.source,
    this.category,
    this.sourceName,
    this.errorText,
    super.key,
  });

  /// Kullanıcının bu kayıt için açık seçimi.
  final TransactionScope? explicit;

  /// Hesabın ya da kartın etiketi; kaynağı olmayan formda boş.
  final TransactionScope? source;

  /// Seçili kategorinin tarafı; boşsa kategori iki tarafa açıktır.
  final TransactionScope? category;

  final String? sourceName;
  final ValueChanged<TransactionScope> onChanged;

  /// Taraf bulunamadı ve kullanıcı da seçmeden kaydetmeye çalıştı.
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    if (category case final side?) {
      return AppScopeInfoRow(scope: side, reason: 'kategoriden');
    }
    return AppScopeField(
      value: previewResolvedScope(explicit: explicit, source: source),
      onChanged: onChanged,
      helperText: scopePreviewHelperText(
        explicit: explicit,
        source: source,
        sourceName: sourceName,
      ),
      errorText: errorText,
    );
  }
}

/// Sorulmayan tarafın bilgi satırı: `Şahsi · kategoriden`.
///
/// Taraf vurgulu, nedeni soluk yazılır; satır dokunulmaz ve ekran okuyucu
/// ikisini tek cümle okur.
class AppScopeInfoRow extends StatelessWidget {
  const AppScopeInfoRow({required this.scope, required this.reason, super.key});

  final TransactionScope scope;

  /// Tarafın nereden geldiği, küçük harfle: `kategoriden`.
  final String reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Padding(
      padding: _scopeInset,
      child: Semantics(
        container: true,
        label: 'Kapsam: ${scope.label}, $reason',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Kapsam', style: theme.textTheme.labelMedium),
              const SizedBox(height: AppSpacing.xSmall),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: scope.label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: surfaces.ink,
                      ),
                    ),
                    TextSpan(
                      text: ' · $reason',
                      style: theme.textTheme.bodyMedium?.copyWith(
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
    );
  }
}

/// İki denetimin ortak çipi.
///
/// Seçili olmak yalnız renkle değil, onay işaretiyle de bildiriliyor: renk
/// körlüğünde dolgu farkı hiçbir ölçütle garanti edilemez.
class AppScopeChoiceChip extends StatelessWidget {
  const AppScopeChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      // Çip varsayılan olarak 32 dp yüksekliğe oturur; dokunma hedefi
      // eşiği 48 dp.
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}

/// Hesabın, kartın ve kategorinin **varsayılan** kapsamı.
///
/// Üç konumu var çünkü alan nullable: `Yok` eksik veri değil, meşru bir
/// cevaptır — "bu kaynak kapsam belirlemiyor, zincirin bir sonraki halkası
/// karar versin". Filtrenin `Hepsi`siyle karıştırılmasın diye etiketi ayrı.
///
/// Ortak seçim alanıdır ([AppPickField], kart taksit ve limit teslimi §6):
/// kuralı her seçeneğin alt yazısı söyler, alanın altında açıklama metni
/// yoktur. İşletme ve Şahsi'nin alt yazısı `Kategoride kapsam yoksa geçerli`dir
/// (kullanıcı, 16 Kasım 2026); 360 dp telefonda tek satıra sığar. Alan
/// [narrowFieldWidth]'ten darsa (320 dp telefon) kısa hâli yazılır:
/// `Kategoride yoksa geçerli`.
///
/// Kaydın kendi kapsamını soran [AppScopeField]'dan ayrı: orası bir kaydın
/// hangi tarafa yazılacağını sorar ve boş bırakılamaz.
class AppScopeDefaultField extends StatelessWidget {
  const AppScopeDefaultField({
    required this.value,
    required this.onChanged,
    this.label = 'Varsayılan kapsam',
    this.emptyLabel = 'Yok',
    this.emptyIcon = Icons.block,
    this.emptySubtitle = 'Kapsamı kategori belirler',
    this.businessSubtitle,
    this.personalSubtitle,
    this.emptyIsBlank = true,
    super.key,
  });

  /// Boş değer seçiliyken alan boş görünür (yalnız başlık). Hesapta ve
  /// kartta `Yok` "seçilmedi" demektir ve alan boş gelir (kullanıcı,
  /// 13 Kasım 2026); kategoride `İkisi de` bir cevaptır ve yazılır.
  final bool emptyIsBlank;

  final TransactionScope? value;
  final ValueChanged<TransactionScope?> onChanged;

  /// Alanın başlığı. Hesapta ve kartta bir varsayılandır; kategoride kaydın
  /// alabileceği taraftır ve başlığı ona göre verilir.
  final String label;

  /// Boş değerin adı. Hesapta ve kartta "söylemiyorum" (`Yok`), kategoride
  /// "iki tarafa da açık" demektir (`İkisi de`).
  final String emptyLabel;
  final IconData emptyIcon;
  final String emptySubtitle;

  /// Verilmezse ortak kural yazılır (alan darsa kısa hâli).
  final String? businessSubtitle;
  final String? personalSubtitle;

  /// Ortak kural bu genişlikten dar alanda tek satıra sığmaz (16 dp kenarlı
  /// 320 dp telefon); orada kısa hâli yazılır.
  static const double narrowFieldWidth = 304;
  static const String fallbackRule = 'Kategoride kapsam yoksa geçerli';
  static const String fallbackRuleShort = 'Kategoride yoksa geçerli';

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _field(
      constraints.maxWidth < narrowFieldWidth
          ? fallbackRuleShort
          : fallbackRule,
    ),
  );

  Widget _field(String rule) => AppPickField<TransactionScope?>(
    label: label,
    value: value,
    onChanged: onChanged,
    showSubtitle: true,
    options: [
      AppPickOption(
        value: null,
        label: emptyLabel,
        icon: emptyIcon,
        subtitle: emptySubtitle,
        blank: emptyIsBlank,
      ),
      AppPickOption(
        value: TransactionScope.business,
        label: TransactionScope.business.label,
        icon: Icons.storefront_outlined,
        subtitle: businessSubtitle ?? rule,
      ),
      AppPickOption(
        value: TransactionScope.personal,
        label: TransactionScope.personal.label,
        icon: Icons.person_outline,
        subtitle: personalSubtitle ?? rule,
      ),
    ],
  );
}

/// Kartın başlığındaki kapsam seçicisi (`Hepsi ⌄`): Planlananlar'ın dönem
/// kartı, Borç ve alacak'ın toplam kartı.
///
/// Menü seçim alanının menüsüdür (kart ekle · varsayılan kapsam; kullanıcı,
/// 24 Kasım 2026): yüzer, hareketle açılır; her satırda simge, ad ve kısa
/// alt yazı; seçili satırda soldaki çubuk. Menü düğmenin sağ kenarına
/// hizalıdır. Seçim uygulamanın genel kapsamını değiştirir.
class AppScopeMenuButton extends StatelessWidget {
  const AppScopeMenuButton({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final TransactionScope? value;
  final ValueChanged<TransactionScope?> onChanged;

  static const double menuWidth = 264;

  static const _options = [
    AppPickOption<TransactionScope?>(
      value: null,
      label: 'Hepsi',
      icon: Icons.layers_outlined,
      subtitle: 'İşletme ve şahsi birlikte',
    ),
    AppPickOption<TransactionScope?>(
      value: TransactionScope.business,
      label: 'İşletme',
      icon: Icons.storefront_outlined,
      subtitle: 'Yalnız işletme kayıtları',
    ),
    AppPickOption<TransactionScope?>(
      value: TransactionScope.personal,
      label: 'Şahsi',
      icon: Icons.person_outline,
      subtitle: 'Yalnız şahsi kayıtlar',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final label = scopeFilterLabel(value);
    return AppAnimatedMenu(
      menuWidth: menuWidth,
      // Sağ kenara hizalı: sol kenar ekranın sağından menü genişliği kadar
      // içeride; menü ekrana sığmazsa kendisi kenara çekilir.
      menuScreenLeft: MediaQuery.sizeOf(context).width,
      expectedHeight: _options.length * 56.0 + AppSpacing.medium,
      menuBuilder: (context, close) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in _options)
              AppPickMenuRow(
                selected: option.value == value,
                semanticsLabel: '${option.label}, ${option.subtitle}',
                onPressed: () {
                  close();
                  if (option.value != value) onChanged(option.value);
                },
                child: AppPickMenuContent<TransactionScope?>(
                  option: option,
                  selected: option.value == value,
                  subtitle: true,
                ),
              ),
          ],
        ),
      ),
      builder: (context, open, toggle) => Semantics(
        button: true,
        expanded: open,
        label: 'Kapsam',
        value: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: toggle,
          borderRadius: BorderRadius.circular(AppSizes.button),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.button),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.small),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: theme.textTheme.bodyMedium),
                  const SizedBox(width: AppSpacing.xSmall),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: AppMenuMotion.open,
                    child: Icon(
                      Icons.expand_more,
                      size: AppTextSizes.section,
                      color: surfaces.inkMuted,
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
