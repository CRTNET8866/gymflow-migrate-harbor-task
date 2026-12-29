import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow/src/data/check_in_store.dart';
import 'package:gymflow/src/data/key_value_store.dart';
import 'package:gymflow/src/models/check_in.dart';

List<CheckIn> _records() => [
      CheckIn(id: 'a', className: 'Yoga', date: DateTime(2026, 12, 1), tag: 'mobility'),
      CheckIn(id: 'b', className: 'Spin', date: DateTime(2026, 12, 9), tag: 'cardio'),
      CheckIn(id: 'c', className: 'HIIT', date: DateTime(2026, 12, 16), tag: 'strength'),
    ];

void main() {
  group('CheckInStore snapshot', () {
    test('an empty store loads no records', () {
      final store = CheckInStore(MemoryKeyValueStore());
      expect(store.hasSnapshot, isFalse);
      expect(store.load(), isEmpty);
    });

    test('hasSnapshot turns true after the first save', () {
      final kv = MemoryKeyValueStore();
      final store = CheckInStore(kv);
      store.save(_records());
      expect(store.hasSnapshot, isTrue);
      expect(kv.snapshot().containsKey(CheckInStore.defaultKey), isTrue);
    });

    test('records round-trip in their stored order', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save(_records());
      expect(store.load().map((e) => e.id), ['a', 'b', 'c']);
    });

    test('a round-trip keeps ids, names, days and tags', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save(_records());
      final loaded = store.load();
      expect(loaded.first.id, 'a');
      expect(loaded.first.className, 'Yoga');
      expect(loaded.first.date, DateTime(2026, 12, 1));
      expect(loaded.first.tag, 'mobility');
      expect(loaded.last.className, 'HIIT');
      expect(loaded.last.tag, 'strength');
    });

    test('two stores over one key-value store see each other', () {
      final kv = MemoryKeyValueStore();
      CheckInStore(kv).save(_records());
      expect(CheckInStore(kv).load().length, 3);
    });

    test('a snapshot under another key is ignored', () {
      final kv = MemoryKeyValueStore();
      CheckInStore(kv).save(_records());
      expect(CheckInStore(kv, key: 'other.key').load(), isEmpty);
    });

    test('clear removes the snapshot', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save(_records());
      store.clear();
      expect(store.hasSnapshot, isFalse);
      expect(store.load(), isEmpty);
    });

    test('a blank snapshot loads no records', () {
      final kv = MemoryKeyValueStore({CheckInStore.defaultKey: '   \n  '});
      final store = CheckInStore(kv);
      expect(store.hasSnapshot, isTrue);
      expect(store.load(), isEmpty);
    });

    test('blank lines inside a snapshot are ignored', () {
      final kv = MemoryKeyValueStore({
        CheckInStore.defaultKey: 'a|Yoga|2026-12-01|mobility\n\n\nb|Spin|2026-12-02|cardio\n',
      });
      final loaded = CheckInStore(kv).load();
      expect(loaded.map((e) => e.id), ['a', 'b']);
    });

    test('saving an empty list loads back as empty', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save(_records());
      store.save(const []);
      expect(store.load(), isEmpty);
    });

    test('a saved day loses the time of day', () {
      final store = CheckInStore(MemoryKeyValueStore());
      store.save([
        CheckIn(id: 'x', className: 'Yoga', date: DateTime(2026, 12, 9, 19, 30), tag: 'mobility'),
      ]);
      expect(store.load().single.date, DateTime(2026, 12, 9));
    });

    test('records added after a load are saved on the next save', () {
      final kv = MemoryKeyValueStore();
      final store = CheckInStore(kv);
      store.save(_records());
      final loaded = store.load();
      store.save([...loaded, CheckIn(id: 'd', className: 'Boxing', date: DateTime(2027, 1, 4), tag: 'strength')]);
      expect(CheckInStore(kv).load().map((e) => e.id), ['a', 'b', 'c', 'd']);
    });
  });
}
