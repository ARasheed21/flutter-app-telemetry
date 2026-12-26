import 'package:app_telemetry_firebase/app_telemetry_firebase.dart';
import 'package:flutter/material.dart';

/// The events of this app. A real one has them in a file of their own.
sealed class ExampleEvent extends AnalyticsEvent {
  const ExampleEvent(super.name, [super.parameters]);
}

final class ButtonTapped extends ExampleEvent {
  ButtonTapped(int times) : super('button_tapped', {'times': times});
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Telemetry telemetry = await startFirebaseTelemetry(
    crashReports: true,
    analytics: true,
  );
  runApp(ExampleApp(telemetry));
}

/// One button for each kind of report.
class ExampleApp extends StatefulWidget {
  const ExampleApp(this.telemetry, {super.key});

  final Telemetry telemetry;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  int _times = 0;
  bool _on = true;

  Telemetry get _telemetry => widget.telemetry;

  @override
  void initState() {
    super.initState();
    _telemetry.screen('/');
  }

  Future<void> _switch(bool on) async {
    await _telemetry.setEnabled(crashReports: on, analytics: on);
    if (mounted) setState(() => _on = on);
  }

  void _handledError() {
    _telemetry.log(AppLogLevel.info, 'about to fail');
    try {
      throw StateError('A handled test error');
    } on StateError catch (error, stackTrace) {
      _telemetry.recordError(error, stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      appBar: AppBar(title: const Text('Telemetry example')),
      body: ListView(
        children: <Widget>[
          SwitchListTile(
            title: const Text('Collect'),
            value: _on,
            onChanged: _switch,
          ),
          ListTile(
            title: const Text('Send an event'),
            onTap: () => _telemetry.track(ButtonTapped(++_times)),
          ),
          ListTile(
            title: const Text('Report a handled error'),
            onTap: _handledError,
          ),
          ListTile(
            title: const Text('Crash'),
            onTap: () => throw StateError('An uncaught test error'),
          ),
        ],
      ),
    ),
  );
}
