---
name: document-changes
description: Ensure proper documentation for code changes. Use when making API changes, config changes, architecture decisions, or when user mentions "document", "README", "API docs", or "changelog".
---

# Document Changes Guidelines

Guidelines for maintaining documentation alongside code changes.

## What to Document

### Always Document
- API changes (endpoints, parameters, responses)
- Configuration changes (new env vars, feature flags)
- Breaking changes (migration steps required)
- Architecture decisions (ADRs for significant choices)

### Document When Non-Obvious
- Complex algorithms or business logic
- Workarounds for external system limitations
- Performance-critical code paths
- Security-sensitive operations

### Skip Documentation For
- Self-explanatory code
- Internal implementation details
- Temporary debugging code

## Documentation Location

| Change Type | Location |
|-------------|----------|
| API changes | OpenAPI spec, API docs |
| Config changes | README, .env.example |
| Architecture | ARCHITECTURE.md, ADRs |
| Runbooks | ops/ or docs/runbooks/ |
| Code comments | Inline, for non-obvious logic |

## PR Documentation

Every PR should include:
- **Summary** - What changed and why
- **Testing** - How to verify the change works
- **Rollback** - How to revert if needed (for risky changes)

## Keep Docs Updated

- Update docs in the same PR as code changes
- Delete outdated documentation
- Link related docs (code comments -> detailed docs)
- Version documentation for versioned APIs
