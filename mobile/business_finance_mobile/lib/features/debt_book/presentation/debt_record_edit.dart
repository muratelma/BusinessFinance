import 'package:flutter/material.dart';

import '../../../core/formatters/date_text.dart';
import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_adaptive_sheet.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_pay_parts.dart';
import '../../../core/widgets/app_form_sheet.dart';
import '../../../core/widgets/app_choice_parts.dart';
import '../../../core/widgets/app_form_error.dart';
import '../../../core/widgets/app_manage_rows.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../data/debt_book_models.dart';
import 'debt_book_parts.dart';

/// Kaydı düzenle (kalem; §6.32–§6.35, panolar 28–30): ad, kalanın ödeme
/// planı satır kartı
/// (Ödeme şekli, Taksit sayısı, İlk taksit ya da Vade) ve `Kayıt yönetimi`
/// kaydet düğmesinin üstünde. Faizli kaydın planı değişmez. Kaydet yalnız
/// değişeni yazar: plan aynıysa yeniden kurulmaz.
class DebtRecordEditPage extends StatefulWidget {
  const DebtRecordEditPage({
    required this.record,
    required this.today,
    required this.preview,
    required this.onSave,
    required this.onRename,
    required this.onCancelRecord,
    super.key,
  });

  final DebtRecordData record;
  final DateTime today;

  /// Taksit sayısı panelinin tutarları (sunucunun takvim önizlemesi).
  final Future<DebtSchedulePreview> Function(int count, String firstDueDate)
  preview;

  /// Plan; yazıldıysa `null`, reddedildiyse formda gösterilecek cümle.
  final Future<String?> Function({
    required String planKind,
    required String? firstDueDate,
    required int installmentCount,
  })
  onSave;

  /// Ad; yazıldıysa `null`, reddedildiyse formda gösterilecek cümle.
  final Future<String?> Function(String? description) onRename;
  final Future<void> Function() onCancelRecord;

  @override
  State<DebtRecordEditPage> createState() => _DebtRecordEditPageState();
}

class _DebtRecordEditPageState extends State<DebtRecordEditPage> {
  late bool _installments = widget.record.isInstallment;
  late int _count = widget.record.isInstallment
      ? widget.record.openInstallments.length.clamp(1, 120)
      : 1;
  late String _first =
      widget.record.openInstallments.firstOrNull?.dueDate ??
      _iso(
        DateTime(widget.today.year, widget.today.month + 1, widget.today.day),
      );
  late final _name = TextEditingController(
    text: widget.record.description ?? '',
  );
  late final bool _initialInstallments = _installments;
  late final int _initialCount = _count;
  late final String _initialFirst = _first;
  String? _perInstallment;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _planChanged =>
      widget.record.canChangePlan &&
      (_installments != _initialInstallments ||
          (_installments && _count != _initialCount) ||
          _first != _initialFirst);

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    if (!_installments) return;
    try {
      final preview = await widget.preview(_count, _first);
      if (mounted) {
        setState(() => _perInstallment = preview.items.firstOrNull?.amount);
      }
    } on Exception {
      if (mounted) setState(() => _perInstallment = null);
    }
  }

  Future<void> _chooseWay() async {
    final value = await AppAdaptiveSheet.show<bool>(
      context: context,
      builder: (_) => _WaySheet(
        remaining: widget.record.remaining,
        installments: _installments,
        side: widget.record.side,
      ),
    );
    if (value == null || !mounted) return;
    setState(() {
      _installments = value;
      if (value && _count < 2) _count = 2;
    });
    await _loadPreview();
  }

  Future<void> _chooseCount() async {
    final value = await AppAdaptiveSheet.show<int>(
      context: context,
      builder: (_) => _CountSheet(
        remaining: widget.record.remaining,
        selected: _count,
        side: widget.record.side,
        preview: (count) => widget.preview(count, _first),
      ),
    );
    if (value == null || !mounted) return;
    setState(() => _count = value);
    await _loadPreview();
  }

  Future<void> _chooseDay() async {
    final value = await AppAdaptiveSheet.show<String>(
      context: context,
      builder: (_) => _DaySheet(
        title: _installments ? 'İlk taksit' : 'Vade',
        question: _installments
            ? 'Kalan taksitler hangi gün başlasın?'
            : 'Kalan hangi gün ödenecek?',
        selected: _first,
        today: widget.today,
        monthly: _installments,
      ),
    );
    if (value == null || !mounted) return;
    setState(() => _first = value);
    await _loadPreview();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final nameChanged = name != (widget.record.description ?? '');
    if (nameChanged && name.isEmpty && widget.record.counterpartyId == null) {
      setState(() => _error = 'Kaydın adını yazın.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    String? error;
    if (nameChanged) {
      error = await widget.onRename(name.isEmpty ? null : name);
    }
    if (error == null && _planChanged) {
      error = await widget.onSave(
        planKind: _installments ? 'installments' : 'single',
        firstDueDate: _first,
        installmentCount: _installments ? _count : 1,
      );
    }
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

  Widget _row(
    BuildContext context,
    IconData icon,
    String label,
    String value, {
    String? sub,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return Semantics(
      button: onTap != null,
      label: [label, value, ?sub].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.compact,
          ),
          child: Row(
            children: [
              Icon(icon, size: AppSpacing.step20, color: surfaces.inkMuted),
              const SizedBox(width: AppSpacing.compact),
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: surfaces.inkMuted,
                      ),
                    ),
                ],
              ),
              if (onTap != null)
                Icon(Icons.chevron_right, color: surfaces.inkMuted),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final surfaces = AppSurfaces.of(context);
    final record = widget.record;
    final canPlan = record.canChangePlan;
    final divider = Divider(height: 1, indent: 52, color: surfaces.border);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Kaydı düzenle',
              onBack: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: ListView(
                padding: AppPageInsets.aboveBar(context, AppPageInsets.list),
                children: [
                  TextField(
                    controller: _name,
                    enabled: !_saving,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 500,
                    decoration: InputDecoration(
                      labelText: 'Ad',
                      counterText: '',
                      hintText: record.counterpartyName,
                    ),
                  ),
                  if (canPlan) ...[
                    const SizedBox(height: AppGaps.section),
                    AppSectionHeader.form(
                      title:
                          'Kalan ${debtWholeAmount(record.remaining)} · ödeme planı',
                    ),
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          _row(
                            context,
                            _installments
                                ? Icons.event_repeat
                                : Icons.event_outlined,
                            'Ödeme şekli',
                            _installments ? 'Taksitle' : 'Tek seferde',
                            onTap: _saving ? null : _chooseWay,
                          ),
                          divider,
                          // Önce gün, sonra sayı (kullanıcı, 27 Kasım 2026):
                          // sayı panelinin özeti son taksidi ilk günden
                          // hesaplar. Ritim hep aylıktır; gün satırı alt
                          // yazı taşımaz.
                          if (_installments) ...[
                            _row(
                              context,
                              Icons.event_outlined,
                              'İlk taksit',
                              DateText.dayMonthYear(_first),
                              onTap: _saving ? null : _chooseDay,
                            ),
                            divider,
                            _row(
                              context,
                              Icons.format_list_numbered,
                              'Taksit sayısı',
                              '$_count taksit',
                              sub: _perInstallment == null
                                  ? null
                                  : 'her biri ${MoneyText.format(_perInstallment!, 'TRY')}',
                              onTap: _saving ? null : _chooseCount,
                            ),
                          ] else
                            _row(
                              context,
                              Icons.event_outlined,
                              'Vade',
                              DateText.dayMonthYear(_first),
                              onTap: _saving ? null : _chooseDay,
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppGaps.section),
                  const AppSectionHeader.form(title: 'Kayıt yönetimi'),
                  AppRowsCard(
                    indent: AppManageRow.dividerIndent,
                    children: [
                      AppManageRow(
                        icon: Icons.delete_outline,
                        label: 'Kaydı iptal et',
                        destructive: true,
                        onTap: _saving ? null : widget.onCancelRecord,
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.medium),
                    AppFormError(message: _error!),
                  ],
                  ...[
                    const SizedBox(height: AppSpacing.large),
                    SizedBox(
                      height: AppSizes.button,
                      child: FilledButton(
                        onPressed: _saving ? null : _submit,
                        child: _saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Değişiklikleri kaydet'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Paneller Tekrarlayanlar'ın panelleriyle aynı parçalardan kurulur
// (`app_choice_parts.dart`, `AppChoiceTile`; pano 38, 27 Kasım 2026).

String _verb(DebtSide side) =>
    side == DebtSide.receivable ? 'alınacak' : 'ödenecek';

class _WaySheet extends StatefulWidget {
  const _WaySheet({
    required this.remaining,
    required this.installments,
    required this.side,
  });

  final String remaining;
  final bool installments;
  final DebtSide side;

  @override
  State<_WaySheet> createState() => _WaySheetState();
}

class _WaySheetState extends State<_WaySheet> {
  late bool _installments = widget.installments;

  @override
  Widget build(BuildContext context) {
    final question =
        'Kalan ${debtWholeAmount(widget.remaining)} nasıl '
        '${_verb(widget.side)}?';
    return AppFormSheet<bool>(
      title: 'Ödeme şekli',
      header: AppSheetTitle(title: 'Ödeme şekli', subtitle: question),
      fullWidthSubmit: true,
      submitLabel: 'Ödeme şeklini kaydet',
      onSubmit: () async => _installments,
      children: [
        AppRadioCard(
          title: 'Tek seferde',
          subtitle: 'Kalanın hepsi bir vadede',
          selected: !_installments,
          onTap: () => setState(() => _installments = false),
        ),
        const SizedBox(height: AppSpacing.small),
        AppRadioCard(
          title: 'Taksitle',
          subtitle: 'Kalan eşit taksitlere bölünür, her ay',
          selected: _installments,
          onTap: () => setState(() => _installments = true),
        ),
      ],
    );
  }
}

class _CountSheet extends StatefulWidget {
  const _CountSheet({
    required this.remaining,
    required this.selected,
    required this.side,
    required this.preview,
  });

  final String remaining;
  final int selected;
  final DebtSide side;
  final Future<DebtSchedulePreview> Function(int count) preview;

  @override
  State<_CountSheet> createState() => _CountSheetState();
}

class _CountSheetState extends State<_CountSheet> {
  static const _choices = [2, 3, 4, 5, 6];
  late int _count = widget.selected;
  late bool _typing = !_choices.contains(widget.selected);
  late final TextEditingController _other = TextEditingController(
    text: _typing ? '${widget.selected}' : '',
  );
  final Map<int, DebtSchedulePreview> _previews = {};

  @override
  void initState() {
    super.initState();
    for (final count in {..._choices, widget.selected}) {
      _load(count);
    }
  }

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  Future<void> _load(int count) async {
    if (_previews.containsKey(count)) return;
    try {
      final preview = await widget.preview(count);
      if (mounted) setState(() => _previews[count] = preview);
    } on Exception {
      // Tutar yazılmaz; sayı yine seçilebilir.
    }
  }

  String _each(int count) {
    final amount = _previews[count]?.items.firstOrNull?.amount;
    return amount == null ? '…' : debtWholeAmount(amount);
  }

  Widget _row(List<Widget> tiles) => Row(
    children: [
      for (final (index, tile) in tiles.indexed) ...[
        if (index > 0) const SizedBox(width: AppSpacing.small),
        tile,
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final preview = _previews[_count];
    final last = preview?.items.lastOrNull?.dueDate;
    final lastDay = last == null ? null : DateTime.tryParse(last);
    final summary = [
      '$_count × ${_each(_count)}',
      if (lastDay != null)
        'son taksit ${DateText.monthYear(lastDay.year, lastDay.month)}',
    ].join(' · ');
    Widget tile(int count) => AppChoiceTile(
      top: _each(count),
      bottom: '$count taksit',
      selected: !_typing && _count == count,
      onTap: () => setState(() {
        _typing = false;
        _count = count;
      }),
    );
    final question =
        'Kalan ${debtWholeAmount(widget.remaining)} kaç taksitte '
        '${_verb(widget.side)}?';
    return AppFormSheet<int>(
      title: 'Taksit sayısı',
      header: AppSheetTitle(title: 'Taksit sayısı', subtitle: question),
      fullWidthSubmit: true,
      submitLabel: 'Taksit sayısını kaydet',
      onSubmit: _count > 0 ? () async => _count : null,
      children: [
        AppChoiceSummary(icon: Icons.format_list_numbered, text: summary),
        const AppChoiceLabel('Taksit sayısı'),
        _row([tile(2), tile(3), tile(4)]),
        const SizedBox(height: AppSpacing.small),
        _row([
          tile(5),
          tile(6),
          // Tekrarlayanlar'daki `Başka gün` gibi: kalem simgesi; elle
          // yazılınca kutu yazılanı gösterir.
          AppChoiceTile(
            top: _typing ? 'Elle yazıldı' : null,
            icon: _typing ? null : Icons.edit_outlined,
            bottom: _typing ? '$_count taksit' : 'Başka sayı',
            selected: _typing,
            onTap: () => setState(() => _typing = true),
          ),
        ]),
        if (_typing) ...[
          const SizedBox(height: AppSpacing.small),
          TextField(
            controller: _other,
            autofocus: _other.text.isEmpty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Taksit sayısı'),
            onChanged: (value) {
              final count = int.tryParse(value.trim());
              if (count == null || count < 1 || count > 120) return;
              setState(() => _count = count);
              _load(count);
            },
          ),
        ],
      ],
    );
  }
}

class _DaySheet extends StatefulWidget {
  const _DaySheet({
    required this.title,
    required this.question,
    required this.selected,
    required this.today,
    required this.monthly,
  });

  final String title;
  final String question;
  final String selected;
  final DateTime today;

  /// Taksitte ayın günü seçilir; tek vadede yalnız gün kutuları.
  final bool monthly;

  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late final DateTime _today = DateTime(
    widget.today.year,
    widget.today.month,
    widget.today.day,
  );
  late DateTime _value = _initial();

  static String _iso(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// Bugünden önce bir gün seçilemez: kaydın şu anki ilk günü geçmişteyse
  /// (gecikmiş taksit) aynı ayın gününün sıradaki tarihi önerilir.
  DateTime _initial() {
    final current = DateTime.tryParse(widget.selected);
    if (current == null) return _candidates(_today.day).first;
    if (!current.isBefore(_today)) return current;
    return _candidates(current.day).first;
  }

  /// [day] gününün bugünden başlayan üç tarihi (ay kısaysa ayın son günü).
  List<DateTime> _candidates(int day) {
    final result = <DateTime>[];
    for (var month = 0; result.length < 3; month++) {
      final first = DateTime(_today.year, _today.month + month);
      final last = DateTime(first.year, first.month + 1, 0).day;
      final date = DateTime(first.year, first.month, day > last ? last : day);
      if (!date.isBefore(_today)) result.add(date);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final options = _candidates(_value.day);
    final iso = _iso(_value);
    return AppFormSheet<String>(
      title: widget.title,
      header: AppSheetTitle(title: widget.title, subtitle: widget.question),
      fullWidthSubmit: true,
      submitLabel: widget.monthly ? 'İlk taksidi kaydet' : 'Vadeyi kaydet',
      onSubmit: () async => iso,
      children: [
        AppChoiceSummary(
          icon: widget.monthly ? Icons.event_repeat : Icons.event_outlined,
          text: widget.monthly
              ? 'Her ayın ${_value.day}’i · ilk taksit ${DateText.dayMonth(iso)}'
              : DateText.dayMonthYear(iso),
        ),
        const AppChoiceLabel('Ayın günü'),
        AppMonthDayGrid(
          selected: _value.day,
          onSelected: (day) => setState(() => _value = _candidates(day).first),
        ),
        AppChoiceLabel(widget.monthly ? 'İlk taksit' : 'Vade'),
        Row(
          children: [
            for (final (index, option) in options.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpacing.small),
              AppChoiceTile(
                top: DateText.weekdays[option.weekday - 1],
                bottom: DateText.dayShortMonth(_iso(option)),
                selected: _iso(option) == iso,
                onTap: () => setState(() => _value = option),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
