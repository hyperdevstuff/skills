---
name: swarm
description: Parallel multi-agent task orchestrator using isolated git worktrees, disjoint file-ownership DAGs, and strict Zero Data Retention (ZDR) enforcement. Use when decomposing multi-file features, refactors, or parallel audits where code confidentiality and zero provider retention are mandatory.
license: MIT
metadata:
  author: local
  version: "1.0.0"
  zdr: required
---

# Swarm (ZDR-Enforced Multi-Agent Orchestrator)

Decompose complex tasks into parallel, conflict-free subagent workers operating under strict **Zero Data Retention (ZDR)**.

## The ZDR Rule (Fail-Closed)

Every spawned subagent MUST satisfy all four invariants before dispatch:
1. **Verified ZDR Endpoint Only**: Route exclusively through ZDR-attested providers/endpoints:
   - OpenRouter: enforce `"provider": { "zdr": true, "data_collection": "deny" }`
   - Anthropic / OpenAI / Bedrock / Vertex: enterprise ZDR-enabled org keys only
   - Local inference: `ollama` / `llama.cpp` on `localhost`
   - **BANNED**: Free tiers, stealth/preview endpoints, or unverified third-party proxies. If ZDR status is ambiguous, **ABORT** rather than falling back.
2. **Context Minimization**: Never dump full repo trees or `.env` files into worker prompts. Pass only target file paths, relevant interface signatures, and the scoped task spec.
3. **Secret Scrubbing**: Before spawning workers, scan scoped files for high-entropy strings or `.env*` references; redact or exclude them from subagent context.
4. **Ephemeral State & Shredding**: Store all swarm IPC state, logs, and worktrees inside `/tmp/swarm-$SWARM_ID` (never inside the tracked repo). Remove worktrees and wipe `/tmp/swarm-$SWARM_ID` immediately after merge.

## Orchestration Workflow

### Phase 1: DAG Decomposition & Disjoint File Claims
1. Break the objective into 2–6 atomic subtasks.
2. Assign each subtask an explicit `file_claims` allowlist (e.g., `["src/auth/*.ts"]`).
3. **Conflict Rule**: Tasks with overlapping `file_claims` MUST run sequentially in a dependency chain. Tasks with disjoint `file_claims` run in parallel.

### Phase 2: Worktree Isolation & Spawn
Create an isolated worktree per parallel worker so concurrent edits never collide:

```bash
SWARM_ID=$(date +\%s)-$$BASE_BRANCH=$(git rev-parse --abbrev-ref HEAD)
mkdir -p "/tmp/swarm-$SWARM_ID"

# Per worker $W_ID:
git worktree add -b "swarm/$SWARM_ID/$W_ID" "/tmp/swarm-$SWARM_ID/$W_ID" "$BASE_BRANCH"
