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
    await tester.pumpWidget(ExampleApp(telemetry));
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
}
