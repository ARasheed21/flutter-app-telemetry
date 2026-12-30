import 'dart:async';

import 'package:app_push_firebase/app_push_firebase.dart';
import 'package:app_remote_settings_firebase/app_remote_settings_firebase.dart';
import 'package:app_telemetry_firebase/app_telemetry_firebase.dart';
import 'package:flutter/material.dart';

/// The events of this app. A real one has them in a file of their own.
sealed class ExampleEvent extends AnalyticsEvent {
  const ExampleEvent(super.name, [super.parameters]);
}

final class ButtonTapped extends ExampleEvent {
  ButtonTapped(int times) : super('button_tapped', {'times': times});
}

/// The settings of this app. Create a parameter with the same name in Firebase
/// to change one.
abstract final class ExampleSettings {
  static const TextSetting greeting = TextSetting(
    'example_greeting',
    builtIn: 'Hello from the app',
    maxLength: 100,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Telemetry telemetry = await startFirebaseTelemetry(
    crashReports: true,
    analytics: true,
  );
  final PushMessages push = await startFirebasePush();
  final RemoteSettings settings = await startFirebaseRemoteSettings();
  runApp(ExampleApp(telemetry, push, settings));
}

/// One button for each kind of report, one for push messages, and a text from
/// Firebase.
class ExampleApp extends StatefulWidget {
  const ExampleApp(this.telemetry, this.push, this.settings, {super.key});

  final Telemetry telemetry;
  final PushMessages push;
  final RemoteSettings settings;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  int _times = 0;
  bool _on = true;
  String _pushState = 'Off';
  late final List<StreamSubscription<void>> _subscriptions;

  Telemetry get _telemetry => widget.telemetry;

  @override
  void initState() {
    super.initState();
    _telemetry.screen('/');
    final PushMessages push = widget.push;
    // A real app sends the address to its backend, and opens a page for a tap.
    _subscriptions = <StreamSubscription<void>>[
      push.addresses.listen((String address) => _show('Address: $address')),
      push.arrived.listen((PushMessage m) => _show('Arrived: ${m.title}')),
      push.opened.listen((PushMessage m) => _show('Tapped: ${m.title}')),
      widget.settings.changes.listen((_) => setState(() {})),
    ];
  }

  @override
  void dispose() {
    for (final StreamSubscription<void> subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    super.dispose();
  }

  void _show(String state) => setState(() => _pushState = state);

  Future<void> _turnOnPush() async {
    final PushPermission permission = await widget.push.askPermission();
    if (permission != PushPermission.allowed) {
      if (mounted) _show('Permission: ${permission.name}');
      return;
    }
    final bool worked = await widget.push.register();
    if (mounted && !worked) _show('Google could not be reached');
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
            title: const Text('Turn on push messages'),
            subtitle: SelectableText(_pushState),
            onTap: _turnOnPush,
          ),
          ListTile(
            title: const Text('Text from Firebase'),
            subtitle: Text(widget.settings.read(ExampleSettings.greeting)),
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
