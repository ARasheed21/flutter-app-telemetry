import 'dart:async';

import 'held_streams.dart';
import 'push_messages.dart';
import 'push_service.dart';
import 'start.dart';

/// The rules of the kit on top of a [PushService].
final class KitPushMessages implements PushMessages {
  /// Listens to [service] from now on.
  KitPushMessages(this._service, {required PushErrorHandler onError})
    : _onError = onError {
    _service.addresses.listen((String address) {
      if (_wanted) _addresses.add(address);
    }, onError: _onError);
    _service.arrivedMessages.listen((ServiceMessage message) {
      if (_arrivedIds.isNew(message.id)) _arrived.add(message.message);
    }, onError: _onError);
    _service.openedMessages.listen(_open, onError: _onError);
    unawaited(_openFirst());
  }

  /// Without a connection Firebase answers late or never.
  static const Duration _patience = Duration(seconds: 30);

  final PushService _service;
  final PushErrorHandler _onError;

  final LatestValue<String> _addresses = LatestValue<String>();
  final StreamController<PushMessage> _arrived =
      StreamController<PushMessage>.broadcast();
  final WaitingEvents<PushMessage> _opened = WaitingEvents<PushMessage>();

  // Firebase repeats some messages, and may report the first tap in two ways.
  final _SeenIds _arrivedIds = _SeenIds();
  final _SeenIds _openedIds = _SeenIds();

  bool _wanted = false;
  Future<void> _last = Future<void>.value();

  @override
  Stream<String> get addresses => _addresses.stream;

  @override
  Stream<PushMessage> get arrived => _arrived.stream;

  @override
  Stream<PushMessage> get opened => _opened.stream;

  @override
  Future<PushPermission> permission() async {
    try {
      return await _service.permission().timeout(_patience);
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
      return PushPermission.unavailable;
    }
  }

  @override
  Future<PushPermission> askPermission() async {
    try {
      // The customer may take their time.
      return await _service.askPermission();
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
      return permission();
    }
  }

  @override
  Future<bool> register() => _inOrder(() {
    _wanted = true;
    return _service.register();
  });

  @override
  Future<bool> unregister() {
    _forget();
    return _inOrder(() {
      _forget();
      return _service.unregister();
    });
  }

  void _forget() {
    _wanted = false;
    _addresses.clear();
  }

  /// One after the other, so that a login right after a logout wins.
  Future<bool> _inOrder(Future<void> Function() action) {
    final Future<bool> result = _last.then((_) async {
      try {
        await action().timeout(_patience);
        return true;
      } on Object catch (error, stackTrace) {
        _onError(error, stackTrace);
        return false;
      }
    });
    _last = result;
    return result;
  }

  Future<void> _openFirst() async {
    try {
      final ServiceMessage? first = await _service.openedAtStart();
      if (first != null) _open(first);
    } on Object catch (error, stackTrace) {
      _onError(error, stackTrace);
    }
  }

  void _open(ServiceMessage message) {
    if (_openedIds.isNew(message.id)) _opened.add(message.message);
  }
}

/// For a phone or a build without Firebase.
final class NoPushMessages implements PushMessages {
  /// Never receives anything.
  const NoPushMessages();

  @override
  Future<PushPermission> permission() async => PushPermission.unavailable;

  @override
  Future<PushPermission> askPermission() async => PushPermission.unavailable;

  @override
  Future<bool> register() async => false;

  @override
  Future<bool> unregister() async => false;

  @override
  Stream<String> get addresses => const Stream<String>.empty();

  @override
  Stream<PushMessage> get arrived => const Stream<PushMessage>.empty();

  @override
  Stream<PushMessage> get opened => const Stream<PushMessage>.empty();
}

/// Remembers the last ids. A repetition comes right after its message.
final class _SeenIds {
  static const int _limit = 50;
  final Set<String> _ids = <String>{};

  bool isNew(String? id) {
    if (id == null) return true;
    if (!_ids.add(id)) return false;
    if (_ids.length > _limit) _ids.remove(_ids.first);
    return true;
  }
}
