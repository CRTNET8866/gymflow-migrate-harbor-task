import '../models/check_in.dart';
import 'key_value_store.dart';

/// Stores the check-ins as one text snapshot under [key].
///
/// The snapshot is the legacy line format: one record per line as
/// `id|className|yyyy-MM-dd|tag`, in stored order. A line that does not have
/// exactly four parts, or whose date cannot be read, is skipped on load.
class CheckInStore {
  CheckInStore(this._store, {this.key = defaultKey});

  static const String defaultKey = 'gymflow.checkins';

  final KeyValueStore _store;
  final String key;

  /// True when something has been written under [key].
  bool get hasSnapshot => _store.read(key) != null;

  /// Loads the stored records; an absent or blank snapshot means no records.
  List<CheckIn> load() {
    final text = _store.read(key);
    if (text == null || text.trim().isEmpty) {
      return <CheckIn>[];
    }
    final result = <CheckIn>[];
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final parts = trimmed.split('|');
      if (parts.length != 4) {
        continue;
      }
      final date = _parseDay(parts[2]);
      if (date == null) {
        continue;
      }
      result.add(
        CheckIn(id: parts[0], className: parts[1], date: date, tag: parts[3]),
      );
    }
    return result;
  }

  /// Writes [items] as the legacy snapshot, in the given order.
  ///
  /// A class name or tag that contains a `|` or a line break is written as-is,
  /// which makes the snapshot unreadable for that record.
  void save(List<CheckIn> items) {
    final buffer = StringBuffer();
    for (final item in items) {
      buffer
        ..write(item.id)
        ..write('|')
        ..write(item.className)
        ..write('|')
        ..write(_formatDay(item.date))
        ..write('|')
        ..write(item.tag)
        ..write('\n');
    }
    _store.write(key, buffer.toString());
  }

  /// Removes the snapshot.
  void clear() => _store.delete(key);

  static String _formatDay(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year.toString().padLeft(4, '0')}-$month-$day';
  }

  static DateTime? _parseDay(String text) {
    final parts = text.split('-');
    if (parts.length != 3) {
      return null;
    }
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) {
      return null;
    }
    return DateTime(year, month, day);
  }
}
