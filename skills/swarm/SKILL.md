---
name: swarm
description: Parallel multi-agent task orchestrator using isolated git worktrees, disjoint file-ownership DAGs, and strict Zero Data Retention (ZDR) enforcement. Use when decomposing multi-file features, refactors, or parallel audits where code confidentiality and zero provider retention are mandatory.
license: MIT
metadata:
  author: hyperdevstuff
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

If any invariant cannot be proven, stop and report which one failed. Never silently downgrade to a non-ZDR provider — use `/stealth-swarm` only with the user's explicit consent.

## Orchestration Workflow

### Phase 1: DAG Decomposition & Disjoint File Claims

1. Break the objective into 2–6 atomic subtasks.
2. Assign each subtask an explicit `file_claims` allowlist (e.g., `["src/auth/*.ts"]`).
3. **Conflict Rule**: Tasks with overlapping `file_claims` MUST run sequentially in a dependency chain. Tasks with disjoint `file_claims` run in parallel.

Example task graph:

```json
[
  { "id": "W1", "task": "Add token refresh helper", "file_claims": ["src/auth/*.ts"], "depends_on": [] },
  { "id": "W2", "task": "Add refresh endpoint tests", "file_claims": ["tests/auth/*.ts"], "depends_on": ["W1"] },
  { "id": "W3", "task": "Update API docs", "file_claims": ["docs/auth.md"], "depends_on": [] }
]
```

`W1` and `W3` run in parallel; `W2` waits for `W1`.

### Phase 2: Worktree Isolation & Spawn

Create an isolated worktree per parallel worker so concurrent edits never collide:

```bash
SWARM_ID="$(date +%s)-$$"
BASE_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
STATE_DIR="/tmp/swarm-$SWARM_ID"
mkdir -p "$STATE_DIR"

# Per worker $W_ID:
git worktree add -b "swarm/$SWARM_ID/$W_ID" "$STATE_DIR/$W_ID" "$BASE_BRANCH"
```

Record the base SHA once so merges are verifiable:

```bash
BASE_SHA="$(git rev-parse HEAD)"
echo "$BASE_SHA" > "$STATE_DIR/base_sha"
```

### Phase 3: Dispatch

Spawn one subagent per ready task (all tasks whose `depends_on` are merged). Every worker prompt contains only:

- the scoped task spec,
- its `file_claims` allowlist,
- the worktree path and branch name,
- the base SHA,
- the verification command it must run.

Prompt template:

```text
You are worker <W_ID> in a ZDR swarm.

Worktree: /tmp/swarm-<SWARM_ID>/<W_ID>
Branch:   swarm/<SWARM_ID>/<W_ID>
Base SHA: <BASE_SHA>

Task:
<task spec>

You may only modify: <file_claims>. Do not touch any other path.
Do not read or print .env files, credentials, or secrets.
Run `<verify command>` and report pass/fail plus a summary of changed files.
Commit your work on your branch with a clear message. Do not push.
```

Launch independent workers in a single batch so they run concurrently; launch dependent workers only after their prerequisites have been verified and merged.

### Phase 4: Verification & Merge

For each completed worker, in dependency order:

1. Confirm the branch exists and is based on `BASE_SHA` (`git merge-base --is-ancestor "$BASE_SHA" "swarm/$SWARM_ID/$W_ID"`).
2. Inspect the diff: `git diff --stat "$BASE_SHA"...swarm/$SWARM_ID/$W_ID` and confirm every changed path is inside its `file_claims`.
3. Run the project's verification command in the worker worktree.
4. Merge with `git merge --no-ff "swarm/$SWARM_ID/$W_ID"` (or fast-forward per project convention).
5. Re-run verification on the merged branch before dispatching dependents.

Reject a worker's changes if it touched unclaimed files, included secrets, or failed verification. Send it back with the failure output rather than merging.

### Phase 5: Teardown

Always tear down, including on failure:

```bash
for dir in /tmp/swarm-"$SWARM_ID"/*/; do
  git worktree remove --force "$dir" 2>/dev/null || true
done
git branch --list "swarm/$SWARM_ID/*" | xargs -r -n1 git branch -D
rm -rf "/tmp/swarm-$SWARM_ID"
git worktree prune
```

Confirm with `git worktree list` that no swarm worktrees remain.

## Failure Handling

| Symptom | Action |
| --- | --- |
| ZDR status unverifiable | Abort the swarm; report the provider and reason. |
| Worker edits outside `file_claims` | Revert that worker's branch; re-dispatch with tighter scope. |
| Merge conflict | Re-run the conflicting task sequentially on top of the merged base. |
| Verification fails after merge | Reset to the pre-merge SHA, fix, re-dispatch. |
| Provider 429 / timeout | Retry once on the same ZDR endpoint; then reduce parallelism. |

## Pre-Flight Checklist

- [ ] Task split into 2–6 subtasks with disjoint `file_claims`
- [ ] Dependencies declared; no overlapping claims in one wave
- [ ] ZDR endpoint verified for every provider in use
- [ ] Scoped files scanned for secrets and `.env*` references
- [ ] State directory is under `/tmp/swarm-$SWARM_ID`, not the repo
- [ ] Verification command known and runnable
