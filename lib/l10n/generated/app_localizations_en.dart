// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Masrofy';

  @override
  String get settingsAboutDescription =>
      'A private, local-first money tracker: accounts, spending, budgets, bills, goals, debts and reports.';

  @override
  String get dashboardTab => 'Home';

  @override
  String get historyTab => 'History';

  @override
  String get reportsTab => 'Reports';

  @override
  String get dashboardEmptyTitle => 'No transactions yet';

  @override
  String get dashboardEmptyBody =>
      'Daily, weekly, and monthly summaries will appear here.';

  @override
  String get historyEmptyTitle => 'History is empty';

  @override
  String get historyEmptyBody => 'Transactions will appear grouped by date.';

  @override
  String get reportsEmptyTitle => 'No report data';

  @override
  String get reportsEmptyBody =>
      'Charts will appear after transactions are recorded.';

  @override
  String get budgetsEmptyTitle => 'No budgets';

  @override
  String get budgetsEmptyBody =>
      'Monthly budgets for each category will appear here.';

  @override
  String get budget => 'Budget';

  @override
  String get addBudget => 'Add budget';

  @override
  String get editBudget => 'Edit budget';

  @override
  String get deleteBudget => 'Delete budget';

  @override
  String budgetMonthLabel(Object month) {
    return '$month';
  }

  @override
  String get budgetPreviousMonth => 'Previous month';

  @override
  String get budgetNextMonth => 'Next month';

  @override
  String get budgetCategoryLabel => 'Category';

  @override
  String get budgetCategoryRequired => 'Choose a category';

  @override
  String get budgetAmountLabel => 'Budget amount';

  @override
  String get budgetAmountRequired => 'Enter a budget amount greater than zero';

  @override
  String get budgetNoteLabel => 'Note';

  @override
  String get budgetRemaining => 'Remaining';

  @override
  String get budgetExceeded => 'Exceeded';

  @override
  String get budgetApproachingLimit => 'Approaching limit';

  @override
  String get budgetSafe => 'On track';

  @override
  String get budgetSavedMessage => 'Budget saved';

  @override
  String get budgetDeletedMessage => 'Budget deleted';

  @override
  String get budgetsLoadError => 'Budgets could not be loaded';

  @override
  String get budgetsLoadErrorBody =>
      'Your budget data could not be refreshed. Try again.';

  @override
  String get budgetDuplicateValidation =>
      'This category already has a budget for the selected month';

  @override
  String get budgetExpenseCategoryValidation =>
      'Choose an available expense category';

  @override
  String get budgetNoExpenseCategories => 'No expense categories are available';

  @override
  String get budgetHiddenCategory => 'Hidden category';

  @override
  String get budgetCategoryUnavailable => 'Unavailable category';

  @override
  String budgetDeleteConfirmation(Object categoryName) {
    return 'Delete the budget for $categoryName?';
  }

  @override
  String budgetProgressSemantics(Object categoryName, Object percentage) {
    return '$categoryName budget is $percentage% used';
  }

  @override
  String get startupLoadingTitle => 'Starting Masrofy';

  @override
  String get startupLoadingBody => 'Your local data is being prepared safely.';

  @override
  String get startupFailureTitle => 'App startup failed';

  @override
  String get startupFailureBody =>
      'There was a problem preparing local data. Try again.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get languageSectionTitle => 'Language';

  @override
  String get themeSectionTitle => 'Appearance';

  @override
  String get themeModeSystem => 'System';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get languageArabic => 'Arabic';

  @override
  String get languageEnglish => 'English';

  @override
  String get addTransaction => 'Add';

  @override
  String get addTransactionTitle => 'Add transaction';

  @override
  String get editTransactionTitle => 'Edit transaction';

  @override
  String get saveTransaction => 'Save transaction';

  @override
  String get updateTransaction => 'Update transaction';

  @override
  String get transactionSavedMessage => 'Transaction saved';

  @override
  String get transactionUpdatedMessage => 'Transaction updated';

  @override
  String get transactionTypeExpenseForm => 'Expense';

  @override
  String get transactionTypeIncomeForm => 'Income';

  @override
  String get transactionTypeLabel => 'Type';

  @override
  String get transactionAmountLabel => 'Amount';

  @override
  String get transactionAmountRequired => 'Enter a valid amount';

  @override
  String get transactionCategoryLabel => 'Category';

  @override
  String get transactionCategoryRequired => 'Choose a category';

  @override
  String get transactionUnknownCategoryValidation =>
      'Choose an available category';

  @override
  String get transactionCategoryTypeValidation =>
      'Choose a category that matches the transaction type';

  @override
  String get transactionPersonLabel => 'Person name';

  @override
  String get transactionWalletLabel => 'Account';

  @override
  String get transactionNoteLabel => 'Note';

  @override
  String get transactionDeleteTooltip => 'Delete transaction';

  @override
  String get transactionDeleteConfirmation => 'Delete this transaction?';

  @override
  String get transactionDetailsTitle => 'Transaction details';

  @override
  String get transactionSearchLabel => 'Search transactions';

  @override
  String get transactionFiltersTitle => 'Filters';

  @override
  String get transactionAllTypes => 'All types';

  @override
  String get transactionAllCategories => 'All categories';

  @override
  String get transactionAllWallets => 'All accounts';

  @override
  String get transactionClearFilters => 'Clear filters';

  @override
  String get transactionDateRange => 'Date range';

  @override
  String get transactionMinAmount => 'Min amount';

  @override
  String get transactionMaxAmount => 'Max amount';

  @override
  String get transactionWithPersonName => 'Has person name';

  @override
  String get transactionWithNotes => 'Has notes';

  @override
  String get transactionNoMatchesTitle => 'No matching transactions';

  @override
  String get transactionNoMatchesBody =>
      'Adjust search or filters to see more results.';

  @override
  String get transactionDateLabel => 'Date';

  @override
  String get unknownCategory => 'Unknown category';

  @override
  String get dashboardStartHint => 'Tap Add to record your first expense.';

  @override
  String get dashboardRecentTransactionsTitle => 'Recent transactions';

  @override
  String get summaryToday => 'Today';

  @override
  String get summaryWeek => 'Week';

  @override
  String get summaryMonth => 'Month';

  @override
  String get summaryExpense => 'Expense';

  @override
  String get summaryIncome => 'Income';

  @override
  String get historyStartHint => 'Start from the Add button at the bottom.';

  @override
  String get reportsStartHint => 'Record one expense to see the distribution.';

  @override
  String get reportsTitle => 'Spending report';

  @override
  String reportsExpenseRatio(Object percentage) {
    return '$percentage% of expenses';
  }

  @override
  String get reportsPeriodToday => 'Today';

  @override
  String get reportsPeriodThisWeek => 'This week';

  @override
  String get reportsPeriodThisMonth => 'This month';

  @override
  String get reportsPeriodPreviousMonth => 'Previous month';

  @override
  String get reportsPeriodCustom => 'Custom';

  @override
  String reportsDateRange(Object startDate, Object endDate) {
    return '$startDate - $endDate';
  }

  @override
  String get reportsFiltersTitle => 'Filters';

  @override
  String get reportsCategoryFilter => 'Category';

  @override
  String get reportsWalletFilter => 'Account';

  @override
  String get reportsTypeFilter => 'Type';

  @override
  String get reportsAllCategories => 'All categories';

  @override
  String get reportsAllWallets => 'All accounts';

  @override
  String get reportsAllTypes => 'Income and expenses';

  @override
  String get reportsClearFilters => 'Clear filters';

  @override
  String get reportsDistributionTitle => 'Expense distribution';

  @override
  String get reportsTrendTitle => 'Trend over time';

  @override
  String get reportsNoChartData => 'No chart data for the selected filters';

  @override
  String get reportsLoadError => 'Reports could not be loaded';

  @override
  String get reportsExportMenu => 'Export';

  @override
  String get exportReportPdf => 'Export report PDF';

  @override
  String get exportTransactionsExcel => 'Export transactions Excel';

  @override
  String exportSavedMessage(Object path) {
    return 'Saved $path';
  }

  @override
  String get exportFailedMessage => 'Export failed';

  @override
  String get settingsDataManagementTitle => 'Data management';

  @override
  String get settingsExportBackupTitle => 'Export backup';

  @override
  String get settingsExportBackupSubtitle =>
      'Save a local JSON backup for this device';

  @override
  String get settingsImportBackupTitle => 'Import backup';

  @override
  String get settingsImportBackupSubtitle => 'Restore from a local backup file';

  @override
  String get settingsExportAllTransactionsTitle => 'Export all transactions';

  @override
  String get settingsExportAllTransactionsSubtitle =>
      'Save every transaction as an Excel file';

  @override
  String get settingsExportCurrentReportTitle => 'Export current month report';

  @override
  String get settingsExportCurrentReportSubtitle =>
      'Share a PDF summary for this month';

  @override
  String get settingsDeleteAllDataTitle => 'Delete all local data';

  @override
  String get settingsDeleteAllDataSubtitle =>
      'Clear transactions, accounts, budgets, goals, debts and reset settings';

  @override
  String get settingsStoragePrivacyNote =>
      'Backups stay under your control. They do not include encryption keys, PINs, biometric data, debug logs, or device identifiers.';

  @override
  String get privacySecuritySectionTitle => 'Privacy and security';

  @override
  String get hideFinancialAmountsTitle => 'Hide financial amounts';

  @override
  String get hideFinancialAmountsSubtitle =>
      'Mask balances, totals, and transaction amounts until revealed';

  @override
  String get showAmountsTooltip => 'Reveal amounts';

  @override
  String get hideAmountsTooltip => 'Hide amounts';

  @override
  String get appLockEnableTitle => 'Enable app lock';

  @override
  String get appLockEnableSubtitle => 'Require a PIN when opening Masrofy';

  @override
  String get appLockChangePinTitle => 'Change app lock PIN';

  @override
  String get appLockChangePinSubtitle =>
      'Verify the current PIN before changing it';

  @override
  String get appLockDisableTitle => 'Disable app lock';

  @override
  String get appLockDisableSubtitle =>
      'Verify the current PIN before disabling protection';

  @override
  String get appLockPinLabel => 'PIN';

  @override
  String get appLockCurrentPinLabel => 'Current PIN';

  @override
  String get appLockConfirmPinLabel => 'Confirm PIN';

  @override
  String get appLockPinHelper =>
      'Use 4 to 8 digits — 6 or more is much harder to guess';

  @override
  String get appLockEnabledMessage => 'App lock enabled';

  @override
  String get appLockDisabledMessage => 'App lock disabled';

  @override
  String get appLockPinChangedMessage => 'PIN changed';

  @override
  String get appLockOperationFailed => 'App lock change failed';

  @override
  String get appLockUnlockTitle => 'Masrofy is locked';

  @override
  String get appLockUnlockBody => 'Enter your PIN to continue.';

  @override
  String get appLockUnlockAction => 'Unlock';

  @override
  String get appLockBiometricUnlockAction => 'Use biometrics';

  @override
  String get appLockBiometricReason => 'Unlock Masrofy';

  @override
  String get appLockBiometricUnavailable =>
      'Biometric unlock is unavailable. Use your PIN.';

  @override
  String get appLockBiometricEnableTitle => 'Enable biometric unlock';

  @override
  String get appLockBiometricEnableSubtitle =>
      'Use fingerprint or face unlock when available. PIN remains the fallback.';

  @override
  String get appLockBiometricDisableTitle => 'Disable biometric unlock';

  @override
  String get appLockBiometricEnabledMessage => 'Biometric unlock enabled';

  @override
  String get appLockBiometricDisabledMessage => 'Biometric unlock disabled';

  @override
  String get appLockIncorrectPin => 'Incorrect PIN';

  @override
  String appLockLockedOutCountdown(String time) {
    return 'Too many attempts. Try again in $time.';
  }

  @override
  String get localPrivacyExplanation =>
      'Masrofy stores data locally on this device and currently has no backend sync. User-created backups stay under your control. Removing the app may remove local data if no backup exists, and device-level access can still affect privacy.';

  @override
  String get backupImportDialogTitle => 'Import backup';

  @override
  String get backupImportInvalidFile => 'Choose a valid Masrofy JSON backup';

  @override
  String backupSelectedFile(Object fileName) {
    return 'Selected file: $fileName';
  }

  @override
  String get backupImportModeLabel => 'Restore mode';

  @override
  String get backupImportMerge => 'Merge';

  @override
  String get backupImportReplace => 'Replace';

  @override
  String get backupImportReplaceWarning =>
      'Replace clears current local data after the backup is validated. A rollback snapshot is created first.';

  @override
  String get backupImportAction => 'Import';

  @override
  String get backupImportSuccess => 'Backup imported';

  @override
  String get backupImportFailed => 'Backup could not be imported';

  @override
  String get deleteAllDataDialogTitle => 'Delete local data?';

  @override
  String get deleteAllDataDialogBody =>
      'This clears transactions, accounts, transfers, budgets, bills, goals, debts and settings. The default categories and a cash account are restored.';

  @override
  String get deleteAllDataConfirmHint => 'Type DELETE to confirm';

  @override
  String get deleteAllDataFailed => 'Local data could not be deleted';

  @override
  String get deleteAllDataSuccess => 'Local data deleted';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get currencySymbol => 'EGP';

  @override
  String get settingsCategoriesTitle => 'Transaction categories';

  @override
  String get settingsCategoriesSubtitle =>
      'Manage default and custom categories';

  @override
  String get settingsViewOnboardingTitle => 'View onboarding again';

  @override
  String get settingsViewOnboardingSubtitle =>
      'Replay the welcome tour without changing your setup';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesIntro =>
      'Choose which categories are visible and set a default account for each one.';

  @override
  String get transactionTypeExpense => 'Expense';

  @override
  String get transactionTypeIncome => 'Income';

  @override
  String get defaultCategoriesSection => 'Default categories';

  @override
  String get customCategoriesSection => 'Your categories';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get categoryNameLabel => 'Category name';

  @override
  String get categoryIconLabel => 'Icon';

  @override
  String get categoryColorLabel => 'Color';

  @override
  String get categoryDefaultWalletLabel => 'Default account';

  @override
  String categoryDefaultWalletValue(String walletName) {
    return 'Default account: $walletName';
  }

  @override
  String get categoryNoDefaultWallet => 'No default account';

  @override
  String get changeDefaultWallet => 'Change default account';

  @override
  String get categoryHidden => 'Hidden';

  @override
  String showCategoryLabel(String categoryName) {
    return 'Show $categoryName';
  }

  @override
  String hideCategoryLabel(String categoryName) {
    return 'Hide $categoryName';
  }

  @override
  String editCategoryLabel(String categoryName) {
    return 'Edit $categoryName';
  }

  @override
  String categoryIconOptionLabel(int index) {
    return 'Icon option $index';
  }

  @override
  String categoryColorOptionLabel(int index) {
    return 'Color option $index';
  }

  @override
  String get noCustomCategoriesTitle => 'No custom categories';

  @override
  String get noCustomCategoriesBody =>
      'Add a category that matches the way you track your money.';

  @override
  String get noCategoriesTitle => 'No categories here yet';

  @override
  String get noCategoriesBody => 'Add a custom category to get started.';

  @override
  String get categoryNameRequired => 'Enter a category name';

  @override
  String get categoryNameAlreadyExists =>
      'A category with this name already exists';

  @override
  String get categoryCreatedMessage => 'Category added';

  @override
  String get categoryUpdatedMessage => 'Category updated';

  @override
  String get categoriesLoadError => 'Categories could not be loaded';

  @override
  String get categoriesSaveError => 'Changes could not be saved';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonRetry => 'Try again';

  @override
  String get categoryExpenseFoodAndDrink => 'Food & drink';

  @override
  String get categoryExpenseCafesRestaurants => 'Cafés & restaurants';

  @override
  String get categoryExpenseTransport => 'Transport';

  @override
  String get categoryExpenseClothing => 'Clothing';

  @override
  String get categoryExpenseHealthcare => 'Medical & pharmacy';

  @override
  String get categoryExpenseHousehold => 'Household expenses';

  @override
  String get categoryExpenseExtra => 'Extra expenses';

  @override
  String get categoryExpensePersonTransfer => 'Transfers to people';

  @override
  String get categoryExpensePersonalCare => 'Haircuts & personal care';

  @override
  String get categoryExpenseSubscriptions => 'Subscriptions';

  @override
  String get categoryExpenseEntertainment => 'Entertainment & outings';

  @override
  String get categoryExpenseOther => 'Other';

  @override
  String get categoryIncomeSalary => 'Salary';

  @override
  String get categoryIncomeFreelance => 'Freelance';

  @override
  String get categoryIncomeOther => 'Other income';

  @override
  String get notFoundTitle => 'Page unavailable';

  @override
  String get notFoundBody => 'The requested destination is unavailable.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String onboardingPageIndicator(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get onboardingWelcomeTitle => 'Welcome to Masrofy';

  @override
  String get onboardingWelcomeBody =>
      'Type an expense the way you would say it. Masrofy finds the amount, category, account and day.';

  @override
  String get onboardingBudgetsTitle => 'Know how the month will end';

  @override
  String get onboardingBudgetsBody =>
      'Budgets per category, your balance after the bills to come, and reports that show where money goes.';

  @override
  String get onboardingPrivacyTitle => 'Your data stays on this phone';

  @override
  String get onboardingPrivacyBody =>
      'No account and no internet. Lock the app with a PIN or biometrics, and hide amounts whenever you like.';

  @override
  String get onboardingBackupTitle => 'Backup and export';

  @override
  String get onboardingBackupBody =>
      'Keep a password-protected copy wherever you choose, and export reports as PDF or Excel.';

  @override
  String get startupUnreadableDataBody =>
      'Local data cannot be read on this device. This usually happens after moving the app from another device or restoring a device backup without its encryption key. You can reset local data and then restore a Masrofy backup file.';

  @override
  String get startupResetLocalDataAction => 'Reset local data';

  @override
  String get startupResetLocalDataTitle => 'Reset local data?';

  @override
  String get startupResetLocalDataBody =>
      'The unreadable local data will be permanently deleted. You can then restore a backup file from Settings.';

  @override
  String get appLockUnavailableMessage =>
      'Secure storage on this device is unavailable. Try again.';

  @override
  String get appLockPrivacyCoverLabel =>
      'Content hidden to protect your privacy';

  @override
  String get commonPleaseWait => 'Please wait…';

  @override
  String get commonContinue => 'Continue';

  @override
  String get backupExportWarningTitle => 'Keep your backup safe';

  @override
  String get backupExportWarningBody =>
      'The backup file contains all your financial data without encryption. Store it somewhere safe and do not share it with anyone.';

  @override
  String get transactionsLoadError => 'Could not load transactions';

  @override
  String get transactionSaveFailed => 'Could not save the transaction';

  @override
  String get transactionDeleteFailed => 'Could not delete the transaction';

  @override
  String get commonLoadErrorBody =>
      'Your local data could not be loaded. Try again.';

  @override
  String get settingsExportDiagnosticsTitle => 'Export diagnostics';

  @override
  String get settingsExportDiagnosticsSubtitle =>
      'An error log without any financial data, to share when reporting a problem';

  @override
  String get exportMetricHeader => 'Metric';

  @override
  String get exportValueHeader => 'Value';

  @override
  String get exportNetLabel => 'Net';

  @override
  String get exportTransactionCountLabel => 'Transactions';

  @override
  String get exportDailyAverageLabel => 'Daily average expense';

  @override
  String get exportCategoriesHeading => 'Categories';

  @override
  String get transactionDeletedMessage => 'Transaction deleted';

  @override
  String get commonUndo => 'Undo';

  @override
  String get discardEntryTitle => 'Close without saving?';

  @override
  String get discardEntryBody => 'What you typed will be lost.';

  @override
  String get discardEntryConfirm => 'Close';

  @override
  String get discardEntryCancel => 'Keep editing';

  @override
  String get accountsTab => 'Accounts';

  @override
  String get planTab => 'Plan';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get accountsAvailableLabel => 'Available money';

  @override
  String get accountsCardDebtLabel => 'Owed on cards';

  @override
  String get accountsNetLabel => 'Net after cards';

  @override
  String get accountsManualNote =>
      'Balances come from what you record. Masrofy never connects to your bank or wallets.';

  @override
  String get accountsEmptyTitle => 'No accounts yet';

  @override
  String get accountsEmptyBody =>
      'Add cash, a wallet or a bank account to see where your money is.';

  @override
  String get accountsLoadError => 'Accounts could not be loaded';

  @override
  String get accountsArchivedSection => 'Archived accounts';

  @override
  String get addAccount => 'Add account';

  @override
  String get editAccount => 'Edit account';

  @override
  String get accountPresetsTitle => 'Start from';

  @override
  String get accountNameLabel => 'Account name';

  @override
  String get accountNameRequired => 'Enter a name up to 40 characters';

  @override
  String get accountKindFieldLabel => 'Account type';

  @override
  String get accountOpeningBalanceLabel => 'Opening balance';

  @override
  String get accountOpeningBalanceHelp =>
      'Balance before the first activity you record here';

  @override
  String get accountCardOpeningHelp =>
      'Enter what you owe as a negative number, e.g. -2500';

  @override
  String get accountCreditLimitLabel => 'Credit limit';

  @override
  String get accountIncludeInTotal => 'Include in total balance';

  @override
  String get accountIconLabel => 'Icon';

  @override
  String get accountColorLabel => 'Color';

  @override
  String get accountNoteLabel => 'Note (optional)';

  @override
  String get accountSecurityHint =>
      'Never enter card numbers, passwords or PINs.';

  @override
  String get accountSavedMessage => 'Account saved';

  @override
  String get accountArchiveAction => 'Archive';

  @override
  String get accountUnarchiveAction => 'Unarchive';

  @override
  String get accountArchivedMessage => 'Account archived. Its history is kept.';

  @override
  String get accountDeleteAction => 'Delete account';

  @override
  String accountDeleteConfirmTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get accountDeleteConfirmBody =>
      'Only accounts without any activity can be deleted.';

  @override
  String get accountDeletedMessage => 'Account deleted';

  @override
  String get accountKindCash => 'Cash';

  @override
  String get accountKindMobileWallet => 'Mobile wallet';

  @override
  String get accountKindBank => 'Bank account';

  @override
  String get accountKindDebitCard => 'Debit card';

  @override
  String get accountKindCreditCard => 'Credit card';

  @override
  String get accountKindSavings => 'Savings';

  @override
  String get accountKindOther => 'Other';

  @override
  String accountAvailableCredit(String amount) {
    return 'Available credit: $amount';
  }

  @override
  String accountOwedLabel(String amount) {
    return 'Owed: $amount';
  }

  @override
  String get accountExcludedFromTotal => 'Not in total';

  @override
  String get accountActivityTitle => 'Activity';

  @override
  String get accountActivityEmpty => 'No activity on this account yet';

  @override
  String get accountOpeningEntry => 'Opening balance';

  @override
  String get reconcileAction => 'Update balance';

  @override
  String reconcileTitle(String name) {
    return 'Real $name balance';
  }

  @override
  String get reconcileActualLabel => 'Actual balance now';

  @override
  String get reconcileReasonLabel => 'Reason (optional)';

  @override
  String get reconcileExplanation =>
      'We’ll record an adjustment for the difference so your history stays clear. It never counts as income or spending.';

  @override
  String get reconcileNoChange => 'The balance already matches';

  @override
  String get reconcileSavedMessage => 'Balance updated';

  @override
  String get transferModeLabel => 'Transfer';

  @override
  String get transferFromLabel => 'From account';

  @override
  String get transferToLabel => 'To account';

  @override
  String get transferAccountsRequired => 'Choose both accounts';

  @override
  String get transferSavedMessage => 'Transfer saved';

  @override
  String movementTransferTo(String name) {
    return 'Transfer to $name';
  }

  @override
  String movementTransferFrom(String name) {
    return 'Transfer from $name';
  }

  @override
  String get movementAdjustment => 'Balance adjustment';

  @override
  String get movementDeletedMessage => 'Entry deleted';

  @override
  String get unknownAccount => 'Unknown account';

  @override
  String get accountFailureSameAccount => 'Choose two different accounts';

  @override
  String get accountFailureArchived => 'This account is archived';

  @override
  String get accountFailureInUse =>
      'This account has activity. Archive it instead.';

  @override
  String get accountFailureSave => 'Could not save. Please try again.';

  @override
  String get dashboardTotalBalance => 'Total balance';

  @override
  String get dashboardSeeAll => 'See all';

  @override
  String get dashboardUpcomingTitle => 'Coming up';

  @override
  String get dashboardDebtsTitle => 'Debts';

  @override
  String get debtsOwedToMeTotal => 'Owed to you';

  @override
  String get debtsIOweTotal => 'You owe';

  @override
  String get debtsExplanation =>
      'Lending isn’t spending, and repayments aren’t income.';

  @override
  String get debtsEmptyTitle => 'No debts';

  @override
  String get debtsEmptyBody =>
      'Record money you lent or borrowed and track repayments.';

  @override
  String get debtsSettledSection => 'Settled';

  @override
  String get debtsLoadError => 'Debts could not be loaded';

  @override
  String get addDebt => 'Add debt';

  @override
  String get debtDirectionOwedToMe => 'I lent';

  @override
  String get debtDirectionIOwe => 'I borrowed';

  @override
  String get debtPersonLabel => 'Person';

  @override
  String get debtPersonRequired => 'Enter the person’s name';

  @override
  String get debtAmountLabel => 'Amount';

  @override
  String get debtAccountLabel => 'Money moved through';

  @override
  String get debtNoAccount => 'No account (record only)';

  @override
  String get debtDueDateLabel => 'Due date (optional)';

  @override
  String get debtNoDueDate => 'No due date';

  @override
  String get debtNoteLabel => 'Note (optional)';

  @override
  String debtRemaining(String amount) {
    return '$amount left';
  }

  @override
  String get debtSettled => 'Fully repaid';

  @override
  String debtDueOn(String date) {
    return 'Due $date';
  }

  @override
  String get debtOverdue => 'Overdue';

  @override
  String get debtRecordRepayment => 'Record repayment';

  @override
  String get debtAddMore => 'Add amount';

  @override
  String debtRepaymentTooHigh(String amount) {
    return 'More than what is left ($amount)';
  }

  @override
  String get debtHistoryTitle => 'History';

  @override
  String get debtEntryHasRepayments =>
      'Delete repayments first: more would be repaid than was owed';

  @override
  String get debtEntryDeleteConfirmBody =>
      'Only this entry is removed from the history, along with its effect on the account balance.';

  @override
  String get debtEntryLent => 'Lent';

  @override
  String get debtEntryBorrowed => 'Borrowed';

  @override
  String get debtEntryRepayment => 'Repayment';

  @override
  String get debtDeleteConfirmBody =>
      'This removes the debt, its history and its effect on your account balances.';

  @override
  String get debtSavedMessage => 'Saved';

  @override
  String get debtDeletedMessage => 'Debt deleted';

  @override
  String get goalsVirtualNote =>
      'Goals are virtual: adding to a goal doesn’t move money between your accounts.';

  @override
  String get goalsEmptyTitle => 'No goals yet';

  @override
  String get goalsEmptyBody =>
      'A new phone, a trip or an emergency fund — set a goal and follow your progress.';

  @override
  String get goalsLoadError => 'Goals could not be loaded';

  @override
  String get goalsReachedSection => 'Reached goals';

  @override
  String get addGoal => 'Add goal';

  @override
  String get editGoal => 'Edit goal';

  @override
  String get goalNameLabel => 'Goal name';

  @override
  String get goalNameRequired => 'Enter a goal name';

  @override
  String get goalTargetLabel => 'Target amount';

  @override
  String get goalDeadlineLabel => 'Target date (optional)';

  @override
  String get goalNoDeadline => 'No target date';

  @override
  String get goalLinkedAccountLabel => 'Money is kept in (optional)';

  @override
  String goalSavedOf(String saved, String target) {
    return '$saved of $target';
  }

  @override
  String get goalReached => 'Goal reached';

  @override
  String goalMonthlyNeeded(String amount) {
    return 'Save $amount a month to get there';
  }

  @override
  String get goalContribute => 'Add money';

  @override
  String get goalWithdraw => 'Withdraw';

  @override
  String goalWithdrawTooHigh(String amount) {
    return 'You can withdraw up to $amount';
  }

  @override
  String get goalDeleteConfirmBody =>
      'This removes the goal and its history. Account balances are not affected.';

  @override
  String get goalSavedMessage => 'Goal saved';

  @override
  String get goalDeletedMessage => 'Goal deleted';

  @override
  String get billsExplanation =>
      'Reminders record nothing. When you pay, tap “Mark paid” and it’s saved as a transaction.';

  @override
  String get billsEmptyTitle => 'No bills yet';

  @override
  String get billsEmptyBody =>
      'Add rent, internet, electricity, installments or your salary.';

  @override
  String get billsLoadError => 'Bills could not be loaded';

  @override
  String get billsInactiveSection => 'Paused or finished';

  @override
  String get addBill => 'Add bill';

  @override
  String get editBill => 'Edit bill';

  @override
  String get billTitleLabel => 'Name';

  @override
  String get billTitleRequired => 'Enter a name';

  @override
  String get billAmountLabel => 'Expected amount';

  @override
  String get billVariableAmount => 'Amount changes each time';

  @override
  String get billFrequencyLabel => 'Repeats';

  @override
  String get billFrequencyWeekly => 'Weekly';

  @override
  String get billFrequencyMonthly => 'Monthly';

  @override
  String get billFrequencyYearly => 'Yearly';

  @override
  String get billFirstDueLabel => 'First due date';

  @override
  String get billOccurrenceLimitLabel =>
      'Number of payments (installments, optional)';

  @override
  String get billOccurrenceLimitInvalid => 'Enter a number from 1 to 600';

  @override
  String get billDueToday => 'Due today';

  @override
  String billDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days days',
      one: 'Tomorrow',
    );
    return '$_temp0';
  }

  @override
  String billOverdueBy(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days overdue',
      one: '1 day overdue',
    );
    return '$_temp0';
  }

  @override
  String get billMarkPaid => 'Mark paid';

  @override
  String get billMarkReceived => 'Mark received';

  @override
  String get billSkip => 'Skip this one';

  @override
  String get billPause => 'Pause';

  @override
  String get billResume => 'Resume';

  @override
  String get billPaused => 'Paused';

  @override
  String get billFinished => 'Finished';

  @override
  String get billPaidMessage => 'Saved as a transaction';

  @override
  String get billSkippedMessage => 'Skipped';

  @override
  String billPayTitle(String name) {
    return 'Pay $name';
  }

  @override
  String billPaidCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paid $count times',
      one: 'Paid once',
      zero: 'Not paid yet',
    );
    return '$_temp0';
  }

  @override
  String get billDeleteConfirmBody =>
      'Payments already recorded stay in your history.';

  @override
  String get billSavedMessage => 'Bill saved';

  @override
  String get billDeletedMessage => 'Bill deleted';

  @override
  String get planBudgets => 'Budgets';

  @override
  String get planBills => 'Bills';

  @override
  String get planGoals => 'Goals';

  @override
  String get planDebts => 'Debts';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDateLabel => 'Date';

  @override
  String get activityTransactions => 'Transactions';

  @override
  String get activityTransfers => 'Transfers';

  @override
  String get activityTransfersEmpty => 'No transfers or adjustments yet';

  @override
  String get activityTransfersBody =>
      'Transfers between your accounts and adjustments only change balances; they never count as income or spending.';

  @override
  String get billReminderTitle => 'Bill reminder';

  @override
  String billReminderWhen(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'tomorrow',
      zero: 'today',
    );
    return '$_temp0';
  }

  @override
  String billReminderBody(String name, String when) {
    return '$name is due $when';
  }

  @override
  String billReminderBodyGeneric(String when) {
    return 'A payment is due $when';
  }

  @override
  String get notificationChannelBills => 'Bill reminders';

  @override
  String get settingsRemindersTitle => 'Reminders';

  @override
  String get billRemindersToggle => 'Bill reminders';

  @override
  String get billRemindersSubtitle =>
      'A notification before each bill or circle turn is due. Amounts are never shown.';

  @override
  String get billReminderDaysLabel => 'When';

  @override
  String billReminderDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days before',
      one: '1 day before',
      zero: 'On the due day',
    );
    return '$_temp0';
  }

  @override
  String get billReminderHourLabel => 'Time';

  @override
  String get billRemindersPermissionDenied =>
      'Notifications are turned off in your phone settings. Turn them on to get reminders.';

  @override
  String get billRemindersPrivacyNote =>
      'When app lock or hide amounts is on, reminders don’t show the bill name.';

  @override
  String get backupProtectTitle => 'Protect your backup';

  @override
  String get backupProtectBody =>
      'The backup holds all your financial data and the names in Debts. With a password it is encrypted, so only you can open it.';

  @override
  String get backupPassphraseLabel => 'Password';

  @override
  String get backupPassphraseConfirmLabel => 'Repeat password';

  @override
  String get backupPassphraseTooShort => 'At least 8 characters';

  @override
  String get backupPassphraseMismatch => 'Passwords don’t match';

  @override
  String get backupPassphraseForgetWarning =>
      'If you forget this password, the backup can’t be restored. Masrofy doesn’t keep it anywhere.';

  @override
  String get backupEncryptAndSave => 'Encrypt and save';

  @override
  String get backupSaveWithoutPassword => 'Save without a password';

  @override
  String get backupEnterPassphraseTitle => 'This backup is password-protected';

  @override
  String get backupWrongPassphrase => 'Wrong password, or the file was changed';

  @override
  String get backupShowPassphrase => 'Show password';

  @override
  String get backupHidePassphrase => 'Hide password';

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get settingsImportCsvTitle => 'Import transactions (CSV)';

  @override
  String get settingsImportCsvSubtitle => 'From a bank or another app’s export';

  @override
  String get csvImportTitle => 'Import from CSV';

  @override
  String get csvImportIntro =>
      'Choose what each column means and check the preview. Nothing is saved until you tap Import.';

  @override
  String get csvImportAccountLabel => 'Add to account';

  @override
  String get csvImportHasHeader => 'First row is column names';

  @override
  String get csvImportDateColumn => 'Date column';

  @override
  String get csvImportDateFormat => 'Date format';

  @override
  String get csvImportAmountMode => 'How amounts are written';

  @override
  String get csvImportAmountColumn => 'Amount column';

  @override
  String get csvImportMoneyOutColumn => 'Money out column';

  @override
  String get csvImportMoneyInColumn => 'Money in column';

  @override
  String get csvImportNoteColumn => 'Note column (optional)';

  @override
  String get csvImportCategoryColumn => 'Category column (optional)';

  @override
  String get csvImportCategoryHint =>
      'Rows whose category isn’t found go to \"Other\".';

  @override
  String get csvImportColumnNone => 'None';

  @override
  String csvImportColumnNumber(int number) {
    return 'Column $number';
  }

  @override
  String get csvImportModeSigned => 'One column: minus is an expense';

  @override
  String get csvImportModeDebitCredit => 'Two columns: money out / money in';

  @override
  String get csvImportModeAllExpenses => 'One column: all expenses';

  @override
  String get csvImportModeAllIncome => 'One column: all income';

  @override
  String csvImportReadyCount(int count) {
    return 'Ready: $count';
  }

  @override
  String csvImportDuplicateCount(int count) {
    return 'Already saved: $count';
  }

  @override
  String csvImportInvalidCount(int count) {
    return 'Can’t read: $count';
  }

  @override
  String get csvImportDuplicateNote =>
      'Rows matching a saved transaction (same day, amount, type and account) are skipped.';

  @override
  String get csvImportSaveFailed =>
      'Couldn’t save. Nothing was imported; try again.';

  @override
  String csvImportMoreRows(int count) {
    return 'And $count more rows';
  }

  @override
  String get csvImportStatusReady => 'Will be added';

  @override
  String get csvImportStatusDuplicate => 'Already saved';

  @override
  String get csvImportIssueDate => 'Date not understood';

  @override
  String get csvImportIssueAmount => 'Amount not understood';

  @override
  String get csvImportIssueZero => 'No amount';

  @override
  String get csvImportIssueBoth => 'Both money in and out are filled';

  @override
  String get csvImportIssueCategory => 'No category to use';

  @override
  String csvImportLine(int number) {
    return 'Line $number';
  }

  @override
  String csvImportAction(int count) {
    return 'Import $count';
  }

  @override
  String csvImportConfirmTitle(int count) {
    return 'Add $count transactions?';
  }

  @override
  String get csvImportConfirmBody =>
      'They’ll appear in your activity like any other transaction and you can edit or delete them later.';

  @override
  String csvImportDone(int count) {
    return 'Imported $count transactions';
  }

  @override
  String get csvImportTooLarge => 'This file is too large (2 MB max).';

  @override
  String get csvImportTooManyRows =>
      'This file has more than 5,000 rows. Split it and import each part.';

  @override
  String get csvImportInvalidFile => 'Choose a .csv file.';

  @override
  String get csvImportUnreadable =>
      'This file couldn’t be read as CSV. Save it as \"CSV UTF-8\" and try again.';

  @override
  String get csvImportPickAnother => 'Choose another file';

  @override
  String get activityCalendar => 'Calendar';

  @override
  String get calendarPreviousMonth => 'Previous month';

  @override
  String get calendarNextMonth => 'Next month';

  @override
  String get calendarIncome => 'Income';

  @override
  String get calendarExpenses => 'Expenses';

  @override
  String get calendarNet => 'Net';

  @override
  String get calendarToday => 'Today';

  @override
  String get calendarOverdue => 'Overdue';

  @override
  String get calendarBillDue => 'Due';

  @override
  String get calendarBillPaid => 'Paid';

  @override
  String get calendarBillSkipped => 'Skipped';

  @override
  String get calendarNothingThisDay => 'Nothing on this day';

  @override
  String calendarSemanticsExpense(String amount) {
    return 'spent $amount';
  }

  @override
  String calendarSemanticsIncome(String amount) {
    return 'received $amount';
  }

  @override
  String calendarSemanticsBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bills due',
      one: '1 bill due',
    );
    return '$_temp0';
  }

  @override
  String get transactionRefundToggle => 'This is a refund';

  @override
  String get transactionRefundHint =>
      'Money back for something you bought. It lowers this category’s spending and isn’t counted as income.';

  @override
  String get transactionTypeRefund => 'Refund';

  @override
  String get transactionDuplicate => 'Duplicate';

  @override
  String get transactionRecordRefund => 'Record a refund';

  @override
  String get budgetCadenceMonthly => 'Monthly';

  @override
  String get budgetCadenceWeekly => 'Weekly';

  @override
  String get budgetCadenceCustom => 'Dates';

  @override
  String get budgetCadenceMonthlyHint => 'A limit for this month.';

  @override
  String get budgetCadenceWeeklyHint =>
      'The same limit every week, starting this week.';

  @override
  String get budgetCadenceCustomHint =>
      'One limit for the dates you choose, e.g. a trip or Ramadan.';

  @override
  String get budgetPickDates => 'Choose dates';

  @override
  String get budgetDatesRequired => 'Choose the dates';

  @override
  String budgetWeeklyWindow(String range) {
    return 'Weekly · $range';
  }

  @override
  String budgetCustomWindow(String range) {
    return 'Dates · $range';
  }

  @override
  String get receiptAdd => 'Add receipt photo';

  @override
  String get receiptTakePhoto => 'Take a photo';

  @override
  String get receiptChoosePhoto => 'Choose from photos';

  @override
  String get receiptReplace => 'Replace';

  @override
  String get receiptRemove => 'Remove';

  @override
  String get receiptOpen => 'Open receipt photo';

  @override
  String get receiptTitle => 'Receipt';

  @override
  String get receiptAttached => 'Has a receipt photo';

  @override
  String get receiptNotOnDevice => 'The receipt photo isn’t on this phone';

  @override
  String get receiptTooLarge => 'This photo is too large';

  @override
  String get receiptSaveFailed => 'Couldn’t save the photo';

  @override
  String get receiptBackupNote =>
      'Receipt photos stay on this phone and aren’t included in backups.';

  @override
  String get budgetAlertsToggle => 'Budget alerts';

  @override
  String get budgetAlertsSubtitle =>
      'When a budget is 80% used and when it’s exceeded';

  @override
  String get notificationChannelBudgets => 'Budget alerts';

  @override
  String get budgetAlertNearlyTitle => 'Budget almost used';

  @override
  String get budgetAlertExceededTitle => 'Budget exceeded';

  @override
  String budgetAlertNearlyBody(String category) {
    return '$category: 80% used';
  }

  @override
  String budgetAlertExceededBody(String category) {
    return '$category: over the limit';
  }

  @override
  String get budgetAlertNearlyBodyGeneric => 'One of your budgets is 80% used';

  @override
  String get budgetAlertExceededBodyGeneric =>
      'One of your budgets is over the limit';

  @override
  String get insightsTitle => 'Insights';

  @override
  String get insightsSeeReports => 'Reports';

  @override
  String insightCategoryUp(String category, int percent) {
    return '$category: $percent% more than the same days last month';
  }

  @override
  String insightCategoryDown(String category, int percent) {
    return '$category: $percent% less than the same days last month';
  }

  @override
  String insightPaceUp(int percent) {
    return 'You’ve spent $percent% more than by this day last month';
  }

  @override
  String insightPaceDown(int percent) {
    return 'You’ve spent $percent% less than by this day last month';
  }

  @override
  String insightTopCategoryWeek(String category, String amount) {
    return 'Most of your spending this week: $category ($amount)';
  }

  @override
  String insightNoSpendDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0 with no spending this month';
  }

  @override
  String get demoDataTry => 'Try with sample data';

  @override
  String get demoDataLoaded =>
      'Sample data added. Look around, then remove it from Home or Settings.';

  @override
  String get demoDataNotEmpty =>
      'Sample data can only be added before you record anything.';

  @override
  String get demoDataFailed => 'Something went wrong with the sample data';

  @override
  String get demoDataBanner =>
      'You’re exploring sample data, not your own money.';

  @override
  String get demoDataRemoveTitle => 'Remove sample data';

  @override
  String get demoDataRemoveSubtitle => 'Removes only the sample records';

  @override
  String get demoDataRemoveBody =>
      'This removes the sample accounts, transactions, budgets, bill, goal and debt, and any payments recorded for the sample bill. Anything you added yourself stays.';

  @override
  String get demoDataRemoveAction => 'Remove';

  @override
  String get demoDataRemoved => 'Sample data removed';

  @override
  String demoDataRemovedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sample accounts were kept',
      one: '1 sample account was kept',
    );
    return 'Sample data removed. $_temp0 because you used it for your own records.';
  }

  @override
  String get tourSemanticsLabel => 'App tour';

  @override
  String tourProgress(int current, int total) {
    return '$current/$total';
  }

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourBack => 'Back';

  @override
  String get tourNext => 'Next';

  @override
  String get tourDone => 'Got it';

  @override
  String get tourWelcomeTitle => 'Welcome to Masrofy';

  @override
  String get tourWelcomeBody =>
      'A quick look at the main parts of the app. It takes less than a minute, and you can replay it from Settings.';

  @override
  String get tourAddTitle => 'Add money in or out';

  @override
  String get tourAddBody =>
      'Record an expense, income or a transfer between your accounts. You can attach a receipt photo too.';

  @override
  String get tourHomeTitle => 'Home';

  @override
  String get tourHomeBody =>
      'Your total balance, this month at a glance, short insights and bills due soon.';

  @override
  String get tourActivityTitle => 'Activity';

  @override
  String get tourActivityBody =>
      'Every transaction with search and filters, a month calendar, and your transfers.';

  @override
  String get tourAccountsTitle => 'Accounts';

  @override
  String get tourAccountsBody =>
      'Cash, Vodafone Cash, InstaPay, bank and cards. Balances are entered by you; no bank login, ever.';

  @override
  String get tourPlanTitle => 'Plan';

  @override
  String get tourPlanBody =>
      'Budgets (monthly, weekly or for dates you choose), bills and installments, savings goals, and money owed.';

  @override
  String get tourReportsTitle => 'Reports';

  @override
  String get tourReportsBody =>
      'Where your money goes, by category and over time. Export to Excel or PDF.';

  @override
  String get tourSettingsTitle => 'Settings';

  @override
  String get tourSettingsBody =>
      'Backups (with a password), bill reminders and budget alerts, app lock, hiding amounts, and CSV import.';

  @override
  String get tourDoneTitle => 'You’re all set';

  @override
  String get tourDoneBody =>
      'Start by adding your first expense, or try the app with sample data from Home.';

  @override
  String get tourReplayTitle => 'App tour';

  @override
  String get tourReplaySubtitle =>
      'Show the highlights of the main screen again';

  @override
  String get splitToggle => 'Split across categories';

  @override
  String get splitToggleHint =>
      'For one payment that covers several things, like a supermarket bill.';

  @override
  String get splitBillPaymentHint =>
      'A bill payment can’t be split, or the bill would show as unpaid again.';

  @override
  String get splitAddPart => 'Add category';

  @override
  String get splitRemovePart => 'Remove this part';

  @override
  String get splitLeftToAssign => 'Left to assign:';

  @override
  String get splitOverBy => 'More than the total by';

  @override
  String get splitBalanced => 'The parts add up to the total';

  @override
  String get splitMustMatch => 'The parts must add up to the total amount';

  @override
  String get splitBadge => 'Split purchase';

  @override
  String splitDetailsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Split into $count categories',
    );
    return '$_temp0';
  }

  @override
  String get splitTotal => 'Total';

  @override
  String get settingsLicensesTitle => 'Open-source licenses';

  @override
  String get settingsLicensesSubtitle => 'Libraries Masrofy is built with';

  @override
  String get feedbackSectionTitle => 'Sound and vibration';

  @override
  String get feedbackSoundsTitle => 'Interface sounds';

  @override
  String get feedbackSoundsSubtitle =>
      'A short sound when you save, delete or hit an error. Follows your device volume and silent mode.';

  @override
  String get feedbackHapticsTitle => 'Vibration';

  @override
  String get feedbackHapticsSubtitle =>
      'A light tap with your choices and results.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String historyResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String historyFiltersActive(int count) {
    return 'Filters ($count)';
  }

  @override
  String get datePresetThisWeek => 'This week';

  @override
  String get datePresetThisMonth => 'This month';

  @override
  String get datePresetLastMonth => 'Last month';

  @override
  String get commonClearSearch => 'Clear search';

  @override
  String get commonClearDates => 'Clear dates';

  @override
  String dayNetSemantics(String amount) {
    return 'Day net $amount';
  }

  @override
  String iconOptionName(String icon) {
    String _temp0 = intl.Intl.selectLogic(
      icon,
      {
        'payments': 'Cash',
        'phone_android': 'Phone',
        'phone': 'Phone',
        'bolt': 'Instant transfer',
        'account_balance': 'Bank',
        'credit_card': 'Card',
        'savings': 'Piggy bank',
        'wallet': 'Wallet',
        'work': 'Work',
        'home': 'Home',
        'star': 'Star',
        'laptop': 'Laptop',
        'flight': 'Travel',
        'shield': 'Emergency',
        'ring': 'Occasion',
        'school': 'Education',
        'car': 'Car',
        'other': 'Icon',
      },
    );
    return '$_temp0';
  }

  @override
  String colorOptionName(String color) {
    String _temp0 = intl.Intl.selectLogic(
      color,
      {
        'teal': 'Teal',
        'red': 'Red',
        'purple': 'Purple',
        'green': 'Green',
        'orange': 'Orange',
        'violet': 'Violet',
        'blue': 'Blue',
        'cyan': 'Cyan',
        'grey': 'Grey',
        'brown': 'Brown',
        'other': 'Color',
      },
    );
    return '$_temp0';
  }

  @override
  String goalReachedCelebration(String name) {
    return 'Congratulations! You reached your goal: $name';
  }

  @override
  String debtSettledCelebration(String name) {
    return 'Debt with $name is fully settled';
  }

  @override
  String get commonDeleteFailed =>
      'Could not delete. Nothing changed, try again.';

  @override
  String get commonUndoFailed => 'Could not undo the deletion.';

  @override
  String budgetsCopyPrevious(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copy $count budgets from last month',
      one: 'Copy last month\'s budget',
    );
    return '$_temp0';
  }

  @override
  String budgetsCopiedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count budgets copied',
      one: '1 budget copied',
      zero: 'No budgets were copied',
    );
    return '$_temp0';
  }

  @override
  String get budgetFailureSave => 'Could not save the budget. Try again.';

  @override
  String get accountUnarchivedMessage => 'Account restored';

  @override
  String get reportsOtherCategories => 'Other';

  @override
  String get reportsNetLabel => 'Net';

  @override
  String get reportsDailyAverageLabel => 'Daily average';

  @override
  String get reportsTransactionsLabel => 'Transactions';

  @override
  String get reportsHighestExpenseLabel => 'Highest expense';

  @override
  String get reportsTopCategoryLabel => 'Top category';

  @override
  String reportsMoreThanPrevious(int percent) {
    return '$percent% more than the same days of the previous period';
  }

  @override
  String reportsLessThanPrevious(int percent) {
    return '$percent% less than the same days of the previous period';
  }

  @override
  String get reportsSameAsPrevious => 'Same as the previous period';

  @override
  String get reportsNoPreviousSpending =>
      'No spending in the previous period to compare with';

  @override
  String reportsIncomeRatio(int percentage) {
    return '$percentage% of income';
  }

  @override
  String budgetLeft(String amount) {
    return '$amount left';
  }

  @override
  String budgetOverBy(String amount) {
    return 'Over by $amount';
  }

  @override
  String get relativeToday => 'Today';

  @override
  String get relativeYesterday => 'Yesterday';

  @override
  String get outlookTodayTitle => 'You can spend today';

  @override
  String outlookUntil(String date) {
    return 'So your money lasts until $date';
  }

  @override
  String outlookOfToday(String amount) {
    return 'of $amount for today';
  }

  @override
  String outlookOverToday(String amount) {
    return '$amount over today’s share';
  }

  @override
  String get outlookShortTitle => 'Bills ahead need more than you have';

  @override
  String outlookShortBody(String amount, String date) {
    return '$amount short until $date';
  }

  @override
  String get outlookPageTitle => 'Your money ahead';

  @override
  String get outlookHowTitle => 'How is this worked out?';

  @override
  String get outlookSpendable => 'Money you can spend';

  @override
  String get outlookSpendableHint =>
      'Without savings accounts and credit cards';

  @override
  String get outlookCommitted => 'Payments still to make';

  @override
  String get outlookFree => 'Left for you';

  @override
  String outlookDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Over $count days',
      one: 'Over 1 day',
    );
    return '$_temp0';
  }

  @override
  String outlookUntilIncome(String title) {
    return 'Until the day before your next $title';
  }

  @override
  String get outlookUntilMonthEnd => 'Until the end of the month';

  @override
  String get outlookDailyShare => 'Share per day';

  @override
  String get outlookSpentToday => 'Spent today';

  @override
  String outlookExpectedLeft(String amount, String date) {
    return 'At your usual pace you’ll have about $amount left on $date';
  }

  @override
  String outlookExpectedShort(String amount, String date) {
    return 'At your usual pace you’ll be about $amount short by $date';
  }

  @override
  String get outlookTimelineTitle => 'The next 30 days';

  @override
  String get outlookTimelineHint =>
      'What is left after each bill or income, before everyday spending.';

  @override
  String get outlookTimelineEmpty =>
      'Add your bills and salary to make this more accurate.';

  @override
  String outlookBalanceAfter(String amount) {
    return '$amount left';
  }

  @override
  String outlookShortageWarning(String date, String title) {
    return 'On $date there won’t be enough for $title';
  }

  @override
  String get outlookOverdue => 'Overdue';

  @override
  String historyShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count results',
      one: 'Show 1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String budgetSpentOf(String spent, String budget) {
    return '$spent spent of $budget';
  }

  @override
  String get settingsHelpTitle => 'Help';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get quickEntryLabel => 'Write it in one line';

  @override
  String get quickEntryHint => 'coffee 45 cash yesterday';

  @override
  String get categoryPickerAll => 'All';

  @override
  String get categoryPickerTitle => 'Choose a category';

  @override
  String get repeatEntriesLabel => 'Repeat';

  @override
  String get transactionOtherDay => 'Another day';

  @override
  String get dailyReminderTitle => 'Did you spend anything today?';

  @override
  String get dailyReminderBody =>
      'Write it in one line before you forget, like \"coffee 45 cash\".';

  @override
  String get dailyReminderToggle => 'Daily reminder to record';

  @override
  String get dailyReminderSubtitle => 'Only on days when nothing was recorded.';

  @override
  String get notificationChannelDaily => 'Daily reminder';

  @override
  String backupLastSaved(String date) {
    return 'Last backup: $date';
  }

  @override
  String backupReminderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries exist only on this phone',
    );
    return '$_temp0';
  }

  @override
  String get backupReminderBody =>
      'If the phone is lost or replaced, there is no other copy. Save a file somewhere safe.';

  @override
  String get backupReminderSave => 'Save a backup';

  @override
  String get backupReminderLater => 'Later';

  @override
  String get balanceHistoryTitle => 'Your money over time';

  @override
  String balanceHistoryUp(String amount, String month) {
    return 'Up $amount since $month';
  }

  @override
  String balanceHistoryDown(String amount, String month) {
    return 'Down $amount since $month';
  }

  @override
  String balanceHistorySame(String month) {
    return 'The same as in $month';
  }

  @override
  String get monthReviewTitle => 'Month in review';

  @override
  String monthReviewReady(String month) {
    return 'Your $month in review is ready';
  }

  @override
  String get monthReviewReadyHint =>
      'What you spent, on what, and what changed';

  @override
  String get monthReviewEmptyTitle => 'No review for this month';

  @override
  String get monthReviewEmptyBody =>
      'Too little was recorded in it. A review needs at least five entries.';

  @override
  String get monthReviewSpent => 'You spent';

  @override
  String monthReviewMoreThanBefore(String amount) {
    return '$amount more than the month before';
  }

  @override
  String monthReviewLessThanBefore(String amount) {
    return '$amount less than the month before';
  }

  @override
  String get monthReviewSameAsBefore => 'Exactly the same as the month before';

  @override
  String monthReviewKept(String left, String income) {
    return 'You kept $left of $income income';
  }

  @override
  String monthReviewOverIncome(String over, String income) {
    return 'You spent $over more than your income ($income)';
  }

  @override
  String get monthReviewWhere => 'Where the money went';

  @override
  String get monthReviewMoments => 'What stood out';

  @override
  String get monthReviewBiggestExpense => 'Biggest purchase';

  @override
  String get monthReviewBiggestDay => 'Your most expensive day';

  @override
  String monthReviewRisen(String category) {
    return '$category went up';
  }

  @override
  String monthReviewFallen(String category) {
    return '$category went down';
  }

  @override
  String monthReviewQuietDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days without spending',
      one: '1 day without spending',
    );
    return '$_temp0';
  }

  @override
  String get monthReviewQuietDaysHint => 'Days with no recorded spending';

  @override
  String get shortcutAddExpense => 'Add expense';

  @override
  String get shortcutAddIncome => 'Add income';

  @override
  String get addCircle => 'Add money circle';

  @override
  String get circleExplanation =>
      'A money circle is neither spending nor income: what you pay stays yours until you collect it.';

  @override
  String get circleNameLabel => 'Circle name';

  @override
  String get circleNameRequired => 'Enter a name';

  @override
  String get circleInstallmentLabel => 'You pay each turn';

  @override
  String get circleTurnCountLabel => 'Number of turns';

  @override
  String get circleMyTurnLabel => 'Which turn is yours';

  @override
  String get circleStartLabel => 'Date of the first turn';

  @override
  String get circleTurnsPaidLabel => 'Turns you already paid';

  @override
  String get circleTurnsPaidHint =>
      'Recorded without changing your account balances.';

  @override
  String circlePayoutOn(String amount, String date) {
    return 'You collect $amount on $date';
  }

  @override
  String circleCollected(String amount) {
    return 'You collected $amount';
  }

  @override
  String circleProgress(int paid, int total) {
    return 'Paid $paid of $total';
  }

  @override
  String circleNextTurn(String date) {
    return 'Next turn $date';
  }

  @override
  String circleTurnLate(String date) {
    return 'Due since $date';
  }

  @override
  String circlePayTurn(int turn) {
    return 'Record turn $turn';
  }

  @override
  String get circleCollect => 'I collected the pot';

  @override
  String circleHoldsYours(String amount) {
    return 'It holds $amount of yours';
  }

  @override
  String circleYouOwe(String amount) {
    return 'You still owe it $amount';
  }

  @override
  String get circleFinished => 'Finished';

  @override
  String get circleEntryPayment => 'Circle turn paid';

  @override
  String get circleEntryPayout => 'Circle pot collected';

  @override
  String circleTurnsSemantics(int paid, int total, int mine) {
    return 'Paid $paid of $total turns; yours is turn $mine';
  }

  @override
  String get circleSavedMessage => 'Money circle saved';

  @override
  String get circleDeletedMessage => 'Money circle deleted';

  @override
  String get circleDeleteConfirmBody =>
      'This removes the circle, its history and its effect on your account balances.';

  @override
  String get circleReminderTitle => 'Money circle reminder';

  @override
  String circleReminderPayout(String name, String when) {
    return '$name: you collect $when';
  }

  @override
  String circleReminderGeneric(String when) {
    return 'Your circle has a date $when';
  }

  @override
  String outlookUntilCircle(String title) {
    return 'Until the day before you collect $title';
  }
}
