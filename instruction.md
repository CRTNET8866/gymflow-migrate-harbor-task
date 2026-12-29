# GymFlow — migrate the attendance storage to a versioned JSON format

You are the engineer on **GymFlow**, a Flutter gym-class attendance app in
`/app`. The app is feature complete (check-in form, undo, tag-filtered History,
weekly streak) and its 45 tests pass with a clean
`flutter analyze --fatal-infos`.

## The task

Today the app persists check-ins through `CheckInStore`
(`lib/src/data/check_in_store.dart`) as one legacy text line per record:

```
id|className|yyyy-MM-dd|tag
```

That legacy format has two problems the team keeps hitting:

- a class name or tag containing `|` or a line break produces a line that
  cannot be read back;
- a bad line is silently skipped on load, so records disappear without a word.

You are asked to **migrate the storage format to a versioned JSON envelope**
while keeping every existing snapshot readable.

### 1. New `CheckInCodec` (`lib/src/data/check_in_codec.dart`)

```dart
class CheckInFormatException implements Exception {
  CheckInFormatException(this.message);
  final String message;
  @override
  String toString();
}

class CheckInCodec {
  static const int formatVersion = 1;

  /// Version 1 envelope, records in the given order.
  static String encode(List<CheckIn> items);

  /// Reads the version 1 envelope *or* the legacy line text.
  static List<CheckIn> decode(String source);
}
```

**`encode`** returns

```json
{"version":1,"items":[{"id":"a","className":"Yoga","date":"2026-12-01","tag":"mobility"}]}
```

- `date` is the calendar day `yyyy-MM-dd` (zero-padded); the time of day is
  dropped;
- order is preserved; an empty list still yields a valid envelope.

**`decode`** rules — graded exactly:

- blank/whitespace-only source decodes to an empty list;
- text whose first non-blank character is `{` is read as the version 1
  envelope; anything else is read as legacy text. The choice is made by that
  brace, **not** by trying JSON first — legacy text containing `{` still reads
  as legacy;
- version must be the integer `1`; missing, non-integer or any other version
  throws `CheckInFormatException`;
- `items` must be a list of objects; each requires string `id`, `className`,
  `date`, `tag`; a missing or non-string field throws;
- `date` must be exactly four-digit-year, two-digit-month, two-digit-day and
  must be a real date: `2026-02-30`, `2026-13-01`, `2026-04-31`, `2026-1-1`,
  `09/12/2026` all throw;
- `id`, `className` and `tag` may not be empty (after trimming for legacy
  lines); a duplicate `id` throws;
- legacy lines: a line with more or fewer than 4 `|`-separated fields throws
  (it is no longer skipped); blank lines and a trailing `\r` are ignored; the
  fields are trimmed; the date uses the same rules as above; duplicate ids
  throw.

### 2. `CheckInStore` (`lib/src/data/check_in_store.dart`) uses the codec

Keep the existing public surface (`CheckInStore(store, {key})`,
`defaultKey`, `hasSnapshot`, `load()`, `save(items)`, `clear()`), and add:

```dart
/// True when the stored text is not the current envelope (legacy or corrupt).
bool get isLegacy;

/// Rewrites a legacy snapshot as the current envelope.
/// True when a legacy snapshot was rewritten; false when there was nothing to
/// migrate or it was already current. Throws CheckInFormatException on corrupt
/// legacy text and leaves that text untouched.
bool migrate();
```

Behaviour — graded:

- `save` always writes the version 1 envelope; a name with `|` or a line break
  now round-trips;
- `load` accepts both formats; an absent snapshot means no records; blank text
  means no records; corrupt text throws `CheckInFormatException` instead of
  returning a partial list;
- `isLegacy` is true only when there is non-blank text that does not start
  with `{`;
- `load` must **not** rewrite a legacy snapshot (reading is not migrating);
- `migrate` rewrites legacy text as the envelope, is a no-op returning `false`
  on a current snapshot or an absent/blank one, and leaves corrupt legacy text
  in place when it throws.

Do not change `CheckIn`, `CheckInRepository`, `AttendanceStats`, `AppState`,
`HomeScreen` or the seed data.

## Environment

- Flutter 3.27.3 / Dart 3.6.1 in the image; working copy `/app`; dependencies
  cached. Commands:

```
cd /app
flutter pub get --offline
flutter analyze --fatal-infos
flutter test
```

No network, no GPU at test time.

## Graded tests

The verifier runs a SHA-256 guard over the **ten** shipped test files (any
change fails), then `flutter analyze --fatal-infos`, then the 45 baseline tests
plus its own cases:

- `CheckInCodec.encode` — envelope shape, zero-padded day, time dropped, order,
  empty list;
- `CheckInCodec.decode` v1 — round-trip, a name with `|` and a line break,
  blank source, wrong/missing/non-integer version, non-list `items`,
  non-object item, missing/non-string field, five malformed dates, three
  impossible dates, empty id/name/tag, duplicate id, truncated JSON;
- `CheckInCodec.decode` legacy — line format, CRLF and blank lines, wrong
  field count in both directions, unreadable date, empty fields, duplicate id,
  a name containing `{` still read as legacy;
- `CheckInStore` — saves the envelope, loads legacy, does not rewrite on
  `load`, `isLegacy` for current/absent/blank, `migrate` true/false/no snapshot,
  corrupt legacy left untouched, corrupt current snapshot throws, a `|` name
  survives, records added after migration are stored current.
