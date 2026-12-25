import 'package:flutter/material.dart';

import '../../../core/text/localized_digits.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/masrofy_theme_extension.dart';
import '../../../domain/value_objects/money.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/layout/hero_card.dart';
import '../../widgets/layout/icon_badge.dart';
import '../../widgets/layout/progress_bar.dart';
import '../../widgets/transactions/transaction_formatters.dart';

/// What each onboarding page shows, drawn with the app's own widgets so the
/// pictures always match the app's language, colours and digits.
enum OnboardingArt { entry, plan, privacy, backup }

/// Decoration for an onboarding page; the page's text says the same thing.
class OnboardingArtView extends StatelessWidget {
  const OnboardingArtView(this.art, {super.key});

  final OnboardingArt art;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // Text inside the picture is part of the picture: it keeps its size,
    // and the page text below it follows the system setting.
    child: MediaQuery.withNoTextScaling(
      child: HeroCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SizedBox(
          height: 208,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 280,
              child: switch (art) {
                OnboardingArt.entry => const _EntryArt(),
                OnboardingArt.plan => const _PlanArt(),
                OnboardingArt.privacy => const _PrivacyArt(),
                OnboardingArt.backup => const _BackupArt(),
              },
            ),
          ),
        ),
      ),
    ),
  );
}

String _money(AppLocalizations l10n, int pounds) => formatMoney(
  Money.fromMajor(pounds),
  localeName: l10n.localeName,
  currencySymbol: l10n.currencySymbol,
);

/// A light surface on the hero, like the app's cards.
class _Tile extends StatelessWidget {
  const _Tile({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.appColors.elevatedSurface,
      borderRadius: AppRadii.control,
    ),
    child: Padding(padding: const EdgeInsets.all(AppSpacing.sm), child: child),
  );
}

class _EntryArt extends StatelessWidget {
  const _EntryArt();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        _Tile(
          child: Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: scheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(l10n.quickEntryHint, style: text.titleMedium),
              ),
            ],
          ),
        ),
        Icon(Icons.south, color: context.appColors.heroAccent),
        _Tile(
          child: Row(
            children: [
              const IconBadge(
                icon: Icons.local_cafe_outlined,
                color: Color(0xFFE76F51),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.categoryExpenseCafesRestaurants,
                      style: text.titleSmall,
                    ),
                    Text(
                      l10n.details([
                        l10n.accountKindCash,
                        l10n.relativeYesterday,
                      ]),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(_money(l10n, 45), style: text.titleMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlanArt extends StatelessWidget {
  const _PlanArt();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.outlookTodayTitle,
          style: text.bodyMedium?.copyWith(color: colors.onHeroMuted),
        ),
        Text(
          _money(l10n, 250),
          style: text.displaySmall?.copyWith(color: colors.onHero),
        ),
        const SizedBox(height: AppSpacing.sm),
        _Tile(
          child: Column(
            spacing: AppSpacing.sm,
            children: [
              for (final (icon, color, share) in const [
                (Icons.restaurant_outlined, Color(0xFF2A9D8F), 0.72),
                (Icons.directions_bus_outlined, Color(0xFF3A86FF), 0.45),
                (Icons.home_outlined, Color(0xFFF4A261), 0.9),
              ])
                Row(
                  children: [
                    Icon(
                      icon,
                      size: AppIconSizes.sm,
                      color: readableOn(context, color),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ProgressBar(
                        value: share,
                        color: readableOn(context, color),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrivacyArt extends StatelessWidget {
  const _PrivacyArt();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.md,
      children: [
        Icon(Icons.phonelink_lock, size: 88, color: colors.heroAccent),
        Text(
          maskedAmountText,
          style: text.displaySmall?.copyWith(color: colors.onHero),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.lg,
          children: [
            for (final icon in const [
              Icons.wifi_off,
              Icons.fingerprint,
              Icons.visibility_off_outlined,
            ])
              Icon(icon, color: colors.onHeroMuted),
          ],
        ),
      ],
    );
  }
}

class _BackupArt extends StatelessWidget {
  const _BackupArt();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.lg,
      children: [
        Icon(Icons.enhanced_encryption, size: 88, color: colors.heroAccent),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.md,
          children: [
            for (final (icon, color) in [
              (Icons.backup_outlined, scheme.primary),
              (Icons.picture_as_pdf_outlined, scheme.error),
              (Icons.table_chart_outlined, colors.income),
            ])
              _Tile(child: Icon(icon, size: 28, color: color)),
          ],
        ),
      ],
    );
  }
}
