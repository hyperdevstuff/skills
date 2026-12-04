# skills

[![exec-bits](https://github.com/hyperdevstuff/skills/actions/workflows/exec-bits.yml/badge.svg)](https://github.com/hyperdevstuff/skills/actions/workflows/exec-bits.yml)

Agent skills for parallel subagent orchestration: one privacy-first, one `$0`-first.

| Skill | Use when | Data retention |
| --- | --- | --- |
| [`swarm`](skills/swarm/SKILL.md) | Multi-file features, refactors, audits that need confidentiality | **ZDR required** |
| [`stealth-swarm`](skills/stealth-swarm/SKILL.md) | OSS work, boilerplate, tests, research fan-out on free models | **Not private** |

## Install

```bash
npx skills add hyperdevstuff/skills
```

Install a single skill:

```bash
npx skills add hyperdevstuff/skills --skill swarm
```

Or copy it manually:

```bash
cp -r skills/swarm ~/.agents/skills/swarm
```

## ⚠️ `stealth-swarm` is not private

`stealth-swarm` routes prompts to free and stealth endpoints that may log prompts and completions for evaluation and RLHF. **Never run it against proprietary code, `.env` files, credentials, private keys, internal URLs, or customer data.** If the repo is confidential, use `swarm` (ZDR-enforced) instead.

## License

[MIT](LICENSE)
