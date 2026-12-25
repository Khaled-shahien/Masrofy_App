import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Application name.
  ///
  /// In ar, this message translates to:
  /// **'مصروفي'**
  String get appName;

  /// No description provided for @settingsAboutDescription.
  ///
  /// In ar, this message translates to:
  /// **'متتبع فلوس محلي وخاص: حسابات، مصاريف، ميزانيات، فواتير، أهداف، ديون وتقارير.'**
  String get settingsAboutDescription;

  /// Dashboard navigation tab label.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get dashboardTab;

  /// History navigation tab label.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get historyTab;

  /// Reports navigation tab label.
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get reportsTab;

  /// Dashboard empty state title.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد معاملات حتى الآن'**
  String get dashboardEmptyTitle;

  /// Dashboard empty state body.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر ملخصات اليوم والأسبوع والشهر هنا.'**
  String get dashboardEmptyBody;

  /// History empty state title.
  ///
  /// In ar, this message translates to:
  /// **'السجل فارغ'**
  String get historyEmptyTitle;

  /// History empty state body.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر المعاملات مرتبة حسب التاريخ.'**
  String get historyEmptyBody;

  /// Reports empty state title.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات للتقارير'**
  String get reportsEmptyTitle;

  /// Reports empty state body.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر الرسوم البيانية بعد تسجيل معاملات.'**
  String get reportsEmptyBody;

  /// Budgets empty state title.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد ميزانيات'**
  String get budgetsEmptyTitle;

  /// Budgets empty state body.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر الميزانيات الشهرية لكل تصنيف هنا.'**
  String get budgetsEmptyBody;

  /// No description provided for @budget.
  ///
  /// In ar, this message translates to:
  /// **'الميزانية'**
  String get budget;

  /// No description provided for @addBudget.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ميزانية'**
  String get addBudget;

  /// No description provided for @editBudget.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الميزانية'**
  String get editBudget;

  /// No description provided for @deleteBudget.
  ///
  /// In ar, this message translates to:
  /// **'حذف الميزانية'**
  String get deleteBudget;

  /// No description provided for @budgetMonthLabel.
  ///
  /// In ar, this message translates to:
  /// **'{month}'**
  String budgetMonthLabel(Object month);

  /// No description provided for @budgetPreviousMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر السابق'**
  String get budgetPreviousMonth;

  /// No description provided for @budgetNextMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر التالي'**
  String get budgetNextMonth;

  /// No description provided for @budgetCategoryLabel.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get budgetCategoryLabel;

  /// No description provided for @budgetCategoryRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر التصنيف'**
  String get budgetCategoryRequired;

  /// No description provided for @budgetAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'مبلغ الميزانية'**
  String get budgetAmountLabel;

  /// No description provided for @budgetAmountRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل مبلغ ميزانية أكبر من صفر'**
  String get budgetAmountRequired;

  /// No description provided for @budgetNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get budgetNoteLabel;

  /// No description provided for @budgetRemaining.
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get budgetRemaining;

  /// No description provided for @budgetExceeded.
  ///
  /// In ar, this message translates to:
  /// **'تم تجاوز الميزانية'**
  String get budgetExceeded;

  /// No description provided for @budgetApproachingLimit.
  ///
  /// In ar, this message translates to:
  /// **'قريب من الحد'**
  String get budgetApproachingLimit;

  /// No description provided for @budgetSafe.
  ///
  /// In ar, this message translates to:
  /// **'ضمن الحد'**
  String get budgetSafe;

  /// No description provided for @budgetSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الميزانية'**
  String get budgetSavedMessage;

  /// No description provided for @budgetDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الميزانية'**
  String get budgetDeletedMessage;

  /// No description provided for @budgetsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الميزانيات'**
  String get budgetsLoadError;

  /// No description provided for @budgetsLoadErrorBody.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديث بيانات الميزانيات. حاول مرة أخرى.'**
  String get budgetsLoadErrorBody;

  /// No description provided for @budgetDuplicateValidation.
  ///
  /// In ar, this message translates to:
  /// **'يوجد ميزانية لهذا التصنيف في الشهر المحدد بالفعل'**
  String get budgetDuplicateValidation;

  /// No description provided for @budgetExpenseCategoryValidation.
  ///
  /// In ar, this message translates to:
  /// **'اختر تصنيف مصروف متاح'**
  String get budgetExpenseCategoryValidation;

  /// No description provided for @budgetNoExpenseCategories.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تصنيفات مصروفات متاحة'**
  String get budgetNoExpenseCategories;

  /// No description provided for @budgetHiddenCategory.
  ///
  /// In ar, this message translates to:
  /// **'تصنيف مخفي'**
  String get budgetHiddenCategory;

  /// No description provided for @budgetCategoryUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تصنيف غير متاح'**
  String get budgetCategoryUnavailable;

  /// No description provided for @budgetDeleteConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف ميزانية {categoryName}؟'**
  String budgetDeleteConfirmation(Object categoryName);

  /// No description provided for @budgetProgressSemantics.
  ///
  /// In ar, this message translates to:
  /// **'تم استخدام {percentage}% من ميزانية {categoryName}'**
  String budgetProgressSemantics(Object categoryName, Object percentage);

  /// Startup loading title.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تشغيل مصروفي'**
  String get startupLoadingTitle;

  /// Startup loading body.
  ///
  /// In ar, this message translates to:
  /// **'يتم تجهيز بياناتك المحلية بأمان.'**
  String get startupLoadingBody;

  /// Startup failure title.
  ///
  /// In ar, this message translates to:
  /// **'تعذر بدء التطبيق'**
  String get startupFailureTitle;

  /// Startup failure body.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ أثناء إعداد البيانات المحلية. حاول مرة أخرى.'**
  String get startupFailureBody;

  /// Settings screen title.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @languageSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get languageSectionTitle;

  /// No description provided for @themeSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get themeSectionTitle;

  /// System theme mode label.
  ///
  /// In ar, this message translates to:
  /// **'حسب النظام'**
  String get themeModeSystem;

  /// No description provided for @themeModeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeModeDark;

  /// Arabic language label.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @languageEnglish.
  ///
  /// In ar, this message translates to:
  /// **'الإنجليزية'**
  String get languageEnglish;

  /// No description provided for @addTransaction.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get addTransaction;

  /// No description provided for @addTransactionTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة معاملة'**
  String get addTransactionTitle;

  /// No description provided for @editTransactionTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المعاملة'**
  String get editTransactionTitle;

  /// No description provided for @saveTransaction.
  ///
  /// In ar, this message translates to:
  /// **'حفظ المعاملة'**
  String get saveTransaction;

  /// No description provided for @updateTransaction.
  ///
  /// In ar, this message translates to:
  /// **'تحديث المعاملة'**
  String get updateTransaction;

  /// No description provided for @transactionSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ المعاملة'**
  String get transactionSavedMessage;

  /// No description provided for @transactionUpdatedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث المعاملة'**
  String get transactionUpdatedMessage;

  /// No description provided for @transactionTypeExpenseForm.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get transactionTypeExpenseForm;

  /// No description provided for @transactionTypeIncomeForm.
  ///
  /// In ar, this message translates to:
  /// **'دخل'**
  String get transactionTypeIncomeForm;

  /// No description provided for @transactionTypeLabel.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get transactionTypeLabel;

  /// No description provided for @transactionAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get transactionAmountLabel;

  /// No description provided for @transactionAmountRequired.
  ///
  /// In ar, this message translates to:
  /// **'أدخل مبلغًا صحيحًا'**
  String get transactionAmountRequired;

  /// No description provided for @transactionCategoryLabel.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get transactionCategoryLabel;

  /// No description provided for @transactionCategoryRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختر التصنيف'**
  String get transactionCategoryRequired;

  /// No description provided for @transactionUnknownCategoryValidation.
  ///
  /// In ar, this message translates to:
  /// **'اختر تصنيفًا متاحًا'**
  String get transactionUnknownCategoryValidation;

  /// No description provided for @transactionCategoryTypeValidation.
  ///
  /// In ar, this message translates to:
  /// **'اختر تصنيفًا مناسبًا لنوع المعاملة'**
  String get transactionCategoryTypeValidation;

  /// No description provided for @transactionPersonLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم الشخص'**
  String get transactionPersonLabel;

  /// No description provided for @transactionWalletLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحساب'**
  String get transactionWalletLabel;

  /// No description provided for @transactionNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة'**
  String get transactionNoteLabel;

  /// No description provided for @transactionDeleteTooltip.
  ///
  /// In ar, this message translates to:
  /// **'حذف المعاملة'**
  String get transactionDeleteTooltip;

  /// No description provided for @transactionDeleteConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد حذف هذه المعاملة؟'**
  String get transactionDeleteConfirmation;

  /// No description provided for @transactionDetailsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المعاملة'**
  String get transactionDetailsTitle;

  /// No description provided for @transactionSearchLabel.
  ///
  /// In ar, this message translates to:
  /// **'بحث في المعاملات'**
  String get transactionSearchLabel;

  /// No description provided for @transactionFiltersTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفلاتر'**
  String get transactionFiltersTitle;

  /// No description provided for @transactionAllTypes.
  ///
  /// In ar, this message translates to:
  /// **'كل الأنواع'**
  String get transactionAllTypes;

  /// No description provided for @transactionAllCategories.
  ///
  /// In ar, this message translates to:
  /// **'كل التصنيفات'**
  String get transactionAllCategories;

  /// No description provided for @transactionAllWallets.
  ///
  /// In ar, this message translates to:
  /// **'كل الحسابات'**
  String get transactionAllWallets;

  /// No description provided for @transactionClearFilters.
  ///
  /// In ar, this message translates to:
  /// **'مسح الفلاتر'**
  String get transactionClearFilters;

  /// No description provided for @transactionDateRange.
  ///
  /// In ar, this message translates to:
  /// **'نطاق التاريخ'**
  String get transactionDateRange;

  /// No description provided for @transactionMinAmount.
  ///
  /// In ar, this message translates to:
  /// **'أقل مبلغ'**
  String get transactionMinAmount;

  /// No description provided for @transactionMaxAmount.
  ///
  /// In ar, this message translates to:
  /// **'أكبر مبلغ'**
  String get transactionMaxAmount;

  /// No description provided for @transactionWithPersonName.
  ///
  /// In ar, this message translates to:
  /// **'بها اسم شخص'**
  String get transactionWithPersonName;

  /// No description provided for @transactionWithNotes.
  ///
  /// In ar, this message translates to:
  /// **'بها ملاحظات'**
  String get transactionWithNotes;

  /// No description provided for @transactionNoMatchesTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد معاملات مطابقة'**
  String get transactionNoMatchesTitle;

  /// No description provided for @transactionNoMatchesBody.
  ///
  /// In ar, this message translates to:
  /// **'عدّل البحث أو الفلاتر لعرض نتائج أكثر.'**
  String get transactionNoMatchesBody;

  /// No description provided for @transactionDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get transactionDateLabel;

  /// No description provided for @unknownCategory.
  ///
  /// In ar, this message translates to:
  /// **'تصنيف غير معروف'**
  String get unknownCategory;

  /// No description provided for @dashboardStartHint.
  ///
  /// In ar, this message translates to:
  /// **'اضغط إضافة لتسجيل أول مصروف.'**
  String get dashboardStartHint;

  /// No description provided for @dashboardRecentTransactionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'آخر المعاملات'**
  String get dashboardRecentTransactionsTitle;

  /// No description provided for @summaryToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get summaryToday;

  /// No description provided for @summaryWeek.
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع'**
  String get summaryWeek;

  /// No description provided for @summaryMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get summaryMonth;

  /// No description provided for @summaryExpense.
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get summaryExpense;

  /// No description provided for @summaryIncome.
  ///
  /// In ar, this message translates to:
  /// **'دخل'**
  String get summaryIncome;

  /// No description provided for @historyStartHint.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من زر إضافة بالأسفل.'**
  String get historyStartHint;

  /// No description provided for @reportsStartHint.
  ///
  /// In ar, this message translates to:
  /// **'سجل مصروفًا واحدًا لترى التوزيع.'**
  String get reportsStartHint;

  /// No description provided for @reportsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقرير المصروفات'**
  String get reportsTitle;

  /// No description provided for @reportsExpenseRatio.
  ///
  /// In ar, this message translates to:
  /// **'{percentage}% من المصروفات'**
  String reportsExpenseRatio(Object percentage);

  /// No description provided for @reportsPeriodToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get reportsPeriodToday;

  /// No description provided for @reportsPeriodThisWeek.
  ///
  /// In ar, this message translates to:
  /// **'هذا الأسبوع'**
  String get reportsPeriodThisWeek;

  /// No description provided for @reportsPeriodThisMonth.
  ///
  /// In ar, this message translates to:
  /// **'هذا الشهر'**
  String get reportsPeriodThisMonth;

  /// No description provided for @reportsPeriodPreviousMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر السابق'**
  String get reportsPeriodPreviousMonth;

  /// No description provided for @reportsPeriodCustom.
  ///
  /// In ar, this message translates to:
  /// **'مخصص'**
  String get reportsPeriodCustom;

  /// No description provided for @reportsDateRange.
  ///
  /// In ar, this message translates to:
  /// **'{startDate} - {endDate}'**
  String reportsDateRange(Object startDate, Object endDate);

  /// No description provided for @reportsFiltersTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفلاتر'**
  String get reportsFiltersTitle;

  /// No description provided for @reportsCategoryFilter.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get reportsCategoryFilter;

  /// No description provided for @reportsWalletFilter.
  ///
  /// In ar, this message translates to:
  /// **'الحساب'**
  String get reportsWalletFilter;

  /// No description provided for @reportsTypeFilter.
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get reportsTypeFilter;

  /// No description provided for @reportsAllCategories.
  ///
  /// In ar, this message translates to:
  /// **'كل التصنيفات'**
  String get reportsAllCategories;

  /// No description provided for @reportsAllWallets.
  ///
  /// In ar, this message translates to:
  /// **'كل الحسابات'**
  String get reportsAllWallets;

  /// No description provided for @reportsAllTypes.
  ///
  /// In ar, this message translates to:
  /// **'الدخل والمصروفات'**
  String get reportsAllTypes;

  /// No description provided for @reportsClearFilters.
  ///
  /// In ar, this message translates to:
  /// **'مسح الفلاتر'**
  String get reportsClearFilters;

  /// No description provided for @reportsDistributionTitle.
  ///
  /// In ar, this message translates to:
  /// **'توزيع المصروفات'**
  String get reportsDistributionTitle;

  /// No description provided for @reportsTrendTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاه عبر الوقت'**
  String get reportsTrendTitle;

  /// No description provided for @reportsNoChartData.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات رسم للفلاتر المحددة'**
  String get reportsNoChartData;

  /// No description provided for @reportsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل التقارير'**
  String get reportsLoadError;

  /// No description provided for @reportsExportMenu.
  ///
  /// In ar, this message translates to:
  /// **'تصدير'**
  String get reportsExportMenu;

  /// No description provided for @exportReportPdf.
  ///
  /// In ar, this message translates to:
  /// **'تصدير التقرير PDF'**
  String get exportReportPdf;

  /// No description provided for @exportTransactionsExcel.
  ///
  /// In ar, this message translates to:
  /// **'تصدير المعاملات Excel'**
  String get exportTransactionsExcel;

  /// No description provided for @exportSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ: {path}'**
  String exportSavedMessage(Object path);

  /// No description provided for @exportFailedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التصدير'**
  String get exportFailedMessage;

  /// No description provided for @settingsDataManagementTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة البيانات'**
  String get settingsDataManagementTitle;

  /// No description provided for @settingsExportBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصدير نسخة احتياطية'**
  String get settingsExportBackupTitle;

  /// No description provided for @settingsExportBackupSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'احفظ نسخة JSON محلية لهذا الجهاز'**
  String get settingsExportBackupSubtitle;

  /// No description provided for @settingsImportBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'استيراد نسخة احتياطية'**
  String get settingsImportBackupTitle;

  /// No description provided for @settingsImportBackupSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استعد البيانات من ملف نسخة محلي'**
  String get settingsImportBackupSubtitle;

  /// No description provided for @settingsExportAllTransactionsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصدير كل المعاملات'**
  String get settingsExportAllTransactionsTitle;

  /// No description provided for @settingsExportAllTransactionsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'احفظ كل المعاملات في ملف Excel'**
  String get settingsExportAllTransactionsSubtitle;

  /// No description provided for @settingsExportCurrentReportTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصدير تقرير الشهر الحالي'**
  String get settingsExportCurrentReportTitle;

  /// No description provided for @settingsExportCurrentReportSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'شارك ملخص PDF لهذا الشهر'**
  String get settingsExportCurrentReportSubtitle;

  /// No description provided for @settingsDeleteAllDataTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف كل البيانات المحلية'**
  String get settingsDeleteAllDataTitle;

  /// No description provided for @settingsDeleteAllDataSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح المعاملات والحسابات والميزانيات والأهداف والديون وإعادة ضبط الإعدادات'**
  String get settingsDeleteAllDataSubtitle;

  /// No description provided for @settingsStoragePrivacyNote.
  ///
  /// In ar, this message translates to:
  /// **'النسخ الاحتياطية تحت تحكمك. لا تتضمن مفاتيح التشفير أو PIN أو البيانات الحيوية أو سجلات التشخيص أو معرفات الجهاز.'**
  String get settingsStoragePrivacyNote;

  /// No description provided for @privacySecuritySectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية والأمان'**
  String get privacySecuritySectionTitle;

  /// No description provided for @hideFinancialAmountsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء المبالغ المالية'**
  String get hideFinancialAmountsTitle;

  /// No description provided for @hideFinancialAmountsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء الأرصدة والإجماليات ومبالغ المعاملات حتى إظهارها'**
  String get hideFinancialAmountsSubtitle;

  /// No description provided for @showAmountsTooltip.
  ///
  /// In ar, this message translates to:
  /// **'إظهار المبالغ'**
  String get showAmountsTooltip;

  /// No description provided for @hideAmountsTooltip.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء المبالغ'**
  String get hideAmountsTooltip;

  /// No description provided for @appLockEnableTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل قفل التطبيق'**
  String get appLockEnableTitle;

  /// No description provided for @appLockEnableSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب PIN عند فتح مصروفي'**
  String get appLockEnableSubtitle;

  /// No description provided for @appLockChangePinTitle.
  ///
  /// In ar, this message translates to:
  /// **'تغيير PIN قفل التطبيق'**
  String get appLockChangePinTitle;

  /// No description provided for @appLockChangePinSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من PIN الحالي قبل تغييره'**
  String get appLockChangePinSubtitle;

  /// No description provided for @appLockDisableTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعطيل قفل التطبيق'**
  String get appLockDisableTitle;

  /// No description provided for @appLockDisableSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من PIN الحالي قبل تعطيل الحماية'**
  String get appLockDisableSubtitle;

  /// No description provided for @appLockPinLabel.
  ///
  /// In ar, this message translates to:
  /// **'PIN'**
  String get appLockPinLabel;

  /// No description provided for @appLockCurrentPinLabel.
  ///
  /// In ar, this message translates to:
  /// **'PIN الحالي'**
  String get appLockCurrentPinLabel;

  /// No description provided for @appLockConfirmPinLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد PIN'**
  String get appLockConfirmPinLabel;

  /// No description provided for @appLockPinHelper.
  ///
  /// In ar, this message translates to:
  /// **'استخدم من ٤ لـ ٨ أرقام، و٦ أرقام أو أكتر أصعب بكتير في التخمين'**
  String get appLockPinHelper;

  /// No description provided for @appLockEnabledMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل قفل التطبيق'**
  String get appLockEnabledMessage;

  /// No description provided for @appLockDisabledMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تعطيل قفل التطبيق'**
  String get appLockDisabledMessage;

  /// No description provided for @appLockPinChangedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير PIN'**
  String get appLockPinChangedMessage;

  /// No description provided for @appLockOperationFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تعديل قفل التطبيق'**
  String get appLockOperationFailed;

  /// No description provided for @appLockUnlockTitle.
  ///
  /// In ar, this message translates to:
  /// **'مصروفي مقفل'**
  String get appLockUnlockTitle;

  /// No description provided for @appLockUnlockBody.
  ///
  /// In ar, this message translates to:
  /// **'أدخل PIN للمتابعة.'**
  String get appLockUnlockBody;

  /// No description provided for @appLockUnlockAction.
  ///
  /// In ar, this message translates to:
  /// **'فتح'**
  String get appLockUnlockAction;

  /// No description provided for @appLockBiometricUnlockAction.
  ///
  /// In ar, this message translates to:
  /// **'استخدام البصمة أو الوجه'**
  String get appLockBiometricUnlockAction;

  /// No description provided for @appLockBiometricReason.
  ///
  /// In ar, this message translates to:
  /// **'فتح مصروفي'**
  String get appLockBiometricReason;

  /// No description provided for @appLockBiometricUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'فتح القفل بالبصمة أو الوجه غير متاح. استخدم PIN.'**
  String get appLockBiometricUnavailable;

  /// No description provided for @appLockBiometricEnableTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل فتح القفل بالبصمة أو الوجه'**
  String get appLockBiometricEnableTitle;

  /// No description provided for @appLockBiometricEnableSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استخدم بصمة الإصبع أو الوجه عند توفرها. يظل PIN متاحًا كبديل.'**
  String get appLockBiometricEnableSubtitle;

  /// No description provided for @appLockBiometricDisableTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعطيل فتح القفل بالبصمة أو الوجه'**
  String get appLockBiometricDisableTitle;

  /// No description provided for @appLockBiometricEnabledMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تفعيل فتح القفل بالبصمة أو الوجه'**
  String get appLockBiometricEnabledMessage;

  /// No description provided for @appLockBiometricDisabledMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تعطيل فتح القفل بالبصمة أو الوجه'**
  String get appLockBiometricDisabledMessage;

  /// No description provided for @appLockIncorrectPin.
  ///
  /// In ar, this message translates to:
  /// **'PIN غير صحيح'**
  String get appLockIncorrectPin;

  /// No description provided for @appLockLockedOutCountdown.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. حاول مرة أخرى بعد {time}.'**
  String appLockLockedOutCountdown(String time);

  /// No description provided for @localPrivacyExplanation.
  ///
  /// In ar, this message translates to:
  /// **'يحفظ مصروفي البيانات محليًا على هذا الجهاز ولا يحتوي حاليًا على مزامنة خلفية. النسخ الاحتياطية التي تنشئها تحت تحكمك. إزالة التطبيق قد تزيل البيانات المحلية إذا لم تكن هناك نسخة احتياطية، كما أن الوصول على مستوى الجهاز قد يؤثر على الخصوصية.'**
  String get localPrivacyExplanation;

  /// No description provided for @backupImportDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'استيراد نسخة احتياطية'**
  String get backupImportDialogTitle;

  /// No description provided for @backupImportInvalidFile.
  ///
  /// In ar, this message translates to:
  /// **'اختر ملف نسخة احتياطية JSON صالحًا من مصروفي'**
  String get backupImportInvalidFile;

  /// No description provided for @backupSelectedFile.
  ///
  /// In ar, this message translates to:
  /// **'الملف المحدد: {fileName}'**
  String backupSelectedFile(Object fileName);

  /// No description provided for @backupImportModeLabel.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الاستعادة'**
  String get backupImportModeLabel;

  /// No description provided for @backupImportMerge.
  ///
  /// In ar, this message translates to:
  /// **'دمج'**
  String get backupImportMerge;

  /// No description provided for @backupImportReplace.
  ///
  /// In ar, this message translates to:
  /// **'استبدال'**
  String get backupImportReplace;

  /// No description provided for @backupImportReplaceWarning.
  ///
  /// In ar, this message translates to:
  /// **'الاستبدال يمسح البيانات المحلية الحالية بعد التحقق من النسخة. يتم إنشاء لقطة رجوع أولًا.'**
  String get backupImportReplaceWarning;

  /// No description provided for @backupImportAction.
  ///
  /// In ar, this message translates to:
  /// **'استيراد'**
  String get backupImportAction;

  /// No description provided for @backupImportSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم استيراد النسخة الاحتياطية'**
  String get backupImportSuccess;

  /// No description provided for @backupImportFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر استيراد النسخة الاحتياطية'**
  String get backupImportFailed;

  /// No description provided for @deleteAllDataDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف البيانات المحلية؟'**
  String get deleteAllDataDialogTitle;

  /// No description provided for @deleteAllDataDialogBody.
  ///
  /// In ar, this message translates to:
  /// **'هيتم مسح المعاملات والحسابات والتحويلات والميزانيات والفواتير والأهداف والديون والإعدادات. التصنيفات الأساسية وحساب الكاش هيرجعوا.'**
  String get deleteAllDataDialogBody;

  /// No description provided for @deleteAllDataConfirmHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب «حذف» للتأكيد'**
  String get deleteAllDataConfirmHint;

  /// No description provided for @deleteAllDataFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف البيانات المحلية'**
  String get deleteAllDataFailed;

  /// No description provided for @deleteAllDataSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف البيانات المحلية'**
  String get deleteAllDataSuccess;

  /// No description provided for @commonConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get commonConfirm;

  /// No description provided for @currencySymbol.
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get currencySymbol;

  /// Settings entry title for category management.
  ///
  /// In ar, this message translates to:
  /// **'تصنيفات المعاملات'**
  String get settingsCategoriesTitle;

  /// Settings entry subtitle for category management.
  ///
  /// In ar, this message translates to:
  /// **'إدارة التصنيفات الافتراضية والمخصصة'**
  String get settingsCategoriesSubtitle;

  /// No description provided for @settingsViewOnboardingTitle.
  ///
  /// In ar, this message translates to:
  /// **'عرض التعريف مرة أخرى'**
  String get settingsViewOnboardingTitle;

  /// No description provided for @settingsViewOnboardingSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إعادة عرض الجولة الترحيبية بدون تغيير إعدادك'**
  String get settingsViewOnboardingSubtitle;

  /// Category management screen title.
  ///
  /// In ar, this message translates to:
  /// **'التصنيفات'**
  String get categoriesTitle;

  /// Category management screen introduction.
  ///
  /// In ar, this message translates to:
  /// **'تحكّم في التصنيفات الظاهرة وحدد الحساب الافتراضي لكل تصنيف.'**
  String get categoriesIntro;

  /// Expense transaction type label.
  ///
  /// In ar, this message translates to:
  /// **'صادر'**
  String get transactionTypeExpense;

  /// Income transaction type label.
  ///
  /// In ar, this message translates to:
  /// **'وارد'**
  String get transactionTypeIncome;

  /// Default categories section heading.
  ///
  /// In ar, this message translates to:
  /// **'التصنيفات الافتراضية'**
  String get defaultCategoriesSection;

  /// Custom categories section heading.
  ///
  /// In ar, this message translates to:
  /// **'تصنيفاتك'**
  String get customCategoriesSection;

  /// Add custom category action.
  ///
  /// In ar, this message translates to:
  /// **'إضافة تصنيف'**
  String get addCategory;

  /// Edit custom category form title.
  ///
  /// In ar, this message translates to:
  /// **'تعديل التصنيف'**
  String get editCategory;

  /// Category name field label.
  ///
  /// In ar, this message translates to:
  /// **'اسم التصنيف'**
  String get categoryNameLabel;

  /// Category icon picker label.
  ///
  /// In ar, this message translates to:
  /// **'الأيقونة'**
  String get categoryIconLabel;

  /// Category color picker label.
  ///
  /// In ar, this message translates to:
  /// **'اللون'**
  String get categoryColorLabel;

  /// Default wallet field label.
  ///
  /// In ar, this message translates to:
  /// **'الحساب الافتراضي'**
  String get categoryDefaultWalletLabel;

  /// Displays a category's selected default wallet.
  ///
  /// In ar, this message translates to:
  /// **'الحساب الافتراضي: {walletName}'**
  String categoryDefaultWalletValue(String walletName);

  /// No default wallet option.
  ///
  /// In ar, this message translates to:
  /// **'بدون حساب افتراضي'**
  String get categoryNoDefaultWallet;

  /// Tooltip for changing a category's default wallet.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الحساب الافتراضي'**
  String get changeDefaultWallet;

  /// Badge shown on a hidden category.
  ///
  /// In ar, this message translates to:
  /// **'مخفي'**
  String get categoryHidden;

  /// Accessibility label for showing a category.
  ///
  /// In ar, this message translates to:
  /// **'إظهار {categoryName}'**
  String showCategoryLabel(String categoryName);

  /// Accessibility label for hiding a category.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء {categoryName}'**
  String hideCategoryLabel(String categoryName);

  /// Accessibility label for editing a custom category.
  ///
  /// In ar, this message translates to:
  /// **'تعديل {categoryName}'**
  String editCategoryLabel(String categoryName);

  /// Accessibility label for a category icon option.
  ///
  /// In ar, this message translates to:
  /// **'خيار الأيقونة {index}'**
  String categoryIconOptionLabel(int index);

  /// Accessibility label for a category color option.
  ///
  /// In ar, this message translates to:
  /// **'خيار اللون {index}'**
  String categoryColorOptionLabel(int index);

  /// Custom categories empty state title.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تصنيفات مخصصة'**
  String get noCustomCategoriesTitle;

  /// Custom categories empty state body.
  ///
  /// In ar, this message translates to:
  /// **'أضف تصنيفًا يناسب طريقة متابعتك لأموالك.'**
  String get noCustomCategoriesBody;

  /// Empty category type title.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تصنيفات هنا بعد'**
  String get noCategoriesTitle;

  /// Empty category type body.
  ///
  /// In ar, this message translates to:
  /// **'أضف تصنيفًا مخصصًا للبدء.'**
  String get noCategoriesBody;

  /// Required category name validation message.
  ///
  /// In ar, this message translates to:
  /// **'أدخل اسم التصنيف'**
  String get categoryNameRequired;

  /// Duplicate category name validation message.
  ///
  /// In ar, this message translates to:
  /// **'يوجد تصنيف بهذا الاسم بالفعل'**
  String get categoryNameAlreadyExists;

  /// Confirmation shown after adding a custom category.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة التصنيف'**
  String get categoryCreatedMessage;

  /// Confirmation shown after editing a custom category.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث التصنيف'**
  String get categoryUpdatedMessage;

  /// Category loading error message.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل التصنيفات'**
  String get categoriesLoadError;

  /// Category save error message.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ التغييرات'**
  String get categoriesSaveError;

  /// Generic cancel action.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get commonCancel;

  /// Generic save action.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get commonDelete;

  /// Generic retry action.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get commonRetry;

  /// Built-in food and drink expense category.
  ///
  /// In ar, this message translates to:
  /// **'أكل وشرب'**
  String get categoryExpenseFoodAndDrink;

  /// Built-in cafes and restaurants expense category.
  ///
  /// In ar, this message translates to:
  /// **'كافيهات ومطاعم'**
  String get categoryExpenseCafesRestaurants;

  /// Built-in transport expense category.
  ///
  /// In ar, this message translates to:
  /// **'نقل ومواصلات'**
  String get categoryExpenseTransport;

  /// Built-in clothing expense category.
  ///
  /// In ar, this message translates to:
  /// **'ملابس'**
  String get categoryExpenseClothing;

  /// Built-in medical expense category.
  ///
  /// In ar, this message translates to:
  /// **'علاج وأدوية'**
  String get categoryExpenseHealthcare;

  /// Built-in household expense category.
  ///
  /// In ar, this message translates to:
  /// **'مصاريف منزلية'**
  String get categoryExpenseHousehold;

  /// Built-in extra expenses category.
  ///
  /// In ar, this message translates to:
  /// **'مصاريف إضافية'**
  String get categoryExpenseExtra;

  /// Built-in person transfer expense category.
  ///
  /// In ar, this message translates to:
  /// **'تحويلات لأشخاص'**
  String get categoryExpensePersonTransfer;

  /// Built-in personal care expense category.
  ///
  /// In ar, this message translates to:
  /// **'حلاقة وعناية شخصية'**
  String get categoryExpensePersonalCare;

  /// Built-in subscriptions expense category.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكات'**
  String get categoryExpenseSubscriptions;

  /// Built-in entertainment expense category.
  ///
  /// In ar, this message translates to:
  /// **'ترفيه وخروجات'**
  String get categoryExpenseEntertainment;

  /// Built-in other expense category.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get categoryExpenseOther;

  /// Built-in salary income category.
  ///
  /// In ar, this message translates to:
  /// **'راتب'**
  String get categoryIncomeSalary;

  /// Built-in freelance income category.
  ///
  /// In ar, this message translates to:
  /// **'عمل حر'**
  String get categoryIncomeFreelance;

  /// Built-in other income category.
  ///
  /// In ar, this message translates to:
  /// **'دخل آخر'**
  String get categoryIncomeOther;

  /// Route error title.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الصفحة'**
  String get notFoundTitle;

  /// Route error body.
  ///
  /// In ar, this message translates to:
  /// **'الوجهة المطلوبة غير متاحة.'**
  String get notFoundBody;

  /// No description provided for @onboardingSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get onboardingNext;

  /// No description provided for @onboardingBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get onboardingBack;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get onboardingGetStarted;

  /// No description provided for @onboardingPageIndicator.
  ///
  /// In ar, this message translates to:
  /// **'الصفحة {page} من {count}'**
  String onboardingPageIndicator(int page, int count);

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا بيك في مصروفي'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المصروف زي ما بتقوله، ومصروفي يطلّع منه المبلغ والتصنيف والحساب واليوم.'**
  String get onboardingWelcomeBody;

  /// No description provided for @onboardingBudgetsTitle.
  ///
  /// In ar, this message translates to:
  /// **'اعرف هتوصل لآخر الشهر بكام'**
  String get onboardingBudgetsTitle;

  /// No description provided for @onboardingBudgetsBody.
  ///
  /// In ar, this message translates to:
  /// **'ميزانيات لكل تصنيف، وتوقّع للرصيد بعد الفواتير الجاية، وتقارير توضّح فلوسك بتروح فين.'**
  String get onboardingBudgetsBody;

  /// No description provided for @onboardingPrivacyTitle.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك على موبايلك بس'**
  String get onboardingPrivacyTitle;

  /// No description provided for @onboardingPrivacyBody.
  ///
  /// In ar, this message translates to:
  /// **'من غير حساب ولا إنترنت. اقفل التطبيق برقم سري أو بصمة، واخفي المبالغ وقت ما تحب.'**
  String get onboardingPrivacyBody;

  /// No description provided for @onboardingBackupTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ احتياطي وتصدير'**
  String get onboardingBackupTitle;

  /// No description provided for @onboardingBackupBody.
  ///
  /// In ar, this message translates to:
  /// **'احفظ نسخة بكلمة سر في المكان اللي تختاره، وصدّر تقاريرك PDF أو Excel.'**
  String get onboardingBackupBody;

  /// Startup failure body when encrypted local data exists but its key is missing.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن قراءة البيانات المحلية على هذا الجهاز. يحدث هذا غالبًا بعد نقل التطبيق من جهاز آخر أو استعادة نسخة احتياطية للجهاز بدون مفتاح التشفير. يمكنك إعادة ضبط البيانات المحلية ثم استعادة ملف نسخة احتياطية من مصروفي.'**
  String get startupUnreadableDataBody;

  /// Button that deletes unreadable local data during startup recovery.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ضبط البيانات المحلية'**
  String get startupResetLocalDataAction;

  /// Confirmation dialog title for startup data reset.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ضبط البيانات المحلية؟'**
  String get startupResetLocalDataTitle;

  /// Confirmation dialog body for startup data reset.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف البيانات المحلية غير القابلة للقراءة نهائيًا. يمكنك بعد ذلك استعادة ملف نسخة احتياطية من الإعدادات.'**
  String get startupResetLocalDataBody;

  /// Shown on the lock screen when secure storage cannot be read.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الوصول إلى التخزين الآمن على الجهاز. حاول مرة أخرى.'**
  String get appLockUnavailableMessage;

  /// Semantics label for the privacy cover shown in the app switcher.
  ///
  /// In ar, this message translates to:
  /// **'المحتوى مخفي لحماية خصوصيتك'**
  String get appLockPrivacyCoverLabel;

  /// Label shown in the blocking progress dialog.
  ///
  /// In ar, this message translates to:
  /// **'يرجى الانتظار…'**
  String get commonPleaseWait;

  /// Generic continue button.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get commonContinue;

  /// Title of the warning shown before exporting a backup.
  ///
  /// In ar, this message translates to:
  /// **'احتفظ بالنسخة الاحتياطية في مكان آمن'**
  String get backupExportWarningTitle;

  /// Warning shown before exporting an unencrypted backup.
  ///
  /// In ar, this message translates to:
  /// **'ملف النسخة الاحتياطية يحتوي على كل بياناتك المالية بدون تشفير. احفظه في مكان آمن ولا تشاركه مع أي شخص.'**
  String get backupExportWarningBody;

  /// Shown when transactions cannot be loaded.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المعاملات'**
  String get transactionsLoadError;

  /// Shown when saving a transaction fails.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ المعاملة'**
  String get transactionSaveFailed;

  /// Shown when deleting a transaction fails.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حذف المعاملة'**
  String get transactionDeleteFailed;

  /// Generic body text for a screen whose data failed to load.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل بياناتك المحلية. حاول مرة أخرى.'**
  String get commonLoadErrorBody;

  /// Settings action that exports the local error log.
  ///
  /// In ar, this message translates to:
  /// **'تصدير سجل التشخيص'**
  String get settingsExportDiagnosticsTitle;

  /// Subtitle of the export diagnostics action.
  ///
  /// In ar, this message translates to:
  /// **'سجل أخطاء بدون أي بيانات مالية، لمشاركته عند الإبلاغ عن مشكلة'**
  String get settingsExportDiagnosticsSubtitle;

  /// Column header in exported report summary.
  ///
  /// In ar, this message translates to:
  /// **'المؤشر'**
  String get exportMetricHeader;

  /// Column header in exported report summary.
  ///
  /// In ar, this message translates to:
  /// **'القيمة'**
  String get exportValueHeader;

  /// Net balance row label in exported report.
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get exportNetLabel;

  /// Transaction count row label in exported report.
  ///
  /// In ar, this message translates to:
  /// **'عدد المعاملات'**
  String get exportTransactionCountLabel;

  /// Daily average row label in exported report.
  ///
  /// In ar, this message translates to:
  /// **'متوسط المصروف اليومي'**
  String get exportDailyAverageLabel;

  /// Category breakdown heading in exported report.
  ///
  /// In ar, this message translates to:
  /// **'التصنيفات'**
  String get exportCategoriesHeading;

  /// Snackbar after deleting a transaction.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف المعاملة'**
  String get transactionDeletedMessage;

  /// Undo action label.
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get commonUndo;

  /// No description provided for @discardEntryTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقفل من غير حفظ؟'**
  String get discardEntryTitle;

  /// No description provided for @discardEntryBody.
  ///
  /// In ar, this message translates to:
  /// **'اللي كتبته هيضيع.'**
  String get discardEntryBody;

  /// No description provided for @discardEntryConfirm.
  ///
  /// In ar, this message translates to:
  /// **'اقفل'**
  String get discardEntryConfirm;

  /// No description provided for @discardEntryCancel.
  ///
  /// In ar, this message translates to:
  /// **'كمّل كتابة'**
  String get discardEntryCancel;

  /// No description provided for @accountsTab.
  ///
  /// In ar, this message translates to:
  /// **'الحسابات'**
  String get accountsTab;

  /// No description provided for @planTab.
  ///
  /// In ar, this message translates to:
  /// **'الخطة'**
  String get planTab;

  /// No description provided for @settingsTooltip.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTooltip;

  /// No description provided for @accountsAvailableLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفلوس المتاحة'**
  String get accountsAvailableLabel;

  /// No description provided for @accountsCardDebtLabel.
  ///
  /// In ar, this message translates to:
  /// **'مستحق على الكروت'**
  String get accountsCardDebtLabel;

  /// No description provided for @accountsNetLabel.
  ///
  /// In ar, this message translates to:
  /// **'الصافي بعد الكروت'**
  String get accountsNetLabel;

  /// No description provided for @accountsManualNote.
  ///
  /// In ar, this message translates to:
  /// **'الأرصدة بتتحسب من اللي بتسجله بنفسك. مصروفي مش بيتصل بالبنك أو المحافظ.'**
  String get accountsManualNote;

  /// No description provided for @accountsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش حسابات لسه'**
  String get accountsEmptyTitle;

  /// No description provided for @accountsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'ضيف الكاش أو المحفظة أو الحساب البنكي عشان تعرف فلوسك فين.'**
  String get accountsEmptyBody;

  /// No description provided for @accountsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الحسابات'**
  String get accountsLoadError;

  /// No description provided for @accountsArchivedSection.
  ///
  /// In ar, this message translates to:
  /// **'حسابات مؤرشفة'**
  String get accountsArchivedSection;

  /// No description provided for @addAccount.
  ///
  /// In ar, this message translates to:
  /// **'إضافة حساب'**
  String get addAccount;

  /// No description provided for @editAccount.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الحساب'**
  String get editAccount;

  /// No description provided for @accountPresetsTitle.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ من'**
  String get accountPresetsTitle;

  /// No description provided for @accountNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم الحساب'**
  String get accountNameLabel;

  /// No description provided for @accountNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم لحد ٤٠ حرف'**
  String get accountNameRequired;

  /// No description provided for @accountKindFieldLabel.
  ///
  /// In ar, this message translates to:
  /// **'نوع الحساب'**
  String get accountKindFieldLabel;

  /// No description provided for @accountOpeningBalanceLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد الافتتاحي'**
  String get accountOpeningBalanceLabel;

  /// No description provided for @accountOpeningBalanceHelp.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد قبل أول عملية هتسجلها هنا'**
  String get accountOpeningBalanceHelp;

  /// No description provided for @accountCardOpeningHelp.
  ///
  /// In ar, this message translates to:
  /// **'اكتب المبلغ المستحق بالسالب، مثلاً ‎-2500'**
  String get accountCardOpeningHelp;

  /// No description provided for @accountCreditLimitLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحد الائتماني'**
  String get accountCreditLimitLabel;

  /// No description provided for @accountIncludeInTotal.
  ///
  /// In ar, this message translates to:
  /// **'احسبه في إجمالي رصيدك'**
  String get accountIncludeInTotal;

  /// No description provided for @accountIconLabel.
  ///
  /// In ar, this message translates to:
  /// **'الأيقونة'**
  String get accountIconLabel;

  /// No description provided for @accountColorLabel.
  ///
  /// In ar, this message translates to:
  /// **'اللون'**
  String get accountColorLabel;

  /// No description provided for @accountNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة (اختياري)'**
  String get accountNoteLabel;

  /// No description provided for @accountSecurityHint.
  ///
  /// In ar, this message translates to:
  /// **'متكتبش أرقام كروت أو باسوردات أو أكواد PIN.'**
  String get accountSecurityHint;

  /// No description provided for @accountSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الحساب'**
  String get accountSavedMessage;

  /// No description provided for @accountArchiveAction.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة'**
  String get accountArchiveAction;

  /// No description provided for @accountUnarchiveAction.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الأرشفة'**
  String get accountUnarchiveAction;

  /// No description provided for @accountArchivedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تمت أرشفة الحساب. سجله لسه موجود.'**
  String get accountArchivedMessage;

  /// No description provided for @accountDeleteAction.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get accountDeleteAction;

  /// No description provided for @accountDeleteConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف {name}؟'**
  String accountDeleteConfirmTitle(String name);

  /// No description provided for @accountDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'الحذف متاح بس للحسابات اللي ملهاش أي حركة.'**
  String get accountDeleteConfirmBody;

  /// No description provided for @accountDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الحساب'**
  String get accountDeletedMessage;

  /// No description provided for @accountKindCash.
  ///
  /// In ar, this message translates to:
  /// **'كاش'**
  String get accountKindCash;

  /// No description provided for @accountKindMobileWallet.
  ///
  /// In ar, this message translates to:
  /// **'محفظة موبايل'**
  String get accountKindMobileWallet;

  /// No description provided for @accountKindBank.
  ///
  /// In ar, this message translates to:
  /// **'حساب بنكي'**
  String get accountKindBank;

  /// No description provided for @accountKindDebitCard.
  ///
  /// In ar, this message translates to:
  /// **'كارت خصم'**
  String get accountKindDebitCard;

  /// No description provided for @accountKindCreditCard.
  ///
  /// In ar, this message translates to:
  /// **'كريدت كارد'**
  String get accountKindCreditCard;

  /// No description provided for @accountKindSavings.
  ///
  /// In ar, this message translates to:
  /// **'توفير'**
  String get accountKindSavings;

  /// No description provided for @accountKindOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get accountKindOther;

  /// No description provided for @accountAvailableCredit.
  ///
  /// In ar, this message translates to:
  /// **'متاح للصرف: {amount}'**
  String accountAvailableCredit(String amount);

  /// No description provided for @accountOwedLabel.
  ///
  /// In ar, this message translates to:
  /// **'مستحق: {amount}'**
  String accountOwedLabel(String amount);

  /// No description provided for @accountExcludedFromTotal.
  ///
  /// In ar, this message translates to:
  /// **'مش محسوب في الإجمالي'**
  String get accountExcludedFromTotal;

  /// No description provided for @accountActivityTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحركة'**
  String get accountActivityTitle;

  /// No description provided for @accountActivityEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش حركة على الحساب ده لسه'**
  String get accountActivityEmpty;

  /// No description provided for @accountOpeningEntry.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد الافتتاحي'**
  String get accountOpeningEntry;

  /// No description provided for @reconcileAction.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الرصيد'**
  String get reconcileAction;

  /// No description provided for @reconcileTitle.
  ///
  /// In ar, this message translates to:
  /// **'رصيد {name} الحقيقي'**
  String reconcileTitle(String name);

  /// No description provided for @reconcileActualLabel.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد الفعلي دلوقتي'**
  String get reconcileActualLabel;

  /// No description provided for @reconcileReasonLabel.
  ///
  /// In ar, this message translates to:
  /// **'السبب (اختياري)'**
  String get reconcileReasonLabel;

  /// No description provided for @reconcileExplanation.
  ///
  /// In ar, this message translates to:
  /// **'هنسجل تسوية بالفرق عشان سجلك يفضل واضح. التسوية مش بتتحسب دخل أو مصروف.'**
  String get reconcileExplanation;

  /// No description provided for @reconcileNoChange.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد مظبوط بالفعل'**
  String get reconcileNoChange;

  /// No description provided for @reconcileSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث الرصيد'**
  String get reconcileSavedMessage;

  /// No description provided for @transferModeLabel.
  ///
  /// In ar, this message translates to:
  /// **'تحويل'**
  String get transferModeLabel;

  /// No description provided for @transferFromLabel.
  ///
  /// In ar, this message translates to:
  /// **'من حساب'**
  String get transferFromLabel;

  /// No description provided for @transferToLabel.
  ///
  /// In ar, this message translates to:
  /// **'إلى حساب'**
  String get transferToLabel;

  /// No description provided for @transferAccountsRequired.
  ///
  /// In ar, this message translates to:
  /// **'اختار الحسابين'**
  String get transferAccountsRequired;

  /// No description provided for @transferSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التحويل'**
  String get transferSavedMessage;

  /// No description provided for @movementTransferTo.
  ///
  /// In ar, this message translates to:
  /// **'تحويل إلى {name}'**
  String movementTransferTo(String name);

  /// No description provided for @movementTransferFrom.
  ///
  /// In ar, this message translates to:
  /// **'تحويل من {name}'**
  String movementTransferFrom(String name);

  /// No description provided for @movementAdjustment.
  ///
  /// In ar, this message translates to:
  /// **'تسوية رصيد'**
  String get movementAdjustment;

  /// No description provided for @movementDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم الحذف'**
  String get movementDeletedMessage;

  /// No description provided for @unknownAccount.
  ///
  /// In ar, this message translates to:
  /// **'حساب غير معروف'**
  String get unknownAccount;

  /// No description provided for @accountFailureSameAccount.
  ///
  /// In ar, this message translates to:
  /// **'اختار حسابين مختلفين'**
  String get accountFailureSameAccount;

  /// No description provided for @accountFailureArchived.
  ///
  /// In ar, this message translates to:
  /// **'الحساب ده مؤرشف'**
  String get accountFailureArchived;

  /// No description provided for @accountFailureInUse.
  ///
  /// In ar, this message translates to:
  /// **'الحساب ده عليه حركة. أرشفه بدل الحذف.'**
  String get accountFailureInUse;

  /// No description provided for @accountFailureSave.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الحفظ. حاول تاني.'**
  String get accountFailureSave;

  /// No description provided for @dashboardTotalBalance.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي رصيدك'**
  String get dashboardTotalBalance;

  /// No description provided for @dashboardSeeAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get dashboardSeeAll;

  /// No description provided for @dashboardUpcomingTitle.
  ///
  /// In ar, this message translates to:
  /// **'مدفوعات جاية'**
  String get dashboardUpcomingTitle;

  /// No description provided for @dashboardDebtsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الديون'**
  String get dashboardDebtsTitle;

  /// No description provided for @debtsOwedToMeTotal.
  ///
  /// In ar, this message translates to:
  /// **'ليك عند الناس'**
  String get debtsOwedToMeTotal;

  /// No description provided for @debtsIOweTotal.
  ///
  /// In ar, this message translates to:
  /// **'عليك للناس'**
  String get debtsIOweTotal;

  /// No description provided for @debtsExplanation.
  ///
  /// In ar, this message translates to:
  /// **'السلف مش بتتحسب مصروف، والسداد مش بيتحسب دخل.'**
  String get debtsExplanation;

  /// No description provided for @debtsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ديون'**
  String get debtsEmptyTitle;

  /// No description provided for @debtsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'سجل الفلوس اللي سلفتها أو استلفتها وتابع السداد.'**
  String get debtsEmptyBody;

  /// No description provided for @debtsSettledSection.
  ///
  /// In ar, this message translates to:
  /// **'اتسددت'**
  String get debtsSettledSection;

  /// No description provided for @debtsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الديون'**
  String get debtsLoadError;

  /// No description provided for @addDebt.
  ///
  /// In ar, this message translates to:
  /// **'إضافة دين'**
  String get addDebt;

  /// No description provided for @debtDirectionOwedToMe.
  ///
  /// In ar, this message translates to:
  /// **'سلّفت حد'**
  String get debtDirectionOwedToMe;

  /// No description provided for @debtDirectionIOwe.
  ///
  /// In ar, this message translates to:
  /// **'استلفت من حد'**
  String get debtDirectionIOwe;

  /// No description provided for @debtPersonLabel.
  ///
  /// In ar, this message translates to:
  /// **'الشخص'**
  String get debtPersonLabel;

  /// No description provided for @debtPersonRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الشخص'**
  String get debtPersonRequired;

  /// No description provided for @debtAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get debtAmountLabel;

  /// No description provided for @debtAccountLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفلوس اتحركت من/إلى'**
  String get debtAccountLabel;

  /// No description provided for @debtNoAccount.
  ///
  /// In ar, this message translates to:
  /// **'بدون حساب (تسجيل بس)'**
  String get debtNoAccount;

  /// No description provided for @debtDueDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد السداد (اختياري)'**
  String get debtDueDateLabel;

  /// No description provided for @debtNoDueDate.
  ///
  /// In ar, this message translates to:
  /// **'بدون ميعاد'**
  String get debtNoDueDate;

  /// No description provided for @debtNoteLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظة (اختياري)'**
  String get debtNoteLabel;

  /// No description provided for @debtRemaining.
  ///
  /// In ar, this message translates to:
  /// **'باقي {amount}'**
  String debtRemaining(String amount);

  /// No description provided for @debtSettled.
  ///
  /// In ar, this message translates to:
  /// **'اتسدد بالكامل'**
  String get debtSettled;

  /// No description provided for @debtDueOn.
  ///
  /// In ar, this message translates to:
  /// **'السداد {date}'**
  String debtDueOn(String date);

  /// No description provided for @debtOverdue.
  ///
  /// In ar, this message translates to:
  /// **'متأخر'**
  String get debtOverdue;

  /// No description provided for @debtRecordRepayment.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل سداد'**
  String get debtRecordRepayment;

  /// No description provided for @debtAddMore.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مبلغ'**
  String get debtAddMore;

  /// No description provided for @debtRepaymentTooHigh.
  ///
  /// In ar, this message translates to:
  /// **'أكبر من الباقي ({amount})'**
  String debtRepaymentTooHigh(String amount);

  /// No description provided for @debtHistoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get debtHistoryTitle;

  /// No description provided for @debtEntryHasRepayments.
  ///
  /// In ar, this message translates to:
  /// **'امسح السداد الأول: المسدَّد هيبقى أكبر من الدين'**
  String get debtEntryHasRepayments;

  /// No description provided for @debtEntryDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'هيتشال القيد ده بس من السجل، ومعاه تأثيره على رصيد الحساب.'**
  String get debtEntryDeleteConfirmBody;

  /// No description provided for @debtEntryLent.
  ///
  /// In ar, this message translates to:
  /// **'سلفة'**
  String get debtEntryLent;

  /// No description provided for @debtEntryBorrowed.
  ///
  /// In ar, this message translates to:
  /// **'استلاف'**
  String get debtEntryBorrowed;

  /// No description provided for @debtEntryRepayment.
  ///
  /// In ar, this message translates to:
  /// **'سداد'**
  String get debtEntryRepayment;

  /// No description provided for @debtDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'هيتشال الدين وسجله وأي تأثير له على أرصدة حساباتك.'**
  String get debtDeleteConfirmBody;

  /// No description provided for @debtSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم الحفظ'**
  String get debtSavedMessage;

  /// No description provided for @debtDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الدين'**
  String get debtDeletedMessage;

  /// No description provided for @goalsVirtualNote.
  ///
  /// In ar, this message translates to:
  /// **'الأهداف افتراضية: الإضافة للهدف مش بتنقل فلوس بين حساباتك.'**
  String get goalsVirtualNote;

  /// No description provided for @goalsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش أهداف لسه'**
  String get goalsEmptyTitle;

  /// No description provided for @goalsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'موبايل جديد، سفرية، أو احتياطي للطوارئ — حدد هدفك وتابع تقدمك.'**
  String get goalsEmptyBody;

  /// No description provided for @goalsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الأهداف'**
  String get goalsLoadError;

  /// No description provided for @goalsReachedSection.
  ///
  /// In ar, this message translates to:
  /// **'أهداف اتحققت'**
  String get goalsReachedSection;

  /// No description provided for @addGoal.
  ///
  /// In ar, this message translates to:
  /// **'إضافة هدف'**
  String get addGoal;

  /// No description provided for @editGoal.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الهدف'**
  String get editGoal;

  /// No description provided for @goalNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم الهدف'**
  String get goalNameLabel;

  /// No description provided for @goalNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الهدف'**
  String get goalNameRequired;

  /// No description provided for @goalTargetLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ المطلوب'**
  String get goalTargetLabel;

  /// No description provided for @goalDeadlineLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ المستهدف (اختياري)'**
  String get goalDeadlineLabel;

  /// No description provided for @goalNoDeadline.
  ///
  /// In ar, this message translates to:
  /// **'بدون تاريخ'**
  String get goalNoDeadline;

  /// No description provided for @goalLinkedAccountLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفلوس محطوطة في (اختياري)'**
  String get goalLinkedAccountLabel;

  /// No description provided for @goalSavedOf.
  ///
  /// In ar, this message translates to:
  /// **'{saved} من {target}'**
  String goalSavedOf(String saved, String target);

  /// No description provided for @goalReached.
  ///
  /// In ar, this message translates to:
  /// **'الهدف اتحقق'**
  String get goalReached;

  /// No description provided for @goalMonthlyNeeded.
  ///
  /// In ar, this message translates to:
  /// **'محتاج توفر {amount} في الشهر'**
  String goalMonthlyNeeded(String amount);

  /// No description provided for @goalContribute.
  ///
  /// In ar, this message translates to:
  /// **'إضافة فلوس'**
  String get goalContribute;

  /// No description provided for @goalWithdraw.
  ///
  /// In ar, this message translates to:
  /// **'سحب'**
  String get goalWithdraw;

  /// No description provided for @goalWithdrawTooHigh.
  ///
  /// In ar, this message translates to:
  /// **'تقدر تسحب لحد {amount}'**
  String goalWithdrawTooHigh(String amount);

  /// No description provided for @goalDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'هيتشال الهدف وسجله. أرصدة حساباتك مش هتتأثر.'**
  String get goalDeleteConfirmBody;

  /// No description provided for @goalSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الهدف'**
  String get goalSavedMessage;

  /// No description provided for @goalDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الهدف'**
  String get goalDeletedMessage;

  /// No description provided for @billsExplanation.
  ///
  /// In ar, this message translates to:
  /// **'التذكير مش بيسجل حاجة. لما تدفع، دوس «تم الدفع» وهتتسجل كمعاملة.'**
  String get billsExplanation;

  /// No description provided for @billsEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش فواتير'**
  String get billsEmptyTitle;

  /// No description provided for @billsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'ضيف الإيجار، النت، الكهربا، الأقساط أو المرتب.'**
  String get billsEmptyBody;

  /// No description provided for @billsLoadError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الفواتير'**
  String get billsLoadError;

  /// No description provided for @billsInactiveSection.
  ///
  /// In ar, this message translates to:
  /// **'متوقفة أو منتهية'**
  String get billsInactiveSection;

  /// No description provided for @addBill.
  ///
  /// In ar, this message translates to:
  /// **'إضافة فاتورة'**
  String get addBill;

  /// No description provided for @editBill.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الفاتورة'**
  String get editBill;

  /// No description provided for @billTitleLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get billTitleLabel;

  /// No description provided for @billTitleRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم'**
  String get billTitleRequired;

  /// No description provided for @billAmountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ المتوقع'**
  String get billAmountLabel;

  /// No description provided for @billVariableAmount.
  ///
  /// In ar, this message translates to:
  /// **'المبلغ بيتغير كل مرة'**
  String get billVariableAmount;

  /// No description provided for @billFrequencyLabel.
  ///
  /// In ar, this message translates to:
  /// **'بيتكرر'**
  String get billFrequencyLabel;

  /// No description provided for @billFrequencyWeekly.
  ///
  /// In ar, this message translates to:
  /// **'كل أسبوع'**
  String get billFrequencyWeekly;

  /// No description provided for @billFrequencyMonthly.
  ///
  /// In ar, this message translates to:
  /// **'كل شهر'**
  String get billFrequencyMonthly;

  /// No description provided for @billFrequencyYearly.
  ///
  /// In ar, this message translates to:
  /// **'كل سنة'**
  String get billFrequencyYearly;

  /// No description provided for @billFirstDueLabel.
  ///
  /// In ar, this message translates to:
  /// **'أول ميعاد'**
  String get billFirstDueLabel;

  /// No description provided for @billOccurrenceLimitLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد الدفعات (للأقساط، اختياري)'**
  String get billOccurrenceLimitLabel;

  /// No description provided for @billOccurrenceLimitInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم من ١ لـ ٦٠٠'**
  String get billOccurrenceLimitInvalid;

  /// No description provided for @billDueToday.
  ///
  /// In ar, this message translates to:
  /// **'النهارده'**
  String get billDueToday;

  /// No description provided for @billDueIn.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =1{بكرة} =2{بعد يومين} few{بعد {days} أيام} other{بعد {days} يوم}}'**
  String billDueIn(int days);

  /// No description provided for @billOverdueBy.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =1{متأخرة يوم} =2{متأخرة يومين} few{متأخرة {days} أيام} other{متأخرة {days} يوم}}'**
  String billOverdueBy(int days);

  /// No description provided for @billMarkPaid.
  ///
  /// In ar, this message translates to:
  /// **'تم الدفع'**
  String get billMarkPaid;

  /// No description provided for @billMarkReceived.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام'**
  String get billMarkReceived;

  /// No description provided for @billSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي المرة دي'**
  String get billSkip;

  /// No description provided for @billPause.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get billPause;

  /// No description provided for @billResume.
  ///
  /// In ar, this message translates to:
  /// **'استئناف'**
  String get billResume;

  /// No description provided for @billPaused.
  ///
  /// In ar, this message translates to:
  /// **'متوقفة'**
  String get billPaused;

  /// No description provided for @billFinished.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get billFinished;

  /// No description provided for @billPaidMessage.
  ///
  /// In ar, this message translates to:
  /// **'اتسجلت كمعاملة'**
  String get billPaidMessage;

  /// No description provided for @billSkippedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم التخطي'**
  String get billSkippedMessage;

  /// No description provided for @billPayTitle.
  ///
  /// In ar, this message translates to:
  /// **'دفع {name}'**
  String billPayTitle(String name);

  /// No description provided for @billPaidCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لسه متدفعتش} =1{اتدفعت مرة} =2{اتدفعت مرتين} few{اتدفعت {count} مرات} other{اتدفعت {count} مرة}}'**
  String billPaidCount(int count);

  /// No description provided for @billDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'المدفوعات اللي اتسجلت هتفضل في سجلك.'**
  String get billDeleteConfirmBody;

  /// No description provided for @billSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الفاتورة'**
  String get billSavedMessage;

  /// No description provided for @billDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الفاتورة'**
  String get billDeletedMessage;

  /// No description provided for @planBudgets.
  ///
  /// In ar, this message translates to:
  /// **'الميزانيات'**
  String get planBudgets;

  /// No description provided for @planBills.
  ///
  /// In ar, this message translates to:
  /// **'الفواتير'**
  String get planBills;

  /// No description provided for @planGoals.
  ///
  /// In ar, this message translates to:
  /// **'الأهداف'**
  String get planGoals;

  /// No description provided for @planDebts.
  ///
  /// In ar, this message translates to:
  /// **'الديون'**
  String get planDebts;

  /// No description provided for @commonEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get commonEdit;

  /// No description provided for @commonDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get commonDateLabel;

  /// No description provided for @activityTransactions.
  ///
  /// In ar, this message translates to:
  /// **'المعاملات'**
  String get activityTransactions;

  /// No description provided for @activityTransfers.
  ///
  /// In ar, this message translates to:
  /// **'التحويلات'**
  String get activityTransfers;

  /// No description provided for @activityTransfersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش تحويلات أو تسويات لسه'**
  String get activityTransfersEmpty;

  /// No description provided for @activityTransfersBody.
  ///
  /// In ar, this message translates to:
  /// **'التحويلات بين حساباتك والتسويات بتغيّر الأرصدة بس، ومش بتتحسب دخل أو مصروف.'**
  String get activityTransfersBody;

  /// No description provided for @billReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بفاتورة'**
  String get billReminderTitle;

  /// No description provided for @billReminderWhen.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =0{النهارده} =1{بكرة} =2{بعد يومين} few{بعد {days} أيام} other{بعد {days} يوم}}'**
  String billReminderWhen(int days);

  /// No description provided for @billReminderBody.
  ///
  /// In ar, this message translates to:
  /// **'{name}: الميعاد {when}'**
  String billReminderBody(String name, String when);

  /// No description provided for @billReminderBodyGeneric.
  ///
  /// In ar, this message translates to:
  /// **'عندك دفعة مستحقة {when}'**
  String billReminderBodyGeneric(String when);

  /// No description provided for @notificationChannelBills.
  ///
  /// In ar, this message translates to:
  /// **'تذكيرات الفواتير'**
  String get notificationChannelBills;

  /// No description provided for @settingsRemindersTitle.
  ///
  /// In ar, this message translates to:
  /// **'التذكيرات'**
  String get settingsRemindersTitle;

  /// No description provided for @billRemindersToggle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بالفواتير'**
  String get billRemindersToggle;

  /// No description provided for @billRemindersSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إشعار قبل ميعاد كل فاتورة أو دور جمعية. المبالغ مش بتظهر في الإشعار.'**
  String get billRemindersSubtitle;

  /// No description provided for @billReminderDaysLabel.
  ///
  /// In ar, this message translates to:
  /// **'إمتى'**
  String get billReminderDaysLabel;

  /// No description provided for @billReminderDaysOption.
  ///
  /// In ar, this message translates to:
  /// **'{days, plural, =0{يوم الميعاد} =1{قبلها بيوم} =2{قبلها بيومين} few{قبلها بـ {days} أيام} other{قبلها بـ {days} يوم}}'**
  String billReminderDaysOption(int days);

  /// No description provided for @billReminderHourLabel.
  ///
  /// In ar, this message translates to:
  /// **'الساعة'**
  String get billReminderHourLabel;

  /// No description provided for @billRemindersPermissionDenied.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات مقفولة من إعدادات الموبايل. فعّلها عشان توصلك التذكيرات.'**
  String get billRemindersPermissionDenied;

  /// No description provided for @billRemindersPrivacyNote.
  ///
  /// In ar, this message translates to:
  /// **'لما يكون قفل التطبيق أو إخفاء المبالغ شغال، الإشعار مش بيظهر اسم الفاتورة.'**
  String get billRemindersPrivacyNote;

  /// No description provided for @backupProtectTitle.
  ///
  /// In ar, this message translates to:
  /// **'احمي النسخة الاحتياطية بكلمة سر'**
  String get backupProtectTitle;

  /// No description provided for @backupProtectBody.
  ///
  /// In ar, this message translates to:
  /// **'النسخة فيها كل بياناتك المالية وأسماء الناس اللي في الديون. لو حطيت كلمة سر هتتشفّر ومحدش يقدر يفتحها غيرك.'**
  String get backupProtectBody;

  /// No description provided for @backupPassphraseLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر'**
  String get backupPassphraseLabel;

  /// No description provided for @backupPassphraseConfirmLabel.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة السر تاني'**
  String get backupPassphraseConfirmLabel;

  /// No description provided for @backupPassphraseTooShort.
  ///
  /// In ar, this message translates to:
  /// **'٨ حروف على الأقل'**
  String get backupPassphraseTooShort;

  /// No description provided for @backupPassphraseMismatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتين السر مش زي بعض'**
  String get backupPassphraseMismatch;

  /// No description provided for @backupPassphraseForgetWarning.
  ///
  /// In ar, this message translates to:
  /// **'لو نسيت كلمة السر مش هتقدر ترجّع النسخة دي. مصروفي مش بيحتفظ بيها في أي مكان.'**
  String get backupPassphraseForgetWarning;

  /// No description provided for @backupEncryptAndSave.
  ///
  /// In ar, this message translates to:
  /// **'شفّر واحفظ'**
  String get backupEncryptAndSave;

  /// No description provided for @backupSaveWithoutPassword.
  ///
  /// In ar, this message translates to:
  /// **'احفظ من غير كلمة سر'**
  String get backupSaveWithoutPassword;

  /// No description provided for @backupEnterPassphraseTitle.
  ///
  /// In ar, this message translates to:
  /// **'النسخة دي محمية بكلمة سر'**
  String get backupEnterPassphraseTitle;

  /// No description provided for @backupWrongPassphrase.
  ///
  /// In ar, this message translates to:
  /// **'كلمة السر غلط أو الملف اتعدّل'**
  String get backupWrongPassphrase;

  /// No description provided for @backupShowPassphrase.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة السر'**
  String get backupShowPassphrase;

  /// No description provided for @backupHidePassphrase.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة السر'**
  String get backupHidePassphrase;

  /// No description provided for @backupRestoreAction.
  ///
  /// In ar, this message translates to:
  /// **'ترجيع'**
  String get backupRestoreAction;

  /// CSV import: settingsImportCsvTitle
  ///
  /// In ar, this message translates to:
  /// **'استيراد معاملات (CSV)'**
  String get settingsImportCsvTitle;

  /// CSV import: settingsImportCsvSubtitle
  ///
  /// In ar, this message translates to:
  /// **'من ملف البنك أو تطبيق تاني'**
  String get settingsImportCsvSubtitle;

  /// CSV import: csvImportTitle
  ///
  /// In ar, this message translates to:
  /// **'استيراد من CSV'**
  String get csvImportTitle;

  /// CSV import: csvImportIntro
  ///
  /// In ar, this message translates to:
  /// **'اختار كل عمود معناه إيه وراجع المعاينة. مفيش حاجة هتتحفظ غير لما تدوس استيراد.'**
  String get csvImportIntro;

  /// CSV import: csvImportAccountLabel
  ///
  /// In ar, this message translates to:
  /// **'ضيفها على حساب'**
  String get csvImportAccountLabel;

  /// CSV import: csvImportHasHeader
  ///
  /// In ar, this message translates to:
  /// **'أول صف فيه أسماء الأعمدة'**
  String get csvImportHasHeader;

  /// CSV import: csvImportDateColumn
  ///
  /// In ar, this message translates to:
  /// **'عمود التاريخ'**
  String get csvImportDateColumn;

  /// CSV import: csvImportDateFormat
  ///
  /// In ar, this message translates to:
  /// **'شكل التاريخ'**
  String get csvImportDateFormat;

  /// CSV import: csvImportAmountMode
  ///
  /// In ar, this message translates to:
  /// **'المبالغ مكتوبة إزاي'**
  String get csvImportAmountMode;

  /// CSV import: csvImportAmountColumn
  ///
  /// In ar, this message translates to:
  /// **'عمود المبلغ'**
  String get csvImportAmountColumn;

  /// CSV import: csvImportMoneyOutColumn
  ///
  /// In ar, this message translates to:
  /// **'عمود الفلوس الطالعة'**
  String get csvImportMoneyOutColumn;

  /// CSV import: csvImportMoneyInColumn
  ///
  /// In ar, this message translates to:
  /// **'عمود الفلوس الداخلة'**
  String get csvImportMoneyInColumn;

  /// CSV import: csvImportNoteColumn
  ///
  /// In ar, this message translates to:
  /// **'عمود الملاحظة (اختياري)'**
  String get csvImportNoteColumn;

  /// CSV import: csvImportCategoryColumn
  ///
  /// In ar, this message translates to:
  /// **'عمود الفئة (اختياري)'**
  String get csvImportCategoryColumn;

  /// CSV import: csvImportCategoryHint
  ///
  /// In ar, this message translates to:
  /// **'الصفوف اللي فئتها مش موجودة هتروح لـ \"أخرى\".'**
  String get csvImportCategoryHint;

  /// CSV import: csvImportColumnNone
  ///
  /// In ar, this message translates to:
  /// **'مفيش'**
  String get csvImportColumnNone;

  /// CSV import: csvImportColumnNumber
  ///
  /// In ar, this message translates to:
  /// **'العمود {number}'**
  String csvImportColumnNumber(int number);

  /// CSV import: csvImportModeSigned
  ///
  /// In ar, this message translates to:
  /// **'عمود واحد: السالب مصروف'**
  String get csvImportModeSigned;

  /// CSV import: csvImportModeDebitCredit
  ///
  /// In ar, this message translates to:
  /// **'عمودين: طالع / داخل'**
  String get csvImportModeDebitCredit;

  /// CSV import: csvImportModeAllExpenses
  ///
  /// In ar, this message translates to:
  /// **'عمود واحد: كله مصروفات'**
  String get csvImportModeAllExpenses;

  /// CSV import: csvImportModeAllIncome
  ///
  /// In ar, this message translates to:
  /// **'عمود واحد: كله دخل'**
  String get csvImportModeAllIncome;

  /// CSV import: csvImportReadyCount
  ///
  /// In ar, this message translates to:
  /// **'جاهز: {count}'**
  String csvImportReadyCount(int count);

  /// CSV import: csvImportDuplicateCount
  ///
  /// In ar, this message translates to:
  /// **'متسجل قبل كده: {count}'**
  String csvImportDuplicateCount(int count);

  /// CSV import: csvImportInvalidCount
  ///
  /// In ar, this message translates to:
  /// **'مش مقروء: {count}'**
  String csvImportInvalidCount(int count);

  /// CSV import: csvImportDuplicateNote
  ///
  /// In ar, this message translates to:
  /// **'الصفوف اللي شبه معاملة متسجلة (نفس اليوم والمبلغ والنوع والحساب) مش هتتضاف.'**
  String get csvImportDuplicateNote;

  /// CSV import: csvImportSaveFailed
  ///
  /// In ar, this message translates to:
  /// **'معرفناش نحفظ. مفيش حاجة اتضافت، جرّب تاني.'**
  String get csvImportSaveFailed;

  /// CSV import: csvImportMoreRows
  ///
  /// In ar, this message translates to:
  /// **'و{count} صف كمان'**
  String csvImportMoreRows(int count);

  /// CSV import: csvImportStatusReady
  ///
  /// In ar, this message translates to:
  /// **'هتتضاف'**
  String get csvImportStatusReady;

  /// CSV import: csvImportStatusDuplicate
  ///
  /// In ar, this message translates to:
  /// **'متسجلة قبل كده'**
  String get csvImportStatusDuplicate;

  /// CSV import: csvImportIssueDate
  ///
  /// In ar, this message translates to:
  /// **'التاريخ مش مفهوم'**
  String get csvImportIssueDate;

  /// CSV import: csvImportIssueAmount
  ///
  /// In ar, this message translates to:
  /// **'المبلغ مش مفهوم'**
  String get csvImportIssueAmount;

  /// CSV import: csvImportIssueZero
  ///
  /// In ar, this message translates to:
  /// **'مفيش مبلغ'**
  String get csvImportIssueZero;

  /// CSV import: csvImportIssueBoth
  ///
  /// In ar, this message translates to:
  /// **'الداخل والطالع الاتنين مكتوبين'**
  String get csvImportIssueBoth;

  /// CSV import: csvImportIssueCategory
  ///
  /// In ar, this message translates to:
  /// **'مفيش فئة نستخدمها'**
  String get csvImportIssueCategory;

  /// CSV import: csvImportLine
  ///
  /// In ar, this message translates to:
  /// **'سطر {number}'**
  String csvImportLine(int number);

  /// CSV import: csvImportAction
  ///
  /// In ar, this message translates to:
  /// **'استيراد {count}'**
  String csvImportAction(int count);

  /// CSV import: csvImportConfirmTitle
  ///
  /// In ar, this message translates to:
  /// **'تضيف {count} معاملة؟'**
  String csvImportConfirmTitle(int count);

  /// CSV import: csvImportConfirmBody
  ///
  /// In ar, this message translates to:
  /// **'هتظهر في النشاط زي أي معاملة، وتقدر تعدّلها أو تمسحها بعدين.'**
  String get csvImportConfirmBody;

  /// CSV import: csvImportDone
  ///
  /// In ar, this message translates to:
  /// **'اتضافت {count} معاملة'**
  String csvImportDone(int count);

  /// CSV import: csvImportTooLarge
  ///
  /// In ar, this message translates to:
  /// **'الملف كبير قوي (أقصى حاجة ٢ ميجا).'**
  String get csvImportTooLarge;

  /// CSV import: csvImportTooManyRows
  ///
  /// In ar, this message translates to:
  /// **'الملف فيه أكتر من ٥٬٠٠٠ صف. قسّمه واستورد كل جزء لوحده.'**
  String get csvImportTooManyRows;

  /// CSV import: csvImportInvalidFile
  ///
  /// In ar, this message translates to:
  /// **'اختار ملف .csv.'**
  String get csvImportInvalidFile;

  /// CSV import: csvImportUnreadable
  ///
  /// In ar, this message translates to:
  /// **'الملف ده مش مقروء كـ CSV. احفظه كـ \"CSV UTF-8\" وجرّب تاني.'**
  String get csvImportUnreadable;

  /// CSV import: csvImportPickAnother
  ///
  /// In ar, this message translates to:
  /// **'اختار ملف تاني'**
  String get csvImportPickAnother;

  /// Activity calendar: activityCalendar
  ///
  /// In ar, this message translates to:
  /// **'التقويم'**
  String get activityCalendar;

  /// Activity calendar: calendarPreviousMonth
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي فات'**
  String get calendarPreviousMonth;

  /// Activity calendar: calendarNextMonth
  ///
  /// In ar, this message translates to:
  /// **'الشهر الجاي'**
  String get calendarNextMonth;

  /// Activity calendar: calendarIncome
  ///
  /// In ar, this message translates to:
  /// **'الدخل'**
  String get calendarIncome;

  /// Activity calendar: calendarExpenses
  ///
  /// In ar, this message translates to:
  /// **'المصروفات'**
  String get calendarExpenses;

  /// Activity calendar: calendarNet
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get calendarNet;

  /// Activity calendar: calendarToday
  ///
  /// In ar, this message translates to:
  /// **'النهارده'**
  String get calendarToday;

  /// Activity calendar: calendarOverdue
  ///
  /// In ar, this message translates to:
  /// **'متأخر'**
  String get calendarOverdue;

  /// Activity calendar: calendarBillDue
  ///
  /// In ar, this message translates to:
  /// **'مستحق'**
  String get calendarBillDue;

  /// Activity calendar: calendarBillPaid
  ///
  /// In ar, this message translates to:
  /// **'اتدفع'**
  String get calendarBillPaid;

  /// Activity calendar: calendarBillSkipped
  ///
  /// In ar, this message translates to:
  /// **'اتعدّى'**
  String get calendarBillSkipped;

  /// Activity calendar: calendarNothingThisDay
  ///
  /// In ar, this message translates to:
  /// **'مفيش حاجة في اليوم ده'**
  String get calendarNothingThisDay;

  /// Activity calendar: calendarSemanticsExpense
  ///
  /// In ar, this message translates to:
  /// **'اتصرف {amount}'**
  String calendarSemanticsExpense(String amount);

  /// Activity calendar: calendarSemanticsIncome
  ///
  /// In ar, this message translates to:
  /// **'دخل {amount}'**
  String calendarSemanticsIncome(String amount);

  /// Activity calendar: calendarSemanticsBills
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{فاتورة واحدة مستحقة} =2{فاتورتين مستحقين} few{{count} فواتير مستحقة} other{{count} فاتورة مستحقة}}'**
  String calendarSemanticsBills(int count);

  /// Refund/duplicate: transactionRefundToggle
  ///
  /// In ar, this message translates to:
  /// **'ده مرتجع'**
  String get transactionRefundToggle;

  /// Refund/duplicate: transactionRefundHint
  ///
  /// In ar, this message translates to:
  /// **'فلوس رجعتلك من حاجة اشتريتها. بتقلّل مصروف الفئة دي ومش بتتحسب دخل.'**
  String get transactionRefundHint;

  /// Refund/duplicate: transactionTypeRefund
  ///
  /// In ar, this message translates to:
  /// **'مرتجع'**
  String get transactionTypeRefund;

  /// Refund/duplicate: transactionDuplicate
  ///
  /// In ar, this message translates to:
  /// **'نسخ'**
  String get transactionDuplicate;

  /// Refund/duplicate: transactionRecordRefund
  ///
  /// In ar, this message translates to:
  /// **'سجّل مرتجع'**
  String get transactionRecordRefund;

  /// Budget periods: budgetCadenceMonthly
  ///
  /// In ar, this message translates to:
  /// **'شهرية'**
  String get budgetCadenceMonthly;

  /// Budget periods: budgetCadenceWeekly
  ///
  /// In ar, this message translates to:
  /// **'أسبوعية'**
  String get budgetCadenceWeekly;

  /// Budget periods: budgetCadenceCustom
  ///
  /// In ar, this message translates to:
  /// **'فترة'**
  String get budgetCadenceCustom;

  /// Budget periods: budgetCadenceMonthlyHint
  ///
  /// In ar, this message translates to:
  /// **'حد للشهر ده.'**
  String get budgetCadenceMonthlyHint;

  /// Budget periods: budgetCadenceWeeklyHint
  ///
  /// In ar, this message translates to:
  /// **'نفس الحد كل أسبوع، من الأسبوع ده.'**
  String get budgetCadenceWeeklyHint;

  /// Budget periods: budgetCadenceCustomHint
  ///
  /// In ar, this message translates to:
  /// **'حد واحد للفترة اللي تختارها، زي سفرية أو رمضان.'**
  String get budgetCadenceCustomHint;

  /// Budget periods: budgetPickDates
  ///
  /// In ar, this message translates to:
  /// **'اختار التواريخ'**
  String get budgetPickDates;

  /// Budget periods: budgetDatesRequired
  ///
  /// In ar, this message translates to:
  /// **'اختار التواريخ'**
  String get budgetDatesRequired;

  /// Budget periods: budgetWeeklyWindow
  ///
  /// In ar, this message translates to:
  /// **'أسبوعية: {range}'**
  String budgetWeeklyWindow(String range);

  /// Budget periods: budgetCustomWindow
  ///
  /// In ar, this message translates to:
  /// **'فترة: {range}'**
  String budgetCustomWindow(String range);

  /// Receipts: receiptAdd
  ///
  /// In ar, this message translates to:
  /// **'ضيف صورة الإيصال'**
  String get receiptAdd;

  /// Receipts: receiptTakePhoto
  ///
  /// In ar, this message translates to:
  /// **'صوّر'**
  String get receiptTakePhoto;

  /// Receipts: receiptChoosePhoto
  ///
  /// In ar, this message translates to:
  /// **'اختار من الصور'**
  String get receiptChoosePhoto;

  /// Receipts: receiptReplace
  ///
  /// In ar, this message translates to:
  /// **'غيّر'**
  String get receiptReplace;

  /// Receipts: receiptRemove
  ///
  /// In ar, this message translates to:
  /// **'شيل'**
  String get receiptRemove;

  /// Receipts: receiptOpen
  ///
  /// In ar, this message translates to:
  /// **'افتح صورة الإيصال'**
  String get receiptOpen;

  /// Receipts: receiptTitle
  ///
  /// In ar, this message translates to:
  /// **'الإيصال'**
  String get receiptTitle;

  /// Receipts: receiptAttached
  ///
  /// In ar, this message translates to:
  /// **'فيها صورة إيصال'**
  String get receiptAttached;

  /// Receipts: receiptNotOnDevice
  ///
  /// In ar, this message translates to:
  /// **'صورة الإيصال مش على الموبايل ده'**
  String get receiptNotOnDevice;

  /// Receipts: receiptTooLarge
  ///
  /// In ar, this message translates to:
  /// **'الصورة دي كبيرة قوي'**
  String get receiptTooLarge;

  /// Receipts: receiptSaveFailed
  ///
  /// In ar, this message translates to:
  /// **'معرفناش نحفظ الصورة'**
  String get receiptSaveFailed;

  /// Receipts: receiptBackupNote
  ///
  /// In ar, this message translates to:
  /// **'صور الإيصالات بتفضل على الموبايل ده ومش بتدخل في النسخة الاحتياطية.'**
  String get receiptBackupNote;

  /// Budget alerts: budgetAlertsToggle
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات الميزانية'**
  String get budgetAlertsToggle;

  /// Budget alerts: budgetAlertsSubtitle
  ///
  /// In ar, this message translates to:
  /// **'لما الميزانية توصل ٨٠٪ ولما تعدّيها'**
  String get budgetAlertsSubtitle;

  /// Budget alerts: notificationChannelBudgets
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات الميزانية'**
  String get notificationChannelBudgets;

  /// Budget alerts: budgetAlertNearlyTitle
  ///
  /// In ar, this message translates to:
  /// **'الميزانية قرّبت تخلص'**
  String get budgetAlertNearlyTitle;

  /// Budget alerts: budgetAlertExceededTitle
  ///
  /// In ar, this message translates to:
  /// **'الميزانية اتعدّت'**
  String get budgetAlertExceededTitle;

  /// Budget alerts: budgetAlertNearlyBody
  ///
  /// In ar, this message translates to:
  /// **'{category}: اتصرف ٨٠٪'**
  String budgetAlertNearlyBody(String category);

  /// Budget alerts: budgetAlertExceededBody
  ///
  /// In ar, this message translates to:
  /// **'{category}: عدّيت الحد'**
  String budgetAlertExceededBody(String category);

  /// Budget alerts: budgetAlertNearlyBodyGeneric
  ///
  /// In ar, this message translates to:
  /// **'واحدة من ميزانياتك اتصرف منها ٨٠٪'**
  String get budgetAlertNearlyBodyGeneric;

  /// Budget alerts: budgetAlertExceededBodyGeneric
  ///
  /// In ar, this message translates to:
  /// **'واحدة من ميزانياتك عدّت الحد'**
  String get budgetAlertExceededBodyGeneric;

  /// Insights: insightsTitle
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get insightsTitle;

  /// Insights: insightsSeeReports
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get insightsSeeReports;

  /// Insights: insightCategoryUp
  ///
  /// In ar, this message translates to:
  /// **'{category}: أكتر بـ {percent}% من نفس الأيام الشهر اللي فات'**
  String insightCategoryUp(String category, int percent);

  /// Insights: insightCategoryDown
  ///
  /// In ar, this message translates to:
  /// **'{category}: أقل بـ {percent}% من نفس الأيام الشهر اللي فات'**
  String insightCategoryDown(String category, int percent);

  /// Insights: insightPaceUp
  ///
  /// In ar, this message translates to:
  /// **'صرفت أكتر بـ {percent}% من نفس اليوم الشهر اللي فات'**
  String insightPaceUp(int percent);

  /// Insights: insightPaceDown
  ///
  /// In ar, this message translates to:
  /// **'صرفت أقل بـ {percent}% من نفس اليوم الشهر اللي فات'**
  String insightPaceDown(int percent);

  /// Insights: insightTopCategoryWeek
  ///
  /// In ar, this message translates to:
  /// **'أكتر صرف الأسبوع ده: {category} ({amount})'**
  String insightTopCategoryWeek(String category, String amount);

  /// Insights: insightNoSpendDays
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{يوم واحد} =2{يومين} few{{count} أيام} other{{count} يوم}} من غير صرف الشهر ده'**
  String insightNoSpendDays(int count);

  /// Demo data: demoDataTry
  ///
  /// In ar, this message translates to:
  /// **'جرّب ببيانات تجريبية'**
  String get demoDataTry;

  /// Demo data: demoDataLoaded
  ///
  /// In ar, this message translates to:
  /// **'اتضافت بيانات تجريبية. اتفرّج براحتك، وبعدين امسحها من الرئيسية أو الإعدادات.'**
  String get demoDataLoaded;

  /// Demo data: demoDataNotEmpty
  ///
  /// In ar, this message translates to:
  /// **'البيانات التجريبية بتتضاف بس قبل ما تسجّل أي حاجة.'**
  String get demoDataNotEmpty;

  /// Demo data: demoDataFailed
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة في البيانات التجريبية'**
  String get demoDataFailed;

  /// Demo data: demoDataBanner
  ///
  /// In ar, this message translates to:
  /// **'انت بتتفرّج على بيانات تجريبية، مش فلوسك الحقيقية.'**
  String get demoDataBanner;

  /// Demo data: demoDataRemoveTitle
  ///
  /// In ar, this message translates to:
  /// **'امسح البيانات التجريبية'**
  String get demoDataRemoveTitle;

  /// Demo data: demoDataRemoveSubtitle
  ///
  /// In ar, this message translates to:
  /// **'بيمسح السجلات التجريبية بس'**
  String get demoDataRemoveSubtitle;

  /// Demo data: demoDataRemoveBody
  ///
  /// In ar, this message translates to:
  /// **'ده هيمسح الحسابات والمعاملات والميزانيات والفاتورة والهدف والدَين التجريبيين، وأي دفعات اتسجّلت للفاتورة التجريبية. أي حاجة ضفتها انت هتفضل.'**
  String get demoDataRemoveBody;

  /// Demo data: demoDataRemoveAction
  ///
  /// In ar, this message translates to:
  /// **'امسح'**
  String get demoDataRemoveAction;

  /// Demo data: demoDataRemoved
  ///
  /// In ar, this message translates to:
  /// **'البيانات التجريبية اتمسحت'**
  String get demoDataRemoved;

  /// Demo data: demoDataRemovedKept
  ///
  /// In ar, this message translates to:
  /// **'البيانات التجريبية اتمسحت. {count, plural, =1{حساب تجريبي واحد فضل} =2{حسابين تجريبيين فضلوا} few{{count} حسابات تجريبية فضلت} other{{count} حساب تجريبي فضل}} عشان استخدمته في سجلاتك.'**
  String demoDataRemovedKept(int count);

  /// Guided tour: tourSemanticsLabel
  ///
  /// In ar, this message translates to:
  /// **'جولة في التطبيق'**
  String get tourSemanticsLabel;

  /// Guided tour: tourProgress
  ///
  /// In ar, this message translates to:
  /// **'{current}/{total}'**
  String tourProgress(int current, int total);

  /// Guided tour: tourSkip
  ///
  /// In ar, this message translates to:
  /// **'تخطّي'**
  String get tourSkip;

  /// Guided tour: tourBack
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get tourBack;

  /// Guided tour: tourNext
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get tourNext;

  /// Guided tour: tourDone
  ///
  /// In ar, this message translates to:
  /// **'تمام'**
  String get tourDone;

  /// Guided tour: tourWelcomeTitle
  ///
  /// In ar, this message translates to:
  /// **'أهلًا بيك في مصروفي'**
  String get tourWelcomeTitle;

  /// Guided tour: tourWelcomeBody
  ///
  /// In ar, this message translates to:
  /// **'لفّة سريعة على أهم أجزاء التطبيق. مش هتاخد دقيقة، وتقدر تعيدها من الإعدادات.'**
  String get tourWelcomeBody;

  /// Guided tour: tourAddTitle
  ///
  /// In ar, this message translates to:
  /// **'سجّل الداخل والخارج'**
  String get tourAddTitle;

  /// Guided tour: tourAddBody
  ///
  /// In ar, this message translates to:
  /// **'سجّل مصروف أو دخل أو تحويل بين حساباتك. وتقدر تضيف صورة الإيصال كمان.'**
  String get tourAddBody;

  /// Guided tour: tourHomeTitle
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get tourHomeTitle;

  /// Guided tour: tourHomeBody
  ///
  /// In ar, this message translates to:
  /// **'رصيدك كله، الشهر ده باختصار، ملاحظات سريعة، والفواتير اللي قرّبت.'**
  String get tourHomeBody;

  /// Guided tour: tourActivityTitle
  ///
  /// In ar, this message translates to:
  /// **'النشاط'**
  String get tourActivityTitle;

  /// Guided tour: tourActivityBody
  ///
  /// In ar, this message translates to:
  /// **'كل معاملاتك بالبحث والفلاتر، وتقويم للشهر، والتحويلات.'**
  String get tourActivityBody;

  /// Guided tour: tourAccountsTitle
  ///
  /// In ar, this message translates to:
  /// **'الحسابات'**
  String get tourAccountsTitle;

  /// Guided tour: tourAccountsBody
  ///
  /// In ar, this message translates to:
  /// **'كاش وفودافون كاش وإنستاباي والبنك والكروت. الأرصدة انت اللي بتدخلها، ومن غير أي دخول على حساب بنكي.'**
  String get tourAccountsBody;

  /// Guided tour: tourPlanTitle
  ///
  /// In ar, this message translates to:
  /// **'الخطة'**
  String get tourPlanTitle;

  /// Guided tour: tourPlanBody
  ///
  /// In ar, this message translates to:
  /// **'الميزانيات (شهرية أو أسبوعية أو لفترة تختارها)، الفواتير والأقساط، أهداف الادخار، والفلوس اللي ليك وعليك.'**
  String get tourPlanBody;

  /// Guided tour: tourReportsTitle
  ///
  /// In ar, this message translates to:
  /// **'التقارير'**
  String get tourReportsTitle;

  /// Guided tour: tourReportsBody
  ///
  /// In ar, this message translates to:
  /// **'فلوسك بتروح فين، حسب الفئة وعلى مدار الوقت. وتقدر تصدّرها Excel أو PDF.'**
  String get tourReportsBody;

  /// Guided tour: tourSettingsTitle
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get tourSettingsTitle;

  /// Guided tour: tourSettingsBody
  ///
  /// In ar, this message translates to:
  /// **'النسخة الاحتياطية (بكلمة سر)، التذكير بالفواتير وتنبيهات الميزانية، قفل التطبيق، إخفاء المبالغ، واستيراد CSV.'**
  String get tourSettingsBody;

  /// Guided tour: tourDoneTitle
  ///
  /// In ar, this message translates to:
  /// **'كده انت جاهز'**
  String get tourDoneTitle;

  /// Guided tour: tourDoneBody
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بأول مصروف، أو جرّب التطبيق ببيانات تجريبية من الرئيسية.'**
  String get tourDoneBody;

  /// Guided tour: tourReplayTitle
  ///
  /// In ar, this message translates to:
  /// **'جولة في التطبيق'**
  String get tourReplayTitle;

  /// Guided tour: tourReplaySubtitle
  ///
  /// In ar, this message translates to:
  /// **'اعرض أهم أجزاء الشاشة الرئيسية تاني'**
  String get tourReplaySubtitle;

  /// Split: splitToggle
  ///
  /// In ar, this message translates to:
  /// **'قسّم على كذا فئة'**
  String get splitToggle;

  /// Split: splitToggleHint
  ///
  /// In ar, this message translates to:
  /// **'لدفعة واحدة فيها كذا حاجة، زي فاتورة السوبر ماركت.'**
  String get splitToggleHint;

  /// No description provided for @splitBillPaymentHint.
  ///
  /// In ar, this message translates to:
  /// **'دفعة الفاتورة مينفعش تتقسم، عشان متظهرش الفاتورة كأنها مش مدفوعة.'**
  String get splitBillPaymentHint;

  /// Split: splitAddPart
  ///
  /// In ar, this message translates to:
  /// **'ضيف فئة'**
  String get splitAddPart;

  /// Split: splitRemovePart
  ///
  /// In ar, this message translates to:
  /// **'شيل الجزء ده'**
  String get splitRemovePart;

  /// Split: splitLeftToAssign
  ///
  /// In ar, this message translates to:
  /// **'فاضل توزّع:'**
  String get splitLeftToAssign;

  /// Split: splitOverBy
  ///
  /// In ar, this message translates to:
  /// **'أكتر من الإجمالي بـ'**
  String get splitOverBy;

  /// Split: splitBalanced
  ///
  /// In ar, this message translates to:
  /// **'الأجزاء مساوية للإجمالي'**
  String get splitBalanced;

  /// Split: splitMustMatch
  ///
  /// In ar, this message translates to:
  /// **'لازم مجموع الأجزاء يساوي المبلغ الإجمالي'**
  String get splitMustMatch;

  /// Split: splitBadge
  ///
  /// In ar, this message translates to:
  /// **'دفعة مقسّمة'**
  String get splitBadge;

  /// Split: splitDetailsTitle
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =2{مقسّمة على فئتين} few{مقسّمة على {count} فئات} other{مقسّمة على {count} فئة}}'**
  String splitDetailsTitle(int count);

  /// Split: splitTotal
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get splitTotal;

  /// Settings: settingsLicensesTitle
  ///
  /// In ar, this message translates to:
  /// **'تراخيص البرمجيات مفتوحة المصدر'**
  String get settingsLicensesTitle;

  /// Settings: settingsLicensesSubtitle
  ///
  /// In ar, this message translates to:
  /// **'المكتبات اللي التطبيق مبني بيها'**
  String get settingsLicensesSubtitle;

  /// No description provided for @feedbackSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الصوت والاهتزاز'**
  String get feedbackSectionTitle;

  /// No description provided for @feedbackSoundsTitle.
  ///
  /// In ar, this message translates to:
  /// **'أصوات الواجهة'**
  String get feedbackSoundsTitle;

  /// No description provided for @feedbackSoundsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'صوت قصير عند الحفظ أو الحذف أو حدوث خطأ. يتبع مستوى صوت الجهاز والوضع الصامت.'**
  String get feedbackSoundsSubtitle;

  /// No description provided for @feedbackHapticsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاهتزاز'**
  String get feedbackHapticsTitle;

  /// No description provided for @feedbackHapticsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اهتزاز خفيف مع اختياراتك ونتائج العمليات.'**
  String get feedbackHapticsSubtitle;

  /// No description provided for @deleteConfirmWord.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get deleteConfirmWord;

  /// No description provided for @historyResultCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا نتائج} =1{نتيجة واحدة} =2{نتيجتان} few{{count} نتائج} many{{count} نتيجة} other{{count} نتيجة}}'**
  String historyResultCount(int count);

  /// No description provided for @historyFiltersActive.
  ///
  /// In ar, this message translates to:
  /// **'التصفية ({count})'**
  String historyFiltersActive(int count);

  /// No description provided for @datePresetThisWeek.
  ///
  /// In ar, this message translates to:
  /// **'هذا الأسبوع'**
  String get datePresetThisWeek;

  /// No description provided for @datePresetThisMonth.
  ///
  /// In ar, this message translates to:
  /// **'هذا الشهر'**
  String get datePresetThisMonth;

  /// No description provided for @datePresetLastMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر الماضي'**
  String get datePresetLastMonth;

  /// No description provided for @commonClearSearch.
  ///
  /// In ar, this message translates to:
  /// **'مسح البحث'**
  String get commonClearSearch;

  /// No description provided for @commonClearDates.
  ///
  /// In ar, this message translates to:
  /// **'مسح الفترة'**
  String get commonClearDates;

  /// No description provided for @dayNetSemantics.
  ///
  /// In ar, this message translates to:
  /// **'صافي اليوم {amount}'**
  String dayNetSemantics(String amount);

  /// No description provided for @iconOptionName.
  ///
  /// In ar, this message translates to:
  /// **'{icon, select, payments{نقود} phone_android{موبايل} phone{موبايل} bolt{تحويل سريع} account_balance{بنك} credit_card{بطاقة} savings{حصالة} wallet{محفظة} work{شغل} home{بيت} star{نجمة} laptop{لابتوب} flight{سفر} shield{طوارئ} ring{مناسبة} school{تعليم} car{عربية} other{أيقونة}}'**
  String iconOptionName(String icon);

  /// No description provided for @colorOptionName.
  ///
  /// In ar, this message translates to:
  /// **'{color, select, teal{فيروزي} red{أحمر} purple{بنفسجي} green{أخضر} orange{برتقالي} violet{بنفسجي غامق} blue{أزرق} cyan{سماوي} grey{رمادي} brown{بني} other{لون}}'**
  String colorOptionName(String color);

  /// No description provided for @goalReachedCelebration.
  ///
  /// In ar, this message translates to:
  /// **'مبروك! وصلت لهدفك: {name}'**
  String goalReachedCelebration(String name);

  /// No description provided for @debtSettledCelebration.
  ///
  /// In ar, this message translates to:
  /// **'تم سداد الدين بالكامل مع {name}'**
  String debtSettledCelebration(String name);

  /// No description provided for @commonDeleteFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الحذف. لم يتغير شيء، حاول مرة أخرى.'**
  String get commonDeleteFailed;

  /// No description provided for @commonUndoFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التراجع عن الحذف.'**
  String get commonUndoFailed;

  /// No description provided for @budgetsCopyPrevious.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{انسخ ميزانية الشهر السابق} two{انسخ ميزانيتين من الشهر السابق} few{انسخ {count} ميزانيات من الشهر السابق} other{انسخ {count} ميزانية من الشهر السابق}}'**
  String budgetsCopyPrevious(int count);

  /// No description provided for @budgetsCopiedMessage.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لم تُنسخ أي ميزانية} one{تم نسخ ميزانية واحدة} two{تم نسخ ميزانيتين} few{تم نسخ {count} ميزانيات} other{تم نسخ {count} ميزانية}}'**
  String budgetsCopiedMessage(int count);

  /// No description provided for @budgetFailureSave.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ الميزانية. حاول مرة أخرى.'**
  String get budgetFailureSave;

  /// No description provided for @accountUnarchivedMessage.
  ///
  /// In ar, this message translates to:
  /// **'تمت إعادة تفعيل الحساب'**
  String get accountUnarchivedMessage;

  /// No description provided for @reportsOtherCategories.
  ///
  /// In ar, this message translates to:
  /// **'تصنيفات أخرى'**
  String get reportsOtherCategories;

  /// No description provided for @reportsNetLabel.
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get reportsNetLabel;

  /// No description provided for @reportsDailyAverageLabel.
  ///
  /// In ar, this message translates to:
  /// **'متوسط المصروف اليومي'**
  String get reportsDailyAverageLabel;

  /// No description provided for @reportsTransactionsLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد المعاملات'**
  String get reportsTransactionsLabel;

  /// No description provided for @reportsHighestExpenseLabel.
  ///
  /// In ar, this message translates to:
  /// **'أكبر مصروف'**
  String get reportsHighestExpenseLabel;

  /// No description provided for @reportsTopCategoryLabel.
  ///
  /// In ar, this message translates to:
  /// **'أعلى تصنيف'**
  String get reportsTopCategoryLabel;

  /// No description provided for @reportsMoreThanPrevious.
  ///
  /// In ar, this message translates to:
  /// **'أكثر بنسبة {percent}% من نفس المدة في الفترة السابقة'**
  String reportsMoreThanPrevious(int percent);

  /// No description provided for @reportsLessThanPrevious.
  ///
  /// In ar, this message translates to:
  /// **'أقل بنسبة {percent}% من نفس المدة في الفترة السابقة'**
  String reportsLessThanPrevious(int percent);

  /// No description provided for @reportsSameAsPrevious.
  ///
  /// In ar, this message translates to:
  /// **'مثل نفس المدة في الفترة السابقة'**
  String get reportsSameAsPrevious;

  /// No description provided for @reportsNoPreviousSpending.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد مصروف في الفترة السابقة للمقارنة'**
  String get reportsNoPreviousSpending;

  /// No description provided for @reportsIncomeRatio.
  ///
  /// In ar, this message translates to:
  /// **'{percentage}% من الدخل'**
  String reportsIncomeRatio(int percentage);

  /// No description provided for @budgetLeft.
  ///
  /// In ar, this message translates to:
  /// **'متبقي {amount}'**
  String budgetLeft(String amount);

  /// No description provided for @budgetOverBy.
  ///
  /// In ar, this message translates to:
  /// **'تجاوزت بـ {amount}'**
  String budgetOverBy(String amount);

  /// No description provided for @relativeToday.
  ///
  /// In ar, this message translates to:
  /// **'النهارده'**
  String get relativeToday;

  /// No description provided for @relativeYesterday.
  ///
  /// In ar, this message translates to:
  /// **'امبارح'**
  String get relativeYesterday;

  /// No description provided for @outlookTodayTitle.
  ///
  /// In ar, this message translates to:
  /// **'تقدر تصرف النهارده'**
  String get outlookTodayTitle;

  /// No description provided for @outlookUntil.
  ///
  /// In ar, this message translates to:
  /// **'عشان اللي معاك يكفّي لحد {date}'**
  String outlookUntil(String date);

  /// No description provided for @outlookOfToday.
  ///
  /// In ar, this message translates to:
  /// **'من {amount} نصيب اليوم'**
  String outlookOfToday(String amount);

  /// No description provided for @outlookOverToday.
  ///
  /// In ar, this message translates to:
  /// **'عدّيت نصيب النهارده بـ {amount}'**
  String outlookOverToday(String amount);

  /// No description provided for @outlookShortTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفواتير الجاية أكتر من اللي معاك'**
  String get outlookShortTitle;

  /// No description provided for @outlookShortBody.
  ///
  /// In ar, this message translates to:
  /// **'ناقص {amount} لحد {date}'**
  String outlookShortBody(String amount, String date);

  /// No description provided for @outlookPageTitle.
  ///
  /// In ar, this message translates to:
  /// **'فلوسك في الأيام الجاية'**
  String get outlookPageTitle;

  /// No description provided for @outlookHowTitle.
  ///
  /// In ar, this message translates to:
  /// **'اتحسبت إزاي؟'**
  String get outlookHowTitle;

  /// No description provided for @outlookSpendable.
  ///
  /// In ar, this message translates to:
  /// **'معاك للصرف'**
  String get outlookSpendable;

  /// No description provided for @outlookSpendableHint.
  ///
  /// In ar, this message translates to:
  /// **'من غير حسابات التوفير وكروت الائتمان'**
  String get outlookSpendableHint;

  /// No description provided for @outlookCommitted.
  ///
  /// In ar, this message translates to:
  /// **'مدفوعات جاية لسه ما اتدفعتش'**
  String get outlookCommitted;

  /// No description provided for @outlookFree.
  ///
  /// In ar, this message translates to:
  /// **'الباقي ليك'**
  String get outlookFree;

  /// No description provided for @outlookDaysLeft.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{على يوم واحد} =2{على يومين} few{على {count} أيام} other{على {count} يوم}}'**
  String outlookDaysLeft(int count);

  /// No description provided for @outlookUntilIncome.
  ///
  /// In ar, this message translates to:
  /// **'لحد قبل {title} الجاي'**
  String outlookUntilIncome(String title);

  /// No description provided for @outlookUntilMonthEnd.
  ///
  /// In ar, this message translates to:
  /// **'لحد آخر الشهر'**
  String get outlookUntilMonthEnd;

  /// No description provided for @outlookDailyShare.
  ///
  /// In ar, this message translates to:
  /// **'نصيب اليوم'**
  String get outlookDailyShare;

  /// No description provided for @outlookSpentToday.
  ///
  /// In ar, this message translates to:
  /// **'اتصرف النهارده'**
  String get outlookSpentToday;

  /// No description provided for @outlookExpectedLeft.
  ///
  /// In ar, this message translates to:
  /// **'لو كمّلت على المتوسط ده، هيفضل معاك حوالي {amount} يوم {date}'**
  String outlookExpectedLeft(String amount, String date);

  /// No description provided for @outlookExpectedShort.
  ///
  /// In ar, this message translates to:
  /// **'لو كمّلت على المتوسط ده، هينقصك حوالي {amount} لحد {date}'**
  String outlookExpectedShort(String amount, String date);

  /// No description provided for @outlookTimelineTitle.
  ///
  /// In ar, this message translates to:
  /// **'اللي جاي في ٣٠ يوم'**
  String get outlookTimelineTitle;

  /// No description provided for @outlookTimelineHint.
  ///
  /// In ar, this message translates to:
  /// **'الرصيد بعد كل فاتورة أو دخل، من غير المصاريف اليومية.'**
  String get outlookTimelineHint;

  /// No description provided for @outlookTimelineEmpty.
  ///
  /// In ar, this message translates to:
  /// **'ضيف فواتيرك ومرتبك عشان الحسبة تبقى أدق.'**
  String get outlookTimelineEmpty;

  /// No description provided for @outlookBalanceAfter.
  ///
  /// In ar, this message translates to:
  /// **'يتبقى {amount}'**
  String outlookBalanceAfter(String amount);

  /// No description provided for @outlookShortageWarning.
  ///
  /// In ar, this message translates to:
  /// **'يوم {date} مش هيكون معاك اللي يكفّي {title}'**
  String outlookShortageWarning(String date, String title);

  /// No description provided for @outlookOverdue.
  ///
  /// In ar, this message translates to:
  /// **'متأخرة'**
  String get outlookOverdue;

  /// No description provided for @historyShowResults.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{مفيش نتايج} =1{اعرض نتيجة واحدة} =2{اعرض نتيجتين} few{اعرض {count} نتايج} other{اعرض {count} نتيجة}}'**
  String historyShowResults(int count);

  /// No description provided for @budgetSpentOf.
  ///
  /// In ar, this message translates to:
  /// **'اتصرف {spent} من {budget}'**
  String budgetSpentOf(String spent, String budget);

  /// No description provided for @settingsHelpTitle.
  ///
  /// In ar, this message translates to:
  /// **'المساعدة'**
  String get settingsHelpTitle;

  /// No description provided for @settingsVersion.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار {version}'**
  String settingsVersion(String version);

  /// No description provided for @quickEntryLabel.
  ///
  /// In ar, this message translates to:
  /// **'اكتبها في سطر'**
  String get quickEntryLabel;

  /// No description provided for @quickEntryHint.
  ///
  /// In ar, this message translates to:
  /// **'قهوة ٤٥ كاش امبارح'**
  String get quickEntryHint;

  /// No description provided for @categoryPickerAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get categoryPickerAll;

  /// No description provided for @categoryPickerTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختار التصنيف'**
  String get categoryPickerTitle;

  /// No description provided for @repeatEntriesLabel.
  ///
  /// In ar, this message translates to:
  /// **'كرّر'**
  String get repeatEntriesLabel;

  /// No description provided for @transactionOtherDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم تاني'**
  String get transactionOtherDay;

  /// No description provided for @dailyReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'صرفت حاجة النهارده؟'**
  String get dailyReminderTitle;

  /// No description provided for @dailyReminderBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتبها في سطر قبل ما تنساها، زي \"قهوة 45 كاش\".'**
  String get dailyReminderBody;

  /// No description provided for @dailyReminderToggle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير يومي بالتسجيل'**
  String get dailyReminderToggle;

  /// No description provided for @dailyReminderSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'في الأيام اللي ما سجّلتش فيها حاجة بس.'**
  String get dailyReminderSubtitle;

  /// No description provided for @notificationChannelDaily.
  ///
  /// In ar, this message translates to:
  /// **'التذكير اليومي'**
  String get notificationChannelDaily;

  /// No description provided for @backupLastSaved.
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة: {date}'**
  String backupLastSaved(String date);

  /// No description provided for @backupReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, few{{count} معاملات موجودة على الموبايل ده بس} many{{count} معاملة موجودة على الموبايل ده بس} other{{count} معاملة موجودة على الموبايل ده بس}}'**
  String backupReminderTitle(int count);

  /// No description provided for @backupReminderBody.
  ///
  /// In ar, this message translates to:
  /// **'لو الموبايل ضاع أو اتغيّر، مفيش نسخة تانية منها. احفظ ملف في مكان آمن.'**
  String get backupReminderBody;

  /// No description provided for @backupReminderSave.
  ///
  /// In ar, this message translates to:
  /// **'احفظ نسخة'**
  String get backupReminderSave;

  /// No description provided for @backupReminderLater.
  ///
  /// In ar, this message translates to:
  /// **'بعدين'**
  String get backupReminderLater;

  /// No description provided for @balanceHistoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'فلوسك على مدار الشهور'**
  String get balanceHistoryTitle;

  /// No description provided for @balanceHistoryUp.
  ///
  /// In ar, this message translates to:
  /// **'زادت {amount} من {month}'**
  String balanceHistoryUp(String amount, String month);

  /// No description provided for @balanceHistoryDown.
  ///
  /// In ar, this message translates to:
  /// **'قلّت {amount} من {month}'**
  String balanceHistoryDown(String amount, String month);

  /// No description provided for @balanceHistorySame.
  ///
  /// In ar, this message translates to:
  /// **'زي ما هي من {month}'**
  String balanceHistorySame(String month);

  /// No description provided for @monthReviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملخص الشهر'**
  String get monthReviewTitle;

  /// No description provided for @monthReviewReady.
  ///
  /// In ar, this message translates to:
  /// **'ملخص شهر {month} جاهز'**
  String monthReviewReady(String month);

  /// No description provided for @monthReviewReadyHint.
  ///
  /// In ar, this message translates to:
  /// **'صرفت كام، وعلى إيه، وإيه اللي اتغيّر'**
  String get monthReviewReadyHint;

  /// No description provided for @monthReviewEmptyTitle.
  ///
  /// In ar, this message translates to:
  /// **'مفيش ملخص للشهر ده'**
  String get monthReviewEmptyTitle;

  /// No description provided for @monthReviewEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'المعاملات المسجّلة فيه قليلة. الملخص بيظهر لما يكون فيه خمس معاملات على الأقل.'**
  String get monthReviewEmptyBody;

  /// No description provided for @monthReviewSpent.
  ///
  /// In ar, this message translates to:
  /// **'صرفت في الشهر'**
  String get monthReviewSpent;

  /// No description provided for @monthReviewMoreThanBefore.
  ///
  /// In ar, this message translates to:
  /// **'أكتر من الشهر اللي قبله بـ {amount}'**
  String monthReviewMoreThanBefore(String amount);

  /// No description provided for @monthReviewLessThanBefore.
  ///
  /// In ar, this message translates to:
  /// **'أقل من الشهر اللي قبله بـ {amount}'**
  String monthReviewLessThanBefore(String amount);

  /// No description provided for @monthReviewSameAsBefore.
  ///
  /// In ar, this message translates to:
  /// **'زي الشهر اللي قبله بالظبط'**
  String get monthReviewSameAsBefore;

  /// No description provided for @monthReviewKept.
  ///
  /// In ar, this message translates to:
  /// **'وفّرت {left} من دخل {income}'**
  String monthReviewKept(String left, String income);

  /// No description provided for @monthReviewOverIncome.
  ///
  /// In ar, this message translates to:
  /// **'صرفت {over} أكتر من دخلك ({income})'**
  String monthReviewOverIncome(String over, String income);

  /// No description provided for @monthReviewWhere.
  ///
  /// In ar, this message translates to:
  /// **'فلوسك راحت فين'**
  String get monthReviewWhere;

  /// No description provided for @monthReviewMoments.
  ///
  /// In ar, this message translates to:
  /// **'أبرز ما حصل'**
  String get monthReviewMoments;

  /// No description provided for @monthReviewBiggestExpense.
  ///
  /// In ar, this message translates to:
  /// **'أكبر مصروف'**
  String get monthReviewBiggestExpense;

  /// No description provided for @monthReviewBiggestDay.
  ///
  /// In ar, this message translates to:
  /// **'أكتر يوم صرفت فيه'**
  String get monthReviewBiggestDay;

  /// No description provided for @monthReviewRisen.
  ///
  /// In ar, this message translates to:
  /// **'{category} زادت'**
  String monthReviewRisen(String category);

  /// No description provided for @monthReviewFallen.
  ///
  /// In ar, this message translates to:
  /// **'{category} قلّت'**
  String monthReviewFallen(String category);

  /// No description provided for @monthReviewQuietDays.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{يوم واحد من غير صرف} =2{يومين من غير صرف} few{{count} أيام من غير صرف} other{{count} يوم من غير صرف}}'**
  String monthReviewQuietDays(int count);

  /// No description provided for @monthReviewQuietDaysHint.
  ///
  /// In ar, this message translates to:
  /// **'أيام ما سجّلتش فيها أي مصروف'**
  String get monthReviewQuietDaysHint;

  /// No description provided for @shortcutAddExpense.
  ///
  /// In ar, this message translates to:
  /// **'سجّل مصروف'**
  String get shortcutAddExpense;

  /// No description provided for @shortcutAddIncome.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخل'**
  String get shortcutAddIncome;

  /// No description provided for @addCircle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة جمعية'**
  String get addCircle;

  /// No description provided for @circleExplanation.
  ///
  /// In ar, this message translates to:
  /// **'الجمعية مش مصروف ولا دخل: كل دور بتدفعه فلوس ليك عندهم لحد ما تقبضها.'**
  String get circleExplanation;

  /// No description provided for @circleNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم الجمعية'**
  String get circleNameLabel;

  /// No description provided for @circleNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الجمعية'**
  String get circleNameRequired;

  /// No description provided for @circleInstallmentLabel.
  ///
  /// In ar, this message translates to:
  /// **'هتدفع كام كل دور'**
  String get circleInstallmentLabel;

  /// No description provided for @circleTurnCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأدوار'**
  String get circleTurnCountLabel;

  /// No description provided for @circleMyTurnLabel.
  ///
  /// In ar, this message translates to:
  /// **'دورك رقم كام'**
  String get circleMyTurnLabel;

  /// No description provided for @circleStartLabel.
  ///
  /// In ar, this message translates to:
  /// **'ميعاد أول دور'**
  String get circleStartLabel;

  /// No description provided for @circleTurnsPaidLabel.
  ///
  /// In ar, this message translates to:
  /// **'دفعت كام دور قبل كده'**
  String get circleTurnsPaidLabel;

  /// No description provided for @circleTurnsPaidHint.
  ///
  /// In ar, this message translates to:
  /// **'بيتسجّلوا من غير ما يغيّروا أرصدة حساباتك.'**
  String get circleTurnsPaidHint;

  /// No description provided for @circlePayoutOn.
  ///
  /// In ar, this message translates to:
  /// **'هتقبض {amount} يوم {date}'**
  String circlePayoutOn(String amount, String date);

  /// No description provided for @circleCollected.
  ///
  /// In ar, this message translates to:
  /// **'قبضت {amount}'**
  String circleCollected(String amount);

  /// No description provided for @circleProgress.
  ///
  /// In ar, this message translates to:
  /// **'دفعت {paid} من {total}'**
  String circleProgress(int paid, int total);

  /// No description provided for @circleNextTurn.
  ///
  /// In ar, this message translates to:
  /// **'الدور الجاي {date}'**
  String circleNextTurn(String date);

  /// No description provided for @circleTurnLate.
  ///
  /// In ar, this message translates to:
  /// **'متأخر من {date}'**
  String circleTurnLate(String date);

  /// No description provided for @circlePayTurn.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دفع الدور {turn}'**
  String circlePayTurn(int turn);

  /// No description provided for @circleCollect.
  ///
  /// In ar, this message translates to:
  /// **'قبضت الجمعية'**
  String get circleCollect;

  /// No description provided for @circleHoldsYours.
  ///
  /// In ar, this message translates to:
  /// **'ليك فيها {amount}'**
  String circleHoldsYours(String amount);

  /// No description provided for @circleYouOwe.
  ///
  /// In ar, this message translates to:
  /// **'عليك ليها {amount}'**
  String circleYouOwe(String amount);

  /// No description provided for @circleFinished.
  ///
  /// In ar, this message translates to:
  /// **'خلصت'**
  String get circleFinished;

  /// No description provided for @circleEntryPayment.
  ///
  /// In ar, this message translates to:
  /// **'دفع دور جمعية'**
  String get circleEntryPayment;

  /// No description provided for @circleEntryPayout.
  ///
  /// In ar, this message translates to:
  /// **'قبض جمعية'**
  String get circleEntryPayout;

  /// No description provided for @circleTurnsSemantics.
  ///
  /// In ar, this message translates to:
  /// **'دفعت {paid} من {total}، ودورك رقم {mine}'**
  String circleTurnsSemantics(int paid, int total, int mine);

  /// No description provided for @circleSavedMessage.
  ///
  /// In ar, this message translates to:
  /// **'الجمعية اتحفظت'**
  String get circleSavedMessage;

  /// No description provided for @circleDeletedMessage.
  ///
  /// In ar, this message translates to:
  /// **'الجمعية اتمسحت'**
  String get circleDeletedMessage;

  /// No description provided for @circleDeleteConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'هتتشال الجمعية وسجلها وأي تأثير ليها على أرصدة حساباتك.'**
  String get circleDeleteConfirmBody;

  /// No description provided for @circleReminderTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بالجمعية'**
  String get circleReminderTitle;

  /// No description provided for @circleReminderPayout.
  ///
  /// In ar, this message translates to:
  /// **'{name}: هتقبض {when}'**
  String circleReminderPayout(String name, String when);

  /// No description provided for @circleReminderGeneric.
  ///
  /// In ar, this message translates to:
  /// **'ليك ميعاد في الجمعية {when}'**
  String circleReminderGeneric(String when);

  /// No description provided for @outlookUntilCircle.
  ///
  /// In ar, this message translates to:
  /// **'لحد قبل ما تقبض {title}'**
  String outlookUntilCircle(String title);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
