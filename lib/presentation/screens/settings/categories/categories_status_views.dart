part of 'categories_screen.dart';

class _NoCustomCategoriesCard extends StatelessWidget {
  const _NoCustomCategoriesCard();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(Icons.add_circle_outline, color: colorScheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizations.noCustomCategoriesTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    localizations.noCustomCategoriesBody,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoCategoriesBody extends StatelessWidget {
  const _NoCategoriesBody();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.category_outlined,
      title: localizations.noCategoriesTitle,
      body: localizations.noCategoriesBody,
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(
        key: ValueKey('categories-loading-indicator'),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.error_outline,
      title: localizations.categoriesLoadError,
      body: localizations.commonLoadErrorBody,
      action: FilledButton.tonalIcon(
        key: const ValueKey('categories-retry-button'),
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: Text(localizations.commonRetry),
      ),
    );
  }
}
