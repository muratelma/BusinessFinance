import 'package:flutter/material.dart';

import '../theme/app_finance_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_surfaces.dart';
import '../theme/app_typography.dart';
import 'app_adaptive_sheet.dart';

/// Geri alınması zor bir eylemden önceki açık onay: alttan açılan panel
/// (kullanıcı kararı, 27 Kasım 2026; panolar
/// `tasarim-onizleme/tekrarlayanlar-test-2026-11-25/53`, `54`).
///
/// Panel dört kademedir:
/// 1. **Kayıt** ([AppConfirmSubject]): kararın konusu, ödeme panelindeki
///    başlıkla aynı (logo ya da simge, ad, altında soluk ayrıntı). Kaydı
///    olmayan kararda çizilmez.
/// 2. **Soru**: neyin olacağını soran tek cümle (`Abonelik silinsin mi?`).
/// 3. **Sonuç satırları** ([AppConfirmLine]): açıklama paragraf değildir;
///    ne kalkar (kırmızı), ne kalır (yeşil), ne geri döner (gri) ve kural ya
///    da bilgi (gri not) ayrı satırlardadır. Önceki ortalanmış paragrafta en
///    önemli bilgi cümlenin içinde kayboluyordu.
/// 4. **Eylem**: tam genişlik düğme, adı ne olacağını söyler
///    (`Aboneliği sil`, "Evet" değil); altında `Vazgeç`. Yıkıcı karar kırmızı,
///    ilerleten karar koyudur.
///
/// Panel başparmağın altında açılır; geniş ekranda aynı içerik kutudur
/// ([AppAdaptiveSheet]). Onay reddedilirse hiçbir istek gitmez; paneli
/// aşağı çekmek ya da dışına dokunmak vazgeçmektir.
abstract final class AppConfirmDialog {
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String confirmLabel,
    AppConfirmSubject? subject,
    List<AppConfirmLine> lines = const [],
    String cancelLabel = 'Vazgeç',
    bool destructive = false,
  }) async {
    final confirmed = await AppAdaptiveSheet.show<bool>(
      context: context,
      builder: (context) => _ConfirmPanel(
        title: title,
        subject: subject,
        lines: lines,
        actions: [
          _Action(
            label: confirmLabel,
            destructive: destructive,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
        cancelLabel: cancelLabel,
      ),
    );
    return confirmed ?? false;
  }

  /// İki (ya da daha çok) yolu olan soru: her seçenek ne olacağını kendi
  /// satırında söyler (`İkisini de iptal et` · `Kayıt yanlış girildiyse.`).
  /// Vazgeçmek `null` döner.
  static Future<T?> choose<T>({
    required BuildContext context,
    required String title,
    required List<AppConfirmChoice<T>> choices,
    AppConfirmSubject? subject,
    List<AppConfirmLine> lines = const [],
    String cancelLabel = 'Vazgeç',
  }) => AppAdaptiveSheet.show<T>(
    context: context,
    builder: (context) => _ConfirmPanel(
      title: title,
      subject: subject,
      lines: lines,
      choices: [
        for (final choice in choices)
          _ChoiceRow(
            choice: choice,
            onPressed: () => Navigator.of(context).pop(choice.value),
          ),
      ],
      cancelLabel: cancelLabel,
    ),
  );
}

/// Kararın konusu olan kayıt. [detail] tek satırlık soluk ayrıntıdır
/// (`Gider · ₺485,00 · 24 Kasım · Kasa`); tutar adla aynı satıra yazılmaz,
/// uzun ad satırı kırmasın.
class AppConfirmSubject {
  const AppConfirmSubject({required this.title, this.detail, this.mark});

  final String title;
  final String? detail;

  /// Logo, kategori simgesi ya da kişinin baş harfleri (40 dp).
  final Widget? mark;
}

enum AppConfirmLineKind { removed, kept, restored, note, warning }

/// Bir sonuç satırı.
class AppConfirmLine {
  const AppConfirmLine.removed(this.text) : kind = AppConfirmLineKind.removed;

  const AppConfirmLine.kept(this.text) : kind = AppConfirmLineKind.kept;

  /// Geri dönen ya da yeniden açılan (`Tahsilatlar yeniden yolda görünür`).
  const AppConfirmLine.restored(this.text) : kind = AppConfirmLineKind.restored;

  /// Sonuç değil, kural ya da bilgi.
  const AppConfirmLine.note(this.text) : kind = AppConfirmLineKind.note;

  /// Kararı veren kişinin önce görmesi gereken durum: sarı simge, kalın
  /// yazı (`15 Ekim vadesi hâlâ ödenmedi`).
  const AppConfirmLine.warning(this.text) : kind = AppConfirmLineKind.warning;

  final AppConfirmLineKind kind;
  final String text;
}

/// [AppConfirmDialog.choose] seçeneği.
class AppConfirmChoice<T> {
  const AppConfirmChoice({
    required this.value,
    required this.label,
    required this.icon,
    this.detail,
    this.destructive = true,
  });

  final T value;
  final String label;

  /// Seçeneğin ne zaman doğru olduğu ya da sonucu.
  final String? detail;
  final IconData icon;
  final bool destructive;
}

class _ConfirmPanel extends StatelessWidget {
  const _ConfirmPanel({
    required this.title,
    required this.subject,
    required this.lines,
    required this.cancelLabel,
    this.actions = const [],
    this.choices = const [],
  });

  final String title;
  final AppConfirmSubject? subject;
  final List<AppConfirmLine> lines;
  final List<Widget> actions;
  final List<Widget> choices;
  final String cancelLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final record = subject;
    // Alt boşluk ortak kuraldır: sistem çubuğunun payı eklenmez (25 Kasım
    // 2026); panel yazı düğmesiyle bittiği için `textActionBottom`.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSheetInsets.edge,
        AppSheetInsets.top(context),
        AppSheetInsets.edge,
        AppSheetInsets.textActionBottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (record != null) ...[
            _SubjectHeader(record),
            // Ad sorudan küçük olduğu için ayrımı boyut yapar; 24 dp
            // gerekmez (pano 55, kullanıcı kararı 27 Kasım 2026).
            const SizedBox(height: AppSpacing.medium),
          ],
          Semantics(
            header: true,
            namesRoute: true,
            child: Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (lines.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.small),
            for (final line in lines) _LineRow(line),
          ],
          ...choices,
          SizedBox(
            height: choices.isEmpty ? AppSpacing.large : AppSpacing.small,
          ),
          ...actions,
          const SizedBox(height: AppSpacing.xSmall),
          SizedBox(
            height: AppSizes.button,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(cancelLabel),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kararın konusu: logo ya da simge, ad ve soluk ayrıntı. Ad 18 sp ve yarı
/// kalındır; soru (22 sp, kalın) ile yarışmaz (pano 55, 1. seçenek).
class _SubjectHeader extends StatelessWidget {
  const _SubjectHeader(this.subject);

  final AppConfirmSubject subject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final mark = subject.mark;
    return Row(
      children: [
        if (mark != null) ...[mark, const SizedBox(width: AppSpacing.compact)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subject.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: AppTextSizes.section,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              if (subject.detail case final detail?) ...[
                const SizedBox(height: AppSpacing.xxSmall),
                Text(
                  detail,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: surfaces.inkMuted,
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

class _LineRow extends StatelessWidget {
  const _LineRow(this.line);

  final AppConfirmLine line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final colors = AppFinanceColors.of(context);
    final (icon, color) = switch (line.kind) {
      AppConfirmLineKind.removed => (
        Icons.remove_circle_outline,
        colors.expense,
      ),
      AppConfirmLineKind.kept => (Icons.check_circle_outline, colors.income),
      AppConfirmLineKind.restored => (Icons.replay, surfaces.inkMuted),
      AppConfirmLineKind.note => (Icons.info_outline, surfaces.inkMuted),
      AppConfirmLineKind.warning => (
        Icons.error_outline,
        colors.onTrialContainer,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xSmall),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Simge yalnız tekrar eder: anlamı cümle taşır.
          ExcludeSemantics(
            child: Icon(icon, size: AppSpacing.step20, color: color),
          ),
          const SizedBox(width: AppSpacing.compact),
          Expanded(
            child: Text(
              line.text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: line.kind == AppConfirmLineKind.note
                    ? surfaces.inkMuted
                    : surfaces.ink,
                fontWeight: line.kind == AppConfirmLineKind.warning
                    ? FontWeight.w600
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.destructive,
    required this.onPressed,
  });

  final String label;
  final bool destructive;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: AppSizes.button,
      child: FilledButton(
        style: destructive
            ? FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              )
            : null,
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}

/// Seçenek satırı: seçim menüsünün dili; simge, ad ve altında ne zaman
/// doğru olduğu.
class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({required this.choice, required this.onPressed});

  final AppConfirmChoice<T> choice;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    final tone = choice.destructive
        ? theme.colorScheme.error
        : theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.small),
      child: Material(
        color: surfaces.card,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: surfaces.border),
          borderRadius: BorderRadius.circular(AppRadius.field),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.compact),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(choice.icon, color: tone),
                const SizedBox(width: AppSpacing.compact),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        choice.label,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tone,
                        ),
                      ),
                      if (choice.detail case final detail?) ...[
                        const SizedBox(height: AppSpacing.xxSmall),
                        Text(
                          detail,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: surfaces.inkMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: surfaces.inkMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
