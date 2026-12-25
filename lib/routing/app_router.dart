import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_design_tokens.dart';
import '../data/import/csv_import_service.dart';
import '../di/service_locator.dart';
import '../l10n/generated/app_localizations.dart';
import '../presentation/cubits/budgets/budgets_cubit.dart';
import '../presentation/cubits/categories/categories_cubit.dart';
import '../presentation/cubits/import/csv_import_cubit.dart';
import '../presentation/cubits/plan/goals_cubit.dart';
import '../presentation/cubits/reports/reports_cubit.dart';
import '../presentation/screens/accounts/account_details_screen.dart';
import '../presentation/screens/accounts/accounts_screen.dart';
import '../presentation/screens/dashboard/dashboard_screen.dart';
import '../presentation/screens/history/history_screen.dart';
import '../presentation/screens/not_found_screen.dart';
import '../presentation/screens/onboarding/onboarding_screen.dart';
import '../presentation/screens/outlook/outlook_screen.dart';
import '../presentation/screens/plan/plan_screen.dart';
import '../presentation/screens/reports/reports_screen.dart';
import '../presentation/screens/review/month_review_screen.dart';
import '../presentation/screens/settings/categories/categories_screen.dart';
import '../presentation/screens/settings/csv_import_screen.dart';
import '../presentation/screens/settings/settings_screen.dart';
import '../presentation/shell/main_shell.dart';
import '../presentation/widgets/categories/category_localization.dart';
import '../presentation/widgets/day_change_builder.dart';
import 'app_routes.dart';

export 'app_routes.dart';

class AppRouter {
  AppRouter();

  late final GoRouter router = GoRouter(
    initialLocation: AppRoutes.dashboard,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dashboard,
                pageBuilder: (context, state) => _fadeThroughPage(
                  state: state,
                  child: const DashboardScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                pageBuilder: (context, state) => _fadeThroughPage(
                  state: state,
                  child: HistoryScreen(
                    initialView:
                        ActivityView.values
                            .asNameMap()[state.uri.queryParameters['view']] ??
                        ActivityView.list,
                    onViewChanged: (view) =>
                        context.go('${AppRoutes.history}?view=${view.name}'),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.accounts,
                pageBuilder: (context, state) => _fadeThroughPage(
                  state: state,
                  child: const AccountsScreen(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.plan,
                pageBuilder: (context, state) => _fadeThroughPage(
                  state: state,
                  child: MultiBlocProvider(
                    providers: [
                      BlocProvider(
                        create: (context) =>
                            serviceLocator<BudgetsCubit>()..load(),
                      ),
                      BlocProvider(
                        create: (context) =>
                            serviceLocator<GoalsCubit>()..load(),
                      ),
                    ],
                    child: DayChangeBuilder(
                      onDayChanged: (context, previousDay) => context
                          .read<BudgetsCubit>()
                          .refreshDay(previousDay: previousDay),
                      builder: (context, today) => PlanScreen(
                        initialIndex:
                            int.tryParse(
                              state.uri.queryParameters['tab'] ?? '',
                            ) ??
                            0,
                        onTabChanged: (index) =>
                            context.go('${AppRoutes.plan}?tab=$index'),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reports,
                pageBuilder: (context, state) => _fadeThroughPage(
                  state: state,
                  child: BlocProvider(
                    create: (context) => serviceLocator<ReportsCubit>()..load(),
                    child: DayChangeBuilder(
                      onDayChanged: (context, _) =>
                          context.read<ReportsCubit>().refreshDay(),
                      builder: (context, _) => const ReportsScreen(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.outlook,
        pageBuilder: (context, state) =>
            _fadeThroughPage(state: state, child: const OutlookScreen()),
      ),
      GoRoute(
        path: AppRoutes.monthReview,
        pageBuilder: (context, state) =>
            _fadeThroughPage(state: state, child: const MonthReviewScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => _fadeThroughPage(
          state: state,
          child: Scaffold(
            appBar: AppBar(
              title: Text(AppLocalizations.of(context).settingsTitle),
            ),
            body: const SettingsScreen(),
          ),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.accounts}/:id',
        pageBuilder: (context, state) => _fadeThroughPage(
          state: state,
          child: AccountDetailsScreen(
            accountId: state.pathParameters['id'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.categories,
        pageBuilder: (context, state) => _fadeThroughPage(
          state: state,
          child: BlocProvider(
            create: (context) {
              final cubit = serviceLocator<CategoriesCubit>();
              unawaited(cubit.load());
              return cubit;
            },
            child: const CategoriesScreen(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.csvImport,
        pageBuilder: (context, state) => _fadeThroughPage(
          state: state,
          child: BlocProvider(
            create: (context) {
              final l10n = AppLocalizations.of(context);
              return CsvImportCubit(
                service: serviceLocator<CsvImportService>(),
                localizedName: (category) =>
                    localizedCategoryName(l10n, category),
              );
            },
            child: const CsvImportScreen(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboardingPreview,
        pageBuilder: (context, state) => _fadeThroughPage(
          state: state,
          child: OnboardingScreen(
            previewMode: true,
            onFinished: () async {
              if (context.canPop()) {
                context.pop();
              }
            },
          ),
        ),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundScreen(),
  );
}

CustomTransitionPage<void> _fadeThroughPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppDurations.standard,
    reverseTransitionDuration: AppDurations.fast,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final reducedMotion = MediaQuery.disableAnimationsOf(context);
      if (reducedMotion) {
        return child;
      }
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: AppCurves.standard,
        reverseCurve: AppCurves.emphasized,
      );
      return FadeTransition(
        opacity: curvedAnimation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: child,
        ),
      );
    },
  );
}
