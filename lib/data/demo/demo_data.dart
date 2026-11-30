import '../../domain/entities/account.dart';
import '../../domain/entities/account_movement.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/budget_period.dart';
import '../../domain/entities/debt.dart';
import '../../domain/entities/financial_transaction.dart';
import '../../domain/entities/recurring_payment.dart';
import '../../domain/entities/savings_goal.dart';
import '../../domain/entities/transaction_type.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/repositories/record_store.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/value_objects/money.dart';
import '../catalog/account_presets.dart';

/// Every sample record's ID starts with this (DECISIONS D-041), so removal
/// touches nothing the user created.
const demoIdPrefix = 'demo_';

bool isDemoId(String? id) => id != null && id.startsWith(demoIdPrefix);

/// The whole sample set, built relative to [now] so insights, budgets,
/// bills and the calendar all have something to show.
class DemoDataSet {
  const DemoDataSet({
    required this.accounts,
    required this.transactions,
    required this.movements,
    required this.budgets,
    required this.recurring,
    required this.goals,
    required this.debts,
  });

  final List<Account> accounts;
  final List<FinancialTransaction> transactions;
  final List<AccountMovement> movements;
  final List<Budget> budgets;
  final List<RecurringPayment> recurring;
  final List<SavingsGoal> goals;
  final List<Debt> debts;
}

DemoDataSet buildDemoData({required DateTime now, required String localeCode}) {
  final ar = localeCode != 'en';
  String t(String arabic, String english) => ar ? arabic : english;
  final today = DateTime(now.year, now.month, now.day);
  DateTime day(int daysAgo, [int hour = 12]) =>
      DateTime(today.year, today.month, today.day - daysAgo, hour);
  Money egp(int pounds) => Money.minor(pounds * 100);

  const bankId = '${demoIdPrefix}acc_instapay';
  const walletId = '${demoIdPrefix}acc_wallet';
  Account account(String id, String presetId, Money opening, int order) {
    final preset = accountPresetById(presetId)!;
    return Account(
      id: id,
      name: preset.nameFor(localeCode),
      kind: preset.kind,
      presetId: preset.id,
      openingBalance: opening,
      colorValue: preset.colorValue,
      iconKey: preset.iconKey,
      sortOrder: 100 + order,
      createdAt: day(62),
      updatedAt: day(62),
    );
  }

  var n = 0;
  FinancialTransaction tx(
    int daysAgo,
    String categoryId,
    int pounds, {
    TransactionType type = TransactionType.expense,
    String accountId = walletId,
    String? note,
    bool refund = false,
  }) {
    final date = day(daysAgo);
    return FinancialTransaction(
      id: '${demoIdPrefix}tx_${(n++).toString().padLeft(2, '0')}',
      type: type,
      amount: egp(pounds),
      categoryId: categoryId,
      date: DateTime(date.year, date.month, date.day),
      note: note,
      accountId: accountId,
      isRefund: refund,
      createdAt: date,
      updatedAt: date,
    );
  }

  final salaryThisMonth = today.day - 1;
  // Whole days in last month, counted on UTC dates so DST cannot shift it.
  final salaryLastMonth =
      DateTime.utc(
        today.year,
        today.month,
      ).difference(DateTime.utc(today.year, today.month - 1)).inDays +
      salaryThisMonth;

  final transactions = <FinancialTransaction>[
    tx(
      salaryLastMonth,
      'income_salary',
      14000,
      type: TransactionType.income,
      accountId: bankId,
      note: t('مرتب', 'Salary'),
    ),
    if (salaryThisMonth >= 0)
      tx(
        salaryThisMonth,
        'income_salary',
        14000,
        type: TransactionType.income,
        accountId: bankId,
        note: t('مرتب', 'Salary'),
      ),
    tx(
      40,
      'income_freelance',
      2500,
      type: TransactionType.income,
      accountId: bankId,
      note: t('تصميم لوجو', 'Logo design'),
    ),
    for (final (ago, pounds) in [(45, 820), (38, 640), (31, 910), (24, 700)])
      tx(
        ago,
        'expense_food_drink',
        pounds,
        accountId: bankId,
        note: t('سوبر ماركت', 'Supermarket'),
      ),
    for (final (ago, pounds) in [(12, 1150), (6, 980), (1, 760)])
      tx(
        ago,
        'expense_food_drink',
        pounds,
        accountId: bankId,
        note: t('سوبر ماركت', 'Supermarket'),
      ),
    for (final ago in [44, 37, 30, 23, 15, 9, 4, 2])
      tx(
        ago,
        'expense_transport',
        60 + (ago % 3) * 15,
        note: t('أوبر', 'Uber'),
      ),
    for (final (ago, pounds) in [
      (41, 180),
      (20, 150),
      (5, 240),
      (3, 210),
      (0, 95),
    ])
      tx(ago, 'expense_cafes_restaurants', pounds, note: t('قهوة', 'Coffee')),
    tx(
      35,
      'expense_subscriptions',
      120,
      accountId: bankId,
      note: t('شاهد', 'Shahid'),
    ),
    tx(
      5,
      'expense_subscriptions',
      120,
      accountId: bankId,
      note: t('شاهد', 'Shahid'),
    ),
    tx(
      16,
      'expense_clothing',
      1400,
      accountId: bankId,
      note: t('جاكيت', 'Jacket'),
    ),
    tx(
      14,
      'expense_clothing',
      450,
      accountId: bankId,
      refund: true,
      note: t('مرتجع جزء من الطلب', 'Part of the order returned'),
    ),
    tx(27, 'expense_healthcare', 350, note: t('صيدلية', 'Pharmacy')),
    tx(
      8,
      'expense_household',
      600,
      accountId: bankId,
      note: t('فاتورة كهربا', 'Electricity bill'),
    ),
  ];

  final movements = [
    AccountMovement(
      id: '${demoIdPrefix}mv_01',
      kind: MovementKind.transfer,
      amount: egp(2000),
      fromAccountId: bankId,
      toAccountId: walletId,
      date: day(salaryThisMonth >= 0 ? salaryThisMonth : 2),
      note: t('شحن المحفظة', 'Wallet top-up'),
      createdAt: day(2),
      updatedAt: day(2),
    ),
  ];

  final period = BudgetPeriod.fromDate(today);
  final budgets = [
    Budget(
      id: '${demoIdPrefix}budget_food',
      categoryId: 'expense_food_drink',
      amount: egp(3500),
      period: period,
      createdAt: day(30),
      updatedAt: day(30),
    ),
    Budget(
      id: '${demoIdPrefix}budget_cafes',
      categoryId: 'expense_cafes_restaurants',
      amount: egp(400),
      period: period,
      cadence: BudgetCadence.weekly,
      startDate: day(30),
      createdAt: day(30),
      updatedAt: day(30),
    ),
  ];

  final recurring = [
    RecurringPayment(
      id: '${demoIdPrefix}bill_internet',
      title: t('النت', 'Internet'),
      type: TransactionType.expense,
      amount: egp(450),
      categoryId: 'expense_household',
      accountId: bankId,
      frequency: RecurrenceFrequency.monthly,
      // Due in three days, every month.
      startDate: DateTime(today.year, today.month - 2, today.day + 3),
      createdAt: day(60),
      updatedAt: day(60),
    ),
  ];

  final goals = [
    SavingsGoal(
      id: '${demoIdPrefix}goal_trip',
      name: t('مصيف الصيف', 'Summer trip'),
      target: egp(15000),
      iconKey: 'flight',
      colorValue: 0xFF0277BD,
      deadline: DateTime(today.year + 1, 7),
      entries: [
        GoalEntry(id: '${demoIdPrefix}ge_1', amount: egp(2000), date: day(40)),
        GoalEntry(id: '${demoIdPrefix}ge_2', amount: egp(1500), date: day(10)),
      ],
      createdAt: day(40),
      updatedAt: day(10),
    ),
  ];

  final debts = [
    Debt(
      id: '${demoIdPrefix}debt_friend',
      personName: t('أحمد', 'Ahmed'),
      direction: DebtDirection.owedToMe,
      entries: [
        DebtEntry(
          id: '${demoIdPrefix}de_1',
          kind: DebtEntryKind.principal,
          amount: egp(1000),
          date: day(25),
          accountId: walletId,
        ),
        DebtEntry(
          id: '${demoIdPrefix}de_2',
          kind: DebtEntryKind.repayment,
          amount: egp(400),
          date: day(7),
          accountId: walletId,
        ),
      ],
      createdAt: day(25),
      updatedAt: day(7),
    ),
  ];

  return DemoDataSet(
    accounts: [
      account(bankId, 'instapay', egp(6000), 0),
      account(walletId, 'vodafone_cash', egp(1500), 1),
    ],
    transactions: transactions,
    movements: movements,
    budgets: budgets,
    recurring: recurring,
    goals: goals,
    debts: debts,
  );
}

/// Loads and removes the sample set.
class DemoDataService {
  DemoDataService({
    required TransactionRepository transactions,
    required BudgetRepository budgets,
    required RecordStore<Account> accounts,
    required RecordStore<AccountMovement> movements,
    required RecordStore<RecurringPayment> recurring,
    required RecordStore<SavingsGoal> goals,
    required RecordStore<Debt> debts,
    required String Function() localeCode,
    DateTime Function()? now,
  }) : _transactions = transactions,
       _budgets = budgets,
       _accounts = accounts,
       _movements = movements,
       _recurring = recurring,
       _goals = goals,
       _debts = debts,
       _localeCode = localeCode,
       _now = now ?? DateTime.now;

  final TransactionRepository _transactions;
  final BudgetRepository _budgets;
  final RecordStore<Account> _accounts;
  final RecordStore<AccountMovement> _movements;
  final RecordStore<RecurringPayment> _recurring;
  final RecordStore<SavingsGoal> _goals;
  final RecordStore<Debt> _debts;
  final String Function() _localeCode;
  final DateTime Function() _now;

  /// Sample data is offered only before the user records anything, so it
  /// never mixes into real reports.
  Future<bool> canLoad() async {
    final transactions = await _transactions.getTransactions();
    return transactions.isEmpty;
  }

  Future<void> load() async {
    final data = buildDemoData(now: _now(), localeCode: _localeCode());
    await _accounts.saveAll(data.accounts);
    await _movements.saveAll(data.movements);
    await _recurring.saveAll(data.recurring);
    await _goals.saveAll(data.goals);
    await _debts.saveAll(data.debts);
    for (final budget in data.budgets) {
      await _budgets.saveBudget(budget);
    }
    // Transactions last: Home switches out of its empty state on them.
    await _transactions.saveTransactions(data.transactions);
  }

  /// Removes every sample record, plus payments recorded for sample bills.
  /// A sample account the user has since used for their own records is
  /// kept (removing it would break those records); the count is returned.
  Future<int> remove() async {
    for (final transaction in await _transactions.getTransactions()) {
      if (isDemoId(transaction.id) || isDemoId(transaction.recurringId)) {
        await _transactions.deleteTransaction(transaction.id);
      }
    }
    for (final budget in await _budgets.getBudgets(includeArchived: true)) {
      if (isDemoId(budget.id)) {
        await _budgets.deleteBudget(budget.id);
      }
    }
    Future<void> purge<T>(RecordStore<T> store, String Function(T) idOf) async {
      for (final record in await store.getAll()) {
        if (isDemoId(idOf(record))) {
          await store.delete(idOf(record));
        }
      }
    }

    await purge<AccountMovement>(_movements, (m) => m.id);
    await purge<RecurringPayment>(_recurring, (r) => r.id);
    await purge<SavingsGoal>(_goals, (g) => g.id);
    await purge<Debt>(_debts, (d) => d.id);

    final used = <String>{
      for (final t in await _transactions.getTransactions()) ?t.accountId,
      for (final m in await _movements.getAll()) ...[
        ?m.fromAccountId,
        ?m.toAccountId,
      ],
      for (final r in await _recurring.getAll()) ?r.accountId,
      for (final g in await _goals.getAll()) ?g.linkedAccountId,
      for (final d in await _debts.getAll())
        for (final e in d.entries) ?e.accountId,
    };
    var kept = 0;
    for (final account in await _accounts.getAll()) {
      if (!isDemoId(account.id)) {
        continue;
      }
      if (used.contains(account.id)) {
        kept++;
      } else {
        await _accounts.delete(account.id);
      }
    }
    return kept;
  }
}
