import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
  }) : assert(account == null || onDelete != null);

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
    _defaultScope = account?.defaultScope;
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
    AppConfirmSubject subject,
  ) async {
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
      lines: const [
        AppConfirmLine.note(
          'Kaydı olan hesap silinmez; pasife alınır ve listede pasifler '
          'arasında durur.',
        ),
        AppConfirmLine.kept('Geçmiş kayıtlar ve bakiye kalır'),
        AppConfirmLine.removed('Yeni kayıtlarda seçilmez'),
      ],
      confirmLabel: 'Pasife al',
    );
    if (!confirmed || !mounted) return;
    setState(() => _isActive = false);
    await _submit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageBar(
        title: Text(_editing ? 'Hesabı düzenle' : 'Hesap ekle'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppPageInsets.form,
            children: [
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
              const SizedBox(height: AppGaps.field),
              AppPickField<String>(
                label: 'Hesap türü',
                value: _type,
                onChanged: _editing
                    ? null
                    : (value) => setState(() => _type = value),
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
                enabled: !_editing,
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
              if (context.watch<ScopeController?>()?.isVisible ?? false) ...[
                const SizedBox(height: AppGaps.field),
                AppScopeDefaultField(
                  value: _defaultScope,
                  onChanged: (value) => setState(() => _defaultScope = value),
                ),
              ],
              if (_editing) ...[
                const SizedBox(height: AppSpacing.small),
                Text(
                  'Tür ve açılış bakiyesi geçmiş hesaplamaları korumak için değiştirilemez.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hesap aktif'),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.medium),
                AppFormError(message: _error!),
              ],
              const SizedBox(height: AppSpacing.large),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_submitting ? 'Kaydediliyor' : 'Kaydet'),
              ),
              if (_editing) ...[
                const SizedBox(height: AppSpacing.medium),
                OutlinedButton.icon(
                  onPressed: _submitting ? null : _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hesabı sil'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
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
