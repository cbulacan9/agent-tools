---
name: test-first-workflow
description: Enforce test-driven development practices. Use when writing new features, fixing bugs, or when user mentions "TDD", "test first", "red green refactor", or "write tests".
---

# Test-First Workflow

Guidelines for test-driven development practices.

## The TDD Cycle

1. **Red** - Write a failing test that defines the expected behavior
2. **Green** - Write the minimum code to make the test pass
3. **Refactor** - Clean up while keeping tests green

## When to Write Tests First

- New features with clear acceptance criteria
- Bug fixes (write test that reproduces the bug first)
- API contracts and interfaces
- Complex business logic

## When Tests Can Follow

- Exploratory prototyping (but add tests before merging)
- UI/UX iterations (test critical paths)
- Performance optimizations (benchmark before/after)

## Test Quality Standards

- **One assertion per test** (or tightly related assertions)
- **Descriptive names** that explain the scenario
- **Isolated** - no shared mutable state between tests
- **Fast** - unit tests under 100ms, integration under 1s
- **Deterministic** - same result every run

## Coverage Guidelines

- Critical paths: 100% coverage
- Business logic: 80%+ coverage
- Utilities and helpers: Test edge cases
- UI components: Test user interactions, not implementation

## Anti-patterns

- Testing private methods directly
- Mocking everything (test behavior, not implementation)
- Ignoring flaky tests (fix or delete them)
- Writing tests after "it works" (bias toward passing)
