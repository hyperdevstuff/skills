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

## Gateway & Provider Discovery

Run the bundled probe script before dispatching workers to get live, responsive `$0`/stealth endpoints:

```bash
bash scripts/probe-stealth.sh
