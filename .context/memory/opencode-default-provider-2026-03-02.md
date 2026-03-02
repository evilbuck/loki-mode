---
date: 2026-03-02
domains: [feature, provider-integration]
topics: [opencode-default, provider-default, auto-detection]
related: [opencode-provider-adapter-2026-03-01.md]
priority: high
status: active
---

# Session: 2026-03-02 - OpenCode Default Provider

## Context
- Goal: Make opencode the default provider instead of claude
- Also update auto_detect_provider() to prefer opencode first
- Background: tools/opencode (agent_runner) wraps loki-mode and needs opencode as the underlying provider

## Changes Made

### providers/loader.sh
- Changed `DEFAULT_PROVIDER` from "claude" to "opencode"
- Updated `auto_detect_provider()` preference: opencode > claude > codex > gemini
- Updated comment to reflect new preference order

### autonomy/run.sh
- Updated all `${LOKI_PROVIDER:-claude}` → `${LOKI_PROVIDER:-opencode}` at lines 633, 1127, 2793, 3309
- Updated help text at lines 8636, 8670 to show opencode as default
- Updated header comment at line 18
- Updated error message for --provider flag

### autonomy/sandbox.sh
- Updated all `${LOKI_PROVIDER:-claude}` → `${LOKI_PROVIDER:-opencode}` at lines 292, 380, 640, 916

### autonomy/loki
- Updated all `${LOKI_PROVIDER:-claude}` → `${LOKI_PROVIDER:-opencode}` (11 locations)
- Updated all help text references showing "claude (default)" to "opencode (default), claude, codex..."

### Documentation
- AGENTS.md: Updated LOKI_PROVIDER env var description
- README.md: Updated quick start to say "uses OpenCode by default"

### Tests Updated
- tests/test-provider-loader.sh: Changed expectations to expect opencode
- tests/test-cli-provider-flag.sh: Changed expectations to expect opencode

## Validation
- Shell syntax: all pass
- test-provider-loader.sh: 17/17 passed
- test-cli-provider-flag.sh: 49/49 passed

## Override
Users can still use `--provider claude` or `LOKI_PROVIDER=claude` to override the default
