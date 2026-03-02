---
date: 2026-03-01
domains: [architecture, infra]
topics: [provider-integration, multi-provider, claude, codex, gemini]
related: []
priority: high
status: active
---

# Session: 2026-03-01 - Loki Mode Architecture

## Context
- Goal: Analyze codebase and create AGENTS.md with architecture documentation
- Found provider integration points between Claude, Codex, and Gemini CLI

## Provider Integration Architecture

### Entry Point
`providers/loader.sh` - Central loader that sources provider-specific configs

### Integration Flow
1. `autonomy/loki` CLI parses args, sets `LOKI_PROVIDER` env var
2. `autonomy/run.sh` sources `providers/loader.sh`
3. `load_provider()` validates and sources the provider config
4. Provider config exports: `PROVIDER_CLI`, `PROVIDER_AUTONOMOUS_FLAG`, capability flags
5. `run_autonomous()` invokes: `${PROVIDER_CLI} ${PROVIDER_AUTONOMOUS_FLAG} "$prompt"`

### Provider Config Files
| File | Provider | Autonomous Flag |
|------|----------|-----------------|
| `providers/claude.sh` | Claude Code | `--dangerously-skip-permissions` |
| `providers/codex.sh` | Codex CLI | `exec --full-auto` |
| `providers/gemini.sh` | Gemini CLI | `--approval-mode=yolo` |

### Provider Interface Functions
Each provider implements:
- `provider_detect()` - Returns 0 if CLI installed
- `provider_version()` - Returns version string
- `provider_invoke(prompt)` - Invoke in autonomous mode
- `provider_invoke_with_tier(tier, prompt)` - Invoke with model tier
- `resolve_model_for_tier(tier)` - Map tier to model name

### Capability Matrix
| Provider | Subagents | Parallel | Task Tool | Mode |
|----------|-----------|----------|-----------|------|
| Claude   | Yes       | Yes (10) | Yes       | Full |
| Codex    | No        | No       | No        | Degraded |
| Gemini   | No        | No       | No        | Degraded |

## Core Files

| File | Lines | Role |
|------|-------|------|
| `autonomy/loki` | 10,820 | CLI (74 cmd_ functions) |
| `autonomy/run.sh` | 8,766 | RARV orchestration loop |
| `providers/loader.sh` | 184 | Provider loader utility |
| `dashboard/server.py` | 4,482 | FastAPI backend |
| `memory/engine.py` | 1,297 | Memory orchestrator |

## RARV Cycle
Every iteration: **R**eason -> **A**ct -> **R**eflect -> **V**erify

- Verification failures trigger retry from Reason phase
- Code is not "done" until tests pass

## Key Decisions
- Claude is the only provider with full features (subagents, parallel, Task tool)
- Codex and Gemini run in "degraded" mode - sequential only
- Provider selection via `LOKI_PROVIDER` env var or `--provider` flag
- Each provider maps abstract tiers (planning/development/fast) to concrete models

## Next Steps
- [ ] Document model tier mapping details per provider
- [ ] Add provider-specific error handling patterns
