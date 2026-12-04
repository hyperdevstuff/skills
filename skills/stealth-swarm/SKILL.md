---
name: stealth-swarm
description: High-throughput parallel subagent orchestrator powered by free and stealth models across OpenCode, Vercel AI Gateway, and Cloudflare AI Gateway. Use for non-confidential tasks, OSS work, boilerplate generation, test writing, research fan-out, and parallel refactors where $0 compute is prioritized over data retention.
license: MIT
metadata:
  author: hyperdevstuff
  version: "1.0.0"
  zdr: false
---

# Stealth-Swarm ($0 Multi-Gateway Subagent Orchestrator)

Fan out parallel subagent workloads across free and unannounced stealth endpoints on **OpenCode**, **Vercel AI Gateway**, and **Cloudflare AI Gateway** with automatic discovery, load balancing, and 429 failover.

## Non-ZDR Privacy Airgap (Mandatory)

Free stealth endpoints log prompts and completions for evaluation and RLHF. Before spawning ANY worker:

1. **Never pass secrets**: Strip `.env*`, credentials, private keys, internal URLs, and proprietary business logic.
2. **Repo Check**: If the repo contains sensitive proprietary code or active secrets in staged context, STOP and tell the user to use `/swarm` (ZDR) instead.

This skill is for public, disposable, or already-published code only. Treat every prompt as if it will be read by a third party.

## Gateway & Provider Discovery

Run the bundled probe script before dispatching workers to get live, responsive `$0`/stealth endpoints. Resolve it relative to the skill directory — never hardcode a home-directory path, because project-local installs (`.agents/skills/`, `.claude/skills/`) put the script elsewhere:

```bash
bash scripts/probe-stealth.sh
```

When invoking from outside the skill directory, prefix with the install location you used, e.g.:

```bash
bash ~/.agents/skills/stealth-swarm/scripts/probe-stealth.sh
bash .claude/skills/stealth-swarm/scripts/probe-stealth.sh
```

Output is a JSON array of ready targets:

```json
[
  { "provider": "opencode", "model": "opencode/stealth-alpha", "endpoint": "cli:opencode" },
  { "provider": "vercel-ai-gateway", "model": "vendor/model:free", "endpoint": "https://ai-gateway.vercel.sh/v1" },
  { "provider": "cloudflare-ai-gateway", "model": "@cf/qwen/qwen2.5-coder-32b-instruct", "endpoint": "https://gateway.ai.cloudflare.com/v1/<acct>/<gw>/compat" }
]
```

Only chat/completions-capable models are emitted: image, video, audio, speech, embedding, and reranking models are filtered out, since a worker dispatched to one will fail. Set `INCLUDE_NON_CHAT=1` to disable that filter.

Requirements: `bash`, `jq`, and whichever credentials the gateways need (`AI_GATEWAY_API_KEY`, `CF_ACCOUNT_ID`, `CF_GATEWAY_ID`, `CF_AIG_TOKEN`). Providers without credentials are skipped silently — an empty pool means no `$0` endpoint is currently reachable; stop and report instead of inventing one.

## Task Decomposition

1. Split the objective into 2–8 independent subtasks with disjoint file scopes.
2. Give each subtask an explicit `file_claims` allowlist.
3. Overlapping claims run sequentially; disjoint claims run in parallel.
4. Keep each worker's prompt small: task spec, file claims, and verification command only.

## Dispatch & Load Balancing

1. Run the probe and collect the target pool.
2. Assign each parallel worker a different target, round-robin, to spread rate limits.
3. Spawn all independent workers in one batch.
4. On `429` / `rate_limit` / quota exhaustion: retry the worker on the next target in the pool.
5. After two failed retries on the same target, drop it from the pool for the rest of the run.
6. If the pool is exhausted, reduce parallelism and re-queue the remaining tasks.

Example dispatch loop shape:

```bash
TARGETS=$(bash scripts/probe-stealth.sh)
COUNT=$(jq 'length' <<<"$TARGETS")
[[ "$COUNT" -eq 0 ]] && { echo "No \$0 targets available"; exit 1; }

i=0
for task in "${TASKS[@]}"; do
  target=$(jq -c ".[$((i % COUNT))]" <<<"$TARGETS")
  echo "dispatch task=$task target=$target"
  i=$((i + 1))
done
```

## Verification

Each worker must report:

- the changed files,
- the verification command it ran and its result,
- any target failovers it performed.

Reject changes that touch files outside the declared `file_claims`, or that contain anything resembling a secret. Re-run the project's test/lint command on the merged result before declaring success.

## Teardown

Remove any temporary worktrees, scratch clones, and logs created for the run. Do not leave worker branches or `/tmp` state behind.

## Safety Recap

- `$0` endpoints are **not** private. No secrets, no customer data, no unreleased proprietary code.
- Never send a full repo tree; send only scoped files.
- If in doubt, use `/swarm` instead.
