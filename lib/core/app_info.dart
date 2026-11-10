/// Build-time application metadata.
///
/// Release builds pass `--dart-define=MASROFY_VERSION=<pubspec version>`
/// (see tool/build_release.*); local runs report `dev`.
class AppInfo {
  const AppInfo._();

  static const version = String.fromEnvironment(
    'MASROFY_VERSION',
    defaultValue: 'dev',
  );
}
