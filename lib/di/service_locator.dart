import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../core/feedback/app_feedback.dart';
import '../core/feedback/feedback_settings_store.dart';
import '../core/feedback/sound_player.dart';
import '../core/launcher/launcher_quick_add.dart';
import '../core/notifications/bill_reminder_coordinator.dart';
import '../core/notifications/bill_reminder_sync.dart';
import '../core/notifications/budget_alert_service.dart';
import '../core/notifications/fln_notification_gateway.dart';
import '../core/notifications/notification_gateway.dart';
import '../core/notifications/reminder_settings_store.dart';
import '../core/security/app_lock_service.dart';
import '../core/security/biometric_authentication_service.dart';
import '../core/security/boot_clock.dart';
import '../core/security/screen_privacy_service.dart';
import '../core/security/secure_value_store.dart';
import '../core/settings/app_settings_store.dart';
import '../core/settings/backup_history_store.dart';
import '../core/storage/local_storage_bootstrap.dart';
import '../core/storage/storage_schema.dart';
import '../data/backup/backup_file_picker.dart';
import '../data/backup/backup_restore_service.dart';
import '../data/catalog/account_presets.dart';
import '../data/catalog/default_category_catalog.dart';
import '../data/datasources/budgets/budget_local_data_source.dart';
import '../data/datasources/categories/category_local_data_source.dart';
import '../data/datasources/record_store/hive_record_store.dart';
import '../data/datasources/record_store/record_codec.dart';
import '../data/datasources/transactions/transaction_local_data_source.dart';
import '../data/datasources/wallets/wallet_balance_local_data_source.dart';
import '../data/demo/demo_data.dart';
import '../data/export/data_export_service.dart';
import '../data/import/csv_file_picker.dart';
import '../data/import/csv_import_service.dart';
import '../data/models/category_model.dart';
import '../data/models/feature_record_codecs.dart';
import '../data/receipts/receipt_service.dart';
import '../data/receipts/receipt_store.dart';
import '../data/repositories/budget_repository_impl.dart';
import '../data/repositories/category_repository_impl.dart';
import '../data/repositories/transaction_repository_impl.dart';
import '../domain/entities/account.dart';
import '../domain/entities/account_movement.dart';
import '../domain/entities/budget_period.dart';
import '../domain/entities/debt.dart';
import '../domain/entities/recurring_payment.dart';
import '../domain/entities/savings_goal.dart';
import '../domain/repositories/budget_repository.dart';
import '../domain/repositories/category_repository.dart';
import '../domain/repositories/record_store.dart';
import '../domain/repositories/transaction_repository.dart';
import '../domain/usecases/accounts/account_usecases.dart';
import '../domain/usecases/budgets/calculate_budget_progress.dart';
import '../domain/usecases/budgets/delete_budget.dart';
import '../domain/usecases/budgets/get_budgets_for_month.dart';
import '../domain/usecases/budgets/save_budget.dart';
import '../domain/usecases/budgets/watch_budgets.dart';
import '../domain/usecases/categories/initialize_default_categories.dart';
import '../domain/usecases/categories/save_custom_category.dart';
import '../domain/usecases/categories/set_category_default_wallet.dart';
import '../domain/usecases/categories/set_category_visibility.dart';
import '../domain/usecases/categories/watch_categories.dart';
import '../domain/usecases/dashboard/build_dashboard_summary.dart';
import '../domain/usecases/debts/circle_schedule.dart';
import '../domain/usecases/debts/debt_service.dart';
import '../domain/usecases/goals/goal_service.dart';
import '../domain/usecases/recurring/recurring_service.dart';
import '../domain/usecases/reports/build_report.dart';
import '../domain/usecases/transactions/delete_transaction.dart';
import '../domain/usecases/transactions/restore_transaction.dart';
import '../domain/usecases/transactions/save_split_transaction.dart';
import '../domain/usecases/transactions/save_transaction.dart';
import '../domain/usecases/transactions/watch_transactions.dart';
import '../domain/value_objects/calendar_week.dart';
import '../domain/value_objects/money.dart';
import '../presentation/cubits/accounts/accounts_cubit.dart';
import '../presentation/cubits/budgets/budgets_cubit.dart';
import '../presentation/cubits/categories/categories_cubit.dart';
import '../presentation/cubits/plan/bills_cubit.dart';
import '../presentation/cubits/plan/debts_cubit.dart';
import '../presentation/cubits/plan/goals_cubit.dart';
import '../presentation/cubits/reports/reports_cubit.dart';
import '../presentation/cubits/security/app_lock_cubit.dart';
import '../presentation/cubits/settings/app_settings_cubit.dart';
import '../presentation/cubits/transactions/transactions_cubit.dart';
import '../presentation/data_management/data_management_controller.dart';
import '../presentation/notifications/bill_reminder_text.dart';
import '../presentation/notifications/budget_alert_text.dart';
import '../presentation/quick_add/quick_add_requests.dart';
import '../presentation/tour/guided_tour_controller.dart';
import '../routing/app_router.dart';

/// Shared application dependency container.
final serviceLocator = GetIt.instance;

/// Registers application services and seeds the default category catalog.
Future<void> configureDependencies({
  bool? existingInstallation,
  bool allowInMemoryStores = false,
}) async {
  const uuid = Uuid();

  _registerSingletonIfAbsent<SecureValueStore>(FlutterSecureValueStore());
  _registerLazySingletonIfAbsent<ReceiptStore>(
    () => receiptFilesSupported
        ? EncryptedReceiptStore(
            // Tests never touch the real file system.
            files: allowInMemoryStores
                ? InMemoryReceiptFiles()
                : PlatformReceiptFiles(),
            keys: serviceLocator<SecureValueStore>(),
          )
        : const UnsupportedReceiptStore(),
  );
  _registerLazySingletonIfAbsent<ReceiptService>(
    () => ReceiptService(
      store: serviceLocator<ReceiptStore>(),
      picker: PlatformReceiptPicker(),
    ),
  );
  _registerLazySingletonIfAbsent<AppLockService>(
    () => AppLockService(
      secureStore: serviceLocator<SecureValueStore>(),
      bootClock: elapsedSinceBoot,
    ),
  );
  _registerLazySingletonIfAbsent<BiometricAuthenticationService>(
    LocalAuthBiometricAuthenticationService.new,
  );
  _registerLazySingletonIfAbsent<ScreenPrivacyService>(
    MethodChannelScreenPrivacyService.new,
  );
  _registerSingletonIfAbsent<AppSettingsStore>(
    _createAppSettingsStore(allowInMemoryStores: allowInMemoryStores),
  );
  _registerSingletonIfAbsent<CategoryLocalDataSource>(
    _createCategoryLocalDataSource(),
    dispose: (dataSource) async {
      if (dataSource case InMemoryCategoryLocalDataSource()) {
        await dataSource.close();
      }
    },
  );
  _registerSingletonIfAbsent<TransactionLocalDataSource>(
    _createTransactionLocalDataSource(),
    dispose: (dataSource) async {
      if (dataSource case InMemoryTransactionLocalDataSource()) {
        await dataSource.close();
      }
    },
  );
  _registerSingletonIfAbsent<WalletBalanceLocalDataSource>(
    _createWalletBalanceLocalDataSource(),
    dispose: (dataSource) async {
      if (dataSource case InMemoryWalletBalanceLocalDataSource()) {
        await dataSource.close();
      }
    },
  );
  _registerSingletonIfAbsent<BudgetLocalDataSource>(
    _createBudgetLocalDataSource(),
    dispose: (dataSource) async {
      if (dataSource case InMemoryBudgetLocalDataSource()) {
        await dataSource.close();
      }
    },
  );
  _registerFeatureStore<Account>(
    StorageSchema.accountsBoxName,
    FeatureRecordCodecs.account,
  );
  _registerFeatureStore<AccountMovement>(
    StorageSchema.movementsBoxName,
    FeatureRecordCodecs.movement,
  );
  _registerFeatureStore<Debt>(
    StorageSchema.debtsBoxName,
    FeatureRecordCodecs.debt,
  );
  _registerFeatureStore<SavingsGoal>(
    StorageSchema.goalsBoxName,
    FeatureRecordCodecs.goal,
  );
  _registerFeatureStore<RecurringPayment>(
    StorageSchema.recurringBoxName,
    FeatureRecordCodecs.recurring,
  );
  _registerLazySingletonIfAbsent<CategoryRepository>(
    () => CategoryRepositoryImpl(
      localDataSource: serviceLocator<CategoryLocalDataSource>(),
    ),
  );
  _registerLazySingletonIfAbsent<TransactionRepository>(
    () => TransactionRepositoryImpl(
      localDataSource: serviceLocator<TransactionLocalDataSource>(),
    ),
  );
  _registerLazySingletonIfAbsent<BudgetRepository>(
    () => BudgetRepositoryImpl(
      localDataSource: serviceLocator<BudgetLocalDataSource>(),
    ),
  );
  _registerLazySingletonIfAbsent<InitializeDefaultCategories>(
    () => InitializeDefaultCategories(
      repository: serviceLocator<CategoryRepository>(),
      defaults: defaultCategories,
    ),
  );
  _registerLazySingletonIfAbsent<WatchCategories>(
    () => WatchCategories(serviceLocator<CategoryRepository>()),
  );
  _registerLazySingletonIfAbsent<SaveCustomCategory>(
    () => SaveCustomCategory(
      repository: serviceLocator<CategoryRepository>(),
      generateId: uuid.v4,
    ),
  );
  _registerLazySingletonIfAbsent<SetCategoryVisibility>(
    () => SetCategoryVisibility(serviceLocator<CategoryRepository>()),
  );
  _registerLazySingletonIfAbsent<SetCategoryDefaultWallet>(
    () => SetCategoryDefaultWallet(serviceLocator<CategoryRepository>()),
  );
  _registerLazySingletonIfAbsent<WatchTransactions>(
    () => WatchTransactions(serviceLocator<TransactionRepository>()),
  );
  _registerLazySingletonIfAbsent<SaveTransaction>(
    () => SaveTransaction(
      repository: serviceLocator<TransactionRepository>(),
      categoryRepository: serviceLocator<CategoryRepository>(),
      accounts: serviceLocator<RecordStore<Account>>(),
      generateId: uuid.v4,
    ),
  );
  _registerLazySingletonIfAbsent<SaveSplitTransaction>(
    () => SaveSplitTransaction(
      repository: serviceLocator<TransactionRepository>(),
      categoryRepository: serviceLocator<CategoryRepository>(),
      accounts: serviceLocator<RecordStore<Account>>(),
      generateId: uuid.v4,
    ),
  );
  _registerLazySingletonIfAbsent<AccountService>(
    () => AccountService(
      accounts: serviceLocator<RecordStore<Account>>(),
      movements: serviceLocator<RecordStore<AccountMovement>>(),
      transactions: serviceLocator<TransactionRepository>().getTransactions,
      debts: serviceLocator<RecordStore<Debt>>().getAll,
      generateId: uuid.v4,
      clearReferences: _clearAccountReferences,
    ),
  );
  _registerLazySingletonIfAbsent<DebtService>(
    () => DebtService(
      debts: serviceLocator<RecordStore<Debt>>(),
      accounts: serviceLocator<RecordStore<Account>>(),
      generateId: uuid.v4,
    ),
  );
  _registerLazySingletonIfAbsent<GoalService>(
    () => GoalService(
      goals: serviceLocator<RecordStore<SavingsGoal>>(),
      accounts: serviceLocator<RecordStore<Account>>(),
      generateId: uuid.v4,
    ),
  );
  _registerLazySingletonIfAbsent<RecurringService>(
    () => RecurringService(
      rules: serviceLocator<RecordStore<RecurringPayment>>(),
      accounts: serviceLocator<RecordStore<Account>>(),
      categories: serviceLocator<CategoryRepository>(),
      saveTransaction: serviceLocator<SaveTransaction>(),
      generateId: uuid.v4,
    ),
  );
  _registerLazySingletonIfAbsent<DeleteTransaction>(
    () => DeleteTransaction(serviceLocator<TransactionRepository>()),
  );
  _registerLazySingletonIfAbsent<WatchBudgets>(
    () => WatchBudgets(serviceLocator<BudgetRepository>()),
  );
  _registerLazySingletonIfAbsent<GetBudgetsForMonth>(
    () => GetBudgetsForMonth(serviceLocator<BudgetRepository>()),
  );
  _registerLazySingletonIfAbsent<SaveBudget>(
    () => SaveBudget(
      budgetRepository: serviceLocator<BudgetRepository>(),
      categoryRepository: serviceLocator<CategoryRepository>(),
      generateId: uuid.v4,
      firstWeekday: appFirstWeekday,
    ),
  );
  _registerLazySingletonIfAbsent<DeleteBudget>(
    () => DeleteBudget(serviceLocator<BudgetRepository>()),
  );
  _registerLazySingletonIfAbsent<CalculateBudgetProgress>(
    CalculateBudgetProgress.new,
  );
  _registerLazySingletonIfAbsent<BuildDashboardSummary>(
    () => const BuildDashboardSummary(firstWeekday: appFirstWeekday),
  );
  _registerLazySingletonIfAbsent<BuildReport>(
    () => const BuildReport(firstWeekday: appFirstWeekday),
  );
  _registerLazySingletonIfAbsent<DataExportService>(DataExportService.new);
  _registerLazySingletonIfAbsent<BackupFilePicker>(
    PlatformBackupFilePicker.new,
  );
  _registerLazySingletonIfAbsent<CsvFilePicker>(PlatformCsvFilePicker.new);
  _registerLazySingletonIfAbsent<CsvImportService>(
    () => CsvImportService(
      picker: serviceLocator<CsvFilePicker>(),
      transactions: serviceLocator<TransactionRepository>(),
      categories: serviceLocator<CategoryRepository>(),
    ),
  );
  _registerLazySingletonIfAbsent<BackupRestoreService>(
    () => BackupRestoreService(
      transactionDataSource: serviceLocator<TransactionLocalDataSource>(),
      categoryDataSource: serviceLocator<CategoryLocalDataSource>(),
      budgetDataSource: serviceLocator<BudgetLocalDataSource>(),
      walletBalanceDataSource: serviceLocator<WalletBalanceLocalDataSource>(),
      settingsStore: serviceLocator<AppSettingsStore>(),
      features: BackupFeatureStores(
        accounts: serviceLocator<RecordStore<Account>>(),
        movements: serviceLocator<RecordStore<AccountMovement>>(),
        debts: serviceLocator<RecordStore<Debt>>(),
        goals: serviceLocator<RecordStore<SavingsGoal>>(),
        recurring: serviceLocator<RecordStore<RecurringPayment>>(),
      ),
      resetCategories: defaultCategories.map(CategoryModel.fromDomain),
      resetAccounts: [
        _defaultCashAccount(serviceLocator<AppSettingsStore>().localeCode),
      ],
    ),
  );
  _registerLazySingletonIfAbsent<DataManagementController>(
    () => DataManagementController(
      backupRestoreService: serviceLocator<BackupRestoreService>(),
      exportService: serviceLocator<DataExportService>(),
      backupFilePicker: serviceLocator<BackupFilePicker>(),
      transactionRepository: serviceLocator<TransactionRepository>(),
      categoryRepository: serviceLocator<CategoryRepository>(),
      buildReport: serviceLocator<BuildReport>(),
      receipts: serviceLocator<ReceiptStore>(),
      backupHistory: serviceLocator<BackupHistoryStore>(),
    ),
  );
  _registerFactoryIfAbsent<CategoriesCubit>(
    () => CategoriesCubit(
      watchCategories: serviceLocator<WatchCategories>(),
      saveCustomCategory: serviceLocator<SaveCustomCategory>(),
      setCategoryVisibility: serviceLocator<SetCategoryVisibility>(),
      setCategoryDefaultWallet: serviceLocator<SetCategoryDefaultWallet>(),
    ),
  );
  _registerFactoryIfAbsent<TransactionsCubit>(
    () => TransactionsCubit(
      watchTransactions: serviceLocator<WatchTransactions>(),
      watchCategories: serviceLocator<WatchCategories>(),
      saveTransaction: serviceLocator<SaveTransaction>(),
      deleteTransaction: serviceLocator<DeleteTransaction>(),
      saveSplit: serviceLocator<SaveSplitTransaction>(),
      restoreTransaction: RestoreTransaction(
        serviceLocator<TransactionRepository>(),
      ),
    ),
  );
  // Provided app-wide (MasrofyApp): Home, Activity and Accounts read it.
  _registerFactoryIfAbsent<AccountsCubit>(
    () => AccountsCubit(
      accounts: serviceLocator<RecordStore<Account>>(),
      movements: serviceLocator<RecordStore<AccountMovement>>(),
      debts: serviceLocator<RecordStore<Debt>>(),
      watchTransactions: serviceLocator<WatchTransactions>().call,
      service: serviceLocator<AccountService>(),
    ),
  );
  _registerFactoryIfAbsent<DebtsCubit>(
    () => DebtsCubit(
      debts: serviceLocator<RecordStore<Debt>>(),
      service: serviceLocator<DebtService>(),
    ),
  );
  _registerFactoryIfAbsent<GoalsCubit>(
    () => GoalsCubit(
      goals: serviceLocator<RecordStore<SavingsGoal>>(),
      service: serviceLocator<GoalService>(),
    ),
  );
  _registerFactoryIfAbsent<BillsCubit>(
    () => BillsCubit(
      rules: serviceLocator<RecordStore<RecurringPayment>>(),
      watchTransactions: serviceLocator<WatchTransactions>().call,
      service: serviceLocator<RecurringService>(),
    ),
  );
  _registerLazySingletonIfAbsent<AppSettingsCubit>(
    () => AppSettingsCubit(store: serviceLocator<AppSettingsStore>()),
  );
  _registerFactoryIfAbsent<AppLockCubit>(
    () => AppLockCubit(
      appLockService: serviceLocator<AppLockService>(),
      biometricAuthenticationService:
          serviceLocator<BiometricAuthenticationService>(),
      screenPrivacy: serviceLocator<ScreenPrivacyService>(),
    ),
  );
  _registerFactoryIfAbsent<BudgetsCubit>(
    () => BudgetsCubit(
      watchBudgets: serviceLocator<WatchBudgets>(),
      watchTransactions: serviceLocator<WatchTransactions>(),
      watchCategories: serviceLocator<WatchCategories>(),
      saveBudget: serviceLocator<SaveBudget>(),
      deleteBudget: serviceLocator<DeleteBudget>(),
      calculateBudgetProgress: serviceLocator<CalculateBudgetProgress>(),
      firstWeekday: appFirstWeekday,
    ),
  );
  _registerFactoryIfAbsent<ReportsCubit>(
    () => ReportsCubit(
      watchTransactions: serviceLocator<WatchTransactions>(),
      watchCategories: serviceLocator<WatchCategories>(),
      buildReport: serviceLocator<BuildReport>(),
    ),
  );
  _registerSingletonIfAbsent<ReminderSettingsStore>(
    Hive.isBoxOpen(LocalStorageBootstrap.settingsBoxName)
        ? HiveReminderSettingsStore(
            Hive.box<String>(LocalStorageBootstrap.settingsBoxName),
          )
        : InMemoryReminderSettingsStore(),
  );
  _registerSingletonIfAbsent<BackupHistoryStore>(
    Hive.isBoxOpen(LocalStorageBootstrap.settingsBoxName)
        ? HiveBackupHistoryStore(
            Hive.box<String>(LocalStorageBootstrap.settingsBoxName),
          )
        : InMemoryBackupHistoryStore(),
  );
  _registerLazySingletonIfAbsent<QuickAddRequests>(QuickAddRequests.new);
  _registerLazySingletonIfAbsent<LauncherQuickAddService>(
    MethodChannelLauncherQuickAddService.new,
  );
  _registerSingletonIfAbsent<FeedbackSettingsStore>(
    Hive.isBoxOpen(LocalStorageBootstrap.settingsBoxName)
        ? HiveFeedbackSettingsStore(
            Hive.box<String>(LocalStorageBootstrap.settingsBoxName),
          )
        : InMemoryFeedbackSettingsStore(),
  );
  _registerLazySingletonIfAbsent<AppFeedback>(
    () => AppFeedback(
      settings: serviceLocator<FeedbackSettingsStore>(),
      sounds: const MethodChannelSoundPlayer(),
    ),
  );
  _registerLazySingletonIfAbsent<FlnNotificationGateway>(
    FlnNotificationGateway.new,
  );
  // One plugin instance behind both ports. Typed factories on purpose: an
  // untyped `serviceLocator.call` tear-off recurses into itself.
  _registerLazySingletonIfAbsent<NotificationGateway>(_flnGateway);
  _registerLazySingletonIfAbsent<NotificationPermissions>(_flnGateway);
  _registerLazySingletonIfAbsent<BillReminderSync>(
    () => BillReminderSync(
      gateway: serviceLocator<NotificationGateway>(),
      settings: serviceLocator<ReminderSettingsStore>(),
      rules: () async => [
        ...await serviceLocator<RecordStore<RecurringPayment>>().getAll(),
        ...circleRules(await serviceLocator<RecordStore<Debt>>().getAll()),
      ],
      transactions: serviceLocator<TransactionRepository>().getTransactions,
      hideNames: () async =>
          serviceLocator<AppSettingsStore>().hideFinancialAmounts ||
          (await serviceLocator<AppLockService>().loadStatus()).enabled,
      text: (reminder, {required showName}) => billReminderText(
        serviceLocator<AppSettingsStore>().localeCode,
        reminder,
        showName: showName,
      ),
      dailyText: () =>
          dailyReminderText(serviceLocator<AppSettingsStore>().localeCode),
    ),
  );
  _registerLazySingletonIfAbsent<BillReminderCoordinator>(
    () => BillReminderCoordinator(
      sync: serviceLocator<BillReminderSync>(),
      changes: [
        serviceLocator<RecordStore<RecurringPayment>>().watchAll(),
        serviceLocator<RecordStore<Debt>>().watchAll(),
        serviceLocator<TransactionRepository>().watchTransactions(),
        serviceLocator<ReminderSettingsStore>().watch(),
      ],
    ),
  );
  _registerLazySingletonIfAbsent<GuidedTourController>(
    () => GuidedTourController(
      // Tests use in-memory stores, where the tour counts as seen.
      Hive.isBoxOpen(LocalStorageBootstrap.settingsBoxName)
          ? HiveGuidedTourStore(
              Hive.box<String>(LocalStorageBootstrap.settingsBoxName),
            )
          : InMemoryGuidedTourStore(),
    ),
  );
  _registerLazySingletonIfAbsent<DemoDataService>(
    () => DemoDataService(
      transactions: serviceLocator<TransactionRepository>(),
      budgets: serviceLocator<BudgetRepository>(),
      accounts: serviceLocator<RecordStore<Account>>(),
      movements: serviceLocator<RecordStore<AccountMovement>>(),
      recurring: serviceLocator<RecordStore<RecurringPayment>>(),
      goals: serviceLocator<RecordStore<SavingsGoal>>(),
      debts: serviceLocator<RecordStore<Debt>>(),
      localeCode: () => serviceLocator<AppSettingsStore>().localeCode,
    ),
  );
  _registerLazySingletonIfAbsent<BudgetAlertService>(
    () => BudgetAlertService(
      gateway: serviceLocator<NotificationGateway>(),
      settings: serviceLocator<ReminderSettingsStore>(),
      // Every budget counting today: this month's, weekly and custom ones.
      budgets: () => serviceLocator<BudgetRepository>().getBudgets(
        period: BudgetPeriod.fromDate(DateTime.now()),
      ),
      transactions: serviceLocator<TransactionRepository>().getTransactions,
      firstWeekday: appFirstWeekday,
      hideNames: () async =>
          serviceLocator<AppSettingsStore>().hideFinancialAmounts ||
          (await serviceLocator<AppLockService>().loadStatus()).enabled,
      categoryName: (id) async {
        final categories = await serviceLocator<CategoryRepository>()
            .getCategories(includeHidden: true);
        final localeCode = serviceLocator<AppSettingsStore>().localeCode;
        for (final category in categories) {
          if (category.id == id) {
            return localizedCategoryNameFor(localeCode, category);
          }
        }
        return null;
      },
      text: (alert, {required categoryName}) => budgetAlertText(
        serviceLocator<AppSettingsStore>().localeCode,
        alert,
        categoryName: categoryName,
      ),
    ),
  );
  _registerLazySingletonIfAbsent<BudgetAlertCoordinator>(
    () => BudgetAlertCoordinator(
      service: serviceLocator<BudgetAlertService>(),
      changes: [
        serviceLocator<TransactionRepository>().watchTransactions(),
        serviceLocator<BudgetRepository>().watchBudgets(),
      ],
    ),
  );
  _registerLazySingletonIfAbsent<AppRouter>(AppRouter.new);
  _registerLazySingletonIfAbsent<GoRouter>(
    () => serviceLocator<AppRouter>().router,
  );

  if (existingInstallation != null) {
    await serviceLocator<AppSettingsStore>().migrateOnboardingState(
      existingInstallation: existingInstallation,
    );
  }
  await serviceLocator<InitializeDefaultCategories>()();
  await serviceLocator<AccountService>().ensureDefaultAccount(
    cashName: accountPresetById('cash')!.nameFor(
      serviceLocator<AppSettingsStore>().localeCode,
    ),
  );
}

FlnNotificationGateway _flnGateway() =>
    serviceLocator<FlnNotificationGateway>();

/// Removes optional references to a deleted account.
Future<void> _clearAccountReferences(String accountId) async {
  final categories = serviceLocator<CategoryRepository>();
  for (final category in await categories.getCategories(includeHidden: true)) {
    if (category.defaultAccountId == accountId) {
      await categories.saveCategory(category.copyWith(defaultAccountId: null));
    }
  }
  final rules = serviceLocator<RecordStore<RecurringPayment>>();
  await rules.saveAll([
    for (final rule in await rules.getAll())
      if (rule.accountId == accountId) rule.copyWith(clearAccountId: true),
  ]);
  final goals = serviceLocator<RecordStore<SavingsGoal>>();
  await goals.saveAll([
    for (final goal in await goals.getAll())
      if (goal.linkedAccountId == accountId)
        goal.copyWith(clearLinkedAccount: true),
  ]);
}

/// The account recreated after "delete all data".
Account _defaultCashAccount(String localeCode) {
  final preset = accountPresetById('cash')!;
  final now = DateTime.now();
  return Account(
    id: LegacyAccountIds.cash,
    name: preset.nameFor(localeCode),
    kind: preset.kind,
    presetId: preset.id,
    openingBalance: Money.zero,
    colorValue: preset.colorValue,
    iconKey: preset.iconKey,
    createdAt: now,
    updatedAt: now,
  );
}

/// Registers an encrypted Hive store when its box is open (normal startup),
/// otherwise an in-memory one (tests, previews).
void _registerFeatureStore<T>(String boxName, RecordCodec<T> codec) {
  _registerSingletonIfAbsent<RecordStore<T>>(
    Hive.isBoxOpen(boxName)
        ? HiveRecordStore<T>(Hive.box<String>(boxName), codec)
        : InMemoryRecordStore<T>(codec.idOf),
    dispose: (store) async {
      if (store case final InMemoryRecordStore<T> memory) {
        await memory.close();
      }
    },
  );
}

void _registerSingletonIfAbsent<T extends Object>(
  T instance, {
  Future<void> Function(T instance)? dispose,
}) {
  if (serviceLocator.isRegistered<T>()) {
    return;
  }

  serviceLocator.registerSingleton<T>(instance, dispose: dispose);
}

void _registerLazySingletonIfAbsent<T extends Object>(T Function() factory) {
  if (serviceLocator.isRegistered<T>()) {
    return;
  }

  serviceLocator.registerLazySingleton<T>(factory);
}

void _registerFactoryIfAbsent<T extends Object>(T Function() factory) {
  if (serviceLocator.isRegistered<T>()) {
    return;
  }

  serviceLocator.registerFactory<T>(factory);
}

CategoryLocalDataSource _createCategoryLocalDataSource() {
  if (Hive.isBoxOpen(LocalStorageBootstrap.categoriesBoxName)) {
    return HiveCategoryLocalDataSource(
      Hive.box<String>(LocalStorageBootstrap.categoriesBoxName),
    );
  }
  return InMemoryCategoryLocalDataSource();
}

TransactionLocalDataSource _createTransactionLocalDataSource() {
  if (Hive.isBoxOpen(LocalStorageBootstrap.transactionsBoxName)) {
    return HiveTransactionLocalDataSource(
      Hive.box<String>(LocalStorageBootstrap.transactionsBoxName),
    );
  }
  return InMemoryTransactionLocalDataSource();
}

WalletBalanceLocalDataSource _createWalletBalanceLocalDataSource() {
  if (Hive.isBoxOpen(LocalStorageBootstrap.walletBalancesBoxName)) {
    return HiveWalletBalanceLocalDataSource(
      Hive.box<String>(LocalStorageBootstrap.walletBalancesBoxName),
    );
  }
  return InMemoryWalletBalanceLocalDataSource();
}

BudgetLocalDataSource _createBudgetLocalDataSource() {
  if (Hive.isBoxOpen(LocalStorageBootstrap.budgetsBoxName)) {
    return HiveBudgetLocalDataSource(
      Hive.box<String>(LocalStorageBootstrap.budgetsBoxName),
    );
  }
  return InMemoryBudgetLocalDataSource();
}

AppSettingsStore _createAppSettingsStore({required bool allowInMemoryStores}) {
  if (Hive.isBoxOpen(LocalStorageBootstrap.settingsBoxName)) {
    return HiveAppSettingsStore(
      Hive.box<String>(LocalStorageBootstrap.settingsBoxName),
    );
  }
  if (allowInMemoryStores) {
    return InMemoryAppSettingsStore();
  }
  throw StateError(
    'Persistent settings storage is not initialized. Startup cannot continue.',
  );
}

/// Week boundaries follow the current app language (DECISIONS D-011).
int appFirstWeekday() =>
    firstWeekdayForLanguage(serviceLocator<AppSettingsStore>().localeCode);
