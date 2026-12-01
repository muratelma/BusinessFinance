import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatters/money_text.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_surfaces.dart';
import '../../../core/widgets/app_inline_notice.dart';
import '../../../core/widgets/app_manage_rows.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/models/transaction_scope.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/presentation/financial_data_changes.dart';
import '../../../core/presentation/scope_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_finance_icons.dart';
import '../../../core/widgets/app_icon_capsule.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_account_field.dart';
import '../../../core/widgets/app_pick_field.dart';
import '../../../core/widgets/app_form_error.dart';
import '../../../core/widgets/app_page_bar.dart';
import '../../../core/widgets/app_scope_selector.dart';
import '../data/account_models.dart';
import '../data/account_repository.dart';

typedef SaveAccount =
    Future<bool> Function({
      Account? account,
      required String name,
      required String type,
      required String openingBalance,
      required bool isActive,
      TransactionScope? defaultScope,
    });

typedef DeleteAccount = Future<String?> Function(Account account);

class AccountFormPage extends StatefulWidget {
  const AccountFormPage({
    required this.onSave,
    super.key,
    this.account,
    this.onDelete,
    this.isInUse,
    this.readError,
    this.initialType,
    this.savedResult,
    this.onSetCashRegister,
  }) : assert(account == null || onDelete != null);

  /// `Kasa olarak kullan` (KY2'nin sonradan değiştirme yolu): hesabı kasa
  /// yapar ya da işaretini kaldırır; hata cümlesi ya da `null` döner.
  /// Verilmezse satır çizilmez.
  final Future<String?> Function(Account account, bool isCashRegister)?
  onSetCashRegister;

  final Account? account;
  final SaveAccount onSave;
  final DeleteAccount? onDelete;

  /// Silme onayından önce sorulur: kullanılmış hesap silinmez, panel
  /// doğrudan pasife almayı sunar (kullanıcı kararı, 27 Kasım 2026).
  final Future<bool?> Function(Account account)? isInUse;

  /// [onSave] `false` döndüğünde gösterilecek cümle. Kaydeden katman sunucunun
  /// reddini kendi içinde tutuyor; form onu okuyamazsa `Kaydet` hiçbir şey
  /// yapmamış gibi görünür.
  final String? Function()? readError;

  /// Yeni hesabın ön değeri (`cash` / `bank`); bankaya geçecek parayı soran
  /// formdan gelindiyse `bank`.
  final String? initialType;

  /// Kaydedince sayfanın döndürdüğü değer; boşsa `true`.
  final Object? Function()? savedResult;

  @override
  State<AccountFormPage> createState() => _AccountFormPageState();
}

class _AccountFormPageState extends State<AccountFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _balanceController;
  late String _type;
  late bool _isActive;
  late bool _isCashRegister;
  TransactionScope? _defaultScope;
  bool _submitting = false;
  String? _error;

  bool get _editing => widget.account != null;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _nameController = TextEditingController(text: account?.name ?? '');
    _balanceController = TextEditingController(
      text: account?.openingBalance ?? '0',
    );
    _type = account?.type ?? widget.initialType ?? 'cash';
    _isActive = account?.isActive ?? true;
    _isCashRegister = account?.isCashRegister ?? false;
    _defaultScope = account?.defaultScope;
  }

  /// Kasa yalnız etkin, şahsi olmayan nakit hesap olabilir (D1); kasa
  /// olan hesapta satır her zaman durur ki işaret kaldırılabilsin.
  bool _showsCashRegister(Account account) =>
      widget.onSetCashRegister != null &&
      account.type == 'cash' &&
      (_isCashRegister ||
          (account.isActive &&
              account.defaultScope != TransactionScope.personal));

  Future<void> _setCashRegister(Account account, bool value) async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final error = await widget.onSetCashRegister!(account, value);
      if (!mounted) return;
      setState(() {
        if (error == null) {
          _isCashRegister = value;
        } else {
          _error = error;
        }
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final saved = await widget.onSave(
        account: widget.account,
        name: _nameController.text,
        type: _type,
        openingBalance: _balanceController.text.replaceAll(',', '.'),
        isActive: _isActive,
        // Kapsamı görmeyen kullanıcıda alan hiç çizilmiyor ama değer yine de
        // gidiyor: sunucudaki `PUT` yetkili ve göndermemek "kaldır" demek.
        defaultScope: _defaultScope,
      );
      if (!mounted) return;
      if (saved) {
        Navigator.of(context).pop(widget.savedResult?.call() ?? true);
      } else {
        setState(
          () => _error =
              widget.readError?.call() ??
              'Hesap kaydedilemedi. Tekrar deneyin.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _delete() async {
    if (_submitting) return;
    final account = widget.account;
    if (account == null) return;

    final subject = AppConfirmSubject(
      title: account.name,
      detail: account.type == 'bank' ? 'Banka' : 'Nakit',
      mark: AppIconCapsule(icon: AppFinanceIcons.forAccountType(account.type)),
    );
    final inUse = await widget.isInUse?.call(account);
    if (!mounted) return;
    if (inUse ?? false) {
      await _offerDeactivate(account, subject);
      return;
    }
    final confirmed = await AppConfirmDialog.show(
      context: context,
      destructive: true,
      subject: AppConfirmSubject(
        title: account.name,
        detail: account.type == 'bank' ? 'Banka' : 'Nakit',
        mark: AppIconCapsule(
          icon: AppFinanceIcons.forAccountType(account.type),
        ),
      ),
      title: 'Hesap kalıcı olarak silinsin mi?',
      lines: const [
        AppConfirmLine.removed('Hesap silinir; bu işlem geri alınamaz'),
        AppConfirmLine.note(
          'Yalnız hiç kullanılmamış hesap silinebilir. Kullanılmış hesabı '
          'pasife alabilirsiniz.',
        ),
      ],
      confirmLabel: 'Kalıcı olarak sil',
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final error = await widget.onDelete!(account);
      if (!mounted) return;
      if (error == null) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _error = error);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Kullanılmış hesap silinmez: panel nedenini söyler ve pasife almayı
  /// sunar. Hesap zaten pasifse söylenecek bir eylem yoktur.
  Future<void> _offerDeactivate(
    Account account,
    AppConfirmSubject subject, {
    bool cannotDelete = true,
  }) async {
    if (!account.isActive) {
      setState(
        () => _error =
            'Kaydı olan hesap silinemez. Hesap zaten pasif; listede '
            'pasifler arasında durur.',
      );
      return;
    }
    final confirmed = await AppConfirmDialog.show(
      context: context,
      subject: subject,
      title: 'Hesap pasife alınsın mı?',
      lines: [
        if (cannotDelete)
          const AppConfirmLine.note(
            'Kaydı olan hesap silinmez; pasife alınır ve listede pasifler '
            'arasında durur.',
          ),
        const AppConfirmLine.kept('Geçmiş kayıtlar ve bakiye kalır'),
        const AppConfirmLine.removed('Yeni kayıtlarda seçilmez'),
      ],
      confirmLabel: 'Pasife al',
    );
    if (!confirmed || !mounted) return;
    setState(() => _isActive = false);
    await _submit();
  }

  AppConfirmSubject _subjectOf(Account account) => AppConfirmSubject(
    title: account.name,
    detail: account.type == 'bank' ? 'Banka' : 'Nakit',
    mark: AppIconCapsule(icon: AppFinanceIcons.forAccountType(account.type)),
  );

  /// Yönetim satırı: pasife alma onay paneliyle hemen uygulanır; geri almak
  /// sorusuzdur. Anahtar yoktur (pano 56, 27 Kasım 2026).
  Future<void> _toggleActive(Account account) async {
    if (_isActive) {
      await _offerDeactivate(account, _subjectOf(account), cannotDelete: false);
      return;
    }
    setState(() => _isActive = true);
    await _submit();
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final scopeVisible = context.watch<ScopeController?>()?.isVisible ?? false;
    return Scaffold(
      appBar: AppPageBar(
        title: Text(_editing ? 'Hesabı düzenle' : 'Hesap ekle'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: AppPageInsets.form,
          children: [
            if (account != null && !account.isActive) ...[
              const AppInlineNotice(
                icon: Icons.pause_circle_outline,
                message:
                    'Hesap pasif: yeni kayıtlarda seçilmez, geçmişi ve '
                    'bakiyesi durur.',
                margin: EdgeInsets.only(bottom: AppGaps.field),
              ),
            ],
            TextFormField(
              controller: _nameController,
              hintLocales: const [Locale('tr', 'TR')],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Hesap adı',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Hesap adını girin.'
                  : null,
            ),
            // Tür ve açılış bakiyesi yalnız açılışta seçilir; düzenlemede
            // kilitli satırlardır (geçmiş bakiyeler onlardan hesaplanır).
            if (!_editing) ...[
              const SizedBox(height: AppGaps.field),
              AppPickField<String>(
                label: 'Hesap türü',
                value: _type,
                onChanged: (value) => setState(() => _type = value),
                options: [
                  AppPickOption(
                    value: 'cash',
                    label: 'Nakit',
                    icon: Icons.payments_outlined,
                    iconColor: accountKindColor(context, AppAccountKind.cash),
                  ),
                  AppPickOption(
                    value: 'bank',
                    label: 'Banka',
                    icon: Icons.account_balance_outlined,
                    iconColor: accountKindColor(context, AppAccountKind.bank),
                  ),
                ],
              ),
              const SizedBox(height: AppGaps.field),
              TextFormField(
                controller: _balanceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Açılış bakiyesi',
                  suffixText: 'TRY',
                  border: OutlineInputBorder(),
                ),
                validator: _validateMoney,
              ),
            ],
            if (scopeVisible) ...[
              const SizedBox(height: AppGaps.field),
              AppScopeDefaultField(
                value: _defaultScope,
                onChanged: (value) => setState(() => _defaultScope = value),
              ),
            ],
            if (account != null) ...[
              const SizedBox(height: AppGaps.section),
              const AppSectionHeader.form(title: 'Değiştirilemez'),
              AppRowsCard(
                indent: AppManageRow.dividerIndent,
                children: [
                  _LockedRow(
                    icon: AppFinanceIcons.forAccountType(account.type),
                    label: 'Hesap türü',
                    value: account.type == 'bank' ? 'Banka' : 'Nakit',
                  ),
                  _LockedRow(
                    icon: Icons.flag_outlined,
                    label: 'Açılış bakiyesi',
                    value: MoneyText.format(
                      account.openingBalance,
                      account.currency,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppGaps.section),
              const AppSectionHeader.form(title: 'Hesap yönetimi'),
              AppRowsCard(
                indent: AppManageRow.dividerIndent,
                children: [
                  if (_showsCashRegister(account))
                    _CashRegisterRow(
                      value: _isCashRegister,
                      onChanged: _submitting
                          ? null
                          : (value) => _setCashRegister(account, value),
                    ),
                  AppManageRow(
                    icon: _isActive
                        ? Icons.pause_circle_outline
                        : Icons.play_circle_outline,
                    label: _isActive
                        ? 'Hesabı pasife al'
                        : 'Hesabı etkinleştir',
                    onTap: _submitting ? null : () => _toggleActive(account),
                  ),
                  AppManageRow(
                    icon: Icons.delete_outline,
                    label: 'Hesabı sil',
                    destructive: true,
                    onTap: _submitting ? null : _delete,
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.medium),
              AppFormError(message: _error!),
            ],
            // Kaydet satırların altında, "Planı düzenle" formundaki gibi
            // (kullanıcı, 27 Kasım 2026); sayfanın dibine sabitlenmez.
            const SizedBox(height: AppSpacing.large),
            SizedBox(
              height: AppSizes.button,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _editing ? 'Değişiklikleri kaydet' : 'Hesabı kaydet',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateMoney(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d+(?:[.,]\d{1,4})?$').hasMatch(text)) {
      return 'En fazla dört ondalık basamaklı bir tutar girin.';
    }
    return null;
  }
}

/// Bir formun `Hesap ekle`i: ekleme formu doğrudan açılır, kaydedince açıldığı
/// forma yeni hesapla dönülür ve form onu seçer.
class AccountCreatePage extends StatefulWidget {
  const AccountCreatePage({
    required this.repository,
    super.key,
    this.changes,
    this.initialType,
  });

  final AccountRepository repository;
  final FinancialDataChanges? changes;
  final String? initialType;

  @override
  State<AccountCreatePage> createState() => _AccountCreatePageState();
}

class _AccountCreatePageState extends State<AccountCreatePage> {
  Account? _created;
  String? _error;

  Future<bool> _save({
    Account? account,
    required String name,
    required String type,
    required String openingBalance,
    required bool isActive,
    TransactionScope? defaultScope,
  }) async {
    try {
      final created = await widget.repository.create(
        name: name,
        type: type,
        openingBalance: openingBalance,
        defaultScope: defaultScope,
      );
      _created = created;
      widget.changes?.accountsChanged();
      return true;
    } on FormatException {
      _error = 'Hesap verisi beklenen biçimde alınamadı.';
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => AccountFormPage(
    onSave: _save,
    readError: () => _error,
    initialType: widget.initialType,
    savedResult: () => _created,
  );
}

/// Değiştirilemeyen bilgi: simge, ad, değer ve kilit. Yönetim satırıyla aynı
/// ölçüdedir ama dokunulmaz.
/// `Kasa olarak kullan`: gün sonu, kasa sayımı ve nakit işleri bu hesapta
/// tutulur; başka bir hesap kasaysa onun işareti kalkar.
class _CashRegisterRow extends StatelessWidget {
  const _CashRegisterRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.medium,
            vertical: AppSpacing.compact,
          ),
          child: Row(
            children: [
              Icon(Icons.point_of_sale_outlined, color: surfaces.ink),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kasa olarak kullan',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppGaps.rowText),
                    Text(
                      'Gün sonu, kasa sayımı ve nakit işleri bu hesapta '
                      'tutulur.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: surfaces.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              Switch(
                key: const ValueKey('account-cash-register'),
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LockedRow extends StatelessWidget {
  const _LockedRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surfaces = AppSurfaces.of(context);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.button + 4),
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.medium,
            right: AppSpacing.compact,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: surfaces.inkMuted),
              const SizedBox(width: AppSpacing.medium),
              Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              Text(
                value,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              Semantics(
                label: 'değiştirilemez',
                child: Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: surfaces.inkFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
