# Loki Mode - Agent Instructions

Multi-agent autonomous startup system. Takes PRD to deployed product with minimal human intervention.

## Build / Test / Lint Commands

```bash
# Shell syntax validation (MANDATORY before commits)
bash -n autonomy/run.sh && bash -n autonomy/loki && bash -n autonomy/completion-council.sh

# All npm tests (Node.js builtin test runner)
npm test

# Single test file (Node.js)
node --test tests/protocols/tools.test.js
node --test tests/integrations/github/reporter.test.js

# Python tests (pytest)
python3 -m pytest tests/test_api_v2.py -v
python3 -m pytest tests/ -k "keyword" --tb=short

# Dashboard E2E tests (requires dashboard on port 57374)
cd dashboard-ui && npx playwright test

# Dashboard frontend build
cd dashboard-ui && npm ci && npm run build:all && cd ..

# Shell unit tests
bash tests/test-provider-loader.sh
```

## Code Style Guidelines

### Critical Rules

- **NO EMOJIS** - Not in code, comments, commit messages, docs, UI, anywhere. Zero exceptions.
- **No emoji exceptions** - Remove immediately if found anywhere in codebase
- Follow existing patterns - look at surrounding code before writing

### Shell Scripts (autonomy/, providers/)

- Use `set -euo pipefail` at script start
- Use shellcheck directives for intentional exceptions: `# shellcheck disable=SC2034`
- Colors: `RED='\033[0;31m'`, `NC='\033[0m'` for reset
- Logging: `log_info()`, `log_error()`, `log_warn()` functions
- Validate syntax with `bash -n script.sh` before committing
- Use `[[ ]]` for conditionals, not `[ ]`
- Quote variables: `"$var"` not `$var`

### TypeScript / JavaScript (src/, dashboard-ui/, tests/)

- Use `'use strict';` at module top
- CommonJS: `const { foo } = require('./module')`
- JSDoc comments for public APIs
- Node.js builtin test runner: `const { describe, it } = require('node:test')`
- Assert: `const assert = require('node:assert/strict')`

### Python (dashboard/, memory/, mcp/)

- Type hints required: `def foo(x: str) -> Optional[int]:`
- Pydantic models for API schemas: `class Item(BaseModel):`
- Async/await with `asyncio`
- Docstrings: triple-quoted at module and class level
- Imports: stdlib, third-party, local (alphabetized within groups)
- F-strings for formatting: `f"value: {x}"`

### Commit Messages

- Use conventional prefixes: `fix:`, `feat:`, `refactor:`, `docs:`, `test:`, `release:`
- Concise, no emojis, explain why not what
- Example: `fix: validate provider name before sourcing config`

## Architecture

### Provider Integration (Claude, OpenCode, Codex, Gemini, Cline, Aider)

**Entry Point**: `providers/loader.sh` sources provider configs

```
providers/
  loader.sh     # load_provider(), validate_provider_config(), auto_detect_provider()
  claude.sh     # Claude Code config (Tier 1 - full features)
  opencode.sh   # OpenCode config (Tier 1 - full features, 75+ model providers)
  codex.sh      # Codex CLI config (Tier 3 - degraded)
  gemini.sh     # Gemini CLI config (Tier 3 - degraded)
  cline.sh      # Cline CLI config (Tier 2 - subagents + MCP)
  aider.sh      # Aider config (Tier 3 - degraded, 18+ providers)
```

**Integration Flow**:
1. `autonomy/loki` CLI parses args, sets `LOKI_PROVIDER` env var
2. `autonomy/run.sh` sources `providers/loader.sh`
3. `load_provider()` validates and sources the provider config
4. Provider config exports: `PROVIDER_CLI`, `PROVIDER_AUTONOMOUS_FLAG`, capability flags
5. `run_autonomous()` invokes provider via: `${PROVIDER_CLI} ${PROVIDER_AUTONOMOUS_FLAG} "$prompt"`

**Provider Interface Functions** (each provider implements):
- `provider_detect()` - Returns 0 if CLI installed
- `provider_version()` - Returns version string
- `provider_invoke(prompt)` - Invoke in autonomous mode
- `provider_invoke_with_tier(tier, prompt)` - Invoke with model tier
- `resolve_model_for_tier(tier)` - Map tier to model name

**Provider Capabilities**:

| Provider | Subagents | Parallel | Task Tool | MCP | Mode |
|----------|-----------|----------|-----------|-----|------|
| Claude   | Yes       | Yes (10) | Yes       | Yes | Full |
| OpenCode | Yes       | Yes (10) | Yes       | Yes | Full |
| Cline    | Yes       | No       | No        | Yes | Near-full |
| Codex    | No        | No       | No        | Yes | Degraded |
| Gemini   | No        | No       | No        | No  | Degraded |
| Aider    | No        | No       | No        | No  | Degraded |

### Core Data Flow

```
PRD -> loki start -> run.sh -> load_provider() -> RARV loop
                                       |
                    +------------------+------------------+
                    |                  |                  |
              build_prompt()    invoke_provider    verify_checklist()
                    |                  |                  |
               SDLC phases      claude/opencode/codex/gemini   tests/lint/review
```

### Key Files

| File | Role |
|------|------|
| `autonomy/loki` | CLI (74 cmd_ functions, dispatch at line 7400) |
| `autonomy/run.sh` | RARV orchestration loop |
| `providers/loader.sh` | Multi-provider abstraction |
| `dashboard/server.py` | FastAPI backend (100+ endpoints) |
| `memory/engine.py` | Episodic/semantic/procedural memory |

### RARV Cycle

Every iteration: **R**eason -> **A**ct -> **R**eflect -> **V**erify

- Verification failures trigger retry from Reason phase
- Code is not "done" until tests pass

## Testing Patterns

### Node.js Tests

```javascript
'use strict';
const { describe, it, beforeEach } = require('node:test');
const assert = require('node:assert/strict');

describe('module name', () => {
  beforeEach(() => {
    // setup
  });
  
  it('should do something', () => {
    const result = functionUnderTest();
    assert.equal(result, expected);
  });
});
```

### Python Tests

```python
import pytest
import pytest_asyncio

@pytest_asyncio.fixture
async def db_session():
    # setup
    yield session
    # teardown

@pytest.mark.asyncio
async def test_something(db_session):
    result = await function_under_test(db_session)
    assert result == expected
```

## Error Handling

- Shell: Check exit codes, use `|| true` for allowed failures
- TypeScript: Throw `Error` with descriptive message
- Python: Raise exceptions with context, use `try/except` for expected failures
- Never catch and silently ignore errors

## Environment Variables

Key runtime configuration:
- `LOKI_PROVIDER` - Provider: opencode (default), claude, codex, gemini, cline, aider
- `LOKI_DASHBOARD_PORT` - Dashboard port (default: 57374)
- `LOKI_MAX_ITERATIONS` - Max RARV loops (default: 1000)
- `LOKI_ALLOW_HAIKU` - Enable Haiku for fast tier (default: false)

## Cleanup After Work

Before reporting task complete:
```bash
lsof -ti:57374 | xargs kill -9 2>/dev/null || true
pkill -f "loki-run-" 2>/dev/null || true
rm -rf /tmp/loki-* /tmp/test-* 2>/dev/null || true
```
