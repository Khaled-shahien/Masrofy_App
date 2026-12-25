import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_design_tokens.dart';
import '../../../domain/usecases/insights/month_review.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../routing/app_routes.dart';
import '../../cubits/transactions/transactions_cubit.dart';
import '../layout/icon_badge.dart';

/// Leads to the recap of the last finished month. Hidden when that month has
/// too few entries for one.
class MonthReviewTile extends StatelessWidget {
  const MonthReviewTile({
    required this.today,
    this.onlyInFirstDays = false,
    super.key,
  });

  /// Days a finished month stays on Home.
  static const firstDays = 7;

  final DateTime today;

  /// On Home the recap is news only at the start of a month.
  final bool onlyInFirstDays;

  @override
  Widget build(BuildContext context) {
    if (onlyInFirstDays && today.day > firstDays) {
      return const SizedBox.shrink();
    }
    final transactions = context.select(
      (TransactionsCubit cubit) => cubit.state.transactions,
    );
    final month = DateTime(today.year, today.month - 1);
    if (buildMonthReview(transactions: transactions, month: month) == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Card(
        child: ListTile(
          key: const ValueKey('month-review-tile'),
          leading: IconBadge(
            icon: Icons.auto_stories_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(
            l10n.monthReviewReady(
              DateFormat.MMMM(l10n.localeName).format(month),
            ),
          ),
          subtitle: Text(l10n.monthReviewReadyHint),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AppRoutes.monthReview),
        ),
      ),
    );
  }
}
