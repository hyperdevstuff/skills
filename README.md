# skills

Agent skills for parallel subagent orchestration.

| Skill | Description |
| --- | --- |
| [`swarm`](swarm/SKILL.md) | Parallel multi-agent orchestrator using isolated git worktrees, disjoint file-ownership DAGs, and strict Zero Data Retention (ZDR) enforcement. |
| [`stealth-swarm`](stealth-swarm/SKILL.md) | High-throughput parallel subagent orchestrator across free and stealth models on OpenCode, Vercel AI Gateway, and Cloudflare AI Gateway. |

## Install

Copy a skill directory into your agent's skills folder, for example:

```bash
cp -r swarm ~/.config/opencode/skill/swarm
```

## License

[MIT](LICENSE)
