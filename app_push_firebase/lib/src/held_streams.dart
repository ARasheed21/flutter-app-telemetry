import 'dart:async';

/// A stream for any number of listeners. Each one first hears the last value.
final class LatestValue<T extends Object> {
  final Set<MultiStreamController<T>> _listeners = <MultiStreamController<T>>{};
  T? _value;

  /// What listeners hear.
  late final Stream<T> stream = Stream<T>.multi((
    MultiStreamController<T> listener,
  ) {
    _listeners.add(listener);
    listener.onCancel = () => _listeners.remove(listener);
    final T? value = _value;
    if (value != null) listener.add(value);
  });

  /// Tells a new value. The same one again is no news.
  void add(T value) {
    if (value == _value) return;
    _value = value;
    for (final MultiStreamController<T> listener in _listeners) {
      listener.add(value);
    }
  }

  /// Forgets the value.
  void clear() => _value = null;
}

/// A stream whose events wait while nobody listens.
final class WaitingEvents<T> {
  final Set<MultiStreamController<T>> _listeners = <MultiStreamController<T>>{};
  final List<T> _waiting = <T>[];

  /// What listeners hear.
  late final Stream<T> stream = Stream<T>.multi((
    MultiStreamController<T> listener,
  ) {
    _listeners.add(listener);
    listener.onCancel = () => _listeners.remove(listener);
    _waiting
      ..forEach(listener.add)
      ..clear();
  });

  /// Tells an event, now or to the next listener.
  void add(T event) {
    if (_listeners.isEmpty) {
      _waiting.add(event);
      return;
    }
    for (final MultiStreamController<T> listener in _listeners) {
      listener.add(event);
    }
  }
}
