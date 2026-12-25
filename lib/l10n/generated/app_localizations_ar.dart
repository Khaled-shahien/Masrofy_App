// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'مصروفي';

  @override
  String get settingsAboutDescription =>
      'متتبع فلوس محلي وخاص: حسابات، مصاريف، ميزانيات، فواتير، أهداف، ديون وتقارير.';

  @override
  String get dashboardTab => 'الرئيسية';

  @override
  String get historyTab => 'السجل';

  @override
  String get reportsTab => 'التقارير';

  @override
  String get dashboardEmptyTitle => 'لا توجد معاملات حتى الآن';

  @override
  String get dashboardEmptyBody => 'ستظهر ملخصات اليوم والأسبوع والشهر هنا.';

  @override
  String get historyEmptyTitle => 'السجل فارغ';

  @override
  String get historyEmptyBody => 'ستظهر المعاملات مرتبة حسب التاريخ.';

  @override
  String get reportsEmptyTitle => 'لا توجد بيانات للتقارير';

  @override
  String get reportsEmptyBody => 'ستظهر الرسوم البيانية بعد تسجيل معاملات.';

  @override
  String get budgetsEmptyTitle => 'لا توجد ميزانيات';

  @override
  String get budgetsEmptyBody => 'ستظهر الميزانيات الشهرية لكل تصنيف هنا.';

  @override
  String get budget => 'الميزانية';

  @override
  String get addBudget => 'إضافة ميزانية';

  @override
  String get editBudget => 'تعديل الميزانية';

  @override
  String get deleteBudget => 'حذف الميزانية';

  @override
  String budgetMonthLabel(Object month) {
    return '$month';
  }

  @override
  String get budgetPreviousMonth => 'الشهر السابق';

  @override
  String get budgetNextMonth => 'الشهر التالي';

  @override
  String get budgetCategoryLabel => 'التصنيف';

  @override
  String get budgetCategoryRequired => 'اختر التصنيف';

  @override
  String get budgetAmountLabel => 'مبلغ الميزانية';

  @override
  String get budgetAmountRequired => 'أدخل مبلغ ميزانية أكبر من صفر';

  @override
  String get budgetNoteLabel => 'ملاحظة';

  @override
  String get budgetRemaining => 'المتبقي';

  @override
  String get budgetExceeded => 'تم تجاوز الميزانية';

  @override
  String get budgetApproachingLimit => 'قريب من الحد';

  @override
  String get budgetSafe => 'ضمن الحد';

  @override
  String get budgetSavedMessage => 'تم حفظ الميزانية';

  @override
  String get budgetDeletedMessage => 'تم حذف الميزانية';

  @override
  String get budgetsLoadError => 'تعذر تحميل الميزانيات';

  @override
  String get budgetsLoadErrorBody =>
      'تعذر تحديث بيانات الميزانيات. حاول مرة أخرى.';

  @override
  String get budgetDuplicateValidation =>
      'يوجد ميزانية لهذا التصنيف في الشهر المحدد بالفعل';

  @override
  String get budgetExpenseCategoryValidation => 'اختر تصنيف مصروف متاح';

  @override
  String get budgetNoExpenseCategories => 'لا توجد تصنيفات مصروفات متاحة';

  @override
  String get budgetHiddenCategory => 'تصنيف مخفي';

  @override
  String get budgetCategoryUnavailable => 'تصنيف غير متاح';

  @override
  String budgetDeleteConfirmation(Object categoryName) {
    return 'هل تريد حذف ميزانية $categoryName؟';
  }

  @override
  String budgetProgressSemantics(Object categoryName, Object percentage) {
    return 'تم استخدام $percentage% من ميزانية $categoryName';
  }

  @override
  String get startupLoadingTitle => 'جارٍ تشغيل مصروفي';

  @override
  String get startupLoadingBody => 'يتم تجهيز بياناتك المحلية بأمان.';

  @override
  String get startupFailureTitle => 'تعذر بدء التطبيق';

  @override
  String get startupFailureBody =>
      'حدث خطأ أثناء إعداد البيانات المحلية. حاول مرة أخرى.';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get languageSectionTitle => 'اللغة';

  @override
  String get themeSectionTitle => 'المظهر';

  @override
  String get themeModeSystem => 'حسب النظام';

  @override
  String get themeModeLight => 'فاتح';

  @override
  String get themeModeDark => 'داكن';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'الإنجليزية';

  @override
  String get addTransaction => 'إضافة';

  @override
  String get addTransactionTitle => 'إضافة معاملة';

  @override
  String get editTransactionTitle => 'تعديل المعاملة';

  @override
  String get saveTransaction => 'حفظ المعاملة';

  @override
  String get updateTransaction => 'تحديث المعاملة';

  @override
  String get transactionSavedMessage => 'تم حفظ المعاملة';

  @override
  String get transactionUpdatedMessage => 'تم تحديث المعاملة';

  @override
  String get transactionTypeExpenseForm => 'مصروف';

  @override
  String get transactionTypeIncomeForm => 'دخل';

  @override
  String get transactionTypeLabel => 'النوع';

  @override
  String get transactionAmountLabel => 'المبلغ';

  @override
  String get transactionAmountRequired => 'أدخل مبلغًا صحيحًا';

  @override
  String get transactionCategoryLabel => 'التصنيف';

  @override
  String get transactionCategoryRequired => 'اختر التصنيف';

  @override
  String get transactionUnknownCategoryValidation => 'اختر تصنيفًا متاحًا';

  @override
  String get transactionCategoryTypeValidation =>
      'اختر تصنيفًا مناسبًا لنوع المعاملة';

  @override
  String get transactionPersonLabel => 'اسم الشخص';

  @override
  String get transactionWalletLabel => 'الحساب';

  @override
  String get transactionNoteLabel => 'ملاحظة';

  @override
  String get transactionDeleteTooltip => 'حذف المعاملة';

  @override
  String get transactionDeleteConfirmation => 'هل تريد حذف هذه المعاملة؟';

  @override
  String get transactionDetailsTitle => 'تفاصيل المعاملة';

  @override
  String get transactionSearchLabel => 'بحث في المعاملات';

  @override
  String get transactionFiltersTitle => 'الفلاتر';

  @override
  String get transactionAllTypes => 'كل الأنواع';

  @override
  String get transactionAllCategories => 'كل التصنيفات';

  @override
  String get transactionAllWallets => 'كل الحسابات';

  @override
  String get transactionClearFilters => 'مسح الفلاتر';

  @override
  String get transactionDateRange => 'نطاق التاريخ';

  @override
  String get transactionMinAmount => 'أقل مبلغ';

  @override
  String get transactionMaxAmount => 'أكبر مبلغ';

  @override
  String get transactionWithPersonName => 'بها اسم شخص';

  @override
  String get transactionWithNotes => 'بها ملاحظات';

  @override
  String get transactionNoMatchesTitle => 'لا توجد معاملات مطابقة';

  @override
  String get transactionNoMatchesBody =>
      'عدّل البحث أو الفلاتر لعرض نتائج أكثر.';

  @override
  String get transactionDateLabel => 'التاريخ';

  @override
  String get unknownCategory => 'تصنيف غير معروف';

  @override
  String get dashboardStartHint => 'اضغط إضافة لتسجيل أول مصروف.';

  @override
  String get dashboardRecentTransactionsTitle => 'آخر المعاملات';

  @override
  String get summaryToday => 'اليوم';

  @override
  String get summaryWeek => 'الأسبوع';

  @override
  String get summaryMonth => 'الشهر';

  @override
  String get summaryExpense => 'مصروف';

  @override
  String get summaryIncome => 'دخل';

  @override
  String get historyStartHint => 'ابدأ من زر إضافة بالأسفل.';

  @override
  String get reportsStartHint => 'سجل مصروفًا واحدًا لترى التوزيع.';

  @override
  String get reportsTitle => 'تقرير المصروفات';

  @override
  String reportsExpenseRatio(Object percentage) {
    return '$percentage% من المصروفات';
  }

  @override
  String get reportsPeriodToday => 'اليوم';

  @override
  String get reportsPeriodThisWeek => 'هذا الأسبوع';

  @override
  String get reportsPeriodThisMonth => 'هذا الشهر';

  @override
  String get reportsPeriodPreviousMonth => 'الشهر السابق';

  @override
  String get reportsPeriodCustom => 'مخصص';

  @override
  String reportsDateRange(Object startDate, Object endDate) {
    return '$startDate - $endDate';
  }

  @override
  String get reportsFiltersTitle => 'الفلاتر';

  @override
  String get reportsCategoryFilter => 'التصنيف';

  @override
  String get reportsWalletFilter => 'الحساب';

  @override
  String get reportsTypeFilter => 'النوع';

  @override
  String get reportsAllCategories => 'كل التصنيفات';

  @override
  String get reportsAllWallets => 'كل الحسابات';

  @override
  String get reportsAllTypes => 'الدخل والمصروفات';

  @override
  String get reportsClearFilters => 'مسح الفلاتر';

  @override
  String get reportsDistributionTitle => 'توزيع المصروفات';

  @override
  String get reportsTrendTitle => 'الاتجاه عبر الوقت';

  @override
  String get reportsNoChartData => 'لا توجد بيانات رسم للفلاتر المحددة';

  @override
  String get reportsLoadError => 'تعذر تحميل التقارير';

  @override
  String get reportsExportMenu => 'تصدير';

  @override
  String get exportReportPdf => 'تصدير التقرير PDF';

  @override
  String get exportTransactionsExcel => 'تصدير المعاملات Excel';

  @override
  String exportSavedMessage(Object path) {
    return 'تم الحفظ: $path';
  }

  @override
  String get exportFailedMessage => 'تعذر التصدير';

  @override
  String get settingsDataManagementTitle => 'إدارة البيانات';

  @override
  String get settingsExportBackupTitle => 'تصدير نسخة احتياطية';

  @override
  String get settingsExportBackupSubtitle => 'احفظ نسخة JSON محلية لهذا الجهاز';

  @override
  String get settingsImportBackupTitle => 'استيراد نسخة احتياطية';

  @override
  String get settingsImportBackupSubtitle => 'استعد البيانات من ملف نسخة محلي';

  @override
  String get settingsExportAllTransactionsTitle => 'تصدير كل المعاملات';

  @override
  String get settingsExportAllTransactionsSubtitle =>
      'احفظ كل المعاملات في ملف Excel';

  @override
  String get settingsExportCurrentReportTitle => 'تصدير تقرير الشهر الحالي';

  @override
  String get settingsExportCurrentReportSubtitle => 'شارك ملخص PDF لهذا الشهر';

  @override
  String get settingsDeleteAllDataTitle => 'حذف كل البيانات المحلية';

  @override
  String get settingsDeleteAllDataSubtitle =>
      'مسح المعاملات والحسابات والميزانيات والأهداف والديون وإعادة ضبط الإعدادات';

  @override
  String get settingsStoragePrivacyNote =>
      'النسخ الاحتياطية تحت تحكمك. لا تتضمن مفاتيح التشفير أو PIN أو البيانات الحيوية أو سجلات التشخيص أو معرفات الجهاز.';

  @override
  String get privacySecuritySectionTitle => 'الخصوصية والأمان';

  @override
  String get hideFinancialAmountsTitle => 'إخفاء المبالغ المالية';

  @override
  String get hideFinancialAmountsSubtitle =>
      'إخفاء الأرصدة والإجماليات ومبالغ المعاملات حتى إظهارها';

  @override
  String get showAmountsTooltip => 'إظهار المبالغ';

  @override
  String get hideAmountsTooltip => 'إخفاء المبالغ';

  @override
  String get appLockEnableTitle => 'تفعيل قفل التطبيق';

  @override
  String get appLockEnableSubtitle => 'طلب PIN عند فتح مصروفي';

  @override
  String get appLockChangePinTitle => 'تغيير PIN قفل التطبيق';

  @override
  String get appLockChangePinSubtitle => 'تحقق من PIN الحالي قبل تغييره';

  @override
  String get appLockDisableTitle => 'تعطيل قفل التطبيق';

  @override
  String get appLockDisableSubtitle => 'تحقق من PIN الحالي قبل تعطيل الحماية';

  @override
  String get appLockPinLabel => 'PIN';

  @override
  String get appLockCurrentPinLabel => 'PIN الحالي';

  @override
  String get appLockConfirmPinLabel => 'تأكيد PIN';

  @override
  String get appLockPinHelper =>
      'استخدم من ٤ لـ ٨ أرقام، و٦ أرقام أو أكتر أصعب بكتير في التخمين';

  @override
  String get appLockEnabledMessage => 'تم تفعيل قفل التطبيق';

  @override
  String get appLockDisabledMessage => 'تم تعطيل قفل التطبيق';

  @override
  String get appLockPinChangedMessage => 'تم تغيير PIN';

  @override
  String get appLockOperationFailed => 'تعذر تعديل قفل التطبيق';

  @override
  String get appLockUnlockTitle => 'مصروفي مقفل';

  @override
  String get appLockUnlockBody => 'أدخل PIN للمتابعة.';

  @override
  String get appLockUnlockAction => 'فتح';

  @override
  String get appLockBiometricUnlockAction => 'استخدام البصمة أو الوجه';

  @override
  String get appLockBiometricReason => 'فتح مصروفي';

  @override
  String get appLockBiometricUnavailable =>
      'فتح القفل بالبصمة أو الوجه غير متاح. استخدم PIN.';

  @override
  String get appLockBiometricEnableTitle => 'تفعيل فتح القفل بالبصمة أو الوجه';

  @override
  String get appLockBiometricEnableSubtitle =>
      'استخدم بصمة الإصبع أو الوجه عند توفرها. يظل PIN متاحًا كبديل.';

  @override
  String get appLockBiometricDisableTitle => 'تعطيل فتح القفل بالبصمة أو الوجه';

  @override
  String get appLockBiometricEnabledMessage =>
      'تم تفعيل فتح القفل بالبصمة أو الوجه';

  @override
  String get appLockBiometricDisabledMessage =>
      'تم تعطيل فتح القفل بالبصمة أو الوجه';

  @override
  String get appLockIncorrectPin => 'PIN غير صحيح';

  @override
  String appLockLockedOutCountdown(String time) {
    return 'محاولات كثيرة. حاول مرة أخرى بعد $time.';
  }

  @override
  String get localPrivacyExplanation =>
      'يحفظ مصروفي البيانات محليًا على هذا الجهاز ولا يحتوي حاليًا على مزامنة خلفية. النسخ الاحتياطية التي تنشئها تحت تحكمك. إزالة التطبيق قد تزيل البيانات المحلية إذا لم تكن هناك نسخة احتياطية، كما أن الوصول على مستوى الجهاز قد يؤثر على الخصوصية.';

  @override
  String get backupImportDialogTitle => 'استيراد نسخة احتياطية';

  @override
  String get backupImportInvalidFile =>
      'اختر ملف نسخة احتياطية JSON صالحًا من مصروفي';

  @override
  String backupSelectedFile(Object fileName) {
    return 'الملف المحدد: $fileName';
  }

  @override
  String get backupImportModeLabel => 'طريقة الاستعادة';

  @override
  String get backupImportMerge => 'دمج';

  @override
  String get backupImportReplace => 'استبدال';

  @override
  String get backupImportReplaceWarning =>
      'الاستبدال يمسح البيانات المحلية الحالية بعد التحقق من النسخة. يتم إنشاء لقطة رجوع أولًا.';

  @override
  String get backupImportAction => 'استيراد';

  @override
  String get backupImportSuccess => 'تم استيراد النسخة الاحتياطية';

  @override
  String get backupImportFailed => 'تعذر استيراد النسخة الاحتياطية';

  @override
  String get deleteAllDataDialogTitle => 'حذف البيانات المحلية؟';

  @override
  String get deleteAllDataDialogBody =>
      'هيتم مسح المعاملات والحسابات والتحويلات والميزانيات والفواتير والأهداف والديون والإعدادات. التصنيفات الأساسية وحساب الكاش هيرجعوا.';

  @override
  String get deleteAllDataConfirmHint => 'اكتب «حذف» للتأكيد';

  @override
  String get deleteAllDataFailed => 'تعذر حذف البيانات المحلية';

  @override
  String get deleteAllDataSuccess => 'تم حذف البيانات المحلية';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get currencySymbol => 'ج.م';

  @override
  String get settingsCategoriesTitle => 'تصنيفات المعاملات';

  @override
  String get settingsCategoriesSubtitle =>
      'إدارة التصنيفات الافتراضية والمخصصة';

  @override
  String get settingsViewOnboardingTitle => 'عرض التعريف مرة أخرى';

  @override
  String get settingsViewOnboardingSubtitle =>
      'إعادة عرض الجولة الترحيبية بدون تغيير إعدادك';

  @override
  String get categoriesTitle => 'التصنيفات';

  @override
  String get categoriesIntro =>
      'تحكّم في التصنيفات الظاهرة وحدد الحساب الافتراضي لكل تصنيف.';

  @override
  String get transactionTypeExpense => 'صادر';

  @override
  String get transactionTypeIncome => 'وارد';

  @override
  String get defaultCategoriesSection => 'التصنيفات الافتراضية';

  @override
  String get customCategoriesSection => 'تصنيفاتك';

  @override
  String get addCategory => 'إضافة تصنيف';

  @override
  String get editCategory => 'تعديل التصنيف';

  @override
  String get categoryNameLabel => 'اسم التصنيف';

  @override
  String get categoryIconLabel => 'الأيقونة';

  @override
  String get categoryColorLabel => 'اللون';

  @override
  String get categoryDefaultWalletLabel => 'الحساب الافتراضي';

  @override
  String categoryDefaultWalletValue(String walletName) {
    return 'الحساب الافتراضي: $walletName';
  }

  @override
  String get categoryNoDefaultWallet => 'بدون حساب افتراضي';

  @override
  String get changeDefaultWallet => 'تغيير الحساب الافتراضي';

  @override
  String get categoryHidden => 'مخفي';

  @override
  String showCategoryLabel(String categoryName) {
    return 'إظهار $categoryName';
  }

  @override
  String hideCategoryLabel(String categoryName) {
    return 'إخفاء $categoryName';
  }

  @override
  String editCategoryLabel(String categoryName) {
    return 'تعديل $categoryName';
  }

  @override
  String categoryIconOptionLabel(int index) {
    return 'خيار الأيقونة $index';
  }

  @override
  String categoryColorOptionLabel(int index) {
    return 'خيار اللون $index';
  }

  @override
  String get noCustomCategoriesTitle => 'لا توجد تصنيفات مخصصة';

  @override
  String get noCustomCategoriesBody =>
      'أضف تصنيفًا يناسب طريقة متابعتك لأموالك.';

  @override
  String get noCategoriesTitle => 'لا توجد تصنيفات هنا بعد';

  @override
  String get noCategoriesBody => 'أضف تصنيفًا مخصصًا للبدء.';

  @override
  String get categoryNameRequired => 'أدخل اسم التصنيف';

  @override
  String get categoryNameAlreadyExists => 'يوجد تصنيف بهذا الاسم بالفعل';

  @override
  String get categoryCreatedMessage => 'تمت إضافة التصنيف';

  @override
  String get categoryUpdatedMessage => 'تم تحديث التصنيف';

  @override
  String get categoriesLoadError => 'تعذر تحميل التصنيفات';

  @override
  String get categoriesSaveError => 'تعذر حفظ التغييرات';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get categoryExpenseFoodAndDrink => 'أكل وشرب';

  @override
  String get categoryExpenseCafesRestaurants => 'كافيهات ومطاعم';

  @override
  String get categoryExpenseTransport => 'نقل ومواصلات';

  @override
  String get categoryExpenseClothing => 'ملابس';

  @override
  String get categoryExpenseHealthcare => 'علاج وأدوية';

  @override
  String get categoryExpenseHousehold => 'مصاريف منزلية';

  @override
  String get categoryExpenseExtra => 'مصاريف إضافية';

  @override
  String get categoryExpensePersonTransfer => 'تحويلات لأشخاص';

  @override
  String get categoryExpensePersonalCare => 'حلاقة وعناية شخصية';

  @override
  String get categoryExpenseSubscriptions => 'اشتراكات';

  @override
  String get categoryExpenseEntertainment => 'ترفيه وخروجات';

  @override
  String get categoryExpenseOther => 'أخرى';

  @override
  String get categoryIncomeSalary => 'راتب';

  @override
  String get categoryIncomeFreelance => 'عمل حر';

  @override
  String get categoryIncomeOther => 'دخل آخر';

  @override
  String get notFoundTitle => 'تعذر فتح الصفحة';

  @override
  String get notFoundBody => 'الوجهة المطلوبة غير متاحة.';

  @override
  String get onboardingSkip => 'تخطي';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingBack => 'رجوع';

  @override
  String get onboardingGetStarted => 'ابدأ';

  @override
  String onboardingPageIndicator(int page, int count) {
    return 'الصفحة $page من $count';
  }

  @override
  String get onboardingWelcomeTitle => 'أهلًا بيك في مصروفي';

  @override
  String get onboardingWelcomeBody =>
      'اكتب المصروف زي ما بتقوله، ومصروفي يطلّع منه المبلغ والتصنيف والحساب واليوم.';

  @override
  String get onboardingBudgetsTitle => 'اعرف هتوصل لآخر الشهر بكام';

  @override
  String get onboardingBudgetsBody =>
      'ميزانيات لكل تصنيف، وتوقّع للرصيد بعد الفواتير الجاية، وتقارير توضّح فلوسك بتروح فين.';

  @override
  String get onboardingPrivacyTitle => 'بياناتك على موبايلك بس';

  @override
  String get onboardingPrivacyBody =>
      'من غير حساب ولا إنترنت. اقفل التطبيق برقم سري أو بصمة، واخفي المبالغ وقت ما تحب.';

  @override
  String get onboardingBackupTitle => 'نسخ احتياطي وتصدير';

  @override
  String get onboardingBackupBody =>
      'احفظ نسخة بكلمة سر في المكان اللي تختاره، وصدّر تقاريرك PDF أو Excel.';

  @override
  String get startupUnreadableDataBody =>
      'لا يمكن قراءة البيانات المحلية على هذا الجهاز. يحدث هذا غالبًا بعد نقل التطبيق من جهاز آخر أو استعادة نسخة احتياطية للجهاز بدون مفتاح التشفير. يمكنك إعادة ضبط البيانات المحلية ثم استعادة ملف نسخة احتياطية من مصروفي.';

  @override
  String get startupResetLocalDataAction => 'إعادة ضبط البيانات المحلية';

  @override
  String get startupResetLocalDataTitle => 'إعادة ضبط البيانات المحلية؟';

  @override
  String get startupResetLocalDataBody =>
      'سيتم حذف البيانات المحلية غير القابلة للقراءة نهائيًا. يمكنك بعد ذلك استعادة ملف نسخة احتياطية من الإعدادات.';

  @override
  String get appLockUnavailableMessage =>
      'تعذر الوصول إلى التخزين الآمن على الجهاز. حاول مرة أخرى.';

  @override
  String get appLockPrivacyCoverLabel => 'المحتوى مخفي لحماية خصوصيتك';

  @override
  String get commonPleaseWait => 'يرجى الانتظار…';

  @override
  String get commonContinue => 'متابعة';

  @override
  String get backupExportWarningTitle => 'احتفظ بالنسخة الاحتياطية في مكان آمن';

  @override
  String get backupExportWarningBody =>
      'ملف النسخة الاحتياطية يحتوي على كل بياناتك المالية بدون تشفير. احفظه في مكان آمن ولا تشاركه مع أي شخص.';

  @override
  String get transactionsLoadError => 'تعذر تحميل المعاملات';

  @override
  String get transactionSaveFailed => 'تعذر حفظ المعاملة';

  @override
  String get transactionDeleteFailed => 'تعذر حذف المعاملة';

  @override
  String get commonLoadErrorBody =>
      'تعذر تحميل بياناتك المحلية. حاول مرة أخرى.';

  @override
  String get settingsExportDiagnosticsTitle => 'تصدير سجل التشخيص';

  @override
  String get settingsExportDiagnosticsSubtitle =>
      'سجل أخطاء بدون أي بيانات مالية، لمشاركته عند الإبلاغ عن مشكلة';

  @override
  String get exportMetricHeader => 'المؤشر';

  @override
  String get exportValueHeader => 'القيمة';

  @override
  String get exportNetLabel => 'الصافي';

  @override
  String get exportTransactionCountLabel => 'عدد المعاملات';

  @override
  String get exportDailyAverageLabel => 'متوسط المصروف اليومي';

  @override
  String get exportCategoriesHeading => 'التصنيفات';

  @override
  String get transactionDeletedMessage => 'تم حذف المعاملة';

  @override
  String get commonUndo => 'تراجع';

  @override
  String get discardEntryTitle => 'تقفل من غير حفظ؟';

  @override
  String get discardEntryBody => 'اللي كتبته هيضيع.';

  @override
  String get discardEntryConfirm => 'اقفل';

  @override
  String get discardEntryCancel => 'كمّل كتابة';

  @override
  String get accountsTab => 'الحسابات';

  @override
  String get planTab => 'الخطة';

  @override
  String get settingsTooltip => 'الإعدادات';

  @override
  String get accountsAvailableLabel => 'الفلوس المتاحة';

  @override
  String get accountsCardDebtLabel => 'مستحق على الكروت';

  @override
  String get accountsNetLabel => 'الصافي بعد الكروت';

  @override
  String get accountsManualNote =>
      'الأرصدة بتتحسب من اللي بتسجله بنفسك. مصروفي مش بيتصل بالبنك أو المحافظ.';

  @override
  String get accountsEmptyTitle => 'مفيش حسابات لسه';

  @override
  String get accountsEmptyBody =>
      'ضيف الكاش أو المحفظة أو الحساب البنكي عشان تعرف فلوسك فين.';

  @override
  String get accountsLoadError => 'تعذر تحميل الحسابات';

  @override
  String get accountsArchivedSection => 'حسابات مؤرشفة';

  @override
  String get addAccount => 'إضافة حساب';

  @override
  String get editAccount => 'تعديل الحساب';

  @override
  String get accountPresetsTitle => 'ابدأ من';

  @override
  String get accountNameLabel => 'اسم الحساب';

  @override
  String get accountNameRequired => 'اكتب اسم لحد ٤٠ حرف';

  @override
  String get accountKindFieldLabel => 'نوع الحساب';

  @override
  String get accountOpeningBalanceLabel => 'الرصيد الافتتاحي';

  @override
  String get accountOpeningBalanceHelp => 'الرصيد قبل أول عملية هتسجلها هنا';

  @override
  String get accountCardOpeningHelp =>
      'اكتب المبلغ المستحق بالسالب، مثلاً ‎-2500';

  @override
  String get accountCreditLimitLabel => 'الحد الائتماني';

  @override
  String get accountIncludeInTotal => 'احسبه في إجمالي رصيدك';

  @override
  String get accountIconLabel => 'الأيقونة';

  @override
  String get accountColorLabel => 'اللون';

  @override
  String get accountNoteLabel => 'ملاحظة (اختياري)';

  @override
  String get accountSecurityHint =>
      'متكتبش أرقام كروت أو باسوردات أو أكواد PIN.';

  @override
  String get accountSavedMessage => 'تم حفظ الحساب';

  @override
  String get accountArchiveAction => 'أرشفة';

  @override
  String get accountUnarchiveAction => 'إلغاء الأرشفة';

  @override
  String get accountArchivedMessage => 'تمت أرشفة الحساب. سجله لسه موجود.';

  @override
  String get accountDeleteAction => 'حذف الحساب';

  @override
  String accountDeleteConfirmTitle(String name) {
    return 'حذف $name؟';
  }

  @override
  String get accountDeleteConfirmBody =>
      'الحذف متاح بس للحسابات اللي ملهاش أي حركة.';

  @override
  String get accountDeletedMessage => 'تم حذف الحساب';

  @override
  String get accountKindCash => 'كاش';

  @override
  String get accountKindMobileWallet => 'محفظة موبايل';

  @override
  String get accountKindBank => 'حساب بنكي';

  @override
  String get accountKindDebitCard => 'كارت خصم';

  @override
  String get accountKindCreditCard => 'كريدت كارد';

  @override
  String get accountKindSavings => 'توفير';

  @override
  String get accountKindOther => 'أخرى';

  @override
  String accountAvailableCredit(String amount) {
    return 'متاح للصرف: $amount';
  }

  @override
  String accountOwedLabel(String amount) {
    return 'مستحق: $amount';
  }

  @override
  String get accountExcludedFromTotal => 'مش محسوب في الإجمالي';

  @override
  String get accountActivityTitle => 'الحركة';

  @override
  String get accountActivityEmpty => 'مفيش حركة على الحساب ده لسه';

  @override
  String get accountOpeningEntry => 'الرصيد الافتتاحي';

  @override
  String get reconcileAction => 'تحديث الرصيد';

  @override
  String reconcileTitle(String name) {
    return 'رصيد $name الحقيقي';
  }

  @override
  String get reconcileActualLabel => 'الرصيد الفعلي دلوقتي';

  @override
  String get reconcileReasonLabel => 'السبب (اختياري)';

  @override
  String get reconcileExplanation =>
      'هنسجل تسوية بالفرق عشان سجلك يفضل واضح. التسوية مش بتتحسب دخل أو مصروف.';

  @override
  String get reconcileNoChange => 'الرصيد مظبوط بالفعل';

  @override
  String get reconcileSavedMessage => 'تم تحديث الرصيد';

  @override
  String get transferModeLabel => 'تحويل';

  @override
  String get transferFromLabel => 'من حساب';

  @override
  String get transferToLabel => 'إلى حساب';

  @override
  String get transferAccountsRequired => 'اختار الحسابين';

  @override
  String get transferSavedMessage => 'تم حفظ التحويل';

  @override
  String movementTransferTo(String name) {
    return 'تحويل إلى $name';
  }

  @override
  String movementTransferFrom(String name) {
    return 'تحويل من $name';
  }

  @override
  String get movementAdjustment => 'تسوية رصيد';

  @override
  String get movementDeletedMessage => 'تم الحذف';

  @override
  String get unknownAccount => 'حساب غير معروف';

  @override
  String get accountFailureSameAccount => 'اختار حسابين مختلفين';

  @override
  String get accountFailureArchived => 'الحساب ده مؤرشف';

  @override
  String get accountFailureInUse => 'الحساب ده عليه حركة. أرشفه بدل الحذف.';

  @override
  String get accountFailureSave => 'تعذر الحفظ. حاول تاني.';

  @override
  String get dashboardTotalBalance => 'إجمالي رصيدك';

  @override
  String get dashboardSeeAll => 'عرض الكل';

  @override
  String get dashboardUpcomingTitle => 'مدفوعات جاية';

  @override
  String get dashboardDebtsTitle => 'الديون';

  @override
  String get debtsOwedToMeTotal => 'ليك عند الناس';

  @override
  String get debtsIOweTotal => 'عليك للناس';

  @override
  String get debtsExplanation =>
      'السلف مش بتتحسب مصروف، والسداد مش بيتحسب دخل.';

  @override
  String get debtsEmptyTitle => 'مفيش ديون';

  @override
  String get debtsEmptyBody =>
      'سجل الفلوس اللي سلفتها أو استلفتها وتابع السداد.';

  @override
  String get debtsSettledSection => 'اتسددت';

  @override
  String get debtsLoadError => 'تعذر تحميل الديون';

  @override
  String get addDebt => 'إضافة دين';

  @override
  String get debtDirectionOwedToMe => 'سلّفت حد';

  @override
  String get debtDirectionIOwe => 'استلفت من حد';

  @override
  String get debtPersonLabel => 'الشخص';

  @override
  String get debtPersonRequired => 'اكتب اسم الشخص';

  @override
  String get debtAmountLabel => 'المبلغ';

  @override
  String get debtAccountLabel => 'الفلوس اتحركت من/إلى';

  @override
  String get debtNoAccount => 'بدون حساب (تسجيل بس)';

  @override
  String get debtDueDateLabel => 'ميعاد السداد (اختياري)';

  @override
  String get debtNoDueDate => 'بدون ميعاد';

  @override
  String get debtNoteLabel => 'ملاحظة (اختياري)';

  @override
  String debtRemaining(String amount) {
    return 'باقي $amount';
  }

  @override
  String get debtSettled => 'اتسدد بالكامل';

  @override
  String debtDueOn(String date) {
    return 'السداد $date';
  }

  @override
  String get debtOverdue => 'متأخر';

  @override
  String get debtRecordRepayment => 'تسجيل سداد';

  @override
  String get debtAddMore => 'إضافة مبلغ';

  @override
  String debtRepaymentTooHigh(String amount) {
    return 'أكبر من الباقي ($amount)';
  }

  @override
  String get debtHistoryTitle => 'السجل';

  @override
  String get debtEntryHasRepayments =>
      'امسح السداد الأول: المسدَّد هيبقى أكبر من الدين';

  @override
  String get debtEntryDeleteConfirmBody =>
      'هيتشال القيد ده بس من السجل، ومعاه تأثيره على رصيد الحساب.';

  @override
  String get debtEntryLent => 'سلفة';

  @override
  String get debtEntryBorrowed => 'استلاف';

  @override
  String get debtEntryRepayment => 'سداد';

  @override
  String get debtDeleteConfirmBody =>
      'هيتشال الدين وسجله وأي تأثير له على أرصدة حساباتك.';

  @override
  String get debtSavedMessage => 'تم الحفظ';

  @override
  String get debtDeletedMessage => 'تم حذف الدين';

  @override
  String get goalsVirtualNote =>
      'الأهداف افتراضية: الإضافة للهدف مش بتنقل فلوس بين حساباتك.';

  @override
  String get goalsEmptyTitle => 'مفيش أهداف لسه';

  @override
  String get goalsEmptyBody =>
      'موبايل جديد، سفرية، أو احتياطي للطوارئ — حدد هدفك وتابع تقدمك.';

  @override
  String get goalsLoadError => 'تعذر تحميل الأهداف';

  @override
  String get goalsReachedSection => 'أهداف اتحققت';

  @override
  String get addGoal => 'إضافة هدف';

  @override
  String get editGoal => 'تعديل الهدف';

  @override
  String get goalNameLabel => 'اسم الهدف';

  @override
  String get goalNameRequired => 'اكتب اسم الهدف';

  @override
  String get goalTargetLabel => 'المبلغ المطلوب';

  @override
  String get goalDeadlineLabel => 'التاريخ المستهدف (اختياري)';

  @override
  String get goalNoDeadline => 'بدون تاريخ';

  @override
  String get goalLinkedAccountLabel => 'الفلوس محطوطة في (اختياري)';

  @override
  String goalSavedOf(String saved, String target) {
    return '$saved من $target';
  }

  @override
  String get goalReached => 'الهدف اتحقق';

  @override
  String goalMonthlyNeeded(String amount) {
    return 'محتاج توفر $amount في الشهر';
  }

  @override
  String get goalContribute => 'إضافة فلوس';

  @override
  String get goalWithdraw => 'سحب';

  @override
  String goalWithdrawTooHigh(String amount) {
    return 'تقدر تسحب لحد $amount';
  }

  @override
  String get goalDeleteConfirmBody =>
      'هيتشال الهدف وسجله. أرصدة حساباتك مش هتتأثر.';

  @override
  String get goalSavedMessage => 'تم حفظ الهدف';

  @override
  String get goalDeletedMessage => 'تم حذف الهدف';

  @override
  String get billsExplanation =>
      'التذكير مش بيسجل حاجة. لما تدفع، دوس «تم الدفع» وهتتسجل كمعاملة.';

  @override
  String get billsEmptyTitle => 'مفيش فواتير';

  @override
  String get billsEmptyBody => 'ضيف الإيجار، النت، الكهربا، الأقساط أو المرتب.';

  @override
  String get billsLoadError => 'تعذر تحميل الفواتير';

  @override
  String get billsInactiveSection => 'متوقفة أو منتهية';

  @override
  String get addBill => 'إضافة فاتورة';

  @override
  String get editBill => 'تعديل الفاتورة';

  @override
  String get billTitleLabel => 'الاسم';

  @override
  String get billTitleRequired => 'اكتب اسم';

  @override
  String get billAmountLabel => 'المبلغ المتوقع';

  @override
  String get billVariableAmount => 'المبلغ بيتغير كل مرة';

  @override
  String get billFrequencyLabel => 'بيتكرر';

  @override
  String get billFrequencyWeekly => 'كل أسبوع';

  @override
  String get billFrequencyMonthly => 'كل شهر';

  @override
  String get billFrequencyYearly => 'كل سنة';

  @override
  String get billFirstDueLabel => 'أول ميعاد';

  @override
  String get billOccurrenceLimitLabel => 'عدد الدفعات (للأقساط، اختياري)';

  @override
  String get billOccurrenceLimitInvalid => 'اكتب رقم من ١ لـ ٦٠٠';

  @override
  String get billDueToday => 'النهارده';

  @override
  String billDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $days يوم',
      few: 'بعد $days أيام',
      two: 'بعد يومين',
      one: 'بكرة',
    );
    return '$_temp0';
  }

  @override
  String billOverdueBy(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'متأخرة $days يوم',
      few: 'متأخرة $days أيام',
      two: 'متأخرة يومين',
      one: 'متأخرة يوم',
    );
    return '$_temp0';
  }

  @override
  String get billMarkPaid => 'تم الدفع';

  @override
  String get billMarkReceived => 'تم الاستلام';

  @override
  String get billSkip => 'تخطي المرة دي';

  @override
  String get billPause => 'إيقاف مؤقت';

  @override
  String get billResume => 'استئناف';

  @override
  String get billPaused => 'متوقفة';

  @override
  String get billFinished => 'خلصت';

  @override
  String get billPaidMessage => 'اتسجلت كمعاملة';

  @override
  String get billSkippedMessage => 'تم التخطي';

  @override
  String billPayTitle(String name) {
    return 'دفع $name';
  }

  @override
  String billPaidCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اتدفعت $count مرة',
      few: 'اتدفعت $count مرات',
      two: 'اتدفعت مرتين',
      one: 'اتدفعت مرة',
      zero: 'لسه متدفعتش',
    );
    return '$_temp0';
  }

  @override
  String get billDeleteConfirmBody => 'المدفوعات اللي اتسجلت هتفضل في سجلك.';

  @override
  String get billSavedMessage => 'تم حفظ الفاتورة';

  @override
  String get billDeletedMessage => 'تم حذف الفاتورة';

  @override
  String get planBudgets => 'الميزانيات';

  @override
  String get planBills => 'الفواتير';

  @override
  String get planGoals => 'الأهداف';

  @override
  String get planDebts => 'الديون';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonDateLabel => 'التاريخ';

  @override
  String get activityTransactions => 'المعاملات';

  @override
  String get activityTransfers => 'التحويلات';

  @override
  String get activityTransfersEmpty => 'مفيش تحويلات أو تسويات لسه';

  @override
  String get activityTransfersBody =>
      'التحويلات بين حساباتك والتسويات بتغيّر الأرصدة بس، ومش بتتحسب دخل أو مصروف.';

  @override
  String get billReminderTitle => 'تذكير بفاتورة';

  @override
  String billReminderWhen(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'بعد $days يوم',
      few: 'بعد $days أيام',
      two: 'بعد يومين',
      one: 'بكرة',
      zero: 'النهارده',
    );
    return '$_temp0';
  }

  @override
  String billReminderBody(String name, String when) {
    return '$name: الميعاد $when';
  }

  @override
  String billReminderBodyGeneric(String when) {
    return 'عندك دفعة مستحقة $when';
  }

  @override
  String get notificationChannelBills => 'تذكيرات الفواتير';

  @override
  String get settingsRemindersTitle => 'التذكيرات';

  @override
  String get billRemindersToggle => 'تذكير بالفواتير';

  @override
  String get billRemindersSubtitle =>
      'إشعار قبل ميعاد كل فاتورة أو دور جمعية. المبالغ مش بتظهر في الإشعار.';

  @override
  String get billReminderDaysLabel => 'إمتى';

  @override
  String billReminderDaysOption(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'قبلها بـ $days يوم',
      few: 'قبلها بـ $days أيام',
      two: 'قبلها بيومين',
      one: 'قبلها بيوم',
      zero: 'يوم الميعاد',
    );
    return '$_temp0';
  }

  @override
  String get billReminderHourLabel => 'الساعة';

  @override
  String get billRemindersPermissionDenied =>
      'الإشعارات مقفولة من إعدادات الموبايل. فعّلها عشان توصلك التذكيرات.';

  @override
  String get billRemindersPrivacyNote =>
      'لما يكون قفل التطبيق أو إخفاء المبالغ شغال، الإشعار مش بيظهر اسم الفاتورة.';

  @override
  String get backupProtectTitle => 'احمي النسخة الاحتياطية بكلمة سر';

  @override
  String get backupProtectBody =>
      'النسخة فيها كل بياناتك المالية وأسماء الناس اللي في الديون. لو حطيت كلمة سر هتتشفّر ومحدش يقدر يفتحها غيرك.';

  @override
  String get backupPassphraseLabel => 'كلمة السر';

  @override
  String get backupPassphraseConfirmLabel => 'اكتب كلمة السر تاني';

  @override
  String get backupPassphraseTooShort => '٨ حروف على الأقل';

  @override
  String get backupPassphraseMismatch => 'كلمتين السر مش زي بعض';

  @override
  String get backupPassphraseForgetWarning =>
      'لو نسيت كلمة السر مش هتقدر ترجّع النسخة دي. مصروفي مش بيحتفظ بيها في أي مكان.';

  @override
  String get backupEncryptAndSave => 'شفّر واحفظ';

  @override
  String get backupSaveWithoutPassword => 'احفظ من غير كلمة سر';

  @override
  String get backupEnterPassphraseTitle => 'النسخة دي محمية بكلمة سر';

  @override
  String get backupWrongPassphrase => 'كلمة السر غلط أو الملف اتعدّل';

  @override
  String get backupShowPassphrase => 'إظهار كلمة السر';

  @override
  String get backupHidePassphrase => 'إخفاء كلمة السر';

  @override
  String get backupRestoreAction => 'ترجيع';

  @override
  String get settingsImportCsvTitle => 'استيراد معاملات (CSV)';

  @override
  String get settingsImportCsvSubtitle => 'من ملف البنك أو تطبيق تاني';

  @override
  String get csvImportTitle => 'استيراد من CSV';

  @override
  String get csvImportIntro =>
      'اختار كل عمود معناه إيه وراجع المعاينة. مفيش حاجة هتتحفظ غير لما تدوس استيراد.';

  @override
  String get csvImportAccountLabel => 'ضيفها على حساب';

  @override
  String get csvImportHasHeader => 'أول صف فيه أسماء الأعمدة';

  @override
  String get csvImportDateColumn => 'عمود التاريخ';

  @override
  String get csvImportDateFormat => 'شكل التاريخ';

  @override
  String get csvImportAmountMode => 'المبالغ مكتوبة إزاي';

  @override
  String get csvImportAmountColumn => 'عمود المبلغ';

  @override
  String get csvImportMoneyOutColumn => 'عمود الفلوس الطالعة';

  @override
  String get csvImportMoneyInColumn => 'عمود الفلوس الداخلة';

  @override
  String get csvImportNoteColumn => 'عمود الملاحظة (اختياري)';

  @override
  String get csvImportCategoryColumn => 'عمود الفئة (اختياري)';

  @override
  String get csvImportCategoryHint =>
      'الصفوف اللي فئتها مش موجودة هتروح لـ \"أخرى\".';

  @override
  String get csvImportColumnNone => 'مفيش';

  @override
  String csvImportColumnNumber(int number) {
    return 'العمود $number';
  }

  @override
  String get csvImportModeSigned => 'عمود واحد: السالب مصروف';

  @override
  String get csvImportModeDebitCredit => 'عمودين: طالع / داخل';

  @override
  String get csvImportModeAllExpenses => 'عمود واحد: كله مصروفات';

  @override
  String get csvImportModeAllIncome => 'عمود واحد: كله دخل';

  @override
  String csvImportReadyCount(int count) {
    return 'جاهز: $count';
  }

  @override
  String csvImportDuplicateCount(int count) {
    return 'متسجل قبل كده: $count';
  }

  @override
  String csvImportInvalidCount(int count) {
    return 'مش مقروء: $count';
  }

  @override
  String get csvImportDuplicateNote =>
      'الصفوف اللي شبه معاملة متسجلة (نفس اليوم والمبلغ والنوع والحساب) مش هتتضاف.';

  @override
  String get csvImportSaveFailed =>
      'معرفناش نحفظ. مفيش حاجة اتضافت، جرّب تاني.';

  @override
  String csvImportMoreRows(int count) {
    return 'و$count صف كمان';
  }

  @override
  String get csvImportStatusReady => 'هتتضاف';

  @override
  String get csvImportStatusDuplicate => 'متسجلة قبل كده';

  @override
  String get csvImportIssueDate => 'التاريخ مش مفهوم';

  @override
  String get csvImportIssueAmount => 'المبلغ مش مفهوم';

  @override
  String get csvImportIssueZero => 'مفيش مبلغ';

  @override
  String get csvImportIssueBoth => 'الداخل والطالع الاتنين مكتوبين';

  @override
  String get csvImportIssueCategory => 'مفيش فئة نستخدمها';

  @override
  String csvImportLine(int number) {
    return 'سطر $number';
  }

  @override
  String csvImportAction(int count) {
    return 'استيراد $count';
  }

  @override
  String csvImportConfirmTitle(int count) {
    return 'تضيف $count معاملة؟';
  }

  @override
  String get csvImportConfirmBody =>
      'هتظهر في النشاط زي أي معاملة، وتقدر تعدّلها أو تمسحها بعدين.';

  @override
  String csvImportDone(int count) {
    return 'اتضافت $count معاملة';
  }

  @override
  String get csvImportTooLarge => 'الملف كبير قوي (أقصى حاجة ٢ ميجا).';

  @override
  String get csvImportTooManyRows =>
      'الملف فيه أكتر من ٥٬٠٠٠ صف. قسّمه واستورد كل جزء لوحده.';

  @override
  String get csvImportInvalidFile => 'اختار ملف .csv.';

  @override
  String get csvImportUnreadable =>
      'الملف ده مش مقروء كـ CSV. احفظه كـ \"CSV UTF-8\" وجرّب تاني.';

  @override
  String get csvImportPickAnother => 'اختار ملف تاني';

  @override
  String get activityCalendar => 'التقويم';

  @override
  String get calendarPreviousMonth => 'الشهر اللي فات';

  @override
  String get calendarNextMonth => 'الشهر الجاي';

  @override
  String get calendarIncome => 'الدخل';

  @override
  String get calendarExpenses => 'المصروفات';

  @override
  String get calendarNet => 'الصافي';

  @override
  String get calendarToday => 'النهارده';

  @override
  String get calendarOverdue => 'متأخر';

  @override
  String get calendarBillDue => 'مستحق';

  @override
  String get calendarBillPaid => 'اتدفع';

  @override
  String get calendarBillSkipped => 'اتعدّى';

  @override
  String get calendarNothingThisDay => 'مفيش حاجة في اليوم ده';

  @override
  String calendarSemanticsExpense(String amount) {
    return 'اتصرف $amount';
  }

  @override
  String calendarSemanticsIncome(String amount) {
    return 'دخل $amount';
  }

  @override
  String calendarSemanticsBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة مستحقة',
      few: '$count فواتير مستحقة',
      two: 'فاتورتين مستحقين',
      one: 'فاتورة واحدة مستحقة',
    );
    return '$_temp0';
  }

  @override
  String get transactionRefundToggle => 'ده مرتجع';

  @override
  String get transactionRefundHint =>
      'فلوس رجعتلك من حاجة اشتريتها. بتقلّل مصروف الفئة دي ومش بتتحسب دخل.';

  @override
  String get transactionTypeRefund => 'مرتجع';

  @override
  String get transactionDuplicate => 'نسخ';

  @override
  String get transactionRecordRefund => 'سجّل مرتجع';

  @override
  String get budgetCadenceMonthly => 'شهرية';

  @override
  String get budgetCadenceWeekly => 'أسبوعية';

  @override
  String get budgetCadenceCustom => 'فترة';

  @override
  String get budgetCadenceMonthlyHint => 'حد للشهر ده.';

  @override
  String get budgetCadenceWeeklyHint => 'نفس الحد كل أسبوع، من الأسبوع ده.';

  @override
  String get budgetCadenceCustomHint =>
      'حد واحد للفترة اللي تختارها، زي سفرية أو رمضان.';

  @override
  String get budgetPickDates => 'اختار التواريخ';

  @override
  String get budgetDatesRequired => 'اختار التواريخ';

  @override
  String budgetWeeklyWindow(String range) {
    return 'أسبوعية: $range';
  }

  @override
  String budgetCustomWindow(String range) {
    return 'فترة: $range';
  }

  @override
  String get receiptAdd => 'ضيف صورة الإيصال';

  @override
  String get receiptTakePhoto => 'صوّر';

  @override
  String get receiptChoosePhoto => 'اختار من الصور';

  @override
  String get receiptReplace => 'غيّر';

  @override
  String get receiptRemove => 'شيل';

  @override
  String get receiptOpen => 'افتح صورة الإيصال';

  @override
  String get receiptTitle => 'الإيصال';

  @override
  String get receiptAttached => 'فيها صورة إيصال';

  @override
  String get receiptNotOnDevice => 'صورة الإيصال مش على الموبايل ده';

  @override
  String get receiptTooLarge => 'الصورة دي كبيرة قوي';

  @override
  String get receiptSaveFailed => 'معرفناش نحفظ الصورة';

  @override
  String get receiptBackupNote =>
      'صور الإيصالات بتفضل على الموبايل ده ومش بتدخل في النسخة الاحتياطية.';

  @override
  String get budgetAlertsToggle => 'تنبيهات الميزانية';

  @override
  String get budgetAlertsSubtitle => 'لما الميزانية توصل ٨٠٪ ولما تعدّيها';

  @override
  String get notificationChannelBudgets => 'تنبيهات الميزانية';

  @override
  String get budgetAlertNearlyTitle => 'الميزانية قرّبت تخلص';

  @override
  String get budgetAlertExceededTitle => 'الميزانية اتعدّت';

  @override
  String budgetAlertNearlyBody(String category) {
    return '$category: اتصرف ٨٠٪';
  }

  @override
  String budgetAlertExceededBody(String category) {
    return '$category: عدّيت الحد';
  }

  @override
  String get budgetAlertNearlyBodyGeneric =>
      'واحدة من ميزانياتك اتصرف منها ٨٠٪';

  @override
  String get budgetAlertExceededBodyGeneric => 'واحدة من ميزانياتك عدّت الحد';

  @override
  String get insightsTitle => 'ملاحظات';

  @override
  String get insightsSeeReports => 'التقارير';

  @override
  String insightCategoryUp(String category, int percent) {
    return '$category: أكتر بـ $percent% من نفس الأيام الشهر اللي فات';
  }

  @override
  String insightCategoryDown(String category, int percent) {
    return '$category: أقل بـ $percent% من نفس الأيام الشهر اللي فات';
  }

  @override
  String insightPaceUp(int percent) {
    return 'صرفت أكتر بـ $percent% من نفس اليوم الشهر اللي فات';
  }

  @override
  String insightPaceDown(int percent) {
    return 'صرفت أقل بـ $percent% من نفس اليوم الشهر اللي فات';
  }

  @override
  String insightTopCategoryWeek(String category, String amount) {
    return 'أكتر صرف الأسبوع ده: $category ($amount)';
  }

  @override
  String insightNoSpendDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      few: '$count أيام',
      two: 'يومين',
      one: 'يوم واحد',
    );
    return '$_temp0 من غير صرف الشهر ده';
  }

  @override
  String get demoDataTry => 'جرّب ببيانات تجريبية';

  @override
  String get demoDataLoaded =>
      'اتضافت بيانات تجريبية. اتفرّج براحتك، وبعدين امسحها من الرئيسية أو الإعدادات.';

  @override
  String get demoDataNotEmpty =>
      'البيانات التجريبية بتتضاف بس قبل ما تسجّل أي حاجة.';

  @override
  String get demoDataFailed => 'حصلت مشكلة في البيانات التجريبية';

  @override
  String get demoDataBanner =>
      'انت بتتفرّج على بيانات تجريبية، مش فلوسك الحقيقية.';

  @override
  String get demoDataRemoveTitle => 'امسح البيانات التجريبية';

  @override
  String get demoDataRemoveSubtitle => 'بيمسح السجلات التجريبية بس';

  @override
  String get demoDataRemoveBody =>
      'ده هيمسح الحسابات والمعاملات والميزانيات والفاتورة والهدف والدَين التجريبيين، وأي دفعات اتسجّلت للفاتورة التجريبية. أي حاجة ضفتها انت هتفضل.';

  @override
  String get demoDataRemoveAction => 'امسح';

  @override
  String get demoDataRemoved => 'البيانات التجريبية اتمسحت';

  @override
  String demoDataRemovedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حساب تجريبي فضل',
      few: '$count حسابات تجريبية فضلت',
      two: 'حسابين تجريبيين فضلوا',
      one: 'حساب تجريبي واحد فضل',
    );
    return 'البيانات التجريبية اتمسحت. $_temp0 عشان استخدمته في سجلاتك.';
  }

  @override
  String get tourSemanticsLabel => 'جولة في التطبيق';

  @override
  String tourProgress(int current, int total) {
    return '$current/$total';
  }

  @override
  String get tourSkip => 'تخطّي';

  @override
  String get tourBack => 'رجوع';

  @override
  String get tourNext => 'التالي';

  @override
  String get tourDone => 'تمام';

  @override
  String get tourWelcomeTitle => 'أهلًا بيك في مصروفي';

  @override
  String get tourWelcomeBody =>
      'لفّة سريعة على أهم أجزاء التطبيق. مش هتاخد دقيقة، وتقدر تعيدها من الإعدادات.';

  @override
  String get tourAddTitle => 'سجّل الداخل والخارج';

  @override
  String get tourAddBody =>
      'سجّل مصروف أو دخل أو تحويل بين حساباتك. وتقدر تضيف صورة الإيصال كمان.';

  @override
  String get tourHomeTitle => 'الرئيسية';

  @override
  String get tourHomeBody =>
      'رصيدك كله، الشهر ده باختصار، ملاحظات سريعة، والفواتير اللي قرّبت.';

  @override
  String get tourActivityTitle => 'النشاط';

  @override
  String get tourActivityBody =>
      'كل معاملاتك بالبحث والفلاتر، وتقويم للشهر، والتحويلات.';

  @override
  String get tourAccountsTitle => 'الحسابات';

  @override
  String get tourAccountsBody =>
      'كاش وفودافون كاش وإنستاباي والبنك والكروت. الأرصدة انت اللي بتدخلها، ومن غير أي دخول على حساب بنكي.';

  @override
  String get tourPlanTitle => 'الخطة';

  @override
  String get tourPlanBody =>
      'الميزانيات (شهرية أو أسبوعية أو لفترة تختارها)، الفواتير والأقساط، أهداف الادخار، والفلوس اللي ليك وعليك.';

  @override
  String get tourReportsTitle => 'التقارير';

  @override
  String get tourReportsBody =>
      'فلوسك بتروح فين، حسب الفئة وعلى مدار الوقت. وتقدر تصدّرها Excel أو PDF.';

  @override
  String get tourSettingsTitle => 'الإعدادات';

  @override
  String get tourSettingsBody =>
      'النسخة الاحتياطية (بكلمة سر)، التذكير بالفواتير وتنبيهات الميزانية، قفل التطبيق، إخفاء المبالغ، واستيراد CSV.';

  @override
  String get tourDoneTitle => 'كده انت جاهز';

  @override
  String get tourDoneBody =>
      'ابدأ بأول مصروف، أو جرّب التطبيق ببيانات تجريبية من الرئيسية.';

  @override
  String get tourReplayTitle => 'جولة في التطبيق';

  @override
  String get tourReplaySubtitle => 'اعرض أهم أجزاء الشاشة الرئيسية تاني';

  @override
  String get splitToggle => 'قسّم على كذا فئة';

  @override
  String get splitToggleHint =>
      'لدفعة واحدة فيها كذا حاجة، زي فاتورة السوبر ماركت.';

  @override
  String get splitBillPaymentHint =>
      'دفعة الفاتورة مينفعش تتقسم، عشان متظهرش الفاتورة كأنها مش مدفوعة.';

  @override
  String get splitAddPart => 'ضيف فئة';

  @override
  String get splitRemovePart => 'شيل الجزء ده';

  @override
  String get splitLeftToAssign => 'فاضل توزّع:';

  @override
  String get splitOverBy => 'أكتر من الإجمالي بـ';

  @override
  String get splitBalanced => 'الأجزاء مساوية للإجمالي';

  @override
  String get splitMustMatch => 'لازم مجموع الأجزاء يساوي المبلغ الإجمالي';

  @override
  String get splitBadge => 'دفعة مقسّمة';

  @override
  String splitDetailsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مقسّمة على $count فئة',
      few: 'مقسّمة على $count فئات',
      two: 'مقسّمة على فئتين',
    );
    return '$_temp0';
  }

  @override
  String get splitTotal => 'الإجمالي';

  @override
  String get settingsLicensesTitle => 'تراخيص البرمجيات مفتوحة المصدر';

  @override
  String get settingsLicensesSubtitle => 'المكتبات اللي التطبيق مبني بيها';

  @override
  String get feedbackSectionTitle => 'الصوت والاهتزاز';

  @override
  String get feedbackSoundsTitle => 'أصوات الواجهة';

  @override
  String get feedbackSoundsSubtitle =>
      'صوت قصير عند الحفظ أو الحذف أو حدوث خطأ. يتبع مستوى صوت الجهاز والوضع الصامت.';

  @override
  String get feedbackHapticsTitle => 'الاهتزاز';

  @override
  String get feedbackHapticsSubtitle =>
      'اهتزاز خفيف مع اختياراتك ونتائج العمليات.';

  @override
  String get deleteConfirmWord => 'حذف';

  @override
  String historyResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count نتيجة',
      many: '$count نتيجة',
      few: '$count نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
      zero: 'لا نتائج',
    );
    return '$_temp0';
  }

  @override
  String historyFiltersActive(int count) {
    return 'التصفية ($count)';
  }

  @override
  String get datePresetThisWeek => 'هذا الأسبوع';

  @override
  String get datePresetThisMonth => 'هذا الشهر';

  @override
  String get datePresetLastMonth => 'الشهر الماضي';

  @override
  String get commonClearSearch => 'مسح البحث';

  @override
  String get commonClearDates => 'مسح الفترة';

  @override
  String dayNetSemantics(String amount) {
    return 'صافي اليوم $amount';
  }

  @override
  String iconOptionName(String icon) {
    String _temp0 = intl.Intl.selectLogic(
      icon,
      {
        'payments': 'نقود',
        'phone_android': 'موبايل',
        'phone': 'موبايل',
        'bolt': 'تحويل سريع',
        'account_balance': 'بنك',
        'credit_card': 'بطاقة',
        'savings': 'حصالة',
        'wallet': 'محفظة',
        'work': 'شغل',
        'home': 'بيت',
        'star': 'نجمة',
        'laptop': 'لابتوب',
        'flight': 'سفر',
        'shield': 'طوارئ',
        'ring': 'مناسبة',
        'school': 'تعليم',
        'car': 'عربية',
        'other': 'أيقونة',
      },
    );
    return '$_temp0';
  }

  @override
  String colorOptionName(String color) {
    String _temp0 = intl.Intl.selectLogic(
      color,
      {
        'teal': 'فيروزي',
        'red': 'أحمر',
        'purple': 'بنفسجي',
        'green': 'أخضر',
        'orange': 'برتقالي',
        'violet': 'بنفسجي غامق',
        'blue': 'أزرق',
        'cyan': 'سماوي',
        'grey': 'رمادي',
        'brown': 'بني',
        'other': 'لون',
      },
    );
    return '$_temp0';
  }

  @override
  String goalReachedCelebration(String name) {
    return 'مبروك! وصلت لهدفك: $name';
  }

  @override
  String debtSettledCelebration(String name) {
    return 'تم سداد الدين بالكامل مع $name';
  }

  @override
  String get commonDeleteFailed => 'تعذر الحذف. لم يتغير شيء، حاول مرة أخرى.';

  @override
  String get commonUndoFailed => 'تعذر التراجع عن الحذف.';

  @override
  String budgetsCopyPrevious(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'انسخ $count ميزانية من الشهر السابق',
      few: 'انسخ $count ميزانيات من الشهر السابق',
      two: 'انسخ ميزانيتين من الشهر السابق',
      one: 'انسخ ميزانية الشهر السابق',
    );
    return '$_temp0';
  }

  @override
  String budgetsCopiedMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم نسخ $count ميزانية',
      few: 'تم نسخ $count ميزانيات',
      two: 'تم نسخ ميزانيتين',
      one: 'تم نسخ ميزانية واحدة',
      zero: 'لم تُنسخ أي ميزانية',
    );
    return '$_temp0';
  }

  @override
  String get budgetFailureSave => 'تعذر حفظ الميزانية. حاول مرة أخرى.';

  @override
  String get accountUnarchivedMessage => 'تمت إعادة تفعيل الحساب';

  @override
  String get reportsOtherCategories => 'تصنيفات أخرى';

  @override
  String get reportsNetLabel => 'الصافي';

  @override
  String get reportsDailyAverageLabel => 'متوسط المصروف اليومي';

  @override
  String get reportsTransactionsLabel => 'عدد المعاملات';

  @override
  String get reportsHighestExpenseLabel => 'أكبر مصروف';

  @override
  String get reportsTopCategoryLabel => 'أعلى تصنيف';

  @override
  String reportsMoreThanPrevious(int percent) {
    return 'أكثر بنسبة $percent% من نفس المدة في الفترة السابقة';
  }

  @override
  String reportsLessThanPrevious(int percent) {
    return 'أقل بنسبة $percent% من نفس المدة في الفترة السابقة';
  }

  @override
  String get reportsSameAsPrevious => 'مثل نفس المدة في الفترة السابقة';

  @override
  String get reportsNoPreviousSpending =>
      'لا يوجد مصروف في الفترة السابقة للمقارنة';

  @override
  String reportsIncomeRatio(int percentage) {
    return '$percentage% من الدخل';
  }

  @override
  String budgetLeft(String amount) {
    return 'متبقي $amount';
  }

  @override
  String budgetOverBy(String amount) {
    return 'تجاوزت بـ $amount';
  }

  @override
  String get relativeToday => 'النهارده';

  @override
  String get relativeYesterday => 'امبارح';

  @override
  String get outlookTodayTitle => 'تقدر تصرف النهارده';

  @override
  String outlookUntil(String date) {
    return 'عشان اللي معاك يكفّي لحد $date';
  }

  @override
  String outlookOfToday(String amount) {
    return 'من $amount نصيب اليوم';
  }

  @override
  String outlookOverToday(String amount) {
    return 'عدّيت نصيب النهارده بـ $amount';
  }

  @override
  String get outlookShortTitle => 'الفواتير الجاية أكتر من اللي معاك';

  @override
  String outlookShortBody(String amount, String date) {
    return 'ناقص $amount لحد $date';
  }

  @override
  String get outlookPageTitle => 'فلوسك في الأيام الجاية';

  @override
  String get outlookHowTitle => 'اتحسبت إزاي؟';

  @override
  String get outlookSpendable => 'معاك للصرف';

  @override
  String get outlookSpendableHint => 'من غير حسابات التوفير وكروت الائتمان';

  @override
  String get outlookCommitted => 'مدفوعات جاية لسه ما اتدفعتش';

  @override
  String get outlookFree => 'الباقي ليك';

  @override
  String outlookDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'على $count يوم',
      few: 'على $count أيام',
      two: 'على يومين',
      one: 'على يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String outlookUntilIncome(String title) {
    return 'لحد قبل $title الجاي';
  }

  @override
  String get outlookUntilMonthEnd => 'لحد آخر الشهر';

  @override
  String get outlookDailyShare => 'نصيب اليوم';

  @override
  String get outlookSpentToday => 'اتصرف النهارده';

  @override
  String outlookExpectedLeft(String amount, String date) {
    return 'لو كمّلت على المتوسط ده، هيفضل معاك حوالي $amount يوم $date';
  }

  @override
  String outlookExpectedShort(String amount, String date) {
    return 'لو كمّلت على المتوسط ده، هينقصك حوالي $amount لحد $date';
  }

  @override
  String get outlookTimelineTitle => 'اللي جاي في ٣٠ يوم';

  @override
  String get outlookTimelineHint =>
      'الرصيد بعد كل فاتورة أو دخل، من غير المصاريف اليومية.';

  @override
  String get outlookTimelineEmpty => 'ضيف فواتيرك ومرتبك عشان الحسبة تبقى أدق.';

  @override
  String outlookBalanceAfter(String amount) {
    return 'يتبقى $amount';
  }

  @override
  String outlookShortageWarning(String date, String title) {
    return 'يوم $date مش هيكون معاك اللي يكفّي $title';
  }

  @override
  String get outlookOverdue => 'متأخرة';

  @override
  String historyShowResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اعرض $count نتيجة',
      few: 'اعرض $count نتايج',
      two: 'اعرض نتيجتين',
      one: 'اعرض نتيجة واحدة',
      zero: 'مفيش نتايج',
    );
    return '$_temp0';
  }

  @override
  String budgetSpentOf(String spent, String budget) {
    return 'اتصرف $spent من $budget';
  }

  @override
  String get settingsHelpTitle => 'المساعدة';

  @override
  String settingsVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get quickEntryLabel => 'اكتبها في سطر';

  @override
  String get quickEntryHint => 'قهوة ٤٥ كاش امبارح';

  @override
  String get categoryPickerAll => 'الكل';

  @override
  String get categoryPickerTitle => 'اختار التصنيف';

  @override
  String get repeatEntriesLabel => 'كرّر';

  @override
  String get transactionOtherDay => 'يوم تاني';

  @override
  String get dailyReminderTitle => 'صرفت حاجة النهارده؟';

  @override
  String get dailyReminderBody =>
      'اكتبها في سطر قبل ما تنساها، زي \"قهوة 45 كاش\".';

  @override
  String get dailyReminderToggle => 'تذكير يومي بالتسجيل';

  @override
  String get dailyReminderSubtitle => 'في الأيام اللي ما سجّلتش فيها حاجة بس.';

  @override
  String get notificationChannelDaily => 'التذكير اليومي';

  @override
  String backupLastSaved(String date) {
    return 'آخر نسخة: $date';
  }

  @override
  String backupReminderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count معاملة موجودة على الموبايل ده بس',
      many: '$count معاملة موجودة على الموبايل ده بس',
      few: '$count معاملات موجودة على الموبايل ده بس',
    );
    return '$_temp0';
  }

  @override
  String get backupReminderBody =>
      'لو الموبايل ضاع أو اتغيّر، مفيش نسخة تانية منها. احفظ ملف في مكان آمن.';

  @override
  String get backupReminderSave => 'احفظ نسخة';

  @override
  String get backupReminderLater => 'بعدين';

  @override
  String get balanceHistoryTitle => 'فلوسك على مدار الشهور';

  @override
  String balanceHistoryUp(String amount, String month) {
    return 'زادت $amount من $month';
  }

  @override
  String balanceHistoryDown(String amount, String month) {
    return 'قلّت $amount من $month';
  }

  @override
  String balanceHistorySame(String month) {
    return 'زي ما هي من $month';
  }

  @override
  String get monthReviewTitle => 'ملخص الشهر';

  @override
  String monthReviewReady(String month) {
    return 'ملخص شهر $month جاهز';
  }

  @override
  String get monthReviewReadyHint => 'صرفت كام، وعلى إيه، وإيه اللي اتغيّر';

  @override
  String get monthReviewEmptyTitle => 'مفيش ملخص للشهر ده';

  @override
  String get monthReviewEmptyBody =>
      'المعاملات المسجّلة فيه قليلة. الملخص بيظهر لما يكون فيه خمس معاملات على الأقل.';

  @override
  String get monthReviewSpent => 'صرفت في الشهر';

  @override
  String monthReviewMoreThanBefore(String amount) {
    return 'أكتر من الشهر اللي قبله بـ $amount';
  }

  @override
  String monthReviewLessThanBefore(String amount) {
    return 'أقل من الشهر اللي قبله بـ $amount';
  }

  @override
  String get monthReviewSameAsBefore => 'زي الشهر اللي قبله بالظبط';

  @override
  String monthReviewKept(String left, String income) {
    return 'وفّرت $left من دخل $income';
  }

  @override
  String monthReviewOverIncome(String over, String income) {
    return 'صرفت $over أكتر من دخلك ($income)';
  }

  @override
  String get monthReviewWhere => 'فلوسك راحت فين';

  @override
  String get monthReviewMoments => 'أبرز ما حصل';

  @override
  String get monthReviewBiggestExpense => 'أكبر مصروف';

  @override
  String get monthReviewBiggestDay => 'أكتر يوم صرفت فيه';

  @override
  String monthReviewRisen(String category) {
    return '$category زادت';
  }

  @override
  String monthReviewFallen(String category) {
    return '$category قلّت';
  }

  @override
  String monthReviewQuietDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم من غير صرف',
      few: '$count أيام من غير صرف',
      two: 'يومين من غير صرف',
      one: 'يوم واحد من غير صرف',
    );
    return '$_temp0';
  }

  @override
  String get monthReviewQuietDaysHint => 'أيام ما سجّلتش فيها أي مصروف';

  @override
  String get shortcutAddExpense => 'سجّل مصروف';

  @override
  String get shortcutAddIncome => 'سجّل دخل';

  @override
  String get addCircle => 'إضافة جمعية';

  @override
  String get circleExplanation =>
      'الجمعية مش مصروف ولا دخل: كل دور بتدفعه فلوس ليك عندهم لحد ما تقبضها.';

  @override
  String get circleNameLabel => 'اسم الجمعية';

  @override
  String get circleNameRequired => 'اكتب اسم الجمعية';

  @override
  String get circleInstallmentLabel => 'هتدفع كام كل دور';

  @override
  String get circleTurnCountLabel => 'عدد الأدوار';

  @override
  String get circleMyTurnLabel => 'دورك رقم كام';

  @override
  String get circleStartLabel => 'ميعاد أول دور';

  @override
  String get circleTurnsPaidLabel => 'دفعت كام دور قبل كده';

  @override
  String get circleTurnsPaidHint =>
      'بيتسجّلوا من غير ما يغيّروا أرصدة حساباتك.';

  @override
  String circlePayoutOn(String amount, String date) {
    return 'هتقبض $amount يوم $date';
  }

  @override
  String circleCollected(String amount) {
    return 'قبضت $amount';
  }

  @override
  String circleProgress(int paid, int total) {
    return 'دفعت $paid من $total';
  }

  @override
  String circleNextTurn(String date) {
    return 'الدور الجاي $date';
  }

  @override
  String circleTurnLate(String date) {
    return 'متأخر من $date';
  }

  @override
  String circlePayTurn(int turn) {
    return 'سجّل دفع الدور $turn';
  }

  @override
  String get circleCollect => 'قبضت الجمعية';

  @override
  String circleHoldsYours(String amount) {
    return 'ليك فيها $amount';
  }

  @override
  String circleYouOwe(String amount) {
    return 'عليك ليها $amount';
  }

  @override
  String get circleFinished => 'خلصت';

  @override
  String get circleEntryPayment => 'دفع دور جمعية';

  @override
  String get circleEntryPayout => 'قبض جمعية';

  @override
  String circleTurnsSemantics(int paid, int total, int mine) {
    return 'دفعت $paid من $total، ودورك رقم $mine';
  }

  @override
  String get circleSavedMessage => 'الجمعية اتحفظت';

  @override
  String get circleDeletedMessage => 'الجمعية اتمسحت';

  @override
  String get circleDeleteConfirmBody =>
      'هتتشال الجمعية وسجلها وأي تأثير ليها على أرصدة حساباتك.';

  @override
  String get circleReminderTitle => 'تذكير بالجمعية';

  @override
  String circleReminderPayout(String name, String when) {
    return '$name: هتقبض $when';
  }

  @override
  String circleReminderGeneric(String when) {
    return 'ليك ميعاد في الجمعية $when';
  }

  @override
  String outlookUntilCircle(String title) {
    return 'لحد قبل ما تقبض $title';
  }
}
