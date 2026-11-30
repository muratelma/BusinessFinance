import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../features/activities/data/activity_repository.dart';

import '../features/debt_book/data/debt_book_repository.dart';
import '../core/input/tap_outside_dismisses_keyboard.dart';
import '../core/localization/app_locale.dart';
import '../core/presentation/cancelled_visibility.dart';
import '../core/presentation/financial_data_changes.dart';
import '../core/presentation/scope_controller.dart';
import '../core/routing/app_router.dart';
import '../core/theme/app_theme.dart';
import '../features/account/presentation/account_status_controller.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/profile/data/profile_repository.dart';
import '../features/reminders/presentation/reminder_controller.dart';
import 'app_dependencies.dart';
import 'launch_curtain.dart';
import '../features/finance_pages/data/finance_page_repository.dart';
import '../core/widgets/app_system_buttons_inset.dart';

class BusinessFinanceApp extends StatelessWidget {
  BusinessFinanceApp({
    super.key,
    AppDependencies? dependencies,
    GoRouter? router,
    AuthController? authController,
    this.showLaunchCurtain = false,
  }) : _dependencies = dependencies,
       _authController = authController ?? dependencies?.authController,
       router =
           router ??
           createAppRouter(
             authController: authController ?? dependencies?.authController,
             dashboardViewModelFactory: dependencies == null
                 ? null
                 : () =>
                       dependencies.homePrefetch.take() ??
                       dependencies.createDashboardViewModel(),
             authRepository: dependencies?.authRepository,
             userAccountRepository: dependencies?.userAccountRepository,
             accountRepository: dependencies?.accountRepository,
             budgetRepository: dependencies?.budgetRepository,
             categoryRepository: dependencies?.categoryRepository,
             transactionRepository: dependencies?.transactionRepository,
             activityRepository: dependencies?.activityRepository,
             financePageRepository: dependencies == null
                 ? null
                 : FinancePageRepository(dependencies.apiClient),
             financialDataChanges: dependencies?.financialDataChanges,
             scopeController: dependencies?.scopeController,
             financeRepository: dependencies?.financeRepository,
             planningRepository: dependencies?.planningRepository,
             dataToolsRepository: dependencies?.dataToolsRepository,
             debtBookRepository: dependencies == null
                 ? null
                 : DebtBookRepository(dependencies.apiClient),
             goalRepository: dependencies?.goalRepository,
             cashRepository: dependencies?.cashRepository,
             posRepository: dependencies?.posRepository,
             dayCloseRepository: dependencies?.dayCloseRepository,
             taxRepository: dependencies?.taxRepository,
             receiptRepository: dependencies?.receiptRepository,
             receiptImageSource: dependencies?.receiptImageSource,
             receiptImageNormalizer: dependencies?.receiptImageNormalizer,
             receiptPreferences: dependencies?.receiptPreferences,
             reminderController: dependencies?.reminderController,
           );

  final GoRouter router;
  final AppDependencies? _dependencies;

  /// Telefonun açılış ekranını devralan perde (`LaunchCurtain`). Yalnız
  /// gerçek uygulama açar; testler ekranları perdesiz kurar.
  final bool showLaunchCurtain;
  final AuthController? _authController;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp.router(
      title: 'Nomiva',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      locale: AppLocale.turkish,
      supportedLocales: AppLocale.supported,
      localizationsDelegates: AppLocale.delegates,
      routerConfig: router,
      builder: (context, child) {
        final page = AppSystemButtonsInset(
          child: TapOutsideDismissesKeyboard(
            child: child ?? const SizedBox.shrink(),
          ),
        );
        final auth = _authController;
        if (!showLaunchCurtain || auth == null) return page;
        return LaunchCurtain(authController: auth, child: page);
      },
    );

    final authController = _authController;
    if (authController == null) {
      return app;
    }

    final dependencies = _dependencies;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authController),
        if (dependencies != null) ...[
          Provider.value(value: dependencies.apiClient),
          ChangeNotifierProvider.value(value: dependencies.scopeController),
          ChangeNotifierProvider.value(value: dependencies.cancelledVisibility),
          ChangeNotifierProvider.value(value: dependencies.accountDirectory),
          ChangeNotifierProvider.value(value: dependencies.recentCategories),
          ChangeNotifierProvider.value(
            value: dependencies.accountStatusController,
          ),
          Provider<ProfileRepositoryContract>.value(
            value: dependencies.profileRepository,
          ),
          // Ayrıntı panelini başka sayfalardan açmak için (tekrarlayan planın
          // geçmiş ödemesi, 25 Kasım 2026).
          Provider<ActivityRepositoryContract>.value(
            value: dependencies.activityRepository,
          ),
        ],
      ],
      child: dependencies == null
          ? app
          : _ScopeSessionBinder(
              authController: authController,
              scopeController: dependencies.scopeController,
              accountStatusController: dependencies.accountStatusController,
              reminderController: dependencies.reminderController,
              cancelledVisibility: dependencies.cancelledVisibility,
              financialDataChanges: dependencies.financialDataChanges,
              child: app,
            ),
    );
  }
}

/// Kapsam anahtarını oturuma bağlar.
///
/// Kompozisyon kökündedir çünkü hem kimlik hem kapsam denetimini tanıması
/// gereken tek yer burasıdır; `ScopeController` auth özelliğini, `AuthController`
/// da kapsamı tanımaz.
///
/// Oturum kapanınca seçim **unutulur**: aynı cihazdan giren ikinci kullanıcı
/// birincisinin anahtar konumunu ve işletme cevabını devralmamalı.
class _ScopeSessionBinder extends StatefulWidget {
  const _ScopeSessionBinder({
    required this.authController,
    required this.scopeController,
    required this.accountStatusController,
    required this.reminderController,
    required this.cancelledVisibility,
    required this.financialDataChanges,
    required this.child,
  });

  final AuthController authController;
  final ScopeController scopeController;
  final AccountStatusController accountStatusController;

  /// Hatırlatma listesi burada tazelenir: ayar ekranı kapalıyken de ödenmiş
  /// bir kalemin bildirimi düşmeli.
  final ReminderController reminderController;

  /// `İptal edilenleri göster` de kullanıcınındır; oturumla yüklenir ve
  /// unutulur.
  final CancelledVisibility cancelledVisibility;
  final FinancialDataChanges financialDataChanges;
  final Widget child;

  @override
  State<_ScopeSessionBinder> createState() => _ScopeSessionBinderState();
}

class _ScopeSessionBinderState extends State<_ScopeSessionBinder> {
  int _plannedRevision = 0;

  @override
  void initState() {
    super.initState();
    _plannedRevision = widget.financialDataChanges.planningRevision;
    widget.authController.addListener(_handleAuthChanged);
    widget.financialDataChanges.addListener(_handleDataChanged);
    _handleAuthChanged();
  }

  void _handleAuthChanged() {
    switch (widget.authController.status) {
      case AuthStatus.authenticated:
        widget.scopeController.ensureLoaded();
        widget.accountStatusController.ensureLoaded();
        widget.reminderController.ensureLoaded();
        widget.cancelledVisibility.ensureLoaded();
      case AuthStatus.unauthenticated:
        widget.scopeController.forget();
        widget.accountStatusController.forget();
        widget.reminderController.forget();
        widget.cancelledVisibility.forget();
      case AuthStatus.restoring:
        break;
    }
  }

  /// Yalnız **planlanan** görünüm değiştiğinde yeniden kurulur.
  ///
  /// Her mutation'a bağlansaydı, hatırlatmayı hiç ilgilendirmeyen bir gün sonu
  /// sayımı bile telefonun bütün bildirimlerini silip yeniden yazdırırdı.
  void _handleDataChanged() {
    final revision = widget.financialDataChanges.planningRevision;
    if (revision == _plannedRevision) return;
    _plannedRevision = revision;
    widget.reminderController.sync();
  }

  @override
  void dispose() {
    widget.authController.removeListener(_handleAuthChanged);
    widget.financialDataChanges.removeListener(_handleDataChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
