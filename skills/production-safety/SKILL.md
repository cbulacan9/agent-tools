---
name: production-safety
description: Enforce production safety guidelines when modifying code. Use when making changes to production systems, database operations, API changes, or when user mentions "production", "deploy", "migration", or "sensitive data".
---

# Production Safety Guidelines

Safety guidelines for production code modifications.

## Before Making Changes

1. **Understand the blast radius.** Identify all callers, consumers, and dependent systems.
2. **Check for active deployments.** Do not modify code that is mid-rollout.
3. **Verify rollback path.** Every change must be reversible.

## Prohibited Actions

- Deleting data without explicit user confirmation
- Modifying database schemas without migration scripts
- Changing API contracts without versioning
- Disabling authentication or authorization checks
- Committing secrets, credentials, or API keys
- Force-pushing to main/master branches

## Required Safeguards

- **Feature flags** for risky changes
- **Graceful degradation** for external dependencies
- **Audit logging** for sensitive operations
- **Input validation** at trust boundaries
- **Rate limiting** for public endpoints

## Error Handling

- Never swallow exceptions silently
- Log errors with context (request ID, user ID, operation)
- Return actionable error messages to callers
- Distinguish between retriable and fatal errors

## Data Operations

- Use transactions for multi-step mutations
- Implement idempotency for critical operations
- Validate data integrity before and after migrations
- Back up before destructive operations
