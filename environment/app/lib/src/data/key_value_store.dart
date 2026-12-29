/// The minimal key-value surface the snapshot stores write to.
///
/// The app ships with [MemoryKeyValueStore] for tests and small installs; a
/// real device would back the same three methods with shared preferences or a
/// file.
abstract class KeyValueStore {
  String? read(String key);

  void write(String key, String value);

  void delete(String key);
}

/// A process-local [KeyValueStore].
class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, String>? seed])
      : _values = <String, String>{...?seed};

  final Map<String, String> _values;

  /// A copy of everything currently stored, for assertions and debugging.
  Map<String, String> snapshot() => Map<String, String>.unmodifiable(_values);

  @override
  String? read(String key) => _values[key];

  @override
  void write(String key, String value) {
    _values[key] = value;
  }

  @override
  void delete(String key) {
    _values.remove(key);
  }
}
