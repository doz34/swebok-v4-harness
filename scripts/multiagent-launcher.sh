#!/usr/bin/env bash
# SWEBOK v4 Harness - Multiagent Launcher (MCP-WIRED)
# Parallel execution via Claude Code native multiagent tool
# Usage: ./multiagent-launcher.sh <task_type> [args]
# This script outputs Agent tool calls for parallel execution

set -e

TASK_TYPE="$1"
shift
ARGS="$@"
HARNESS_DIR="${HARNESS_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
# State of truth: .swebok_state.db. STATE_FILE kept only for diagnostic reads
# of the deprecated YAML (do NOT add new code paths that use it).
STATE_ENGINE="$HARNESS_DIR/scripts/lib/state_engine.py"

DSL_PREFIX="MULTIAGENT"

log_dsl() {
    echo "[$DSL_PREFIX] $1"
}

# === LAUNCH PARALLEL AGENTS VIA AGENT TOOL ===
launch_parallel_agents() {
    local task_type="$1"
    shift
    local agent_specs=("$@")

    log_dsl "LAUNCH: $task_type"
    log_dsl "Agents: ${#agent_specs[@]}"

    for spec in "${agent_specs[@]}"; do
        log_dsl "  AGENT: $spec"
    done
}

# === TASK CONFIGS ===
case "$TASK_TYPE" in
    e2e_parallel)
        log_dsl "TASK: e2e_parallel (API + Browser Use)"
        log_dsl ""
        log_dsl "=== AGENT CALLS ==="
        echo "AGENT:nexus-backend|TASK:api_integration_tests|PARALLEL:true"
        echo "AGENT:nexus-frontend|TASK:browser_e2e_scenarios|PARALLEL:true"
        echo ""
        echo "# To execute, run these Agent calls in parallel:"
        echo 'Agent(--description:"API Integration Tests", --prompt:"Run API integration tests against $APP_URL. Verify all endpoints return expected status codes. Report: PASS/FAIL per endpoint.", --subagent_type:"general-purpose", --run_in_background:true)'
        echo 'Agent(--description:"Browser Use E2E", --prompt:"Execute Browser Use E2E scenarios from $SCENARIO_FILE against $APP_URL. Use act-observe-verify loop. Report: PASS/FAIL per step.", --subagent_type:"general-purpose", --run_in_background:true)'
        ;;

    security_scan)
        log_dsl "TASK: security_scan (Red + Blue)"
        log_dsl ""
        echo "AGENT:nexus-security|MODE:offensive|TASK:penetration_test"
        echo "AGENT:nexus-ciso|MODE:defensive|TASK:security_review"
        echo ""
        echo "# To execute:"
        echo 'Agent(--description:"Offensive Security (Red Team)", --prompt:"Perform offensive security testing: SQL injection, XSS, CSRF, auth bypass. Target: $APP_URL. Report findings in DSL: VULN:CRIT|HIGH|MED|LOW.", --subagent_type:"general-purpose", --run_in_background:true)'
        echo 'Agent(--description:"Defensive Security (Blue Team)", --prompt:"Review security controls: auth, encryption, input validation, session management. Target: $APP_URL. Report in DSL: DEFENDED|NORMS:KA-13|STATUS:OK.", --subagent_type:"general-purpose", --run_in_background:true)'
        ;;

    architecture_review)
        log_dsl "TASK: architecture_review (Architect + CTO)"
        log_dsl ""
        echo "AGENT:nexus-architect|TASK:design_review"
        echo "AGENT:nexus-cto|TASK:strategic_review"
        echo ""
        echo "# To execute:"
        echo 'Agent(--description:"Architecture Review", --prompt:"Review architecture in $HARNESS_DIR. Check C4 diagrams, interface definitions, non-functional requirements. Report in DSL: NORMS:KA-2+KA-13|STATUS:OK.", --subagent_type:"general-purpose", --run_in_background:true)'
        echo 'Agent(--description:"CTO Strategic Review", --prompt:"Review technical strategy in $HARNESS_DIR. Assess alignment with business goals, scalability, tech debt. Report in DSL: STRATEGIC:OK|WARNINGS:...", --subagent_type:"general-purpose", --run_in_background:true)'
        ;;

    qa_triptych)
        log_dsl "TASK: qa_triptych (QA-1 + QA-2 + QA-3)"
        log_dsl ""
        echo "AGENT1:verify|TASK:static_unit_shield"
        echo "AGENT2:browser-use|TASK:e2e_surveillance"
        echo "AGENT3:continuity-council|TASK:adversarial_review"
        echo ""
        echo "# To execute:"
        echo 'Agent(--description:"QA-1: Static & Unit Shield", --prompt:"Run linter (ruff/pyflakes), SAST (bandit), and unit tests on $HARNESS_DIR. Report in DSL: QA1:PASS|FAIL|ISSUES:N.", --subagent_type:"general-purpose", --run_in_background:true)'
        echo 'Agent(--description:"QA-2: Browser Use E2E", --prompt:"Execute Browser Use E2E via act-observe-verify.sh against $APP_URL. Use MCP tools for verification. Report in DSL: QA2:PASS|FAIL|STEPS:N.", --subagent_type:"general-purpose", --run_in_background:true)'
        echo 'Agent(--description:"QA-3: Adversarial Council", --prompt:"Run adversarial-gate.sh for current phase. Blue defends, Red attacks, Judge decides. Report in DSL: JUDGE:GATE:PASS|DENY.", --subagent_type:"general-purpose", --run_in_background:true)'
        ;;

    adversarial)
        log_dsl "TASK: adversarial (Blue + Red teams)"
        log_dsl ""

        # Get current phase for context
        CURRENT=$(python3 "$STATE_ENGINE" get "current_phase" 2>/dev/null || echo "P5")
        PHASE_NUM="${CURRENT:1:1}"

        echo "AGENT-BLUE:defender|TASK:cite_norms|PHASE:$CURRENT"
        echo "AGENT-RED:attacker|TASK:find_flaws|PHASE:$CURRENT"
        echo ""
        echo "# To execute:"
        echo 'Agent(--description:"Blue Team (Defender)", --prompt:"Defend the $CURRENT artifact. Cite SWEBOK v4 KA-$PHASE_NUM norms. Output DSL: BLUE:DEFENDED|NORMS:KA-$PHASE_NUM|STATUS:OK.", --subagent_type:"general-purpose", --run_in_background:true)'
        echo 'Agent(--description:"Red Team (Attacker)", --prompt:"Attack the $CURRENT artifact with phase-specific vulnerabilities. Output DSL: RED:VULN:CRIT|HIGH|MED|LOW|TYPE:ATTACK|FIX:FIX_REQ.", --subagent_type:"general-purpose", --run_in_background:true)'
        ;;

    *)
        log_dsl "ERROR: Unknown task type: $TASK_TYPE"
        echo ""
        echo "Available task types:"
        echo "  e2e_parallel       - API tests + Browser Use E2E in parallel"
        echo "  security_scan     - nexus-security + nexus-ciso in parallel"
        echo "  architecture_review - nexus-architect + nexus-cto in parallel"
        echo "  qa_triptych       - QA-1 + QA-2 + QA-3 in parallel"
        echo "  adversarial - Blue + Red teams in parallel"
        exit 1
        ;;
esac

log_dsl ""
log_dsl "=========================================="
log_dsl "  MULTIAGENT LAUNCH: $TASK_TYPE"
log_dsl " Note: Agent tool calls above"
log_dsl "  Execute via Claude Code Agent tool"
log_dsl "=========================================="
