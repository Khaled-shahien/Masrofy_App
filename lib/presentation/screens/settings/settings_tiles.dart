part of 'settings_screen.dart';

/// A titled card of rows. Rows bring their own padding, so taps ripple from
/// edge to edge.
class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxs,
              vertical: AppSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// Text or controls inside a [_SettingsSection], lined up with its rows.
class _SettingsPadding extends StatelessWidget {
  const _SettingsPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    // Its own node: otherwise it is read as part of the row above it.
    container: true,
    child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: child),
  );
}

class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 72, endIndent: AppSpacing.md);
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: IconBadge(
        icon: icon,
        color: destructive ? scheme.error : scheme.primary,
        size: 40,
      ),
      title: Text(
        title,
        style: destructive ? TextStyle(color: scheme.error) : null,
      ),
      subtitle: Text(subtitle),
      // Mirrored by the framework in right-to-left layouts.
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// Saves a backup, and says when that was last done on this phone.
class _BackupTile extends StatelessWidget {
  const _BackupTile();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(DateTime? last) => _SettingsActionTile(
      key: const ValueKey('settings-export-backup-tile'),
      icon: Icons.backup_outlined,
      title: l10n.settingsExportBackupTitle,
      subtitle: last == null
          ? l10n.settingsExportBackupSubtitle
          : l10n.backupLastSaved(
              formatDay(last, localeName: l10n.localeName),
            ),
      onTap: () => exportBackup(context),
    );
    if (!serviceLocator.isRegistered<BackupHistoryStore>()) {
      return tile(null);
    }
    return ValueListenableBuilder(
      valueListenable: serviceLocator<BackupHistoryStore>().history,
      builder: (context, history, _) => tile(history.lastBackupAt),
    );
  }
}
