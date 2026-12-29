# Test review (independent engineer checklist) — storage-migration task

Reviewer: WorkBuddy Agent (task author), checked against the customer brief's
acceptance criteria. Date: 2026-12-29.

| # | Question | Verdict | Evidence / fix |
| --- | --- | --- | --- |
| 1 | Is the required API named so the cases compile? | PASS | `instruction.md` gives the exact `CheckInFormatException`, `CheckInCodec.formatVersion/encode/decode` signatures and the two new `CheckInStore` members (`isLegacy`, `migrate`). |
| 2 | Are the format rules unambiguous and graded? | PASS | Envelope shape, zero-padded `yyyy-MM-dd`, time dropped, order, empty list, brace-based format selection, version strictness, field typing, impossible dates, empty fields, duplicate ids — each has at least one case. |
| 3 | Does the baseline fail until the migration is done? | PASS | Untouched workspace: `analyze_rc=1`, 2 failing cases (`CheckInCodec` missing), `reward=0.0`. |
| 4 | Does the reference pass everything? | PASS | `reward=1.0`, `analyze_rc=0`, `test_rc=0`, `+83: All tests passed!`. |
| 5 | Do incomplete or gaming changes fail? | PASS | 12 mutants, all caught (`docs/run_logs/mutation_results.json`). |
| 6 | Is the "legacy is selected by the brace" rule actually detectable? | PASS | Found during review: the first case (`a|Yoga {am}|...`) passed a try-JSON-first implementation. Added `{a|Yoga|2026-12-01|mobility` which has four legacy fields but a leading brace, so a try-JSON-first implementation decodes it as legacy and fails. |
| 7 | Is the "no rewrite on load" rule actually detectable? | PASS | A mutant that rewrites inside `load` fails `load does not rewrite a legacy snapshot` and `isLegacy`; `migrate is a no-op` also catches it. |
| 8 | Is trimming checked? | PASS | Added a case with spaces around all four legacy fields after the trim mutant was the only survivor. |
| 9 | Are corrupt snapshots distinguished from empty ones? | PASS | Cases assert `throwsA(isA<CheckInFormatException>())` for truncated JSON and for a wrong-field-count legacy line, and assert the text is unchanged after a failed `migrate`. |
| 10 | Any hidden dependency, network call or GPU need at test time? | PASS | Flutter SDK + `dart:convert` only; `MemoryKeyValueStore`; no sockets. |
| 11 | Is the 45-test baseline untouched and guarded? | PASS | `tests/test.sh` SHA-256-checks all ten shipped test files including the new `test/store_test.dart`. |
| 12 | Is the reference clean under the repo lints? | PASS | `prefer_const_constructors`, `prefer_final_locals`, `avoid_print` satisfied. |

## Notes

- `CheckInStore` keeps its old public surface and the legacy reader in the
  baseline; the task is to introduce the codec, wire the store to it and add
  `isLegacy`/`migrate`. `CheckInRepository`, `AttendanceStats`, `AppState`,
  `HomeScreen` and the seed are explicitly out of scope and untested for change.
- Boundary cases the cases pin down: CRLF, blank lines, a trailing newline, a
  name containing `{`, a name containing `|` and a line break round-tripping
  through the envelope, an empty list still writing a valid envelope.
