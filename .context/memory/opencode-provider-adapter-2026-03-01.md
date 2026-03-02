---
date: 2026-03-01
domains: [feature, provider-integration]
topics: [opencode, provider-adapter, tier1, multi-provider]
related: [loki-mode-architecture-2026-03-01.md]
priority: high
status: active
---

# Session: 2026-03-01 - OpenCode Provider Adapter

## Context
- Previous work: Provider architecture established with Claude, Codex, Gemini, Cline, Aider
- Goal: Add OpenCode as a Tier 1 (full features) provider with tier-mapped model selection

## Decisions Made
- **Tier 1 classification**: OpenCode has subagents, parallel execution, MCP, and JSON output support - matching Claude's capabilities
- **Tier-mapped models**: Uses `provider/model` format (e.g., `anthropic/claude-sonnet-4-5`) with env var overrides
- **Permission via env var**: `OPENCODE_PERMISSION='{"*":"allow"}'` for autonomy (no project file pollution)
- **JSON output parsing**: Uses `opencode run --format json` with Python stream processor for agent tracking

## Implementation Notes

### Files Created
- `providers/opencode.sh` - Provider config with all required variables and interface functions

### Files Modified
- `providers/loader.sh` - Added "opencode" to SUPPORTED_PROVIDERS array and auto_detect_provider fallback chain
- `autonomy/run.sh` - Added `invoke_opencode()`, `invoke_opencode_capture()`, and `opencode)` dispatch case with JSON parsing
- `tests/test-provider-loader.sh` - Updated expected provider count from 5 to 6
- `tests/test-cli-provider-flag.sh` - Updated expected provider count from 5 to 6

### Key Variables (providers/opencode.sh)
```
PROVIDER_NAME="opencode"
PROVIDER_AUTONOMOUS_FLAG="run"
PROVIDER_PROMPT_POSITIONAL=true
PROVIDER_HAS_SUBAGENTS=true
PROVIDER_HAS_PARALLEL=true
PROVIDER_HAS_TASK_TOOL=true
PROVIDER_HAS_MCP=true
PROVIDER_DEGRADED=false
```

### Environment Variables
- `LOKI_OPENCODE_MODEL_PLANNING` - Planning tier model (default: anthropic/claude-opus-4-6)
- `LOKI_OPENCODE_MODEL_DEV` - Development tier model (default: anthropic/claude-sonnet-4-5)
- `LOKI_OPENCODE_MODEL_FAST` - Fast tier model (default: anthropic/claude-haiku-4-5)
- `LOKI_OPENCODE_FLAGS` - Additional flags to pass to opencode

### Capability Matrix (after integration)
| Provider | Subagents | Parallel | Task Tool | MCP | Degraded |
|----------|-----------|----------|-----------|-----|----------|
| claude   | true      | true     | true      | true| false    |
| opencode | true      | true     | true      | true| false    |
| cline    | true      | false    | false     | true| false    |
| codex    | false     | false    | false     | true| true     |
| gemini   | false     | false    | false     | false| true    |
| aider    | false     | false    | false     | false| true    |

## Open Items / Follow-ups
- [ ] Verify JSON event format matches Python parser expectations (needs live opencode test)
- [ ] Consider `opencode serve` mode for MCP warm-start optimization
- [ ] Test session continuity with `--continue` / `--session` flags

## Tests
All tests pass:
- `bash tests/test-provider-loader.sh` - 17/17 passed
- `bash tests/test-cli-provider-flag.sh` - 49/49 passed
