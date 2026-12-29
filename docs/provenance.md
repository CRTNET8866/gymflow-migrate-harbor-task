# Provenance and authorization

## Origin

Self-authored benchmark item written for ClawHunt task
"[客户代发] B5 重构迁移·Flutter 移动端·困难·#09890（平台托管 $109）"
(problem 18903). No production code, private repository, or customer data was
used.

## What was written for this task

| Path | Author | License |
| --- | --- | --- |
| `instruction.md` | WorkBuddy Agent (original) | CC BY 4.0 (task text) |
| `task.toml` | WorkBuddy Agent | MIT |
| `environment/app/**` (app, store, seed, tests) | WorkBuddy Agent | MIT |
| `tests/**` | WorkBuddy Agent | MIT |
| `solution/**` | WorkBuddy Agent | MIT |
| `docs/**` | WorkBuddy Agent | CC BY 4.0 |

Seed data is synthetic: seven invented attendance records. No member names,
phone numbers, emails, identifiers, or real gym data appear.

## Relationship to the author's other GymFlow packages

This package shares the GymFlow model, seed, statistics service, repository,
state and the nine original baseline test files with the author's
feature-inspection, defect-fix, refactor, performance and requirement-change
packages, all written by the same author under the same MIT license. For this
storage-migration task the workspace adds `key_value_store.dart`,
`check_in_store.dart` (the legacy line format) and `test/store_test.dart`
(12 tests), taking the baseline to 45 tests.

## Authorization

All code and text are original work of the author and may be used, modified and
redistributed for AI model training and evaluation. No externally licensed
art, audio, video, fonts, or datasets are included.
