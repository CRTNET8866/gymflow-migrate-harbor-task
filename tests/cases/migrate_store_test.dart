import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow/src/data/check_in_codec.dart';
import 'package:gymflow/src/data/check_in_store.dart';
import 'package:gymflow/src/data/key_value_store.dart';
import 'package:gymflow/src/models/check_in.dart';

CheckIn _c(String id, String name, String tag, int y, int m, int d) =>
    CheckIn(id: id, className: name, date: DateTime(y, m, d), tag: tag);

String _legacy(List<CheckIn> items) {
  final buffer = StringBuffer();
  for (final item in items) {
    final m = item.date.month.toString().padLeft(2, '0');
    final d = item.date.day.toString().padLeft(2, '0');
    buffer.writeln('${item.id}|${item.className}|${item.date.year}-$m-$d|${item.tag}');
  }
  return buffer.toString();
}

void main() {
  group('store reads both formats', () {
    test('a fresh store saves the current envelope', () {
      final kv = MemoryKeyValueStore();
      CheckInStore(kv).save([_c('a', 'Yoga', 'mobility', 2026, 12, 1)]);
      final raw = jsonDecode(kv.read(CheckInStore.defaultKey)!) as Map<String, dynamic>;
      expect(raw['version'], 1);
    });

    test('a legacy snapshot still loads', () {
      final items = [_c('a', 'Yoga', 'mobility', 2026, 12, 1), _c('b', 'Spin', 'cardio', 2026, 12, 2)];
      final kv = MemoryKeyValueStore({CheckInStore.defaultKey: _legacy(items)});
      final store = CheckInStore(kv);
      expect(store.load(), items);
      expect(store.isLegacy, isTrue);
    });

    test('loading a legacy snapshot does not rewrite it', () {
      final kv = MemoryKeyValueStore({
        CheckInStore.defaultKey: 'a|Yoga|2026-12-01|mobility\n',
      });
      final before = kv.read(CheckInStore.defaultKey);
      CheckInStore(kv).load();
      expect(kv.read(CheckInStore.defaultKey), before);
    });

    test('a current snapshot is not legacy', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save([_c('a', 'Yoga', 'mobility', 2026, 12, 1)]);
      expect(store.isLegacy, isFalse);
    });

    test('an absent or blank snapshot is not legacy', () {
      expect(CheckInStore(MemoryKeyValueStore()).isLegacy, isFalse);
      expect(CheckInStore(MemoryKeyValueStore({CheckInStore.defaultKey: '  \n'})).isLegacy, isFalse);
    });

    test('migrate rewrites a legacy snapshot as the current envelope', () {
      final items = [_c('a', 'Yoga Flow', 'mobility', 2026, 12, 1), _c('b', 'HIIT', 'strength', 2026, 12, 9)];
      final kv = MemoryKeyValueStore({CheckInStore.defaultKey: _legacy(items)});
      final store = CheckInStore(kv);
      expect(store.migrate(), isTrue);
      final raw = jsonDecode(kv.read(CheckInStore.defaultKey)!) as Map<String, dynamic>;
      expect(raw['version'], 1);
      expect(store.isLegacy, isFalse);
      expect(store.load(), items);
    });

    test('migrate is a no-op on a current snapshot and returns false', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save([_c('a', 'Yoga', 'mobility', 2026, 12, 1)]);
      final before = store.hasSnapshot;
      expect(store.migrate(), isFalse);
      expect(store.hasSnapshot, before);
    });

    test('migrate returns false when there is no snapshot', () {
      final kv = MemoryKeyValueStore();
      expect(CheckInStore(kv).migrate(), isFalse);
      expect(kv.snapshot(), isEmpty);
    });

    test('migrate keeps the legacy text when it cannot be read', () {
      final kv = MemoryKeyValueStore({CheckInStore.defaultKey: 'broken|line\n'});
      final store = CheckInStore(kv);
      expect(() => store.migrate(), throwsA(isA<CheckInFormatException>()));
      expect(kv.read(CheckInStore.defaultKey), 'broken|line\n');
    });

    test('a corrupt current snapshot throws instead of loading silently', () {
      final kv = MemoryKeyValueStore({CheckInStore.defaultKey: '{"version": 1, "items": ['});
      expect(() => CheckInStore(kv).load(), throwsA(isA<CheckInFormatException>()));
    });

    test('a record with a pipe in the name survives a save after migration', () {
      final kv = MemoryKeyValueStore();
      final store = CheckInStore(kv);
      final items = [_c('a', 'Yoga | Flow', 'mobility', 2026, 12, 1)];
      store.save(items);
      expect(store.load(), items);
    });

    test('after migration, records added later are stored in the current format', () {
      final kv = MemoryKeyValueStore({CheckInStore.defaultKey: 'a|Yoga|2026-12-01|mobility\n'});
      final store = CheckInStore(kv);
      store.migrate();
      final loaded = store.load();
      store.save([...loaded, _c('b', 'Spin', 'cardio', 2026, 12, 2)]);
      expect(store.isLegacy, isFalse);
      expect(store.load().map((e) => e.id), ['a', 'b']);
    });
  });
}
