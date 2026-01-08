---
name: git-discipline
description: Enforce git workflow standards and commit hygiene. Use when committing code, creating branches, writing commit messages, or when user mentions "commit", "branch", "PR", or "merge".
---

# Git Discipline Standards

Standards for git workflow and commit hygiene.

## Branch Naming

```
<type>/<short-description>

Types:
- feature/  - New functionality
- fix/      - Bug fixes
- refactor/ - Code restructuring
- docs/     - Documentation only
- test/     - Test additions/fixes
- chore/    - Maintenance tasks
```

## Commit Messages

```
<type>: <imperative summary> (50 chars max)

<body - explain what and why, not how> (72 char wrap)

<footer - references, breaking changes>
```

Example:
```
fix: prevent race condition in job queue

The worker pool was not properly synchronized when scaling down,
causing jobs to be assigned to terminated workers.

Fixes #234
```

## Commit Hygiene

- **Atomic commits** - One logical change per commit
- **Buildable** - Every commit should pass CI
- **No WIP commits** - Squash before merging
- **No secrets** - Ever, even if removed later

## Pull Request Standards

- One PR per feature/fix
- Keep PRs under 400 lines when possible
- Include context for reviewers
- Respond to all comments before merging

## Protected Operations

**Never without explicit approval:**
- Commit directly to main branch (always use feature branches and PRs)
- Force push to shared branches
- Rebase published commits
- Delete remote branches others use
- Amend commits after push

## Merge Strategy

- **Squash merge** for feature branches (clean history)
- **Merge commit** for release branches (preserve context)
- **Rebase** only for local cleanup before PR
