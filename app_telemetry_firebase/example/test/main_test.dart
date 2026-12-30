import 'package:app_push_firebase/app_push_firebase.dart';
import 'package:app_push_firebase/testing.dart';
import 'package:app_remote_settings_firebase/app_remote_settings_firebase.dart';
import 'package:app_telemetry_firebase/testing.dart';
import 'package:app_telemetry_firebase/app_telemetry_firebase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telemetry_example/main.dart';

void main() {
  testWidgets('each button reports what it says', (WidgetTester tester) async {
    final RecordingCrashSink crashes = RecordingCrashSink();
    final RecordingAnalyticsSink analytics = RecordingAnalyticsSink();
    final Telemetry telemetry = Telemetry(
      crashSink: crashes,
      analyticsSink: analytics,
      crashReports: true,
      analytics: true,
      console: const NoReporter(),
    );
    await tester.pumpWidget(
      ExampleApp(telemetry, FakePushMessages(), FixedRemoteSettings()),
    );
    await tester.tap(find.text('Send an event'));
    await tester.tap(find.text('Report a handled error'));
    await tester.pumpAndSettle();
    expect(analytics.screens, ['/']);
    expect(analytics.events.single.name, 'button_tapped');
    expect(crashes.reports.single.fatal, isFalse);

    await tester.tap(find.text('Collect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send an event'));
    await tester.pumpAndSettle();
    expect(analytics.events, hasLength(1));

    await tester.tap(find.text('Crash'));
    expect(tester.takeException(), isStateError);
  });

  testWidgets('push messages are turned on and shown', (
    WidgetTester tester,
  ) async {
    final FakePushMessages push = FakePushMessages(
      answer: PushPermission.refused,
    )..tap(const PushMessage(title: 'Started by this'));
    final Telemetry telemetry = Telemetry(
      crashReports: true,
      analytics: true,
      console: const NoReporter(),
    );
    await tester.pumpWidget(ExampleApp(telemetry, push, FixedRemoteSettings()));
    await tester.pumpAndSettle();
    expect(find.text('Tapped: Started by this'), findsOneWidget);

    await tester.tap(find.text('Turn on push messages'));
    await tester.pumpAndSettle();
    expect(find.text('Permission: refused'), findsOneWidget);
    expect(push.registered, isFalse);

    push.answer = PushPermission.allowed;
    await tester.tap(find.text('Turn on push messages'));
    await tester.pumpAndSettle();
    expect(find.text('Address: address'), findsOneWidget);

    push.arrive(const PushMessage(title: 'Hello'));
    await tester.pumpAndSettle();
    expect(find.text('Arrived: Hello'), findsOneWidget);
  });

  testWidgets('a changed setting is shown at once', (
    WidgetTester tester,
  ) async {
    final FixedRemoteSettings settings = FixedRemoteSettings();
    final Telemetry telemetry = Telemetry(
      crashReports: true,
      analytics: true,
      console: const NoReporter(),
    );
    await tester.pumpWidget(
      ExampleApp(telemetry, FakePushMessages(), settings),
    );
    expect(find.text('Hello from the app'), findsOneWidget);

    settings.set(ExampleSettings.greeting, 'Hello from Firebase');
    await tester.pumpAndSettle();
    expect(find.text('Hello from Firebase'), findsOneWidget);
  });
}
