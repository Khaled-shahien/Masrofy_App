import 'package:flutter_test/flutter_test.dart';
import 'package:masrofy/core/notifications/bill_reminder_coordinator.dart';
import 'package:masrofy/core/notifications/budget_alert_service.dart';
import 'package:masrofy/core/notifications/fln_notification_gateway.dart';
import 'package:masrofy/core/notifications/notification_gateway.dart';
import 'package:masrofy/di/service_locator.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(serviceLocator.reset);

  test('both notification ports resolve to one plugin adapter', () async {
    await configureDependencies(allowInMemoryStores: true);

    final gateway = serviceLocator<NotificationGateway>();
    final permissions = serviceLocator<NotificationPermissions>();

    expect(gateway, isA<FlnNotificationGateway>());
    expect(identical(gateway, permissions), isTrue);
    expect(serviceLocator<BillReminderCoordinator>(), isNotNull);
    expect(serviceLocator<BudgetAlertCoordinator>(), isNotNull);
  });
}
