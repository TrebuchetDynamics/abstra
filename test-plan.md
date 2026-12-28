# Test plan

## Automated checks

Run from the repository root with Flutter and the project dependencies available:

```sh
flutter test --concurrency=2
```

Expected result: all Flutter tests pass. The suite includes provider and widget tests, in-memory SQLite tests, content-pack parsing and installation tests, learning-engine tests, and scheduler tests. Test files are under `test/`.

The documentation pass executed `flutter test --concurrency=2` against the current dirty worktree. It completed with `All tests passed!` (135 tests). This is evidence for that snapshot only. It is not evidence that the uncommitted feature work is approved, released, or accepted against an owner-defined objective.

## Risk-based scenarios

| Area | Scenario | Observable expected result | Existing evidence |
| --- | --- | --- | --- |
| Quiz | Submit overlapping answers | Only one answer changes quiz state and is persisted | `test/features/quiz/providers/quiz_provider_test.dart` |
| SQLite | Initialize and upgrade the database | Required tables and columns exist; prior user data remains available | `test/core/database_service_test.dart`; migration coverage needs review against all supported old versions |
| Content packs | Load and install bundled packs | Parsed content is queryable and a repeated install does not corrupt stored content | `test/core/bundled_content_pack_loader_test.dart`, `test/core/bundled_curriculum_bootstrapper_test.dart`, `test/core/content_pack_installation_test.dart` |
| Learning state | Submit a review | Review history and updated mastery are both stored | `test/core/learning_engine_test.dart` |
| Schedule | Apply review outcomes | Mastery and next-review time follow scheduler rules | `test/core/mastery_scheduler_test.dart` |
| Search and graph | Search local learning content and navigate graph | Matching concepts/exercises appear; graph filtering remains usable | `test/features/search/`, `test/features/graph/` |
| Storefront | Catalog request fails or succeeds | Provider exposes the corresponding catalog state without embedding credentials | `test/features/storefront/storefront_provider_test.dart` |
| Offline use | Use core learning with network unavailable | Previously installed local content remains available | No device-level offline test was identified |

## Gaps and limits

- The current tests do not replace a physical Android install and offline smoke test.
- Migration tests should explicitly exercise every supported prior schema version and preservation of existing quiz attempts.
- No end-to-end test demonstrates the complete quiz-pack download flow against a real service. Network behavior is not established by injected-client unit tests.
- The test run used the current worktree, which contains substantial uncommitted work. It does not qualify that work as approved product scope.