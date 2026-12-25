import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/launcher/launcher_quick_add.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel(
    MethodChannelLauncherQuickAddService.channelName,
  );
  late List<MethodCall> calls;
  String? pending;

  setUp(() {
    calls = [];
    pending = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'takePending' ? pending : null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  MethodChannelLauncherQuickAddService service([
    TargetPlatform platform = TargetPlatform.android,
  ]) => MethodChannelLauncherQuickAddService(platform: platform);

  Future<void> send(Object? argument) => messenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(MethodCall('quickAdd', argument)),
    (_) {},
  );

  test('delivers the request that started the app and later ones', () async {
    pending = 'income';
    final requests = <LauncherQuickAdd>[];
    await service().start(requests.add);
    await send('expense');
    expect(requests, [LauncherQuickAdd.income, LauncherQuickAdd.expense]);
  });

  test('ignores anything it does not know', () async {
    pending = 'delete-everything';
    final requests = <LauncherQuickAdd>[];
    await service().start(requests.add);
    await send(null);
    await send(3);
    expect(requests, isEmpty);
  });

  test('sets the shortcuts once per language', () async {
    final target = service();
    const english = {LauncherQuickAdd.expense: 'Add expense'};
    await target.setShortcuts(english);
    await target.setShortcuts({...english});
    await target.setShortcuts({LauncherQuickAdd.expense: 'سجّل مصروف'});
    expect(calls, hasLength(2));
    expect(calls.first.arguments, [
      {'mode': 'expense', 'label': 'Add expense'},
    ]);
  });

  test('does nothing on other platforms', () async {
    final target = service(TargetPlatform.iOS);
    await target.start((_) => fail('no request expected'));
    await target.setShortcuts({LauncherQuickAdd.expense: 'Add expense'});
    expect(calls, isEmpty);
  });

  test('a failing host is not an error for the app', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'rate_limited'),
    );
    await service().start((_) => fail('no request expected'));
    await service().setShortcuts({LauncherQuickAdd.expense: 'Add expense'});
  });
}
