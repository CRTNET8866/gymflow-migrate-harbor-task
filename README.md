# GymFlow — Harbor task package (Flutter storage migration)

A complete, offline, deterministically verifiable benchmark task for the
ClawHunt brief **"B5 重构迁移·Flutter 移动端·困难·#09890"** (problem 18903).

## What is in the box

| Customer requirement | Where it lives |
| --- | --- |
| 一道完整的「Flutter 移动端·重构迁移」题 | `instruction.md`, `task.toml` |
| 任务说明 | `instruction.md` (migration spec + exact required API) |
| 初始 workspace | `environment/app/` — feature-complete GymFlow + legacy `CheckInStore`, 45 passing tests, `flutter analyze --fatal-infos` clean |
| 参考解 | `solution/reference.patch` + `solution/solve.sh` |
| verifier | `tests/test.sh` + `tests/cases/*.dart` (38 new tests; 83 total with the 45 baseline) |
| 独立复核 | `tests/test_review.md` |
| 来源与授权 | `docs/provenance.md`, `docs/licenses.md` |
| 实跑日志 / 变异 / 截图 | `docs/run_logs/`, `tests/run_mutations.py`, `docs/screenshots/` |

## The task

The app persists check-ins as legacy text, one record per line:

```
id|className|yyyy-MM-dd|tag
```

That format breaks on a `|` or newline in a name and silently skips unreadable
lines. Migrate it:

1. **new `CheckInCodec`** (`lib/src/data/check_in_codec.dart`):
   `formatVersion = 1`, `encode` → `{"version":1,"items":[{"id","className",
   "date":"yyyy-MM-dd","tag"}]}` (order kept, time dropped), `decode` reads that
   envelope **or** the legacy text (format chosen by a leading `{`), and throws
   `CheckInFormatException` for a wrong/missing/non-integer version, non-list
   `items`, missing/non-string field, malformed or impossible date, empty
   id/name/tag, duplicate id, a legacy line with ≠4 fields, or truncated JSON.
2. **`CheckInStore` rewired to the codec** — same public surface plus
   `isLegacy` and `migrate()`; `save` always writes the envelope, `load` never
   rewrites, `migrate` returns true only when it rewrote a legacy snapshot and
   leaves corrupt text untouched.

## Verified locally (Windows, Flutter 3.27.3, Dart 3.6.1)

- Baseline: `analyze_rc=1`, 2 failing cases, `reward=0.0`.
- Reference: `analyze_rc=0`, `test_rc=0`, `+83: All tests passed!`, `reward=1.0`.
- Mutation matrix (12 mutants, `docs/run_logs/mutation_results.json`): version
  check dropped, legacy lines skipped, JSON tried first, `load` rewrites,
  `migrate` always true, duplicate ids allowed, impossible date accepted, time
  kept, order reversed, corrupt legacy overwritten, fields not trimmed,
  untouched baseline — all fail.

## Verifier

```
bash tests/test.sh    # GYMFLOW_ROOT=/app GYMFLOW_CASES_DIR=/tests/cases GYMFLOW_OUT_DIR=/logs/verifier
```

1. SHA-256 of the ten shipped test files (any change → `baseline_ok=0`).
2. `flutter analyze --fatal-infos`.
3. `flutter test --reporter expanded` over the 45 baseline + 38 new cases.
4. One `reward.txt` / `reward.json` write; `ENV_ERROR` and no score if the
   workspace is missing.

## Applying the reference solution

```
bash solution/solve.sh
# or, from a clone of this repository (run from the repository root):
git apply --directory=environment/app solution/reference.patch
cp tests/cases/*.dart environment/app/test/_verify/
cd environment/app && flutter test
```

## Environment

`environment/Dockerfile` uses `ghcr.io/cirruslabs/flutter:3.27.3` (pinned),
git + python3, `COPY app/ /app`, `flutter pub get` + warm-up at build time; no
network, no GPU at test time; Flutter SDK dependencies only.

## Provenance

All code, fixtures and tests written for this task (WorkBuddy Agent), MIT;
`instruction.md`/`docs` CC BY 4.0. Seed data is synthetic. No customer data,
credentials, PII or paid third-party media. See `docs/provenance.md`.
