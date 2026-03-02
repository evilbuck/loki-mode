#!/usr/bin/env bash
# OpenCode Provider Configuration (Tier 1 - Full Features)
# Shell-sourceable config for loki-mode multi-provider support
#
# OpenCode is an open-source AI coding agent with 75+ model providers.
# Supports subagents, parallel execution, MCP, and structured JSON output.
# https://opencode.ai | https://github.com/anomalyco/opencode
#
# Provider Functions (for external use)
# =====================================
# These functions provide a clean interface for external scripts:
#   provider_detect()           - Check if CLI is installed
#   provider_version()          - Get CLI version
#   provider_invoke()           - Invoke with prompt (autonomous mode)
#   provider_invoke_with_tier() - Invoke with tier-specific model selection
#   provider_get_tier_param()   - Map tier name to model name
#
# Usage:
#   source providers/opencode.sh
#   if provider_detect; then
#       provider_invoke "Your prompt here"
#   fi
#
# Note: autonomy/run.sh uses inline invocation for streaming support
# and real-time agent tracking. These functions are intended for
# simpler scripts, wrappers, and external integrations.
# =====================================

# Provider Identity
PROVIDER_NAME="opencode"
PROVIDER_DISPLAY_NAME="OpenCode"
PROVIDER_CLI="opencode"

# CLI Invocation
# OpenCode uses `run` subcommand for non-interactive mode
# --format json enables structured output for agent tracking (like Claude's stream-json)
# Prompt is positional after `run`
PROVIDER_AUTONOMOUS_FLAG="run"
PROVIDER_PROMPT_FLAG=""
PROVIDER_PROMPT_POSITIONAL=true

# Skill System
# OpenCode stores agents in ~/.opencode/agent/ directory
PROVIDER_SKILL_DIR="${HOME}/.opencode/agent"
PROVIDER_SKILL_FORMAT="markdown"

# Capability Flags (Tier 1 - Full Features)
# OpenCode has subagents (@general, @explore), parallel execution, Task tool, and MCP
PROVIDER_HAS_SUBAGENTS=true
PROVIDER_HAS_PARALLEL=true
PROVIDER_HAS_TASK_TOOL=true
PROVIDER_HAS_MCP=true
PROVIDER_MAX_PARALLEL=10

# Model Configuration (Tier-mapped, configurable via env vars)
# Uses OpenCode's provider/model format: anthropic/claude-sonnet-4-5
# Defaults to Anthropic models; override via LOKI_OPENCODE_MODEL_* env vars
PROVIDER_MODEL_PLANNING="${LOKI_OPENCODE_MODEL_PLANNING:-anthropic/claude-opus-4-6}"
PROVIDER_MODEL_DEVELOPMENT="${LOKI_OPENCODE_MODEL_DEV:-anthropic/claude-sonnet-4-5}"
PROVIDER_MODEL_FAST="${LOKI_OPENCODE_MODEL_FAST:-anthropic/claude-haiku-4-5}"

# Task tool model parameter values (for subagent model selection)
PROVIDER_TASK_MODEL_PARAM="model"
PROVIDER_TASK_MODEL_VALUES=("opus" "sonnet" "haiku")

# Context and Limits (Anthropic Claude defaults; varies by underlying provider)
PROVIDER_CONTEXT_WINDOW=200000
PROVIDER_MAX_OUTPUT_TOKENS=128000
PROVIDER_RATE_LIMIT_RPM=50

# Cost (USD per 1K tokens, approximate for Anthropic models)
# Users can override these when using different underlying providers
PROVIDER_COST_INPUT_PLANNING=0.015
PROVIDER_COST_OUTPUT_PLANNING=0.075
PROVIDER_COST_INPUT_DEV=0.003
PROVIDER_COST_OUTPUT_DEV=0.015
PROVIDER_COST_INPUT_FAST=0.00025
PROVIDER_COST_OUTPUT_FAST=0.00125

# Degraded Mode - OpenCode is NOT degraded (Tier 1: full features)
PROVIDER_DEGRADED=false
PROVIDER_DEGRADED_REASONS=()

# Detection function - check if provider CLI is available
provider_detect() {
    command -v opencode >/dev/null 2>&1
}

# Version check function
provider_version() {
    opencode --version 2>/dev/null | head -1
}

# Invocation function
# Uses OPENCODE_PERMISSION env var for full autonomy (equivalent to --dangerously-skip-permissions)
# The run subcommand accepts prompt as positional argument
provider_invoke() {
    local prompt="$1"
    shift
    local model="${LOKI_OPENCODE_MODEL:-${PROVIDER_MODEL_DEVELOPMENT}}"
    local extra_flags="${LOKI_OPENCODE_FLAGS:-}"
    
    # OPENCODE_PERMISSION='{"*":"allow"}' enables full autonomy without prompts
    # shellcheck disable=SC2086
    OPENCODE_PERMISSION='{"*":"allow"}' \
    opencode run -m "$model" $extra_flags "$prompt" "$@" 2>&1
}

# Model tier to Task tool model parameter value
# Maps loki tiers to short model names for subagent invocation
provider_get_tier_param() {
    local tier="$1"
    case "$tier" in
        planning) echo "opus" ;;
        development) echo "sonnet" ;;
        fast) echo "haiku" ;;
        *) echo "sonnet" ;;
    esac
}

# Dynamic model resolution (v6.0.0)
# Resolves a capability tier to a concrete model name at runtime.
# Respects LOKI_MAX_TIER to cap cost (e.g., maxTier=sonnet prevents opus usage).
# Capability aliases: "best" -> planning tier, "fast" -> fast tier, "balanced" -> development tier
resolve_model_for_tier() {
    local tier="$1"

    # Handle capability aliases
    case "$tier" in
        best)     tier="planning" ;;
        balanced) tier="development" ;;
        cheap)    tier="fast" ;;
    esac

    local max_tier="${LOKI_MAX_TIER:-}"
    local model=""

    # Resolve tier to model
    case "$tier" in
        planning)    model="$PROVIDER_MODEL_PLANNING" ;;
        development) model="$PROVIDER_MODEL_DEVELOPMENT" ;;
        fast)        model="$PROVIDER_MODEL_FAST" ;;
        *)           model="$PROVIDER_MODEL_DEVELOPMENT" ;;
    esac

    # Apply maxTier ceiling if set
    if [ -n "$max_tier" ]; then
        case "$max_tier" in
            haiku)
                # Cap everything to haiku/fast
                model="$PROVIDER_MODEL_FAST"
                ;;
            sonnet)
                # Cap planning to development
                if [ "$tier" = "planning" ]; then
                    model="$PROVIDER_MODEL_DEVELOPMENT"
                fi
                ;;
            opus)
                # No cap needed, opus is max
                ;;
        esac
    fi

    echo "$model"
}

# Tier-aware invocation
# OpenCode supports model selection via -m flag in provider/model format
provider_invoke_with_tier() {
    local tier="$1"
    local prompt="$2"
    shift 2
    local model
    model=$(resolve_model_for_tier "$tier")
    local extra_flags="${LOKI_OPENCODE_FLAGS:-}"
    
    # Extract short name for logging (opus/sonnet/haiku)
    local short_model
    short_model=$(provider_get_tier_param "$tier")
    
    # OPENCODE_PERMISSION='{"*":"allow"}' enables full autonomy without prompts
    # shellcheck disable=SC2086
    OPENCODE_PERMISSION='{"*":"allow"}' \
    opencode run -m "$model" $extra_flags "$prompt" "$@" 2>&1
}
