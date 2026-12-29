# Changelog

## 2026-12-29 — v1.0 storage-migration task package

- Task package for ClawHunt problem 18903 (Flutter 移动端 · 重构迁移 · 困难).
- Starting workspace: the feature-complete "GymFlow" app plus a persisted
  snapshot layer — `lib/src/data/key_value_store.dart` (`KeyValueStore`,
  `MemoryKeyValueStore`) and `lib/src/data/check_in_store.dart` (`CheckInStore`
  with the legacy `id|className|yyyy-MM-dd|tag` line format, which silently
  skips unreadable lines). 45 passing tests, `flutter analyze --fatal-infos`
  clean.
- The migration asked for: a new `CheckInCodec` (version 1 JSON envelope
  `{"version":1,"items":[...]}`, `yyyy-MM-dd` dates, strict validation with
  `CheckInFormatException`, legacy text still readable and selected by the
  leading `{`), and `CheckInStore` rewired to it with `isLegacy` and
  `migrate()` (no rewrite on `load`, corrupt text left untouched).
- Reference: `solution/reference.patch` (10580 B) adds `check_in_codec.dart`
  and rewrites `check_in_store.dart`.
- Verifier: SHA-256 guard over **ten** shipped test files, `flutter analyze
  --fatal-infos`, 45 baseline tests, plus 2 case files (38 new tests; 83 total
  on the reference). Reward written once.
- Mutation matrix: `tests/run_mutations.py` — version check dropped, legacy
  lines skipped instead of rejected, JSON tried before the brace test, load
  rewrites legacy, migrate always true, duplicate id allowed, impossible date
  accepted, time of day kept in the encoding, order reversed, corrupt legacy
  overwritten on migrate — all caught.
- Docs: provenance, licenses, run logs, mutation results, screenshots.
