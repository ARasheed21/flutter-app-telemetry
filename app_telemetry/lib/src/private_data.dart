/// Keeps private data out of everything that leaves the phone.
abstract final class PrivateData {
  static const String _removed = '[removed]';

  static final RegExp _inText = RegExp(
    r'Bearer\s+\S+'
    r'|eyJ[\w-]+\.[\w-]+(?:\.[\w-]*)?'
    r'|[^\s@<>(){}\[\],;:"=]+@[^\s@<>(){}\[\],;:"=]+\.[A-Za-z]{2,}',
    caseSensitive: false,
  );

  static const Set<String> _words = <String>{
    'address',
    'authorization',
    'email',
    'password',
    'phone',
    'postal',
    'secret',
    'street',
    'token',
    'username',
  };

  static const Set<String> _names = <String>{
    'name',
    'first_name',
    'last_name',
    'full_name',
    'user_name',
  };

  /// [text] without email addresses and login tokens.
  static String clean(String text) => text.replaceAll(_inText, _removed);

  /// Whether a value called [key] is private, such as `userEmail`.
  static bool isPrivate(String key) {
    final String snake = key
        .replaceAllMapped(
          RegExp('([a-z0-9])([A-Z])'),
          (Match m) => '${m[1]}_${m[2]}',
        )
        .toLowerCase();
    return _names.contains(snake) ||
        snake.split(RegExp('[^a-z0-9]+')).any(_words.contains);
  }

  /// [value] as text. Objects of an unknown kind are named only, because their
  /// text may hold anything.
  static String describe(Object? value) => switch (value) {
        null || num() || bool() => '$value',
        final String text => clean(text),
        final Enum value => value.name,
        final Map<Object?, Object?> map => '{${<String>[
            for (final MapEntry<Object?, Object?> e in map.entries)
              if (!isPrivate('${e.key}'))
                '${describe(e.key)}: ${describe(e.value)}',
          ].join(', ')}}',
        final Iterable<Object?> items => '[${items.map(describe).join(', ')}]',
        _ => '${value.runtimeType}',
      };

  /// [error] as text. Only errors of the program itself keep theirs, because an
  /// exception often repeats what it failed with, such as an address.
  static String describeError(Object error) => switch (error) {
        final ArgumentError e =>
          '${e.runtimeType}${e.name == null ? '' : ': ${e.name}'}',
        // The lines after the first may show the values it was called with.
        final Error e => clean(
            '$e'.trim().split('\n').firstWhere(
                  (String line) => line.trim().isNotEmpty,
                  orElse: () => '${e.runtimeType}',
                ),
          ),
        _ => '${error.runtimeType}',
      };
}
