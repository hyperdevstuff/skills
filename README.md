# skills

[![exec-bits](https://github.com/hyperdevstuff/skills/actions/workflows/exec-bits.yml/badge.svg)](https://github.com/hyperdevstuff/skills/actions/workflows/exec-bits.yml)

Agent skills for parallel subagent orchestration and browser-driven research.

| Skill | Use when | Data retention |
| --- | --- | --- |
| [`swarm`](skills/swarm/SKILL.md) | Multi-file features, refactors, audits that need confidentiality | **ZDR required** |
| [`stealth-swarm`](skills/stealth-swarm/SKILL.md) | OSS work, boilerplate, tests, research fan-out on free models | **Not private** |
| [`research-neon`](skills/research-neon/SKILL.md) | Deep, citation-backed web research via Gemini Neon (High) driven by Ardia | **Not private** |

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

## ⚠️ `stealth-swarm` and `research-neon` are not private

`stealth-swarm` routes prompts to free and stealth endpoints that may log prompts and completions for evaluation and RLHF. `research-neon` types your questions into your logged-in Gemini session, so they reach Google like any other chat.

**Never run either against proprietary code, `.env` files, credentials, private keys, internal URLs, or customer data.** If the work is confidential, use `swarm` (ZDR-enforced) instead.

`research-neon` drives the user's own Gemini session through Ardia, so every query goes to Google. Keep secrets and unreleased proprietary material out of research prompts.

## License

[MIT](LICENSE)
