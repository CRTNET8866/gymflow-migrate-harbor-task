import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymflow/src/data/check_in_codec.dart';
import 'package:gymflow/src/models/check_in.dart';

CheckIn _c(String id, String name, String tag, int y, int m, int d) =>
    CheckIn(id: id, className: name, date: DateTime(y, m, d), tag: tag);

void main() {
  group('version 1 encode', () {
    test('writes a version 1 envelope', () {
      final text = CheckInCodec.encode([
        _c('a', 'Yoga', 'mobility', 2026, 12, 1),
      ]);
      final raw = jsonDecode(text) as Map<String, dynamic>;
      expect(raw['version'], 1);
      expect(raw['items'], isA<List>());
      final first = (raw['items'] as List).first as Map<String, dynamic>;
      expect(first['id'], 'a');
      expect(first['className'], 'Yoga');
      expect(first['date'], '2026-12-01');
      expect(first['tag'], 'mobility');
    });

    test('writes the calendar day and drops the time of day', () {
      final text = CheckInCodec.encode([
        CheckIn(id: 'a', className: 'Yoga', date: DateTime(2026, 12, 9, 23, 45), tag: 'mobility'),
      ]);
      final raw = jsonDecode(text) as Map<String, dynamic>;
      expect(((raw['items'] as List).first as Map)['date'], '2026-12-09');
    });

    test('keeps the order of the records', () {
      final text = CheckInCodec.encode([
        _c('b', 'Spin', 'cardio', 2026, 12, 2),
        _c('a', 'Yoga', 'mobility', 2026, 12, 1),
      ]);
      final raw = jsonDecode(text) as Map<String, dynamic>;
      final ids = [for (final e in raw['items'] as List) (e as Map)['id']];
      expect(ids, ['b', 'a']);
    });

    test('an empty list still writes a valid envelope', () {
      final raw = jsonDecode(CheckInCodec.encode(const [])) as Map<String, dynamic>;
      expect(raw['version'], 1);
      expect(raw['items'], isEmpty);
    });
  });

  group('version 1 decode', () {
    test('round-trips every field', () {
      final items = [
        _c('a', 'Yoga Flow', 'mobility', 2026, 12, 1),
        _c('b', 'HIIT', 'strength', 2027, 1, 4),
      ];
      final back = CheckInCodec.decode(CheckInCodec.encode(items));
      expect(back, items);
    });

    test('round-trips a class name with a pipe and a line break', () {
      final items = [_c('a', 'Yoga | Flow\nEvening', 'cardio', 2026, 12, 9)];
      final back = CheckInCodec.decode(CheckInCodec.encode(items));
      expect(back.single.className, 'Yoga | Flow\nEvening');
    });

    test('a blank source decodes to no records', () {
      expect(CheckInCodec.decode(''), isEmpty);
      expect(CheckInCodec.decode('   \n\t '), isEmpty);
    });

    test('rejects another version', () {
      expect(
        () => CheckInCodec.decode('{"version": 2, "items": []}'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects a missing or non-integer version', () {
      expect(
        () => CheckInCodec.decode('{"items": []}'),
        throwsA(isA<CheckInFormatException>()),
      );
      expect(
        () => CheckInCodec.decode('{"version": "1", "items": []}'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects items that are not a list', () {
      expect(
        () => CheckInCodec.decode('{"version": 1, "items": {}}'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects an item that is not an object', () {
      expect(
        () => CheckInCodec.decode('{"version": 1, "items": ["x"]}'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects a missing field and a non-string field', () {
      const good = '{"id": "a", "className": "Yoga", "date": "2026-12-01", "tag": "mobility"}';
      for (final bad in [
        '{"className": "Yoga", "date": "2026-12-01", "tag": "mobility"}',
        '{"id": "a", "date": "2026-12-01", "tag": "mobility"}',
        '{"id": "a", "className": "Yoga", "tag": "mobility"}',
        '{"id": "a", "className": "Yoga", "date": "2026-12-01"}',
        '{"id": 7, "className": "Yoga", "date": "2026-12-01", "tag": "mobility"}',
      ]) {
        expect(
          () => CheckInCodec.decode('{"version": 1, "items": [$bad]}'),
          throwsA(isA<CheckInFormatException>()),
          reason: bad,
        );
      }
      expect(CheckInCodec.decode('{"version": 1, "items": [$good]}').single.id, 'a');
    });

    test('rejects a malformed date', () {
      for (final date in ['2026-1-1', '09/12/2026', '20261201', '2026-12', '']) {
        expect(
          () => CheckInCodec.decode(
            '{"version": 1, "items": [{"id": "a", "className": "Yoga", "date": "$date", "tag": "m"}]}',
          ),
          throwsA(isA<CheckInFormatException>()),
          reason: date,
        );
      }
    });

    test('rejects an impossible date', () {
      for (final date in ['2026-02-30', '2026-13-01', '2026-04-31']) {
        expect(
          () => CheckInCodec.decode(
            '{"version": 1, "items": [{"id": "a", "className": "Yoga", "date": "$date", "tag": "m"}]}',
          ),
          throwsA(isA<CheckInFormatException>()),
          reason: date,
        );
      }
    });

    test('rejects an empty id, name or tag', () {
      for (final field in ['id', 'className', 'tag']) {
        final entry = {
          'id': 'a',
          'className': 'Yoga',
          'date': '2026-12-01',
          'tag': 'mobility',
        }..[field] = '';
        expect(
          () => CheckInCodec.decode('{"version": 1, "items": [${jsonEncode(entry)}]}'),
          throwsA(isA<CheckInFormatException>()),
          reason: field,
        );
      }
    });

    test('rejects a duplicate id', () {
      final one = {'id': 'a', 'className': 'Yoga', 'date': '2026-12-01', 'tag': 'mobility'};
      expect(
        () => CheckInCodec.decode('{"version": 1, "items": [${jsonEncode(one)}, ${jsonEncode(one)}]}'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects text that is not JSON', () {
      expect(
        () => CheckInCodec.decode('{"version": 1, "items": ['),
        throwsA(isA<CheckInFormatException>()),
      );
    });
  });

  group('legacy version 0 decode', () {
    test('reads one record per line', () {
      final back = CheckInCodec.decode(
        'a|Yoga|2026-12-01|mobility\nb|Spin|2026-12-02|cardio\n',
      );
      expect(back.map((e) => e.id), ['a', 'b']);
      expect(back.first.className, 'Yoga');
      expect(back.first.date, DateTime(2026, 12, 1));
      expect(back.first.tag, 'mobility');
    });

    test('handles CRLF and blank lines', () {
      final back = CheckInCodec.decode(
        'a|Yoga|2026-12-01|mobility\r\n\r\nb|Spin|2026-12-02|cardio\r\n',
      );
      expect(back.map((e) => e.id), ['a', 'b']);
      expect(back.last.date, DateTime(2026, 12, 2));
    });

    test('rejects a line with the wrong number of fields', () {
      for (final line in [
        'a|Yoga|2026-12-01',
        'a|Yoga|2026-12-01|mobility|extra',
        'a|Yoga|2026-12-01|mob|ility',
      ]) {
        expect(
          () => CheckInCodec.decode(line),
          throwsA(isA<CheckInFormatException>()),
          reason: line,
        );
      }
    });

    test('rejects an unreadable date', () {
      expect(
        () => CheckInCodec.decode('a|Yoga|2026-13-40|mobility'),
        throwsA(isA<CheckInFormatException>()),
      );
      expect(
        () => CheckInCodec.decode('a|Yoga|not-a-date|mobility'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects an empty field', () {
      expect(
        () => CheckInCodec.decode('|Yoga|2026-12-01|mobility'),
        throwsA(isA<CheckInFormatException>()),
      );
      expect(
        () => CheckInCodec.decode('a||2026-12-01|mobility'),
        throwsA(isA<CheckInFormatException>()),
      );
      expect(
        () => CheckInCodec.decode('a|Yoga|2026-12-01|'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('rejects a duplicate id', () {
      expect(
        () => CheckInCodec.decode('a|Yoga|2026-12-01|mobility\na|Spin|2026-12-02|cardio\n'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('is selected by the leading brace, not by trying JSON first', () {
      // Legacy text that happens to contain braces still reads as legacy.
      final back = CheckInCodec.decode('a|Yoga {am}|2026-12-01|mobility');
      expect(back.single.className, 'Yoga {am}');
    });

    test('text that starts with a brace is the envelope, never legacy', () {
      // Splitting this on "|" would give four fields, but the leading brace
      // makes it a (broken) version 1 envelope.
      expect(
        () => CheckInCodec.decode('{a|Yoga|2026-12-01|mobility'),
        throwsA(isA<CheckInFormatException>()),
      );
    });

    test('surrounding spaces in a legacy line are trimmed', () {
      final back = CheckInCodec.decode('  a | Yoga | 2026-12-01 | mobility  ');
      expect(back.single.id, 'a');
      expect(back.single.className, 'Yoga');
      expect(back.single.date, DateTime(2026, 12, 1));
      expect(back.single.tag, 'mobility');
    });
  });
}
