# Development Workflow

**Status:** `APPROVED` operating sequence

## Purpose and Scope

Defines how engineers and AI coding agents plan, approve, implement, test, review, and document changes in SprintX.

## Mandatory Task Workflow

1. Restate the requested outcome clearly.
2. Inspect relevant existing code and docs.
3. Identify dependencies, affected screens, API, DB, permission, and infra impact.
4. Propose the smallest reviewable plan (and list open assumptions/questions).
5. Obtain explicit approval before architecture-changing, destructive, costly, or out-of-scope changes.
6. Implement only the approved milestone/task.
7. Run formatters, linters, type checks, and relevant tests.
8. Inspect the diff for unintended changes or leaked secrets.
9. Update documentation to match verified code (`IMPLEMENTED` vs `PLANNED`).
10. Report changed files, commands run, exact test results, limitations, and next steps.

## Branching & Pull Requests

- Keep `main` protected and deployable.
- Branch format: `feat/<scope>-<short-desc>`, `fix/<scope>-<short-desc>`, `docs/<short-desc>`, `chore/<short-desc>`.
- Prefer concise, focused PRs with passing CI checks.
- Do **not** commit, push, deploy, or provision cloud resources without explicit authorization.

## Screen-First Frontend Rule

Before building any UI screen in Phase 2+, add/update its entry in [SCREEN_INVENTORY.md](../product/SCREEN_INVENTORY.md) from an approved design or requirement.

## Open Questions

- Branch protection rules, required reviewer count, and commit message style (e.g., Conventional Commits).

## Related Documents

- [Phased Roadmap](../implementation/PHASED_ROADMAP.md)
- [Testing Strategy](../implementation/TESTING_STRATEGY.md)
- [Release Checklist](../implementation/RELEASE_CHECKLIST.md)
